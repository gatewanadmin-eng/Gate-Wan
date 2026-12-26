import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/translate/native_engine.dart';
import 'package:gatewan/core/translate/translation_exception.dart';

/// Real end-to-end test through Rust (candle + Marian).
/// Runs only when GATEWAN_TRANSLATE_LIB and GW_TEST_MODEL_DIR are set.
void main() {
  final libPath = Platform.environment['GATEWAN_TRANSLATE_LIB'];
  final modelDir = Platform.environment['GW_TEST_MODEL_DIR'];

  test('translates English to French through the Rust engine', () async {
    if (libPath == null || libPath.isEmpty || modelDir == null || modelDir.isEmpty) {
      markTestSkipped('GATEWAN_TRANSLATE_LIB / GW_TEST_MODEL_DIR not set');
      return;
    }
    final engine = NativeTranslationEngine();
    try {
      await engine.load(modelDir);
      final result = await engine.translate('Hello, how are you?', maxNewTokens: 64);
      // ignore: avoid_print
      print('engine result: $result');
      expect(result.toLowerCase(), contains('bonjour'));
    } finally {
      await engine.dispose();
    }
  });

  test('missing model folder gives a clear engine error', () async {
    if (libPath == null || libPath.isEmpty) {
      markTestSkipped('GATEWAN_TRANSLATE_LIB not set');
      return;
    }
    final engine = NativeTranslationEngine();
    try {
      await expectLater(
        engine.load('/definitely/not/here'),
        throwsA(isA<TranslationException>()
            .having((e) => e.kind, 'kind', TranslationErrorKind.engineUnavailable)),
      );
    } finally {
      await engine.dispose();
    }
  });
}
