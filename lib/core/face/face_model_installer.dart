import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:gatewan/core/models/translation_data.dart';
import 'package:path/path.dart' as p;

class FaceModelInstallException implements Exception {
  const FaceModelInstallException(this.code);
  final String code;
  @override
  String toString() => 'FaceModelInstallException($code)';
}

/// Downloads and verifies the quantized AuraFace model (`auraface` in the
/// manifest) into the private app support directory. The model is never
/// bundled in the APK.
class FaceModelInstaller {
  FaceModelInstaller({
    required this.manifest,
    required this.supportDirectoryPath,
    this.clientFactory,
  });

  static const String modelId = 'auraface';

  final ModelManifest manifest;
  final String supportDirectoryPath;
  final HttpClient Function()? clientFactory;

  ModelSpec? get model => manifest.models[modelId];

  ModelFileSpec? get fileSpec {
    final spec = model;
    if (spec == null || spec.files.isEmpty) return null;
    return spec.files.first;
  }

  String get modelDirectory => p.join(supportDirectoryPath, 'models', modelId);

  File get modelFile {
    final spec = fileSpec;
    if (spec == null) {
      throw const FaceModelInstallException('model_not_in_manifest');
    }
    return File(p.join(modelDirectory, spec.installedAs));
  }

  File get _partFile => File('${modelFile.path}.part');

  File get _verifiedMarker => File(p.join(modelDirectory, 'verified.sha256'));

  /// True when the model exists with the exact size and a matching local
  /// verification marker. Set [verifyHash] to recompute SHA-256 now.
  Future<bool> isInstalled({bool verifyHash = false}) async {
    final spec = fileSpec;
    if (spec == null) return false;
    final file = modelFile;
    if (!file.existsSync()) return false;
    if (file.lengthSync() != spec.size) return false;
    if (verifyHash || !_markerMatches(spec)) {
      final ok = await verifyFile(file, spec);
      if (!ok) return false;
      _writeMarker(spec);
    }
    return true;
  }

  bool _markerMatches(ModelFileSpec spec) {
    try {
      return _verifiedMarker.existsSync() &&
          _verifiedMarker.readAsStringSync().trim() == spec.sha256;
    } catch (_) {
      return false;
    }
  }

  void _writeMarker(ModelFileSpec spec) {
    try {
      _verifiedMarker.writeAsStringSync(spec.sha256, flush: true);
    } catch (_) {
      // The next check recomputes the hash when the marker is missing.
    }
  }

  /// Checks size and SHA-256 of [file].
  Future<bool> verifyFile(File file, ModelFileSpec spec) async {
    try {
      if (!file.existsSync() || file.lengthSync() != spec.size) return false;
      final digest = await sha256.bind(file.openRead()).first;
      return digest.toString() == spec.sha256;
    } catch (_) {
      return false;
    }
  }

  /// Returns the model path. Downloads the file when it is missing.
  /// [onProgress] receives bytes received and the expected total.
  Future<String> ensureInstalled({
    void Function(int received, int total)? onProgress,
  }) async {
    final spec = fileSpec;
    if (spec == null) {
      throw const FaceModelInstallException('model_not_in_manifest');
    }
    if (await isInstalled()) return modelFile.path;
    final file = modelFile;
    file.parent.createSync(recursive: true);
    final part = _partFile;
    final client = (clientFactory ?? HttpClient.new)();
    try {
      var existing = 0;
      if (part.existsSync()) {
        existing = part.lengthSync();
        if (existing > spec.size) {
          part.deleteSync();
          existing = 0;
        }
      }
      final request = await client
          .getUrl(Uri.parse(spec.url))
          .timeout(const Duration(seconds: 60));
      request.followRedirects = true;
      if (existing > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$existing-');
      }
      final response = await request.close();
      final append =
          existing > 0 && response.statusCode == HttpStatus.partialContent;
      if (response.statusCode != HttpStatus.ok && !append) {
        throw FaceModelInstallException('http_${response.statusCode}');
      }
      final sink = part.openWrite(
        mode: append ? FileMode.append : FileMode.write,
      );
      var received = append ? existing : 0;
      onProgress?.call(received, spec.size);
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, spec.size);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (received != spec.size || part.lengthSync() != spec.size) {
        // Keep the partial file for resume when it is smaller than expected.
        if (part.lengthSync() > spec.size) part.deleteSync();
        throw const FaceModelInstallException('size_mismatch');
      }
      final digest = await sha256.bind(part.openRead()).first;
      if (digest.toString() != spec.sha256) {
        part.deleteSync();
        throw const FaceModelInstallException('hash_mismatch');
      }
      if (file.existsSync()) file.deleteSync();
      part.renameSync(file.path);
      _writeMarker(spec);
      return file.path;
    } on FaceModelInstallException {
      rethrow;
    } on TimeoutException {
      throw const FaceModelInstallException('timeout');
    } on SocketException {
      throw const FaceModelInstallException('network');
    } finally {
      client.close(force: true);
    }
  }
}
