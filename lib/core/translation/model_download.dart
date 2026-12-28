import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:gatewan/core/models/translation_data.dart';
import 'package:gatewan/core/translation/model_manager.dart';

enum DownloadStatus {
  idle,
  checkingSpace,
  needsConfirmation,
  downloading,
  paused,
  verifying,
  testing,
  installed,
  failed,
  cancelled,
}

class DownloadFailure {
  const DownloadFailure({
    required this.kind,
    this.detail,
    this.requiredMb,
    this.freeMb,
  });

  final String kind;
  final String? detail;
  final int? requiredMb;
  final int? freeMb;
}

abstract interface class DiskSpaceProbe {
  /// Free bytes on the volume that holds [path], or null when unknown.
  Future<int?> freeBytes(String path);
}

class PluginDiskSpaceProbe implements DiskSpaceProbe {
  const PluginDiskSpaceProbe();

  @override
  Future<int?> freeBytes(String path) async {
    try {
      final megabytes = await DiskSpacePlus().getFreeDiskSpaceForPath(path);
      if (megabytes == null || megabytes < 0) return null;
      return (megabytes * 1024 * 1024).round();
    } catch (_) {
      return null;
    }
  }
}

class _DownloadCancelled implements Exception {
  const _DownloadCancelled();
}

class _HashMismatch implements Exception {
  const _HashMismatch();
}

class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}

/// Real model downloader: resumable Range requests, pause/resume/cancel,
/// progress with speed and ETA, disk-space check, SHA-256 verification with
/// delete-and-redownload on mismatch, then on-device translation tests.
class ModelDownloadController extends ChangeNotifier {
  ModelDownloadController({
    required this.manager,
    required this.diskSpace,
    this.clientFactory,
    this.maxHashAttempts = 2,
    this.minFreeMarginBytes = 50 * 1024 * 1024,
  });

  final ModelManager manager;
  final DiskSpaceProbe diskSpace;
  final HttpClient Function()? clientFactory;
  final int maxHashAttempts;
  final int minFreeMarginBytes;

  ModelRecommendation? _recommendation;
  DownloadStatus _status = DownloadStatus.idle;
  DownloadFailure? _failure;
  ModelTestReport? _report;
  int _completedBytes = 0;
  int _currentFileBytes = 0;
  int _currentIndex = 0;
  double? _speedBytesPerSecond;
  Duration? _eta;
  bool _hashRetrying = false;
  bool _paused = false;
  bool _cancelled = false;
  bool _disposed = false;
  bool _running = false;

  Timer? _ticker;
  int _lastTickBytes = 0;
  DateTime? _lastTickAt;
  StreamSubscription<List<int>>? _activeSub;
  Completer<void>? _activeDownload;
  File? _activePart;

  ModelRecommendation? get recommendation => _recommendation;
  ModelSpec? get model => _recommendation?.model;
  DownloadStatus get status => _status;
  DownloadFailure? get failure => _failure;
  ModelTestReport? get report => _report;
  int get currentFileIndex => _currentIndex;
  bool get hashRetrying => _hashRetrying;
  double? get speedBytesPerSecond => _speedBytesPerSecond;
  Duration? get eta => _eta;
  bool get isActive =>
      _status == DownloadStatus.downloading || _status == DownloadStatus.paused;

  int get totalBytes => model?.totalBytes ?? 0;
  int get downloadedBytes => _completedBytes + _currentFileBytes;
  double get progress => totalBytes == 0
      ? 0
      : (downloadedBytes / totalBytes).clamp(0.0, 1.0).toDouble();

  Future<void> prepare(ModelRecommendation recommendation) async {
    if (_running) return;
    _recommendation = recommendation;
    _failure = null;
    _report = null;
    _completedBytes = 0;
    _currentFileBytes = 0;
    _currentIndex = 0;
    _speedBytesPerSecond = null;
    _eta = null;
    _hashRetrying = false;
    _paused = false;
    _cancelled = false;
    _status = DownloadStatus.checkingSpace;
    _notify();
    final free = await diskSpace.freeBytes(manager.supportDirectory.path);
    final needed = recommendation.model.totalBytes + minFreeMarginBytes;
    if (free != null && free < needed) {
      _failure = DownloadFailure(
        kind: 'diskSpace',
        requiredMb: (needed / (1024 * 1024)).ceil(),
        freeMb: (free / (1024 * 1024)).floor(),
      );
      _status = DownloadStatus.failed;
      _notify();
      return;
    }
    _status = DownloadStatus.needsConfirmation;
    _notify();
  }

  Future<void> confirmAndStart() async {
    if (_status != DownloadStatus.needsConfirmation) return;
    await _run();
  }

  Future<void> retry() async {
    if (_recommendation == null || _running) return;
    _failure = null;
    await _run();
  }

  void pause() {
    if (_status != DownloadStatus.downloading) return;
    _paused = true;
    _status = DownloadStatus.paused;
    _notify();
  }

  void resume() {
    if (_status != DownloadStatus.paused) return;
    _paused = false;
    _status = DownloadStatus.downloading;
    final sub = _activeSub;
    if (sub != null && sub.isPaused) sub.resume();
    _notify();
  }

  /// Stops the download and removes the incomplete temporary file.
  void cancel() {
    if (!isActive && _status != DownloadStatus.needsConfirmation) return;
    if (_status == DownloadStatus.needsConfirmation) {
      _status = DownloadStatus.cancelled;
      _notify();
      return;
    }
    _cancelled = true;
    _paused = false;
    final sub = _activeSub;
    if (sub != null && sub.isPaused) {
      try {
        sub.resume();
      } catch (_) {}
    }
    final pending = _activeDownload;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(const _DownloadCancelled());
    }
  }

  Future<void> _run() async {
    final recommendation = _recommendation;
    if (recommendation == null || _running) return;
    final model = recommendation.model;
    _running = true;
    _failure = null;
    _report = null;
    _paused = false;
    _cancelled = false;
    _completedBytes = 0;
    _currentFileBytes = 0;
    _currentIndex = 0;
    _speedBytesPerSecond = null;
    _eta = null;
    _status = DownloadStatus.downloading;
    _startTicker();
    _notify();
    final client = (clientFactory ?? HttpClient.new)()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      for (var i = 0; i < model.files.length; i++) {
        if (_cancelled) throw const _DownloadCancelled();
        _currentIndex = i;
        _currentFileBytes = 0;
        _lastTickBytes = _completedBytes;
        _lastTickAt = DateTime.now();
        _notify();
        final spec = model.files[i];
        final dest = manager.fileFor(model, spec);
        await dest.parent.create(recursive: true);
        if (await _isAlreadyValid(dest, spec)) {
          _completedBytes += spec.size;
          _notify();
          continue;
        }
        var attempt = 0;
        while (true) {
          if (_cancelled) throw const _DownloadCancelled();
          try {
            _hashRetrying = attempt > 0;
            await _downloadFile(client, spec, dest);
            _hashRetrying = false;
            break;
          } on _HashMismatch {
            attempt++;
            if (attempt >= maxHashAttempts) {
              _hashRetrying = false;
              throw const DownloadFailure(kind: 'hash');
            }
            _hashRetrying = true;
            _notify();
          }
        }
        _completedBytes += spec.size;
        _currentFileBytes = 0;
        _notify();
      }
      if (_cancelled) throw const _DownloadCancelled();
      _status = DownloadStatus.verifying;
      _notify();
      for (final spec in model.files) {
        final dest = manager.fileFor(model, spec);
        if (!dest.existsSync() || dest.lengthSync() != spec.size) {
          throw const DownloadFailure(kind: 'hash');
        }
      }
      _status = DownloadStatus.testing;
      _notify();
      try {
        final report = await manager.testAndStore(
          model: model,
          countryCode: recommendation.country.iso2,
        );
        _report = report;
      } catch (e) {
        throw DownloadFailure(kind: 'test', detail: e.toString());
      }
      _status = DownloadStatus.installed;
      _notify();
    } on _DownloadCancelled {
      _cleanupAfterCancel();
      _status = DownloadStatus.cancelled;
      _notify();
    } on DownloadFailure catch (failure) {
      _failure = failure;
      _status = DownloadStatus.failed;
      _notify();
    } on _HashMismatch {
      _failure = const DownloadFailure(kind: 'hash');
      _status = DownloadStatus.failed;
      _notify();
    } catch (e) {
      _failure = DownloadFailure(kind: 'network', detail: e.toString());
      _status = DownloadStatus.failed;
      _notify();
    } finally {
      _stopTicker();
      _running = false;
      client.close(force: true);
    }
  }

  Future<bool> _isAlreadyValid(File file, ModelFileSpec spec) async {
    if (!file.existsSync() || file.lengthSync() != spec.size) return false;
    final digest = await _fileDigest(file);
    if (digest == spec.sha256) return true;
    try {
      file.deleteSync();
    } catch (_) {}
    return false;
  }

  Future<String> _fileDigest(File file) async {
    final sink = _DigestSink();
    final hash = sha256.startChunkedConversion(sink);
    await for (final chunk in file.openRead()) {
      hash.add(chunk);
    }
    hash.close();
    return sink.value.toString();
  }

  Future<void> _downloadFile(
    HttpClient client,
    ModelFileSpec spec,
    File dest,
  ) async {
    final candidates = <String>[spec.url, ...spec.mirrors];
    DownloadFailure? lastFailure;
    for (final url in candidates) {
      if (_cancelled) throw const _DownloadCancelled();
      try {
        await _downloadFromUrl(client, spec, dest, url);
        return;
      } on _DownloadCancelled {
        rethrow;
      } on _HashMismatch {
        rethrow;
      } on DownloadFailure catch (e) {
        if (e.kind != 'network') rethrow;
        lastFailure = e;
      } catch (e) {
        lastFailure = DownloadFailure(kind: 'network', detail: e.toString());
      }
    }
    throw lastFailure ??
        const DownloadFailure(kind: 'network', detail: 'no download URL worked');
  }

  Future<void> _downloadFromUrl(
    HttpClient client,
    ModelFileSpec spec,
    File dest,
    String url,
  ) async {
    final part = File('${dest.path}.part');
    var existing = part.existsSync() ? part.lengthSync() : 0;
    if (existing > spec.size) {
      try {
        part.deleteSync();
      } catch (_) {}
      existing = 0;
    }
    while (_paused && !_cancelled) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    if (_cancelled) throw const _DownloadCancelled();
    final request = await client
        .getUrl(Uri.parse(url))
        .timeout(const Duration(seconds: 20));
    request.followRedirects = true;
    if (existing > 0) {
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=$existing-');
    }
    final response = await request.close().timeout(const Duration(seconds: 20));
    if (response.statusCode == 206) {
      // Keep resuming from the existing partial file.
    } else if (response.statusCode == 200) {
      existing = 0;
    } else {
      await response.drain<void>();
      throw DownloadFailure(
        kind: 'network',
        detail: 'HTTP ${response.statusCode}',
      );
    }
    final digestSink = _DigestSink();
    final hash = sha256.startChunkedConversion(digestSink);
    if (existing > 0) {
      await for (final chunk in part.openRead(0, existing)) {
        hash.add(chunk);
      }
    }
    final sink = part.openWrite(
      mode: existing > 0 ? FileMode.append : FileMode.write,
    );
    var received = existing;
    _currentFileBytes = received;
    final completer = Completer<void>();
    _activeDownload = completer;
    _activePart = part;
    late final StreamSubscription<List<int>> sub;
    sub = response.listen(
      (chunk) {
        if (_cancelled) return;
        sink.add(chunk);
        hash.add(chunk);
        received += chunk.length;
            _currentFileBytes = received;
        if (_paused && !sub.isPaused) {
          sub.pause();
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!completer.isCompleted) completer.completeError(error, stack);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
      cancelOnError: true,
    );
    _activeSub = sub;
    try {
      await completer.future;
    } catch (_) {
      try {
        await sub.cancel();
      } catch (_) {}
      try {
        await sink.close();
      } catch (_) {}
      try {
        hash.close();
      } catch (_) {}
      _activePart = null;
      if (_cancelled) {
        try {
          if (part.existsSync()) part.deleteSync();
        } catch (_) {}
        rethrow;
      }
      throw DownloadFailure(kind: 'network', detail: 'stream interrupted');
    }
    await sink.flush();
    await sink.close();
    hash.close();
    _activeSub = null;
    _activeDownload = null;
    _activePart = null;
    final digest = digestSink.value.toString();
    if (received != spec.size || digest != spec.sha256) {
      try {
        if (part.existsSync()) part.deleteSync();
      } catch (_) {}
      throw const _HashMismatch();
    }
    if (dest.existsSync()) dest.deleteSync();
    await part.rename(dest.path);
  }

  void _cleanupAfterCancel() {
    final sub = _activeSub;
    if (sub != null) {
      try {
        sub.cancel();
      } catch (_) {}
    }
    _activeSub = null;
    _activeDownload = null;
    final part = _activePart;
    _activePart = null;
    if (part != null && part.existsSync()) {
      try {
        part.deleteSync();
      } catch (_) {}
    }
    _currentFileBytes = 0;
    _hashRetrying = false;
    _paused = false;
    _speedBytesPerSecond = null;
    _eta = null;
  }

  void _startTicker() {
    _stopTicker();
    _lastTickBytes = 0;
    _lastTickAt = DateTime.now();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final now = DateTime.now();
      final elapsed = now.difference(_lastTickAt!);
      final bytes = _completedBytes + _currentFileBytes;
      if (elapsed.inMilliseconds > 0) {
        final instant =
            (bytes - _lastTickBytes) * 1000 / elapsed.inMilliseconds;
        if (instant >= 0) {
          final previous = _speedBytesPerSecond;
          _speedBytesPerSecond = previous == null
              ? instant
              : previous * 0.6 + instant * 0.4;
          final remaining = totalBytes - bytes;
          if (_speedBytesPerSecond! > 1 && remaining > 0) {
            _eta = Duration(
              seconds: (remaining / _speedBytesPerSecond!).ceil(),
            );
          } else {
            _eta = Duration.zero;
          }
        }
      }
      _lastTickBytes = bytes;
      _lastTickAt = now;
      _notify();
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelled = true;
    _stopTicker();
    final pending = _activeDownload;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(const _DownloadCancelled());
    }
    final sub = _activeSub;
    if (sub != null) {
      try {
        sub.cancel();
      } catch (_) {}
    }
    super.dispose();
  }
}

/// Used by tests and the UI to show a compact byte label source.
String describeDownloadBytes(int bytes) => '$bytes';
