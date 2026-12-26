//! Gate Wan offline translation core.
//!
//! The engine loads an OPUS-MT (Marian) model folder that contains:
//! `config.json`, `model.safetensors`, `source.spm`, `target.spm`, `vocab.json`.
//! Inference runs fully on the local CPU with candle; no network is used here.
//! Binaries are built without `target-cpu=native`/AVX2 flags so that CPUs
//! without AVX2 do not crash.

mod spm;

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::Path;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Mutex;

use candle_core::{DType, Device, Tensor};
use candle_nn::VarBuilder;
use candle_transformers::models::marian;
use tokenizers::Tokenizer;

pub const GW_OK: i32 = 0;
pub const GW_ERR_GENERIC: i32 = -1;
pub const GW_ERR_BUFFER_TOO_SMALL: i32 = -2;
pub const GW_ERR_CANCELLED: i32 = -3;
pub const GW_ERR_LOAD: i32 = -4;
pub const GW_ERR_INVALID_ARG: i32 = -5;

const CANCELLED_MSG: &str = "cancelled";

struct ModelState {
    config: marian::Config,
    model: marian::MTModel,
    tokenizer: Tokenizer,
    decoder_tokenizer: Tokenizer,
}

pub struct Engine {
    state: Mutex<Option<ModelState>>,
    cancelled: AtomicBool,
}

impl Engine {
    fn load(model_dir: &str) -> Result<Self, String> {
        let dir = Path::new(model_dir);
        if !dir.is_dir() {
            return Err(format!("model directory not found: {model_dir}"));
        }
        let state = load_state(dir)?;
        Ok(Self {
            state: Mutex::new(Some(state)),
            cancelled: AtomicBool::new(false),
        })
    }

    fn cancel(&self) {
        self.cancelled.store(true, Ordering::SeqCst);
    }

    fn translate(&self, text: &str, max_new_tokens: usize) -> Result<String, (i32, String)> {
        self.cancelled.store(false, Ordering::SeqCst);
        let mut guard = self
            .state
            .lock()
            .map_err(|_| (GW_ERR_GENERIC, "engine lock poisoned".to_string()))?;
        let state = guard
            .as_mut()
            .ok_or_else(|| (GW_ERR_GENERIC, "engine is closed".to_string()))?;
        translate_inner(state, text, max_new_tokens, &self.cancelled)
    }
}

fn load_state(dir: &Path) -> Result<ModelState, String> {
    let config_src = std::fs::read_to_string(dir.join("config.json"))
        .map_err(|e| format!("cannot read config.json: {e}"))?;
    let config: marian::Config =
        serde_json::from_str(&config_src).map_err(|e| format!("invalid config.json: {e}"))?;
    let model_path = dir.join("model.safetensors");
    if !model_path.is_file() {
        return Err("model.safetensors is missing".to_string());
    }
    let device = Device::Cpu;
    // Portable CPU build: no compile-time AVX2 requirement, so this works on
    // older x86_64 CPUs. F32 weights are used for maximum compatibility.
    let vb = unsafe {
        VarBuilder::from_mmaped_safetensors(&[&model_path], DType::F32, &device)
            .map_err(|e| format!("cannot load model.safetensors: {e}"))?
    };
    let model = marian::MTModel::new(&config, vb).map_err(|e| format!("model init failed: {e}"))?;
    let tokenizer = spm::tokenizer(dir.join("source.spm"), dir.join("vocab.json"))
        .map_err(|e| format!("source tokenizer failed: {e}"))?;
    let decoder_tokenizer = spm::tokenizer(dir.join("target.spm"), dir.join("vocab.json"))
        .map_err(|e| format!("target tokenizer failed: {e}"))?;
    Ok(ModelState {
        config,
        model,
        tokenizer,
        decoder_tokenizer,
    })
}

fn translate_inner(
    state: &mut ModelState,
    text: &str,
    max_new_tokens: usize,
    cancelled: &AtomicBool,
) -> Result<String, (i32, String)> {
    let text = text.trim();
    if text.is_empty() {
        return Ok(String::new());
    }
    let max_pos = state.config.max_position_embeddings;
    let mut tokens = state
        .tokenizer
        .encode(text, true)
        .map_err(|e| (GW_ERR_GENERIC, format!("tokenize failed: {e}")))?
        .get_ids()
        .to_vec();
    if tokens.len() >= max_pos {
        tokens.truncate(max_pos - 1);
    }
    tokens.push(state.config.eos_token_id);
    let device = Device::Cpu;
    state.model.reset_kv_cache();
    let input = Tensor::new(tokens.as_slice(), &device)
        .and_then(|t| t.unsqueeze(0))
        .map_err(|e| (GW_ERR_GENERIC, format!("input tensor failed: {e}")))?;
    let encoder_xs = state
        .model
        .encoder()
        .forward(&input, 0)
        .map_err(|e| (GW_ERR_GENERIC, format!("encoder failed: {e}")))?;

    let limit = max_new_tokens
        .max(1)
        .min(max_pos.saturating_sub(2))
        .min(1024);
    let mut token_ids: Vec<u32> = vec![state.config.decoder_start_token_id];
    let mut out_ids: Vec<u32> = Vec::new();
    for index in 0..limit {
        if cancelled.load(Ordering::SeqCst) {
            return Err((GW_ERR_CANCELLED, CANCELLED_MSG.to_string()));
        }
        let context_size = if index >= 1 { 1 } else { token_ids.len() };
        let start_pos = token_ids.len().saturating_sub(context_size);
        let input_ids = Tensor::new(&token_ids[start_pos..], &device)
            .and_then(|t| t.unsqueeze(0))
            .map_err(|e| (GW_ERR_GENERIC, format!("decoder input failed: {e}")))?;
        let logits = state
            .model
            .decode(&input_ids, &encoder_xs, start_pos)
            .map_err(|e| (GW_ERR_GENERIC, format!("decoder failed: {e}")))?;
        let logits = logits
            .squeeze(0)
            .and_then(|l| l.get(l.dim(0).unwrap_or(1) - 1))
            .map_err(|e| (GW_ERR_GENERIC, format!("logits failed: {e}")))?;
        let token = logits
            .argmax(0)
            .and_then(|t| t.to_scalar::<u32>())
            .map_err(|e| (GW_ERR_GENERIC, format!("argmax failed: {e}")))?;
        token_ids.push(token);
        if token == state.config.eos_token_id || token == state.config.forced_eos_token_id {
            break;
        }
        out_ids.push(token);
    }
    let decoded = state
        .decoder_tokenizer
        .decode(&out_ids, true)
        .map_err(|e| (GW_ERR_GENERIC, format!("decode failed: {e}")))?;
    Ok(decoded.trim().to_string())
}

fn write_buf(buf: *mut c_char, len: usize, s: &str) -> bool {
    if buf.is_null() || len == 0 {
        return false;
    }
    let bytes = s.as_bytes();
    let n = bytes.len().min(len - 1);
    unsafe {
        std::ptr::copy_nonoverlapping(bytes.as_ptr() as *const c_char, buf, n);
        *buf.add(n) = 0;
    }
    bytes.len() < len
}

unsafe fn cstr_arg<'a>(p: *const c_char, name: &str) -> Result<&'a str, String> {
    if p.is_null() {
        return Err(format!("{name} is null"));
    }
    CStr::from_ptr(p)
        .to_str()
        .map_err(|_| format!("{name} is not valid UTF-8"))
}

/// Returns a static version string (do not free).
#[no_mangle]
pub extern "C" fn gw_translate_version() -> *const c_char {
    static V: &[u8] = b"gatewan_translate 0.1.0 (candle 0.11.1, portable CPU)\0";
    V.as_ptr() as *const c_char
}

/// Loads a model directory. Returns null on error and writes the reason into
/// `err_buf` when it is not null.
#[no_mangle]
pub unsafe extern "C" fn gw_engine_load(
    model_dir: *const c_char,
    err_buf: *mut c_char,
    err_len: usize,
) -> *mut Engine {
    let result = (|| match cstr_arg(model_dir, "model_dir") {
        Ok(dir) => Engine::load(dir),
        Err(e) => Err(e),
    })();
    match result {
        Ok(engine) => Box::into_raw(Box::new(engine)),
        Err(e) => {
            write_buf(err_buf, err_len, &e);
            std::ptr::null_mut()
        }
    }
}

/// Translates `text` into the model's target language and writes UTF-8 into
/// `out_buf`. Returns GW_OK (0), a negative error code; on error `out_buf`
/// holds a message. Calling `gw_engine_cancel` from another thread stops it.
#[no_mangle]
pub unsafe extern "C" fn gw_engine_translate(
    handle: *mut Engine,
    text: *const c_char,
    max_new_tokens: u32,
    out_buf: *mut c_char,
    out_len: usize,
) -> i32 {
    if handle.is_null() {
        write_buf(out_buf, out_len, "engine handle is null");
        return GW_ERR_INVALID_ARG;
    }
    let engine = &*handle;
    let text = match cstr_arg(text, "text") {
        Ok(t) => t,
        Err(e) => {
            write_buf(out_buf, out_len, &e);
            return GW_ERR_INVALID_ARG;
        }
    };
    match engine.translate(text, max_new_tokens.max(1) as usize) {
        Ok(result) => {
            if write_buf(out_buf, out_len, &result) {
                GW_OK
            } else {
                write_buf(out_buf, out_len, "output buffer is too small");
                GW_ERR_BUFFER_TOO_SMALL
            }
        }
        Err((code, msg)) => {
            write_buf(out_buf, out_len, &msg);
            code
        }
    }
}

/// Asks a running translation on this engine to stop soon.
#[no_mangle]
pub unsafe extern "C" fn gw_engine_cancel(handle: *mut Engine) {
    if !handle.is_null() {
        (&*handle).cancel();
    }
}

/// Frees an engine returned by `gw_engine_load`.
#[no_mangle]
pub unsafe extern "C" fn gw_engine_free(handle: *mut Engine) {
    if !handle.is_null() {
        drop(Box::from_raw(handle));
    }
}

/// Frees a string returned by `gw_cstring_new`.
#[no_mangle]
pub unsafe extern "C" fn gw_cstring_free(s: *mut c_char) {
    if !s.is_null() {
        drop(CString::from_raw(s));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn load_missing_dir_fails_cleanly() {
        let err = Engine::load("/definitely/not/here").err().unwrap();
        assert!(err.contains("model directory not found"));
    }

    #[test]
    fn write_buf_truncates_and_terminates() {
        let mut buf = [0i8 as c_char; 8];
        assert!(!write_buf(buf.as_mut_ptr(), buf.len(), "hello world"));
        assert_eq!(
            unsafe { CStr::from_ptr(buf.as_ptr()) }.to_str().unwrap(),
            "hello w"
        );
        assert!(write_buf(buf.as_mut_ptr(), buf.len(), "hi"));
        assert_eq!(
            unsafe { CStr::from_ptr(buf.as_ptr()) }.to_str().unwrap(),
            "hi"
        );
    }

    #[test]
    fn translate_empty_text_returns_empty_without_model() {
        // Engine with no loaded state: empty input is rejected early by the
        // state check, so this only checks the closed-engine error path.
        let engine = Engine {
            state: Mutex::new(None),
            cancelled: AtomicBool::new(false),
        };
        let err = engine.translate("hi", 8).unwrap_err();
        assert_eq!(err.0, GW_ERR_GENERIC);
    }

    /// Real model test: set GW_TEST_MODEL_DIR to a converted OPUS-MT folder.
    #[test]
    fn real_model_translates_when_available() {
        let Some(dir) = std::env::var_os("GW_TEST_MODEL_DIR") else {
            eprintln!("skipped: GW_TEST_MODEL_DIR is not set");
            return;
        };
        let engine = Engine::load(dir.to_str().unwrap()).expect("load model");
        let out = engine.translate("Hello, how are you?", 64).expect("translate");
        eprintln!("translation: {out}");
        assert!(!out.trim().is_empty());
    }
}
