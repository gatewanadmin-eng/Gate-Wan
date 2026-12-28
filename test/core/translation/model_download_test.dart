import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/models/translation_data.dart';
import 'package:gatewan/core/translation/model_download.dart';
import 'package:gatewan/core/translation/model_manager.dart';
import 'package:path/path.dart' as p;

class _FakeDiskSpace implements DiskSpaceProbe {
  const _FakeDiskSpace();

  @override
  Future<int?> freeBytes(String path) async => 1 << 40;
}

class _FakeManager implements ModelManager {
  _FakeManager(this.supportDirectory);

  @override
  final Directory supportDirectory;

  @override
  File fileFor(ModelSpec model, ModelFileSpec file) =>
      File(p.join(supportDirectory.path, 'models', model.id, file.installedAs));

  @override
  Future<ModelTestReport> testAndStore({
    required ModelSpec model,
    required String? countryCode,
  }) async {
    return ModelTestReport(
      modelId: model.id,
      kind: model.kind,
      countryCode: countryCode,
      testedAt: DateTime.now().toUtc(),
      results: const [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestServer {
  _TestServer._(this._server);

  final HttpServer _server;
  int hits = 0;
  final List<String?> ranges = [];

  static Future<_TestServer> start(
    Future<void> Function(HttpRequest request) handler,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final testServer = _TestServer._(server);
    server.listen((request) async {
      testServer.hits++;
      testServer.ranges.add(request.headers.value(HttpHeaders.rangeHeader));
      try {
        await handler(request);
      } catch (_) {
        try {
          await request.response.close();
        } catch (_) {}
      }
    });
    return testServer;
  }

  String url(String path) =>
      'http://${_server.address.address}:${_server.port}/$path';

  Future<void> close() => _server.close(force: true);
}

Future<void> _serveBytes(HttpRequest request, List<int> bytes) async {
  final response = request.response;
  final range = request.headers.value(HttpHeaders.rangeHeader);
  if (range != null && range.startsWith('bytes=')) {
    final start = int.parse(range.substring(6).split('-').first);
    if (start >= bytes.length) {
      response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      await response.close();
      return;
    }
    final slice = bytes.sublist(start);
    response.statusCode = HttpStatus.partialContent;
    response.headers.set(
      HttpHeaders.contentRangeHeader,
      'bytes $start-${bytes.length - 1}/${bytes.length}',
    );
    response.contentLength = slice.length;
    response.add(slice);
    await response.close();
    return;
  }
  response.contentLength = bytes.length;
  response.add(bytes);
  await response.close();
}

ModelSpec _modelFor(ModelFileSpec file) => ModelSpec(
  id: 'test-model',
  name: 'Test model',
  kind: 'madlad400',
  recommendedTier: 'high',
  description: '',
  totalBytes: file.size,
  files: [file],
  languages: {'en', 'fa'},
  source: '',
  license: '',
  conversionSource: '',
);

const _country = CountryInfo(
  iso2: 'IR',
  en: 'Iran',
  fa: 'ایران',
  flag: '🇮🇷',
  officialLanguages: ['fa'],
  officialRule: 'official',
);

ModelRecommendation _recommendationFor(ModelSpec model) => ModelRecommendation(
  country: _country,
  model: model,
  supportedLanguages: const ['fa'],
  unsupportedLanguages: const [],
);

String _sha256(List<int> bytes) => sha256.convert(bytes).toString();

void main() {
  late Directory directory;
  late _FakeManager manager;
  final servers = <_TestServer>[];

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('gatewan_download_test_');
    manager = _FakeManager(Directory(p.join(directory.path, 'support')));
  });

  tearDown(() async {
    for (final server in servers) {
      await server.close();
    }
    servers.clear();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  Future<_TestServer> startServer(
    Future<void> Function(HttpRequest request) handler,
  ) async {
    final server = await _TestServer.start(handler);
    servers.add(server);
    return server;
  }

  test('verifies SHA-256 and resumes from a partial .part file', () async {
    final payload = List<int>.generate(64 * 1024, (i) => (i * 31) % 251);
    final server = await startServer((request) => _serveBytes(request, payload));
    final spec = ModelFileSpec(
      name: 'weights.onnx',
      role: 'weights',
      size: payload.length,
      sha256: _sha256(payload),
      url: server.url('weights.onnx'),
      installedAs: 'weights.onnx',
    );
    final model = _modelFor(spec);
    final dest = manager.fileFor(model, spec);
    await dest.parent.create(recursive: true);
    const partial = 10 * 1024;
    await File('${dest.path}.part').writeAsBytes(payload.sublist(0, partial));

    final controller = ModelDownloadController(
      manager: manager,
      diskSpace: const _FakeDiskSpace(),
    );
    addTearDown(controller.dispose);

    await controller.prepare(_recommendationFor(model));
    expect(controller.status, DownloadStatus.needsConfirmation);
    await controller.confirmAndStart();

    expect(controller.status, DownloadStatus.installed);
    expect(controller.failure, isNull);
    expect(controller.report, isNotNull);
    expect(controller.progress, 1.0);
    expect(server.hits, 1);
    expect(server.ranges, ['bytes=$partial-']);
    expect(File('${dest.path}.part').existsSync(), isFalse);
    expect(await dest.readAsBytes(), payload);
  });

  test('rejects a corrupt download when the SHA-256 does not match', () async {
    final payload = List<int>.generate(4096, (i) => i % 251);
    final corrupted = List<int>.from(payload)..[10] = 255;
    final server = await startServer(
      (request) => _serveBytes(request, corrupted),
    );
    final spec = ModelFileSpec(
      name: 'weights.onnx',
      role: 'weights',
      size: payload.length,
      sha256: _sha256(payload),
      url: server.url('weights.onnx'),
      installedAs: 'weights.onnx',
    );
    final model = _modelFor(spec);
    final dest = manager.fileFor(model, spec);

    final controller = ModelDownloadController(
      manager: manager,
      diskSpace: const _FakeDiskSpace(),
      maxHashAttempts: 2,
    );
    addTearDown(controller.dispose);

    await controller.prepare(_recommendationFor(model));
    await controller.confirmAndStart();

    expect(controller.status, DownloadStatus.failed);
    expect(controller.failure?.kind, 'hash');
    expect(server.hits, 2);
    expect(dest.existsSync(), isFalse);
    expect(File('${dest.path}.part').existsSync(), isFalse);
  });

  test('falls back to a mirror URL when the primary URL fails', () async {
    final payload = List<int>.generate(8192, (i) => (i * 7) % 241);
    final primary = await startServer((request) async {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    });
    final mirror = await startServer((request) => _serveBytes(request, payload));
    final spec = ModelFileSpec(
      name: 'weights.onnx',
      role: 'weights',
      size: payload.length,
      sha256: _sha256(payload),
      url: primary.url('weights.onnx'),
      installedAs: 'weights.onnx',
      mirrors: [mirror.url('weights.onnx')],
    );
    final model = _modelFor(spec);
    final dest = manager.fileFor(model, spec);

    final controller = ModelDownloadController(
      manager: manager,
      diskSpace: const _FakeDiskSpace(),
    );
    addTearDown(controller.dispose);

    await controller.prepare(_recommendationFor(model));
    await controller.confirmAndStart();

    expect(controller.status, DownloadStatus.installed);
    expect(primary.hits, 1);
    expect(mirror.hits, 1);
    expect(await dest.readAsBytes(), payload);
  });

  test('skips the download when an installed file is already valid', () async {
    final payload = List<int>.generate(2048, (i) => i % 233);
    final server = await startServer((request) => _serveBytes(request, payload));
    final spec = ModelFileSpec(
      name: 'weights.onnx',
      role: 'weights',
      size: payload.length,
      sha256: _sha256(payload),
      url: server.url('weights.onnx'),
      installedAs: 'weights.onnx',
    );
    final model = _modelFor(spec);
    final dest = manager.fileFor(model, spec);
    await dest.parent.create(recursive: true);
    await dest.writeAsBytes(payload);

    final controller = ModelDownloadController(
      manager: manager,
      diskSpace: const _FakeDiskSpace(),
    );
    addTearDown(controller.dispose);

    await controller.prepare(_recommendationFor(model));
    await controller.confirmAndStart();

    expect(controller.status, DownloadStatus.installed);
    expect(server.hits, 0);
    expect(await dest.readAsBytes(), payload);
  });
}
