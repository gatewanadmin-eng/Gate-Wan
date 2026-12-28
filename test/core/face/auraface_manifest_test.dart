import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/models/translation_data.dart';

void main() {
  test('manifest lists the AuraFace model as a downloadable face model', () {
    final raw = File('assets/models/model_manifest.json').readAsStringSync();
    final manifest = ModelManifest.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
    final model = manifest.models['auraface'];
    expect(model, isNotNull);
    expect(model!.kind, 'face');
    expect(model.languages, isEmpty);
    expect(model.files, hasLength(1));
    final file = model.files.first;
    expect(file.name, 'auraface_float16.tflite');
    expect(file.installedAs, 'auraface_float16.tflite');
    expect(file.size, 130432000);
    expect(
      file.sha256,
      'a02652542e75322f3869f067f2f12cc97c12939c85b63490b84dd19d5d552068',
    );
    expect(
      file.url,
      'https://github.com/gatewanadmin-eng/Gate-Wan/releases/download/model-v2/auraface_float16.tflite',
    );
    // The model is not bundled in the app assets folder.
    expect(File('assets/models/auraface_float16.tflite').existsSync(), isFalse);
  });
}
