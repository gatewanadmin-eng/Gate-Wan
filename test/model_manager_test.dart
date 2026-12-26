import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/translate/cancellation.dart';
import 'package:gatewan/core/translate/model_manager.dart';
import 'package:gatewan/core/translate/translation_exception.dart';

/// Minimal HTTP server that serves bytes and honours Range requests.
class _TestServer {
  late HttpServer server;
  final Map<String, List<int>> files = {};
  final Map<String, int> hits = {};
  final List<String?> rangeHeaders = [];

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final name = req.uri.path.substring(1);
      rangeHeaders.add(req.headers.value(HttpHeaders.rangeHeader));
      hits[name] = (hits[name] ?? 0) + 1;
      final data = files[name];
      if (data == null) {
        req.response.statusCode = 404;
        await req.response.close();
        return;
      }
      final range = req.headers.value(HttpHeaders.rangeHeader);
      if (range != null && range.startsWith('bytes=')) {
        final start = int.parse(range.substring('bytes='.length).split('-').first);
        if (start > 0 && start < data.length) {
          req.response.statusCode = 206;
          req.response.headers.set(
              HttpHeaders.contentRangeHeader, 'bytes $start-${data.length - 1}/${data.length}');
          req.response.add(data.sublist(start));
          await req.response.close();
          return;
        }
      }
      req.response.statusCode = 200;
      req.response.add(data);
      await req.response.close();
    });
  }

  String url(String name) => 'http://127.0.0.1:${server.port}/$name';

  Future<void> stop() => server.close(force: true);
}

TranslationModelSpec _spec(_TestServer s, Map<String, List<int>> files) {
  return TranslationModelSpec(
    id: 'test-model',
    from: 'en',
    to: 'fr',
    title: 'Test en-fr',
    license: 'CC-BY-4.0',
    files: [
      for (final e in files.entries)
        ModelFile(
          name: e.key,
          url: s.url(e.key),
          size: e.value.length,
          sha256: sha256.convert(e.value).toString(),
        ),
    ],
  );
}

void main() {
  late Directory tmp;
  late _TestServer server;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('gw_model_test');
    server = _TestServer();
    await server.start();
  });

  tearDown(() async {
    await server.stop();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('downloads, verifies SHA-256, marks installed, and deletes', () async {
    final files = {
      'config.json': utf8.encode('{"vocab_size": 10}'),
      'tok.bin': List<int>.generate(5000, (i) => i % 251),
    };
    files.forEach((k, v) => server.files[k] = v);
    final spec = _spec(server, files);
    final manager = ModelManager(
      modelsRoot: tmp,
      freeSpace: (_) async => 1024 * 1024 * 1024,
    );

    expect(await manager.isInstalled(spec), isFalse);
    final progress = <int>[];
    await manager.download(spec, onProgress: (received, total) => progress.add(received));
    expect(await manager.isInstalled(spec), isTrue);
    expect(progress.last, spec.totalBytes);
    final dir = await manager.modelDir(spec);
    expect(await File('${dir.path}/config.json').readAsString(), '{"vocab_size": 10}');

    await manager.delete(spec);
    expect(await manager.isInstalled(spec), isFalse);
    expect(await dir.exists(), isFalse);
  });

  test('resumes a partial .part file with an HTTP Range request', () async {
    final payload = List<int>.generate(4000, (i) => i % 200);
    server.files['model.safetensors'] = payload;
    final spec = _spec(server, {'model.safetensors': payload});
    final manager = ModelManager(modelsRoot: tmp, freeSpace: (_) async => 1 << 30);

    final dir = await manager.modelDir(spec);
    final part = File('${dir.path}/model.safetensors.part');
    await part.writeAsBytes(payload.sublist(0, 1234));

    await manager.download(spec);
    expect(await manager.isInstalled(spec), isTrue);
    expect(server.rangeHeaders.whereType<String>().toList(), contains('bytes=1234-'));
    expect(await File('${dir.path}/model.safetensors').readAsBytes(), payload);
  });

  test('rejects a corrupted download and removes the bad part', () async {
    final payload = utf8.encode('not the expected bytes');
    server.files['tok.bin'] = payload;
    final spec = TranslationModelSpec(
      id: 'bad-model',
      from: 'en',
      to: 'fr',
      title: 'Bad',
      license: 'unknown',
      files: [
        ModelFile(
          name: 'tok.bin',
          url: server.url('tok.bin'),
          size: payload.length,
          sha256: '0' * 64,
        )
      ],
    );
    final manager = ModelManager(modelsRoot: tmp, freeSpace: (_) async => 1 << 30);
    await expectLater(
      manager.download(spec),
      throwsA(isA<TranslationException>()
          .having((e) => e.kind, 'kind', TranslationErrorKind.checksum)),
    );
    final dir = await manager.modelDir(spec);
    expect(await File('${dir.path}/tok.bin.part').exists(), isFalse);
    expect(await manager.isInstalled(spec), isFalse);
  });

  test('fails with noSpace before downloading when disk is full', () async {
    final payload = List<int>.filled(1024 * 1024, 7);
    server.files['tok.bin'] = payload;
    final spec = _spec(server, {'tok.bin': payload});
    final manager = ModelManager(
      modelsRoot: tmp,
      freeSpace: (_) async => 1024 * 1024, // 1 MB available
    );
    await expectLater(
      manager.download(spec),
      throwsA(isA<TranslationException>()
          .having((e) => e.kind, 'kind', TranslationErrorKind.noSpace)
          .having((e) => e.availableMb, 'availableMb', 1)
          .having((e) => e.neededMb, 'neededMb', greaterThan(0))),
    );
    expect(server.hits['tok.bin'], isNull);
  });

  test('maps connection failures to noInternet', () async {
    final spec = TranslationModelSpec(
      id: 'offline-model',
      from: 'en',
      to: 'fr',
      title: 'Offline',
      license: 'unknown',
      files: [
        ModelFile(
          name: 'tok.bin',
          url: 'http://127.0.0.1:1/tok.bin',
          size: 10,
          sha256: 'a' * 64,
        )
      ],
    );
    final manager = ModelManager(modelsRoot: tmp, freeSpace: (_) async => 1 << 30);
    await expectLater(
      manager.download(spec),
      throwsA(isA<TranslationException>()
          .having((e) => e.kind, 'kind', TranslationErrorKind.noInternet)),
    );
  });

  test('cancelling keeps the partial file for a later resume', () async {
    final payload = List<int>.generate(2 * 1024 * 1024, (i) => i % 255);
    server.files['big.bin'] = payload;
    final spec = _spec(server, {'big.bin': payload});
    final manager = ModelManager(modelsRoot: tmp, freeSpace: (_) async => 1 << 30);
    final token = CancellationToken();
    var sawProgress = false;
    await expectLater(
      manager.download(
        spec,
        cancel: token,
        onProgress: (received, total) {
          sawProgress = true;
          if (received > 0) token.cancel();
        },
      ),
      throwsA(isA<TranslationException>()
          .having((e) => e.kind, 'kind', TranslationErrorKind.cancelled)),
    );
    expect(sawProgress, isTrue);
    final dir = await manager.modelDir(spec);
    expect(await File('${dir.path}/big.bin.part').exists(), isTrue);
    expect(await manager.isInstalled(spec), isFalse);
  });
}
