import 'package:gatewan/src/rust/api/translation.dart' as rust;

/// On-device translation engine used by the app and by model tests.
abstract interface class TranslationEngine {
  bool get isReady;

  String? get loadedKind;

  Future<void> load({
    required String modelDir,
    required String kind,
    required int threads,
  });

  Future<void> unload();

  Future<String> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  });
}

/// Calls the Rust ONNX Runtime engine through flutter_rust_bridge.
class RustTranslationEngine implements TranslationEngine {
  const RustTranslationEngine();

  @override
  bool get isReady => rust.translationIsReady();

  @override
  String? get loadedKind => rust.translationLoadedKind();

  @override
  Future<void> load({
    required String modelDir,
    required String kind,
    required int threads,
  }) {
    return rust.translationInit(
      modelDir: modelDir,
      kind: kind,
      threads: threads,
    );
  }

  @override
  Future<void> unload() => rust.translationUnload();

  @override
  Future<String> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) {
    return rust.translationTranslate(
      text: text,
      sourceLang: sourceLang,
      targetLang: targetLang,
    );
  }
}
