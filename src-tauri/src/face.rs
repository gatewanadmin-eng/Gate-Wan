use base64::Engine as _;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::fs;
use std::path::PathBuf;
use std::sync::OnceLock;
use tauri::AppHandle;
use tauri::Emitter;
use tauri::Manager;

static ORT_ENV: OnceLock<ort::environment::Environment> = OnceLock::new();

fn ort_env() -> Result<ort::environment::Environment, String> {
    if let Some(existing) = ORT_ENV.get() {
        return Ok(existing.clone());
    }
    let built = ort::init().build().map_err(|e| e.to_string())?;
    let _ = ORT_ENV.set(built.clone());
    Ok(ORT_ENV.get().cloned().unwrap_or(built))
}

#[derive(Serialize, Deserialize, Clone)]
pub struct FaceResult {
    pub matched: bool,
    pub liveness: bool,
    pub score: f32,
    pub message: String,
}

const MODEL_BASE: &str =
    "https://github.com/gatewanadmin-eng/Gate-Wan/releases/download/models-v1/";

const MODELS: &[(&str, &str)] = &[
    (
        "face_detection_yunet_2023mar.onnx",
        "8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4",
    ),
    (
        "face_recognition_sface_2021dec.1.onnx",
        "0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79",
    ),
    (
        "minifasnet_v2_scale2.7_80x80.onnx",
        "849418233b941282f40308e78b40b2b3ba31994e9b4ba7ec0633e779e148660d",
    ),
    (
        "minifasnet_v1se_scale4.0_80x80.onnx",
        "857475837cee402d3d365faa9f83b70edc4ff4a08bb8e2ca855665b3636e2c10",
    ),
];

fn models_dir(app: &AppHandle) -> Result<PathBuf, String> {
    let dir = app
        .path()
        .app_data_dir()
        .map_err(|e| e.to_string())?
        .join("models")
        .join("face");
    fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
    Ok(dir)
}

#[tauri::command]
pub fn face_models_present(app: AppHandle) -> bool {
    match models_dir(&app) {
        Ok(dir) => {
            let mut all_ok = true;
            for (name, sha) in MODELS {
                let path = dir.join(name);
                if !path.exists() {
                    all_ok = false;
                    continue;
                }
                match fs::read(&path) {
                    Ok(bytes) => {
                        if sha256_hex(&bytes) != *sha {
                            let _ = fs::remove_file(&path);
                            all_ok = false;
                        }
                    }
                    Err(_) => {
                        let _ = fs::remove_file(&path);
                        all_ok = false;
                    }
                }
            }
            all_ok
        }
        Err(_) => false,
    }
}

#[tauri::command]
pub fn face_models_dir(app: AppHandle) -> Result<String, String> {
    let dir = models_dir(&app)?;
    Ok(dir.to_string_lossy().to_string())
}

#[derive(serde::Serialize)]
pub struct ModelFileStatus {
    pub name: String,
    pub size: u64,
    pub present: bool,
    pub hash_ok: bool,
}

#[tauri::command]
pub fn face_models_list(app: AppHandle) -> Result<Vec<ModelFileStatus>, String> {
    let dir = models_dir(&app)?;
    let mut out = Vec::new();
    for (name, sha) in MODELS {
        let path = dir.join(name);
        let (size, present, hash_ok) = if path.exists() {
            match fs::read(&path) {
                Ok(bytes) => (bytes.len() as u64, true, sha256_hex(&bytes) == *sha),
                Err(_) => (0, true, false),
            }
        } else {
            (0, false, false)
        };
        out.push(ModelFileStatus {
            name: name.to_string(),
            size,
            present,
            hash_ok,
        });
    }
    Ok(out)
}

#[tauri::command]
pub fn download_face_models(app: AppHandle) -> Result<(), String> {
    let dir = models_dir(&app)?;
    let total_files = MODELS.len() as u64;
    // Fail fast when the external service is unreachable (for example without a VPN).
    let config = ureq::Agent::config_builder()
        .timeout_connect(Some(std::time::Duration::from_secs(8)))
        .build();
    let agent: ureq::Agent = config.into();
    for (idx, (name, sha)) in MODELS.iter().enumerate() {
        let path = dir.join(name);
        if path.exists() {
            if let Ok(bytes) = fs::read(&path) {
                if sha256_hex(&bytes) == *sha {
                    let _ = app.emit(
                        "face-model-progress",
                        serde_json::json!({
                                "file": name,
                                "fileIndex": idx,
                                "totalFiles": total_files,
                                "downloaded": bytes.len() as u64,
                                "total": bytes.len() as u64,
                                "percent": 100.0,
                            "done": true,
                            "hashOk": true,
                            "status": "skipped"
                        }),
                    );
                    continue;
                }
            }
            // Corrupt/incomplete file on disk: remove it before re-downloading.
            let _ = fs::remove_file(&path);
        }
        let url = format!("{}{}", MODEL_BASE, name);
        let resp = agent.get(&url).call().map_err(|e| e.to_string())?;
        let total = resp.body().content_length().unwrap_or(0);
        let mut reader = resp.into_body().into_reader();
        let mut buf = Vec::new();
        use std::io::Read;
        let mut chunk = vec![0u8; 65536];
        let mut downloaded: u64 = 0;
        loop {
            let n = reader.read(&mut chunk).map_err(|e| e.to_string())?;
            if n == 0 {
                break;
            }
            buf.extend_from_slice(&chunk[..n]);
            downloaded += n as u64;
            let percent = if total > 0 {
                (downloaded as f64 / total as f64) * 100.0
            } else {
                0.0
            };
            let _ = app.emit(
                "face-model-progress",
                serde_json::json!({
                    "file": name,
                    "fileIndex": idx,
                    "totalFiles": total_files,
                    "downloaded": downloaded,
                    "total": total,
                    "percent": percent,
                    "done": false,
                    "hashOk": false,
                    "status": "downloading"
                }),
            );
        }
        if sha256_hex(&buf) != *sha {
            let _ = fs::remove_file(&path);
            return Err(format!("SHA-256 mismatch for {}", name));
        }
        fs::write(&path, &buf).map_err(|e| {
            let _ = fs::remove_file(&path);
            e.to_string()
        })?;
        let _ = app.emit(
            "face-model-progress",
            serde_json::json!({
                "file": name,
                "fileIndex": idx,
                "totalFiles": total_files,
                "downloaded": downloaded,
                "total": total,
                "percent": 100.0,
                "done": true,
                "hashOk": true,
                "status": "done"
            }),
        );
    }
    Ok(())
}

fn sha256_hex(bytes: &[u8]) -> String {
    let mut h = Sha256::new();
    h.update(bytes);
    format!("{:x}", h.finalize())
}

#[tauri::command]
pub fn verify_face(
    app: AppHandle,
    reference_b64: String,
    live_b64: String,
) -> Result<FaceResult, String> {
    let dir = models_dir(&app)?;
    for (name, sha) in MODELS {
        let path = dir.join(name);
        if !path.exists() {
            return Err(format!("Model missing: {}", name));
        }
        match fs::read(&path) {
            Ok(bytes) if sha256_hex(&bytes) == *sha => {}
            _ => {
                let _ = fs::remove_file(&path);
                return Err(format!("Model missing: {}", name));
            }
        }
    }

    let ref_img = decode_image(&reference_b64)?;
    let live_img = decode_image(&live_b64)?;

    // Run ONNX inference. Best-effort: detect a face in both images.
    // Reuse a single process-wide ONNX Runtime environment. Creating a second
    // one fails with "only one environment is allowed per process".
    let env = ort_env()?;

    // YuNet detection: check that both images contain at least one face.
    let yunet_path = dir.join("face_detection_yunet_2023mar.onnx");
    let mut yunet = ort::session::Session::builder(&env)
        .map_err(|e| e.to_string())?
        .commit_from_file(&yunet_path)
        .map_err(|e| e.to_string())?;

    let ref_face = detect_face(&mut yunet, &ref_img)?;
    let live_face = detect_face(&mut yunet, &live_img)?;

    let Some(ref_bbox) = ref_face else {
        return Ok(rejected(
            "چهره‌ای در تصویر کارت هویتی یافت نشد. تصویر واضح‌تری بارگذاری کنید.",
        ));
    };
    if ref_bbox.2 < 60.0 || ref_bbox.3 < 60.0 {
        return Ok(rejected(
            "چهره در تصویر کارت هویتی بسیار کوچک است. تصویر نزدیک‌تری از کارت بارگذاری کنید.",
        ));
    }
    if let Err(msg) = face_quality(&ref_img, ref_bbox) {
        return Ok(rejected(format!("در تصویر کارت هویتی: {}", msg)));
    }

    let Some(live_bbox) = live_face else {
        return Ok(rejected(
            "چهره‌ای یافت نشد. چهره شما باید با تصویر کارت هویتی یکسان باشد.",
        ));
    };
    if live_bbox.2 < 60.0 || live_bbox.3 < 60.0 {
        return Ok(rejected(
            "چهره در تصویر بسیار کوچک است. به دوربین نزدیک‌تر شوید.",
        ));
    }
    if let Err(msg) = face_quality(&live_img, live_bbox) {
        return Ok(rejected(msg));
    }

    // SFace embedding + cosine similarity.
    let sface_path = dir.join("face_recognition_sface_2021dec.1.onnx");
    let mut sface = ort::session::Session::builder(&env)
        .map_err(|e| e.to_string())?
        .commit_from_file(&sface_path)
        .map_err(|e| e.to_string())?;

    // Normalize exposure so bright light and different backgrounds do not
    // shift the face embedding.
    let ref_crop = normalize_brightness(&crop_face_sface(&ref_img, ref_bbox));
    let live_crop = normalize_brightness(&crop_face_sface(&live_img, live_bbox));

    let ref_emb = embed_face(&mut sface, &ref_crop)?;
    let live_emb = embed_face(&mut sface, &live_crop)?;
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
    let live_crop_m1 = crop_minifas(&live_img, live_bbox, 2.7);
    let live_crop_m2 = crop_minifas(&live_img, live_bbox, 4.0);
    let (p1, a1) = spoof_real_prob(&mut m1, &live_crop_m1)?;
    let (p2, a2) = spoof_real_prob(&mut m2, &live_crop_m2)?;
    let real_prob = (p1 + p2) / 2.0;
    // Bright light and busy backgrounds can make one model unsure. Use the
    // averaged real probability and require at least one strong model vote.
    let liveness = real_prob >= 0.5 && (a1 == 1 || a2 == 1) && p1.max(p2) >= 0.5;

    let matched = score >= 0.40 && liveness;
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

fn detect_face(
    session: &mut ort::session::Session,
    img: &image::DynamicImage,
) -> Result<Option<(f32, f32, f32, f32)>, String> {
    // Resize to 640x640 and run YuNet; returns bbox (x, y, w, h) in original coords.
    let resized = img.resize_exact(640u32, 640u32, image::imageops::FilterType::Triangle);
    let mut input = ndarray::Array4::<f32>::zeros((1usize, 3usize, 640usize, 640usize));
    for (x, y, px) in resized.to_rgb8().enumerate_pixels() {
        // BGR order (YuNet trained on BGR).
        input[[0, 0, y as usize, x as usize]] = px[2] as f32;
        input[[0, 1, y as usize, x as usize]] = px[1] as f32;
        input[[0, 2, y as usize, x as usize]] = px[0] as f32;
    }
    let outputs = session
        .run(ort::inputs![ort::value::TensorRef::from_array_view(
            input.view()
        )
        .map_err(|e| e.to_string())?])
        .map_err(|e| e.to_string())?;

    // Collect outputs by name.
    let mut map: std::collections::HashMap<String, Vec<f32>> = std::collections::HashMap::new();
    for (name, val) in outputs.iter() {
        if let Ok((_, data)) = val.try_extract_tensor::<f32>() {
            map.insert(name.to_string(), data.to_vec());
        }
    }

    let mut best: Option<(f32, f32, f32, f32, f32)> = None; // x,y,w,h,score
    for &s in &[8usize, 16usize, 32usize] {
        let key_cls = format!("cls_{}", s);
        let key_obj = format!("obj_{}", s);
        let key_bbox = format!("bbox_{}", s);
        let (Some(cls), Some(obj), Some(bbox)) =
            (map.get(&key_cls), map.get(&key_obj), map.get(&key_bbox))
        else {
            continue;
        };
        let cols = 640usize / s;
        let rows = 640usize / s;
        let n = rows * cols;
        for i in 0..n {
            if i >= cls.len() || i >= obj.len() || i * 4 + 3 >= bbox.len() {
                break;
            }
            let cs = cls[i].clamp(0.0, 1.0);
            let os = obj[i].clamp(0.0, 1.0);
            let score = (cs * os).sqrt();
            if score < 0.5 {
                continue;
            }
            let r = (i / cols) as f32;
            let c = (i % cols) as f32;
            let dx = bbox[i * 4];
            let dy = bbox[i * 4 + 1];
            let dw = bbox[i * 4 + 2];
            let dh = bbox[i * 4 + 3];
            let cx = (c + dx) * s as f32;
            let cy = (r + dy) * s as f32;
            let w = dw.exp() * s as f32;
            let h = dh.exp() * s as f32;
            let x = cx - w / 2.0;
            let y = cy - h / 2.0;
            if best.as_ref().map(|b| score > b.4).unwrap_or(true) {
                best = Some((x, y, w, h, score));
            }
        }
    }

    let Some((x, y, w, h, _)) = best else {
        return Ok(None);
    };
    // Map from 640-space to original image coords.
    let sx = img.width() as f32 / 640.0;
    let sy = img.height() as f32 / 640.0;
    Ok(Some((x * sx, y * sy, w * sx, h * sy)))
}

fn embed_face(
    session: &mut ort::session::Session,
    img: &image::DynamicImage,
) -> Result<Vec<f32>, String> {
    let resized = img.resize_exact(112u32, 112u32, image::imageops::FilterType::Triangle);
    let mut input = ndarray::Array4::<f32>::zeros((1usize, 3usize, 112usize, 112usize));
    for (x, y, px) in resized.to_rgb8().enumerate_pixels() {
        // SFace ONNX model expects raw [0,255] BGR input (not normalized).
        input[[0, 0, y as usize, x as usize]] = px[2] as f32; // B
        input[[0, 1, y as usize, x as usize]] = px[1] as f32; // G
        input[[0, 2, y as usize, x as usize]] = px[0] as f32; // R
    }
    let outputs = session
        .run(ort::inputs![ort::value::TensorRef::from_array_view(
            input.view()
        )
        .map_err(|e| e.to_string())?])
        .map_err(|e| e.to_string())?;
    for (_name, val) in outputs.iter() {
        if let Ok((_, data)) = val.try_extract_tensor::<f32>() {
            return Ok(data.to_vec());
        }
    }
    Err("No embedding output".to_string())
}

fn spoof_real_prob(
    session: &mut ort::session::Session,
    img: &image::DynamicImage,
) -> Result<(f32, usize), String> {
    // MiniFASNet expects raw [0,255] BGR input (original Silent-Face preprocessing).
    let size: usize = 80;
    let resized = img.resize_exact(
        size as u32,
        size as u32,
        image::imageops::FilterType::Triangle,
    );
    let mut input = ndarray::Array4::<f32>::zeros((1usize, 3usize, size, size));
    for (x, y, px) in resized.to_rgb8().enumerate_pixels() {
        input[[0, 0, y as usize, x as usize]] = px[2] as f32; // B
        input[[0, 1, y as usize, x as usize]] = px[1] as f32; // G
        input[[0, 2, y as usize, x as usize]] = px[0] as f32; // R
    }
    let outputs = session
        .run(ort::inputs![ort::value::TensorRef::from_array_view(
            input.view()
        )
        .map_err(|e| e.to_string())?])
        .map_err(|e| e.to_string())?;
    for (_name, val) in outputs.iter() {
        if let Ok((_, data)) = val.try_extract_tensor::<f32>() {
            let v = data.to_vec();
            if v.len() >= 3 {
                let m = v[0].max(v[1]).max(v[2]);
                let e0 = (v[0] - m).exp();
                let e1 = (v[1] - m).exp();
                let e2 = (v[2] - m).exp();
                let sum = e0 + e1 + e2;
                if sum > 0.0 {
                    // argmax over the three classes
                    let mut argmax = 0usize;
                    let mut best = v[0];
                    for i in 1..3usize {
                        if v[i] > best {
                            best = v[i];
                            argmax = i;
                        }
                    }
                    return Ok((e1 / sum, argmax));
                }
            }
        }
    }
    Ok((0.5, 1))
}

fn crop_face_sface(img: &image::DynamicImage, bbox: (f32, f32, f32, f32)) -> image::DynamicImage {
    let (x, y, w, h) = bbox;
    let cx = x + w / 2.0;
    let cy = y + h / 2.0;
    let s = 1.3f32;
    let nw = w * s;
    let nh = h * s;
    let mut x1 = (cx - nw / 2.0) as i32;
    let mut y1 = (cy - nh / 2.0) as i32;
    let mut x2 = (cx + nw / 2.0) as i32;
    let mut y2 = (cy + nh / 2.0) as i32;
    let iw = img.width() as i32;
    let ih = img.height() as i32;
    x1 = x1.clamp(0, iw - 1);
    y1 = y1.clamp(0, ih - 1);
    x2 = x2.clamp(1, iw);
    y2 = y2.clamp(1, ih);
    if x2 <= x1 {
        x2 = x1 + 1;
    }
    if y2 <= y1 {
        y2 = y1 + 1;
    }
    img.crop_imm(x1 as u32, y1 as u32, (x2 - x1) as u32, (y2 - y1) as u32)
}

fn crop_minifas(
    img: &image::DynamicImage,
    bbox: (f32, f32, f32, f32),
    scale: f32,
) -> image::DynamicImage {
    let (x, y, w, h) = bbox;
    let iw = img.width() as f32;
    let ih = img.height() as f32;
    let cx = x + w / 2.0;
    let cy = y + h / 2.0;
    let nw = w * scale;
    let nh = h * scale;
    let mut left = cx - nw / 2.0;
    let mut top = cy - nh / 2.0;
    let mut right = left + nw;
    let mut bottom = top + nh;
    if left < 0.0 {
        right -= left;
        left = 0.0;
    }
    if top < 0.0 {
        bottom -= top;
        top = 0.0;
    }
    if right > iw - 1.0 {
        left -= right - (iw - 1.0);
        right = iw - 1.0;
    }
    if bottom > ih - 1.0 {
        top -= bottom - (ih - 1.0);
        bottom = ih - 1.0;
    }
    left = left.max(0.0);
    top = top.max(0.0);
    right = right.min(iw - 1.0).max(left + 1.0);
    bottom = bottom.min(ih - 1.0).max(top + 1.0);
    let x1 = left as u32;
    let y1 = top as u32;
    let cw = (right - left) as u32;
    let ch = (bottom - top) as u32;
    img.crop_imm(x1, y1, cw.max(1), ch.max(1))
}

fn rejected(message: impl Into<String>) -> FaceResult {
    FaceResult {
        matched: false,
        liveness: false,
        score: 0.0,
        message: message.into(),
    }
}

fn luminance_stats(rgb: &image::RgbImage) -> (f32, f32) {
    let n = (rgb.width() as f32 * rgb.height() as f32).max(1.0);
    let mut sum = 0.0f32;
    let mut sum_sq = 0.0f32;
    for px in rgb.pixels() {
        let l = (0.299 * px[0] as f32 + 0.587 * px[1] as f32 + 0.114 * px[2] as f32) / 255.0;
        sum += l;
        sum_sq += l * l;
    }
    let mean = sum / n;
    let std = (sum_sq / n - mean * mean).max(0.0).sqrt();
    (mean, std)
}

fn face_quality(img: &image::DynamicImage, bbox: (f32, f32, f32, f32)) -> Result<(), String> {
    let rgb = crop_face_sface(img, bbox).to_rgb8();
    let (mean, std) = luminance_stats(&rgb);
    if mean < 0.10 {
        return Err("تصویر بسیار تاریک است. نور محیط را بیشتر کنید.".to_string());
    }
    if mean > 0.90 {
        return Err("تصویر بسیار روشن است. از تابش مستقیم نور خودداری کنید.".to_string());
    }
    if std < 0.05 {
        return Err("تصویر کمی مات است. لطفاً چهره را واضح‌تر بگیرید.".to_string());
    }
    Ok(())
}

fn normalize_brightness(img: &image::DynamicImage) -> image::DynamicImage {
    // Align exposure of a face crop to a neutral mean and contrast so the
    // embedding stays comparable between bright light and normal light.
    let rgb = img.to_rgb8();
    let (w, h) = rgb.dimensions();
    if w == 0 || h == 0 {
        return img.clone();
    }
    let (mean, std) = luminance_stats(&rgb);
    let gain = (0.22 / std.max(0.05)).clamp(0.6, 1.8);
    let mut out = image::RgbImage::new(w, h);
    for (x, y, px) in rgb.enumerate_pixels() {
        let mut c = [0u8; 3];
        for i in 0..3 {
            let v = ((px[i] as f32 / 255.0 - mean) * gain + 0.5) * 255.0;
            c[i] = v.clamp(0.0, 255.0) as u8;
        }
        out.put_pixel(x, y, image::Rgb([c[0], c[1], c[2]]));
    }
    image::DynamicImage::ImageRgb8(out)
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
