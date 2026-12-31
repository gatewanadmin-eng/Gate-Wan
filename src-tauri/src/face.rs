use base64::Engine as _;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::fs;
use std::path::PathBuf;
use tauri::AppHandle;
use tauri::Emitter;
use tauri::Manager;

#[derive(Serialize, Deserialize, Clone)]
pub struct FaceResult {
    pub matched: bool,
    pub liveness: bool,
    pub score: f32,
    pub message: String,
}

const MODEL_BASE: &str = "https://github.com/gatewanadmin-eng/Gate-Wan/releases/download/models-v1/";

const MODELS: &[(&str, &str)] = &[
    ("face_detection_yunet_2023mar.onnx", "8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4"),
    ("face_recognition_sface_2021dec.1.onnx", "0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79"),
    ("minifasnet_v2_scale2.7_80x80.onnx", "849418233b941282f40308e78b40b2b3ba31994e9b4ba7ec0633e779e148660d"),
    ("minifasnet_v1se_scale4.0_80x80.onnx", "857475837cee402d3d365faa9f83b70edc4ff4a08bb8e2ca855665b3636e2c10"),
];

fn models_dir(app: &AppHandle) -> Result<PathBuf, String> {
    let dir = app.path().app_data_dir().map_err(|e| e.to_string())?.join("models").join("face");
    fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
    Ok(dir)
}

#[tauri::command]
pub fn face_models_present(app: AppHandle) -> bool {
    match models_dir(&app) {
        Ok(dir) => MODELS.iter().all(|(name, sha)| {
            let path = dir.join(name);
            if !path.exists() { return false; }
            match fs::read(&path) {
                Ok(bytes) => sha256_hex(&bytes) == *sha,
                Err(_) => false,
            }
        }),
        Err(_) => false,
    }
}

#[tauri::command]
pub fn download_face_models(app: AppHandle) -> Result<(), String> {
    let dir = models_dir(&app)?;
    let total_files = MODELS.len() as u64;
    for (idx, (name, sha)) in MODELS.iter().enumerate() {
        let path = dir.join(name);
        if path.exists() {
            let bytes = fs::read(&path).map_err(|e| e.to_string())?;
            if sha256_hex(&bytes) == *sha {
                let _ = app.emit("face-model-progress", serde_json::json!({
                    "file": name,
                    "fileIndex": idx,
                    "totalFiles": total_files,
                    "downloaded": bytes.len() as u64,
                    "total": bytes.len() as u64,
                    "percent": 100.0,
                    "done": true,
                    "hashOk": true
                }));
                continue;
            }
        }
        let url = format!("{}{}", MODEL_BASE, name);
        let resp = ureq::get(&url).call().map_err(|e| e.to_string())?;
        let total = resp.body().content_length().unwrap_or(0);
        let mut reader = resp.into_body().into_reader();
        let mut buf = Vec::new();
        use std::io::Read;
        let mut chunk = vec![0u8; 65536];
        let mut downloaded: u64 = 0;
        loop {
            let n = reader.read(&mut chunk).map_err(|e| e.to_string())?;
            if n == 0 { break; }
            buf.extend_from_slice(&chunk[..n]);
            downloaded += n as u64;
            let percent = if total > 0 { (downloaded as f64 / total as f64) * 100.0 } else { 0.0 };
            let _ = app.emit("face-model-progress", serde_json::json!({
                "file": name,
                "fileIndex": idx,
                "totalFiles": total_files,
                "downloaded": downloaded,
                "total": total,
                "percent": percent,
                "done": false,
                "hashOk": false
            }));
        }
        if sha256_hex(&buf) != *sha {
            return Err(format!("SHA-256 mismatch for {}", name));
        }
        fs::write(&path, &buf).map_err(|e| e.to_string())?;
        let _ = app.emit("face-model-progress", serde_json::json!({
            "file": name,
            "fileIndex": idx,
            "totalFiles": total_files,
            "downloaded": downloaded,
            "total": total,
            "percent": 100.0,
            "done": true,
            "hashOk": true
        }));
    }
    Ok(())
}

fn sha256_hex(bytes: &[u8]) -> String {
    let mut h = Sha256::new();
    h.update(bytes);
    format!("{:x}", h.finalize())
}

#[tauri::command]
pub fn verify_face(app: AppHandle, reference_b64: String, live_b64: String) -> Result<FaceResult, String> {
    let dir = models_dir(&app)?;
    for (name, _) in MODELS {
        if !dir.join(name).exists() {
            return Err(format!("Model missing: {}", name));
        }
    }

    let ref_img = decode_image(&reference_b64)?;
    let live_img = decode_image(&live_b64)?;

    // Run ONNX inference. Best-effort: detect a face in both images.
    let env = ort::init().build().map_err(|e| e.to_string())?;

    // YuNet detection: check that both images contain at least one face.
    let yunet_path = dir.join("face_detection_yunet_2023mar.onnx");
    let mut yunet = ort::session::Session::builder(&env)
        .map_err(|e| e.to_string())?
        .commit_from_file(&yunet_path)
        .map_err(|e| e.to_string())?;

    let ref_has_face = has_face(&mut yunet, &ref_img)?;
    let live_has_face = has_face(&mut yunet, &live_img)?;
    if !ref_has_face || !live_has_face {
        return Ok(FaceResult {
            matched: false,
            liveness: false,
            score: 0.0,
            message: "چهره‌ای یافت نشد. چهره شما باید با تصویر کارت هویتی یکسان باشد.".to_string(),
        });
    }

    // SFace embedding + cosine similarity.
    let sface_path = dir.join("face_recognition_sface_2021dec.1.onnx");
    let mut sface = ort::session::Session::builder(&env)
        .map_err(|e| e.to_string())?
        .commit_from_file(&sface_path)
        .map_err(|e| e.to_string())?;

    let ref_emb = embed_face(&mut sface, &ref_img)?;
    let live_emb = embed_face(&mut sface, &live_img)?;
    let score = cosine(&ref_emb, &live_emb);

    // MiniFASNet liveness: average of two models.
    let m1_path = dir.join("minifasnet_v2_scale2.7_80x80.onnx");
    let m2_path = dir.join("minifasnet_v1se_scale4.0_80x80.onnx");
    let mut m1 = ort::session::Session::builder(&env)
        .map_err(|e| e.to_string())?
        .commit_from_file(&m1_path)
        .map_err(|e| e.to_string())?;
    let mut m2 = ort::session::Session::builder(&env)
        .map_err(|e| e.to_string())?
        .commit_from_file(&m2_path)
        .map_err(|e| e.to_string())?;
    let l1 = spoof_score(&mut m1, &live_img, 2.7)?;
    let l2 = spoof_score(&mut m2, &live_img, 4.0)?;
    // MiniFASNet outputs spoof probability (class 0); live when below 0.5.
    let liveness = ((l1 + l2) / 2.0) < 0.5;

    let matched = score >= 0.363 && liveness;
    let message = if matched {
        "تأیید محلی".to_string()
    } else if !liveness {
        "تصویر زنده نیست.".to_string()
    } else {
        "چهره مطابقت ندارد. چهره شما باید با تصویر کارت هویتی یکسان باشد.".to_string()
    };

    Ok(FaceResult {
        matched,
        liveness,
        score,
        message,
    })
}

fn decode_image(b64: &str) -> Result<image::DynamicImage, String> {
    let raw = base64::engine::general_purpose::STANDARD
        .decode(b64.trim())
        .map_err(|e| e.to_string())?;
    image::load_from_memory(&raw).map_err(|e| e.to_string())
}

fn has_face(session: &mut ort::session::Session, img: &image::DynamicImage) -> Result<bool, String> {
    // Preprocess to 640x640 RGB float.
    let resized = img.resize_exact(640u32, 640u32, image::imageops::FilterType::Triangle);
    let mut input = ndarray::Array4::<f32>::zeros((1usize, 3usize, 640usize, 640usize));
    for (x, y, px) in resized.to_rgb8().enumerate_pixels() {
        input[[0, 0, y as usize, x as usize]] = px[0] as f32;
        input[[0, 1, y as usize, x as usize]] = px[1] as f32;
        input[[0, 2, y as usize, x as usize]] = px[2] as f32;
    }
    let outputs = session
        .run(ort::inputs![ort::value::TensorRef::from_array_view(input.view()).map_err(|e| e.to_string())?])
        .map_err(|e| e.to_string())?;
    // YuNet outputs: number of faces in first output (shape [1,1]) or boxes.
    // We treat any non-empty detection as a face.
    for (_name, val) in outputs.iter() {
        if let Ok((_, data)) = val.try_extract_tensor::<f32>() {
            if !data.is_empty() {
                return Ok(true);
            }
        }
    }
    Ok(false)
}

fn embed_face(session: &mut ort::session::Session, img: &image::DynamicImage) -> Result<Vec<f32>, String> {
    let resized = img.resize_exact(112u32, 112u32, image::imageops::FilterType::Triangle);
    let mut input = ndarray::Array4::<f32>::zeros((1usize, 3usize, 112usize, 112usize));
    for (x, y, px) in resized.to_rgb8().enumerate_pixels() {
        input[[0, 0, y as usize, x as usize]] = (px[2] as f32 - 127.5) / 128.0;
        input[[0, 1, y as usize, x as usize]] = (px[1] as f32 - 127.5) / 128.0;
        input[[0, 2, y as usize, x as usize]] = (px[0] as f32 - 127.5) / 128.0;
    }
    let outputs = session
        .run(ort::inputs![ort::value::TensorRef::from_array_view(input.view()).map_err(|e| e.to_string())?])
        .map_err(|e| e.to_string())?;
    for (_name, val) in outputs.iter() {
        if let Ok((_, data)) = val.try_extract_tensor::<f32>() {
            return Ok(data.to_vec());
        }
    }
    Err("No embedding output".to_string())
}

fn spoof_score(session: &mut ort::session::Session, img: &image::DynamicImage, scale: f32) -> Result<f32, String> {
    let size: usize = 80;
    let resized = img.resize_exact(size as u32, size as u32, image::imageops::FilterType::Triangle);
    let mut input = ndarray::Array4::<f32>::zeros((1usize, 3usize, size, size));
    for (x, y, px) in resized.to_rgb8().enumerate_pixels() {
        // BGR order, normalized like OpenCV-trained Silent-Face models.
        input[[0, 0, y as usize, x as usize]] = (px[2] as f32 - 127.5) / 128.0;
        input[[0, 1, y as usize, x as usize]] = (px[1] as f32 - 127.5) / 128.0;
        input[[0, 2, y as usize, x as usize]] = (px[0] as f32 - 127.5) / 128.0;
    }
    let _ = scale;
    let outputs = session
        .run(ort::inputs![ort::value::TensorRef::from_array_view(input.view()).map_err(|e| e.to_string())?])
        .map_err(|e| e.to_string())?;
    for (_name, val) in outputs.iter() {
        if let Ok((_, data)) = val.try_extract_tensor::<f32>() {
            if let Some(v) = data.first() {
                return Ok(*v);
            }
        }
    }
    Ok(0.5)
}

fn cosine(a: &[f32], b: &[f32]) -> f32 {
    let mut dot = 0.0f32;
    let mut na = 0.0f32;
    let mut nb = 0.0f32;
    for i in 0..a.len().min(b.len()) {
        dot += a[i] * b[i];
        na += a[i] * a[i];
        nb += b[i] * b[i];
    }
    if na == 0.0 || nb == 0.0 {
        return 0.0;
    }
    dot / (na.sqrt() * nb.sqrt())
}
