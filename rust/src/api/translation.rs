use crate::translation;

/// Loads a translation model from `model_dir`.
///
/// The directory must contain `encoder.onnx`, `decoder.onnx` and
/// `tokenizer.json`. `kind` is `small100` or `m2m100`.
pub fn translation_init(model_dir: String, kind: String, threads: u32) -> Result<(), String> {
    translation::init(&model_dir, &kind, threads)
}

/// Releases the loaded translation model and its ONNX Runtime sessions.
pub fn translation_unload() {
    translation::unload();
}

/// Returns whether a translation model is loaded.
#[flutter_rust_bridge::frb(sync)]
pub fn translation_is_ready() -> bool {
    translation::is_ready()
}

/// Returns the kind of the loaded model (`small100` or `m2m100`).
#[flutter_rust_bridge::frb(sync)]
pub fn translation_loaded_kind() -> Option<String> {
    translation::loaded_kind()
}

/// Translates `text` from `source_lang` into `target_lang` on the device.
pub fn translation_translate(
    text: String,
    source_lang: String,
    target_lang: String,
) -> Result<String, String> {
    translation::translate(&text, &source_lang, &target_lang)
}
