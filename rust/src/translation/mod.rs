//! On-device machine translation with ONNX Runtime (`ort`) and HF tokenizers.
//!
//! Supports two model families bundled from the same M2M-100 vocabulary:
//! - `small100`: SMaLL-100 int8 ONNX (encoder + decoder with KV cache). The
//!   target-language token is prepended to the encoder input; greedy decoding
//!   starts from `</s>` (id 2).
//! - `m2m100`: M2M-100 418M int8 ONNX (encoder + merged decoder with KV
//!   cache). The source-language token is prepended to the encoder input, the
//!   decoder starts from `</s>`, and the target-language token is forced as the
//!   first generated token (equivalent to Hugging Face `forced_bos_token_id`).

use ort::session::builder::GraphOptimizationLevel;
use ort::session::{Session, SessionInputValue};
use ort::value::Tensor;
use std::sync::{Mutex, OnceLock};
use tokenizers::Tokenizer;

const EOS_ID: i64 = 2;
const PAD_ID: usize = 1;
const MAX_INPUT_TOKENS: usize = 255;
const MAX_OUTPUT_TOKENS: usize = 128;
const HEADS: usize = 16;
const HEAD_DIM: usize = 64;

pub struct TranslationEngine {
    kind: String,
    layers: usize,
    tokenizer: Tokenizer,
    encoder: Session,
    decoder: Session,
    decoder_with_past: Option<Session>,
    threads: usize,
}

#[derive(Clone)]
struct TensorData {
    name: String,
    shape: Vec<usize>,
    data: Vec<f32>,
}

fn ort_env() -> Result<&'static ort::environment::Environment, String> {
    static ENV: OnceLock<Result<ort::environment::Environment, String>> = OnceLock::new();
    ENV.get_or_init(|| {
        ort::init()
            .with_name("gatewan")
            .build()
            .map_err(|e| format!("ONNX Runtime init failed: {e}"))
    })
    .as_ref()
    .map_err(|e| e.clone())
}

fn lang_id(tokenizer: &Tokenizer, lang: &str) -> Result<i64, String> {
    tokenizer
        .token_to_id(&format!("__{lang}__"))
        .map(|v| v as i64)
        .ok_or_else(|| format!("Language is not supported by the model: {lang}"))
}

impl TranslationEngine {
    pub fn load(model_dir: &str, kind: &str, threads: usize) -> Result<Self, String> {
        let layers = match kind {
            "small100" => 3usize,
            "m2m100" => 12usize,
            "madlad400" => 32usize,
            _ => return Err(format!("Unknown translation model kind: {kind}")),
        };
        let needs_decoder_with_past = kind == "madlad400";
        let threads = threads.clamp(1, 8);
        let env = ort_env()?;
        let load_session = |name: &str| -> Result<Session, String> {
            let path = format!("{model_dir}/{name}");
            let mut builder = Session::builder(env)
                .map_err(|e| format!("Session builder failed: {e}"))?
                .with_optimization_level(GraphOptimizationLevel::All)
                .map_err(|e| format!("Optimization setup failed: {e}"))?
                .with_intra_threads(threads)
                .map_err(|e| format!("Thread setup failed: {e}"))?;
            builder
                .commit_from_file(&path)
                .map_err(|e| format!("Cannot load model file {path}: {e}"))
        };
        let encoder = load_session("encoder.onnx")?;
        let decoder = load_session("decoder.onnx")?;
        let decoder_with_past = if needs_decoder_with_past {
            Some(load_session("decoder_with_past.onnx")?)
        } else {
            None
        };
        let tokenizer_path = format!("{model_dir}/tokenizer.json");
        let tokenizer = Tokenizer::from_file(&tokenizer_path)
            .map_err(|e| format!("Cannot load tokenizer {tokenizer_path}: {e}"))?;
        Ok(Self {
            kind: kind.to_owned(),
            layers,
            tokenizer,
            encoder,
            decoder,
            decoder_with_past,
            threads,
        })
    }

    pub fn threads(&self) -> usize {
        self.threads
    }

    pub fn kind(&self) -> &str {
        &self.kind
    }

    pub fn supports_language(&self, lang: &str) -> bool {
        if self.kind == "madlad400" {
            self.tokenizer.token_to_id(&format!("<2{lang}>")).is_some()
        } else {
            lang_id(&self.tokenizer, lang).is_ok()
        }
    }

    pub fn translate(&mut self, text: &str, src: &str, tgt: &str) -> Result<String, String> {
        if text.trim().is_empty() {
            return Ok(String::new());
        }
        if self.kind == "madlad400" {
            return self.translate_madlad(text, tgt);
        }
        let src_id = lang_id(&self.tokenizer, src)?;
        let tgt_id = lang_id(&self.tokenizer, tgt)?;
        let encoding = self
            .tokenizer
            .encode(text, false)
            .map_err(|e| format!("Tokenization failed: {e}"))?;
        let mut ids: Vec<i64> = encoding.get_ids().iter().map(|&v| v as i64).collect();
        if self.kind == "small100" {
            ids.insert(0, tgt_id);
            ids.push(EOS_ID);
        } else {
            ids.insert(0, src_id);
            ids.push(EOS_ID);
        }
        if ids.len() > MAX_INPUT_TOKENS {
            ids.truncate(MAX_INPUT_TOKENS - 1);
            ids.push(EOS_ID);
        }

        let seq_len = ids.len() as i64;
        let mask = vec![1i64; ids.len()];
        let (hidden_shape, hidden_data) = {
            let inputs: Vec<(String, SessionInputValue)> = vec![
                (
                    "input_ids".to_owned(),
                    Tensor::from_array((vec![1i64, seq_len], ids))
                        .map_err(|e| format!("encoder input failed: {e}"))?
                        .into(),
                ),
                (
                    "attention_mask".to_owned(),
                    Tensor::from_array((vec![1i64, seq_len], mask.clone()))
                        .map_err(|e| format!("encoder mask failed: {e}"))?
                        .into(),
                ),
            ];
            let outputs = self
                .encoder
                .run(inputs)
                .map_err(|e| format!("Encoder inference failed: {e}"))?;
            let (shape, data) = outputs["last_hidden_state"]
                .try_extract_tensor::<f32>()
                .map_err(|e| format!("Encoder output failed: {e}"))?;
            (
                shape.iter().map(|&v| v as usize).collect::<Vec<_>>(),
                data.to_vec(),
            )
        };

        let mut past: Vec<TensorData> = Vec::with_capacity(self.layers * 4);
        for i in 0..self.layers {
            for part in ["decoder", "encoder"] {
                for kv in ["key", "value"] {
                    past.push(TensorData {
                        name: format!("past_key_values.{i}.{part}.{kv}"),
                        shape: vec![1, HEADS, 0, HEAD_DIM],
                        data: Vec::new(),
                    });
                }
            }
        }

        let mut out_ids: Vec<u32> = Vec::new();
        let mut cur = EOS_ID;
        for step in 0..MAX_OUTPUT_TOKENS {
            let use_cache = step > 0;
            let mut inputs: Vec<(String, SessionInputValue)> = Vec::with_capacity(5 + past.len());
            inputs.push((
                "encoder_attention_mask".to_owned(),
                Tensor::from_array((vec![1i64, seq_len], mask.clone()))
                    .map_err(|e| format!("decoder mask failed: {e}"))?
                    .into(),
            ));
            inputs.push((
                "input_ids".to_owned(),
                Tensor::from_array((vec![1i64, 1], vec![cur]))
                    .map_err(|e| format!("decoder input failed: {e}"))?
                    .into(),
            ));
            inputs.push((
                "encoder_hidden_states".to_owned(),
                Tensor::from_array((hidden_shape.clone(), hidden_data.clone()))
                    .map_err(|e| format!("encoder states failed: {e}"))?
                    .into(),
            ));
            inputs.push((
                "use_cache_branch".to_owned(),
                Tensor::from_array((vec![1i64], vec![use_cache]))
                    .map_err(|e| format!("cache flag failed: {e}"))?
                    .into(),
            ));
            for item in &past {
                inputs.push((
                    item.name.clone(),
                    Tensor::<f32>::from_array((item.shape.clone(), item.data.clone()))
                        .map_err(|e| format!("cache input failed: {e}"))?
                        .into(),
                ));
            }

            let (next, new_past) = {
                let outputs = self
                    .decoder
                    .run(inputs)
                    .map_err(|e| format!("Decoder inference failed: {e}"))?;
                let (logit_shape, logits) = outputs["logits"]
                    .try_extract_tensor::<f32>()
                    .map_err(|e| format!("Decoder output failed: {e}"))?;
                let vocab = *logit_shape
                    .last()
                    .ok_or_else(|| "Decoder logits have no vocabulary dimension".to_owned())?
                    as usize;
                let out_len = *logit_shape
                    .get(logit_shape.len().saturating_sub(2))
                    .ok_or_else(|| "Decoder logits have no sequence dimension".to_owned())?
                    as usize;
                let start = (out_len.saturating_sub(1)) * vocab;
                let row = logits
                    .get(start..start + vocab)
                    .ok_or_else(|| "Decoder logits are incomplete".to_owned())?;

                let forced_lang = step == 0 && self.kind == "m2m100";
                let next = if forced_lang {
                    tgt_id
                } else {
                    let mut best = 0usize;
                    let mut best_value = f32::NEG_INFINITY;
                    for (i, &value) in row.iter().enumerate() {
                        if i == PAD_ID {
                            continue;
                        }
                        if value > best_value {
                            best_value = value;
                            best = i;
                        }
                    }
                    best as i64
                };

                let mut next_past = Vec::with_capacity(past.len());
                for i in 0..self.layers {
                    for part in ["decoder", "encoder"] {
                        for kv in ["key", "value"] {
                            let name = format!("past_key_values.{i}.{part}.{kv}");
                            if part == "encoder" && step > 0 {
                                let previous = past
                                    .iter()
                                    .find(|item| item.name == name)
                                    .ok_or_else(|| "Decoder cache is missing".to_owned())?;
                                next_past.push(TensorData {
                                    name,
                                    shape: previous.shape.clone(),
                                    data: previous.data.clone(),
                                });
                            } else {
                                let out_name = format!("present.{i}.{part}.{kv}");
                                let (shape, data) = outputs[out_name.as_str()]
                                    .try_extract_tensor::<f32>()
                                    .map_err(|e| format!("Decoder cache output failed: {e}"))?;
                                next_past.push(TensorData {
                                    name,
                                    shape: shape.iter().map(|&v| v as usize).collect(),
                                    data: data.to_vec(),
                                });
                            }
                        }
                    }
                }
                (next, next_past)
            };
            past = new_past;

            if step == 0 && self.kind == "m2m100" {
                // The forced language token becomes the decoder input of step 1
                // and is not part of the translated text.
                cur = next;
                continue;
            }
            if next == EOS_ID {
                break;
            }
            if next <= 3 || next >= 128_004 {
                // Skip control tokens and language tokens if the model emits one.
                cur = next;
                continue;
            }
            out_ids.push(next as u32);
            if is_degenerate(&out_ids) {
                break;
            }
            cur = next;
        }

        self.tokenizer
            .decode(&out_ids, true)
            .map(|s| s.trim().to_owned())
            .map_err(|e| format!("Detokenization failed: {e}"))
    }

    fn translate_madlad(&mut self, text: &str, tgt: &str) -> Result<String, String> {
        let tgt_id = self
            .tokenizer
            .token_to_id(&format!("<2{tgt}>"))
            .ok_or_else(|| format!("Language is not supported by the model: {tgt}"))? as i64;
        let encoding = self
            .tokenizer
            .encode(text, false)
            .map_err(|e| format!("Tokenization failed: {e}"))?;
        let mut ids: Vec<i64> = encoding.get_ids().iter().map(|&v| v as i64).collect();
        let mut input_ids = vec![tgt_id];
        input_ids.extend(ids);
        input_ids.push(EOS_ID);
        if input_ids.len() > MAX_INPUT_TOKENS {
            input_ids.truncate(MAX_INPUT_TOKENS - 1);
            input_ids.push(EOS_ID);
        }
        let seq_len = input_ids.len() as i64;
        let mask = vec![1i64; input_ids.len()];

        let (hidden_shape, hidden_data) = {
            let inputs: Vec<(String, SessionInputValue)> = vec![
                (
                    "input_ids".to_owned(),
                    Tensor::from_array((vec![1i64, seq_len], input_ids.clone()))
                        .map_err(|e| format!("encoder input failed: {e}"))?
                        .into(),
                ),
                (
                    "attention_mask".to_owned(),
                    Tensor::from_array((vec![1i64, seq_len], mask.clone()))
                        .map_err(|e| format!("encoder mask failed: {e}"))?
                        .into(),
                ),
            ];
            let outputs = self
                .encoder
                .run(inputs)
                .map_err(|e| format!("Encoder inference failed: {e}"))?;
            let (shape, data) = outputs["last_hidden_state"]
                .try_extract_tensor::<f32>()
                .map_err(|e| format!("Encoder output failed: {e}"))?;
            (
                shape.iter().map(|&v| v as usize).collect::<Vec<_>>(),
                data.to_vec(),
            )
        };

        let mut out_ids: Vec<u32> = Vec::new();
        let mut cur = 0i64; // pad/start
        let mut past: Vec<TensorData> = Vec::new();
        let mut first = true;
        for _step in 0..MAX_OUTPUT_TOKENS {
            let mut inputs: Vec<(String, SessionInputValue)> = Vec::new();
            if first {
                inputs.push((
                    "encoder_attention_mask".to_owned(),
                    Tensor::from_array((vec![1i64, seq_len], mask.clone()))
                        .map_err(|e| format!("decoder mask failed: {e}"))?
                        .into(),
                ));
                inputs.push((
                    "input_ids".to_owned(),
                    Tensor::from_array((vec![1i64, 1], vec![cur]))
                        .map_err(|e| format!("decoder input failed: {e}"))?
                        .into(),
                ));
                inputs.push((
                    "encoder_hidden_states".to_owned(),
                    Tensor::from_array((hidden_shape.clone(), hidden_data.clone()))
                        .map_err(|e| format!("encoder states failed: {e}"))?
                        .into(),
                ));
            } else {
                inputs.push((
                    "encoder_attention_mask".to_owned(),
                    Tensor::from_array((vec![1i64, seq_len], mask.clone()))
                        .map_err(|e| format!("decoder mask failed: {e}"))?
                        .into(),
                ));
                inputs.push((
                    "input_ids".to_owned(),
                    Tensor::from_array((vec![1i64, 1], vec![cur]))
                        .map_err(|e| format!("decoder input failed: {e}"))?
                        .into(),
                ));
                for item in &past {
                    inputs.push((
                        item.name.clone(),
                        Tensor::<f32>::from_array((item.shape.clone(), item.data.clone()))
                            .map_err(|e| format!("cache input failed: {e}"))?
                            .into(),
                    ));
                }
            }

            let session = if first {
                &mut self.decoder
            } else {
                self.decoder_with_past.as_mut().ok_or("missing decoder_with_past")?
            };
            let outputs = session.run(inputs).map_err(|e| format!("Decoder inference failed: {e}"))?;
            let (logit_shape, logits) = outputs["logits"]
                .try_extract_tensor::<f32>()
                .map_err(|e| format!("Decoder logits failed: {e}"))?;
            let vocab = *logit_shape.last().ok_or("no vocab")? as usize;
            let out_len = *logit_shape.get(logit_shape.len().saturating_sub(2)).ok_or("no seq")? as usize;
            let start = (out_len.saturating_sub(1)) * vocab;
            let row = logits.get(start..start + vocab).ok_or("incomplete logits")?;
            let mut best = 0usize;
            let mut best_value = f32::NEG_INFINITY;
            for (i, &value) in row.iter().enumerate() {
                if i == 0 { // skip pad? allow eos
                }
                if value > best_value {
                    best_value = value;
                    best = i;
                }
            }
            let next = best as i64;

            // update past from present.*
            let mut new_past = Vec::new();
            // Determine number of layers: 32. Iterate until present not found.
            let mut i = 0usize;
            while outputs.contains_key(&format!("present.{i}.decoder.key")) {
                for part in ["decoder", "encoder"] {
                    // encoder present only on first step? decoder_with_past may not output encoder? Let's check.
                    for kv in ["key", "value"] {
                        let name = format!("present.{i}.{part}.{kv}");
                        if let Some(out) = outputs.get(name.as_str()) {
                            let (shape, data) = out.try_extract_tensor::<f32>().map_err(|e| format!("cache output failed: {e}"))?;
                            new_past.push(TensorData {
                                name: format!("past_key_values.{i}.{part}.{kv}"),
                                shape: shape.iter().map(|&v| v as usize).collect(),
                                data: data.to_vec(),
                            });
                        }
                    }
                }
                i += 1;
            }
            // If decoder_with_past doesn't output encoder present, reuse previous past encoder entries.
            if new_past.iter().filter(|t| t.name.contains(".encoder.")).count() == 0 {
                for item in &past {
                    if item.name.contains(".encoder.") {
                        new_past.push(item.clone());
                    }
                }
            }
            past = new_past;
            first = false;

            if next == EOS_ID {
                break;
            }
            if next <= 2 {
                cur = next;
                continue;
            }
            out_ids.push(next as u32);
            if is_degenerate(&out_ids) {
                break;
            }
            cur = next;
        }

        self.tokenizer
            .decode(&out_ids, true)
            .map(|s| s.trim().to_owned())
            .map_err(|e| format!("Detokenization failed: {e}"))
    }
}

/// Stops greedy decoding when it falls into a short repetition loop.
fn is_degenerate(ids: &[u32]) -> bool {
    let n = ids.len();
    if n >= 6 {
        let last = ids[n - 1];
        if ids[n - 6..].iter().all(|&x| x == last) {
            return true;
        }
    }
    for period in 2..=4usize {
        if n >= period * 3 {
            let tail = &ids[n - period * 3..];
            let repeating = (0..period * 2).all(|i| tail[i] == tail[i + period]);
            if repeating {
                return true;
            }
        }
    }
    false
}

static ENGINE: OnceLock<Mutex<Option<TranslationEngine>>> = OnceLock::new();

fn engine_cell() -> &'static Mutex<Option<TranslationEngine>> {
    ENGINE.get_or_init(|| Mutex::new(None))
}

/// Loads a translation model from `model_dir`. The directory must contain
/// `encoder.onnx`, `decoder.onnx` and `tokenizer.json`.
pub fn init(model_dir: &str, kind: &str, threads: u32) -> Result<(), String> {
    let engine = TranslationEngine::load(model_dir, kind, threads as usize)?;
    let mut cell = engine_cell()
        .lock()
        .map_err(|_| "Translation engine lock is poisoned".to_owned())?;
    *cell = Some(engine);
    Ok(())
}

pub fn unload() {
    if let Ok(mut cell) = engine_cell().lock() {
        *cell = None;
    }
}

pub fn is_ready() -> bool {
    engine_cell()
        .lock()
        .map(|cell| cell.is_some())
        .unwrap_or(false)
}

pub fn loaded_kind() -> Option<String> {
    engine_cell()
        .lock()
        .ok()
        .and_then(|cell| cell.as_ref().map(|e| e.kind.clone()))
}

pub fn translate(text: &str, src: &str, tgt: &str) -> Result<String, String> {
    if text.trim().is_empty() {
        return Ok(String::new());
    }
    let mut cell = engine_cell()
        .lock()
        .map_err(|_| "Translation engine lock is poisoned".to_owned())?;
    let engine = cell
        .as_mut()
        .ok_or_else(|| "Translation model is not loaded".to_owned())?;
    engine.translate(text, src, tgt)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn model_root() -> Option<String> {
        std::env::var("GATEWAN_MODEL_TEST_DIR").ok()
    }

    #[test]
    fn rejects_unknown_model_kind() {
        let err = TranslationEngine::load("/nonexistent", "other", 1)
            .err()
            .expect("unknown kind must fail");
        assert!(err.contains("Unknown translation model kind"));
    }

    #[test]
    fn madlad_real_translation_when_available() {
        let Ok(root) = std::env::var("GATEWAN_MODEL_TEST_DIR") else { return; };
        let mut engine = TranslationEngine::load(&format!("{}/madlad", root), "madlad400", 2).unwrap();
        let out = engine.translate("Where is the pharmacy?", "en", "fa").unwrap();
        println!("MADLAD_OUT: {}", out);
        assert!(!out.is_empty());
    }

    #[test]
    fn degenerate_loop_is_detected() {
        assert!(is_degenerate(&[10, 10, 10, 10, 10, 10]));
        assert!(is_degenerate(&[5, 6, 5, 6, 5, 6]));
        assert!(!is_degenerate(&[4, 8, 15, 16, 23, 42]));
    }

    #[test]
    fn real_models_translate_when_available() {
        let Some(root) = model_root() else {
            eprintln!("Skipping real translation test: GATEWAN_MODEL_TEST_DIR is not set");
            return;
        };
        for (kind, dir) in [("small100", "small100"), ("m2m100", "m2m100")] {
            let mut engine = TranslationEngine::load(&format!("{root}/{dir}"), kind, 2)
                .unwrap_or_else(|e| panic!("load {kind}: {e}"));
            let out = engine
                .translate("Where is the pharmacy?", "en", "fa")
                .unwrap_or_else(|e| panic!("translate {kind}: {e}"));
            assert!(!out.is_empty(), "{kind} returned empty text");
            assert!(
                out.chars().any(|c| ('\u{0600}'..='\u{06FF}').contains(&c)),
                "{kind} did not return Persian script: {out}"
            );
            let empty = engine.translate("   ", "en", "fa").unwrap();
            assert!(empty.is_empty());
            let err = engine.translate("Hello", "en", "xx").unwrap_err();
            assert!(err.contains("not supported"));
        }
    }
}
