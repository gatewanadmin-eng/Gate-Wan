import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'cancellation.dart';
import 'disk_space.dart';
import 'translation_exception.dart';

class ModelFile {
  ModelFile({required this.name, required this.url, required this.size, required this.sha256});

  final String name;
  final String url;
  final int size;
  final String sha256;

  factory ModelFile.fromJson(Map<String, dynamic> j) => ModelFile(
        name: j['name'] as String,
        url: j['url'] as String,
        size: j['size'] as int,
        sha256: j['sha256'] as String,
      );
}

class TranslationModelSpec {
  TranslationModelSpec({
    required this.id,
    required this.from,
    required this.to,
    required this.title,
    required this.license,
    required this.files,
  });

  final String id;
  final String from;
  final String to;
  final String title;
  final String license;
  final List<ModelFile> files;

  int get totalBytes => files.fold(0, (sum, f) => sum + f.size);

  factory TranslationModelSpec.fromJson(Map<String, dynamic> j) => TranslationModelSpec(
        id: j['id'] as String,
        from: j['from'] as String,
        to: j['to'] as String,
        title: j['title'] as String,
        license: j['license'] as String? ?? 'unknown',
        files: (j['files'] as List<dynamic>)
            .map((e) => ModelFile.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ModelCatalog {
  ModelCatalog(this.models);

  final List<TranslationModelSpec> models;

  static Future<ModelCatalog> load([AssetBundle? bundle]) async {
    final raw = await (bundle ?? rootBundle).loadString('assets/translation_models.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final list = (data['models'] as List<dynamic>)
        .map((e) => TranslationModelSpec.fromJson(e as Map<String, dynamic>))
        .toList();
    return ModelCatalog(list);
  }

  TranslationModelSpec? find(String from, String to) {
    for (final m in models) {
      if (m.from == from && m.to == to) return m;
    }
    return null;
  }
}

/// Downloads and stores translation model files.
///
/// Downloads resume from a `.part` file with HTTP Range, are verified with
/// SHA-256 before use, check free disk space first, and can be cancelled.
class ModelManager {
  ModelManager({
    required this.modelsRoot,
    HttpClient Function()? httpClientFactory,
    FreeSpaceProvider? freeSpace,
  })  : _httpClientFactory = httpClientFactory ?? HttpClient.new,
        _freeSpace = freeSpace ?? defaultFreeSpace;

  final Directory modelsRoot;
  final HttpClient Function() _httpClientFactory;
  final FreeSpaceProvider _freeSpace;

  /// Safety margin on top of the remaining download size.
  static const int spaceMarginBytes = 64 * 1024 * 1024;

  Future<Directory> modelDir(TranslationModelSpec spec) async {
    final dir = Directory('${modelsRoot.path}/${spec.id}');
    await dir.create(recursive: true);
    return dir;
  }

  File _marker(Directory dir) => File('${dir.path}/.installed.json');

  /// True when every file exists with the expected size and the marker matches.
  Future<bool> isInstalled(TranslationModelSpec spec) async {
    final dir = Directory('${modelsRoot.path}/${spec.id}');
    final marker = _marker(dir);
    if (!await marker.exists()) return false;
    try {
      final recorded = jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
      for (final f in spec.files) {
        final file = File('${dir.path}/${f.name}');
        if (!await file.exists()) return false;
        if (await file.length() != f.size) return false;
        if (recorded[f.name] != f.sha256) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Downloads every missing or corrupt file for [spec].
  /// [onProgress] receives (receivedBytes, totalBytes) across all files.
  Future<void> download(
    TranslationModelSpec spec, {
    void Function(int received, int total)? onProgress,
    CancellationToken? cancel,
  }) async {
    final token = cancel ?? CancellationToken();
    final dir = await modelDir(spec);
    final total = spec.totalBytes;

    // 1) Check free disk space for the bytes that still have to be written.
    var remaining = 0;
    final partLengths = <String, int>{};
    for (final f in spec.files) {
      final dest = File('${dir.path}/${f.name}');
      if (await dest.exists() && await dest.length() == f.size) continue;
      final part = File('${dest.path}.part');
      var have = 0;
      if (await part.exists()) {
        have = await part.length();
        if (have > f.size) {
          await part.delete();
          have = 0;
        }
      }
      partLengths[f.name] = have;
      remaining += f.size - have;
    }
    if (remaining > 0) {
      final available = await _freeSpace(dir.path);
      final needed = remaining + spaceMarginBytes;
      if (available != null && available < needed) {
        throw TranslationException(
          TranslationErrorKind.noSpace,
          neededMb: (needed / (1024 * 1024)).ceil(),
          availableMb: (available / (1024 * 1024)).floor(),
        );
      }
    }

    // 2) Download each file with resume support.
    var doneBytes = 0;
    for (final f in spec.files) {
      final dest = File('${dir.path}/${f.name}');
      if (await dest.exists() && await dest.length() == f.size) {
        doneBytes += f.size;
        onProgress?.call(doneBytes, total);
        continue;
      }
      if (await dest.exists()) await dest.delete();
      await _downloadResumable(
        f,
        dest,
        token,
        onBytes: (written) => onProgress?.call(doneBytes + written, total),
      );
      doneBytes += f.size;
      onProgress?.call(doneBytes, total);
    }

    // 3) Mark the model as installed.
    final marker = _marker(dir);
    final map = {for (final f in spec.files) f.name: f.sha256};
    await marker.writeAsString(jsonEncode(map));
  }

  Future<void> _downloadResumable(
    ModelFile f,
    File dest,
    CancellationToken cancel, {
    required void Function(int written) onBytes,
  }) async {
    final part = File('${dest.path}.part');
    await dest.parent.create(recursive: true);
    var existing = await part.exists() ? await part.length() : 0;
    if (existing > f.size) {
      await part.delete();
      existing = 0;
    }
    if (cancel.isCancelled) {
      throw TranslationException(TranslationErrorKind.cancelled);
    }

    final client = _httpClientFactory();
    client.connectionTimeout = const Duration(seconds: 20);
    cancel.addListener(() {
      client.close(force: true);
    });

    try {
      // One retry loop is enough: a server that ignores Range restarts cleanly.
      final request = await client.getUrl(Uri.parse(f.url));
      request.followRedirects = true;
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (existing > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$existing-');
      }
      final response = await request.close();
      if (response.statusCode == 200) {
        if (existing > 0) {
          existing = 0;
          await part.writeAsBytes(const <int>[]);
        }
      } else if (response.statusCode != 206) {
        await response.drain<void>();
        throw TranslationException(
          TranslationErrorKind.downloadFailed,
          detail: 'HTTP ${response.statusCode}',
        );
      }
      final sink = part.openWrite(mode: existing > 0 ? FileMode.append : FileMode.write);
      try {
        await for (final chunk in response) {
          if (cancel.isCancelled) {
            throw TranslationException(TranslationErrorKind.cancelled);
          }
          sink.add(chunk);
          existing += chunk.length;
          onBytes(existing);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }
    } on TranslationException {
      rethrow;
    } on HandshakeException catch (e) {
      throw TranslationException(
        cancel.isCancelled ? TranslationErrorKind.cancelled : TranslationErrorKind.noInternet,
        detail: e.message,
      );
    } on SocketException catch (e) {
      throw TranslationException(
        cancel.isCancelled ? TranslationErrorKind.cancelled : TranslationErrorKind.noInternet,
        detail: e.message,
      );
    } on HttpException catch (e) {
      throw TranslationException(
        cancel.isCancelled ? TranslationErrorKind.cancelled : TranslationErrorKind.noInternet,
        detail: e.message,
      );
    } on TimeoutException catch (e) {
      throw TranslationException(
        cancel.isCancelled ? TranslationErrorKind.cancelled : TranslationErrorKind.noInternet,
        detail: e.message,
      );
    } catch (e) {
      if (cancel.isCancelled) {
        throw TranslationException(TranslationErrorKind.cancelled);
      }
      throw TranslationException(TranslationErrorKind.downloadFailed, detail: e.toString());
    } finally {
      client.close(force: true);
    }

    if (cancel.isCancelled) {
      throw TranslationException(TranslationErrorKind.cancelled);
    }

    // Check size, then hash, before trusting the file.
    final actualSize = await part.length();
    if (actualSize != f.size) {
      // Keep the .part file so a later attempt can resume.
      throw TranslationException(
        TranslationErrorKind.downloadFailed,
        detail: 'size mismatch: got $actualSize bytes, expected ${f.size}',
      );
    }
    final digest = await sha256.bind(part.openRead()).first;
    if (digest.toString().toLowerCase() != f.sha256.toLowerCase()) {
      await part.delete();
      throw TranslationException(TranslationErrorKind.checksum);
    }
    await part.rename(dest.path);
  }

  /// Removes all files of this model from disk.
  Future<void> delete(TranslationModelSpec spec) async {
    final dir = Directory('${modelsRoot.path}/${spec.id}');
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}
