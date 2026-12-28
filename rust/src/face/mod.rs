//! On-device face verification primitives for Gate Wan.
//!
//! Pure-Rust port of the Dart alignment/similarity helpers in
//! `lib/core/face/face_alignment.dart`. These functions are deterministic and
//! platform-independent so they can be shared across all five targets and
//! exercised by `cargo test` in CI.
//!
//! AuraFace TFLite inference now runs in Rust through `tract-tflite`, in
//! addition to the pure-Rust alignment/similarity helpers below. The Dart
//! side keeps a `tflite_flutter` fallback for hosts where the native library
//! is unavailable (tests).

use std::f64;

/// Edge length of the AuraFace / ArcFace input image.
pub(crate) const FACE_INPUT_SIZE: usize = 112;

/// Number of values in one embedding (ResNet-100 / ArcFace output).
pub(crate) const FACE_EMBEDDING_LENGTH: usize = 512;

#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) struct FacePoint {
    pub x: f64,
    pub y: f64,
}

/// Five-point ArcFace reference template for a 112x112 aligned face.
pub(crate) const ARC_FACE_TEMPLATE: [FacePoint; 5] = [
    FacePoint { x: 38.2946, y: 51.6963 },
    FacePoint { x: 73.5318, y: 51.5014 },
    FacePoint { x: 56.0252, y: 71.7366 },
    FacePoint { x: 41.5493, y: 92.3655 },
    FacePoint { x: 70.7299, y: 92.2041 },
];

#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) struct SimilarityTransform {
    pub a: f64,
    pub b: f64,
    pub tx: f64,
    pub ty: f64,
}

impl SimilarityTransform {
    pub(crate) fn apply(&self, p: FacePoint) -> FacePoint {
        FacePoint {
            x: self.a * p.x - self.b * p.y + self.tx,
            y: self.b * p.x + self.a * p.y + self.ty,
        }
    }

    pub(crate) fn invert(&self, p: FacePoint) -> FacePoint {
        let det = self.a * self.a + self.b * self.b;
        if det < 1e-12 {
            return FacePoint { x: 0.0, y: 0.0 };
        }
        let dx = p.x - self.tx;
        let dy = p.y - self.ty;
        FacePoint {
            x: (self.a * dx + self.b * dy) / det,
            y: (-self.b * dx + self.a * dy) / det,
        }
    }
}

/// Least-squares similarity transform from `source` to `destination`.
/// Returns `None` when the source points are degenerate.
pub(crate) fn estimate_similarity_transform(
    source: &[FacePoint],
    destination: &[FacePoint],
) -> Option<SimilarityTransform> {
    if source.len() != destination.len() || source.len() < 2 {
        return None;
    }
    let n = source.len() as f64;
    let mut smx = 0.0;
    let mut smy = 0.0;
    let mut dmx = 0.0;
    let mut dmy = 0.0;
    for i in 0..source.len() {
        smx += source[i].x;
        smy += source[i].y;
        dmx += destination[i].x;
        dmy += destination[i].y;
    }
    smx /= n;
    smy /= n;
    dmx /= n;
    dmy /= n;

    let mut num_a = 0.0;
    let mut num_b = 0.0;
    let mut den = 0.0;
    for i in 0..source.len() {
        let sx = source[i].x - smx;
        let sy = source[i].y - smy;
        let dx = destination[i].x - dmx;
        let dy = destination[i].y - dmy;
        num_a += sx * dx + sy * dy;
        num_b += sx * dy - sy * dx;
        den += sx * sx + sy * sy;
    }
    if den < 1e-9 {
        return None;
    }
    let a = num_a / den;
    let b = num_b / den;
    let tx = dmx - (a * smx - b * smy);
    let ty = dmy - (b * smx + a * smy);
    Some(SimilarityTransform { a, b, tx, ty })
}

/// Aligns a face with five landmarks and returns normalized RGB input values
/// for `auraface_float16.tflite`: `size x size x 3`, RGB, `(p - 127.5) / 127.5`.
///
/// `image_rgb` must contain `width * height * 3` bytes in RGB order.
pub(crate) fn align_face_to_input(
    image_rgb: &[u8],
    width: usize,
    height: usize,
    landmarks: &[FacePoint],
    size: usize,
) -> Result<Vec<f32>, String> {
    if landmarks.len() != 5 {
        return Err(format!(
            "Need 5 landmarks, got {}",
            landmarks.len()
        ));
    }
    if image_rgb.len() != width * height * 3 {
        return Err("image buffer size mismatch".to_string());
    }
    let transform = estimate_similarity_transform(landmarks, &ARC_FACE_TEMPLATE)
        .ok_or_else(|| "Face landmarks are degenerate.".to_string())?;

    let mut out = vec![0.0f32; size * size * 3];
    let scale = 112.0 / size as f64;
    let max_x = (width as i64 - 1).max(0) as usize;
    let max_y = (height as i64 - 1).max(0) as usize;
    let mut index = 0usize;
    for y in 0..size {
        for x in 0..size {
            let target = FacePoint {
                x: (x as f64 + 0.5) * scale - 0.5,
                y: (y as f64 + 0.5) * scale - 0.5,
            };
            let source = transform.invert(target);
            let (r, g, b) = sample_bilinear(
                image_rgb, width, max_x, max_y, source.x, source.y,
            );
            out[index] = ((r - 127.5) / 127.5) as f32;
            index += 1;
            out[index] = ((g - 127.5) / 127.5) as f32;
            index += 1;
            out[index] = ((b - 127.5) / 127.5) as f32;
            index += 1;
        }
    }
    Ok(out)
}

fn sample_bilinear(
    image_rgb: &[u8],
    width: usize,
    max_x: usize,
    max_y: usize,
    x: f64,
    y: f64,
) -> (f64, f64, f64) {
    let cx = x.clamp(0.0, max_x as f64);
    let cy = y.clamp(0.0, max_y as f64);
    let x0 = cx.floor() as usize;
    let y0 = cy.floor() as usize;
    let x1 = (x0 + 1).min(max_x);
    let y1 = (y0 + 1).min(max_y);
    let fx = cx - x0 as f64;
    let fy = cy - y0 as f64;

    let p00 = pixel(image_rgb, width, x0, y0);
    let p10 = pixel(image_rgb, width, x1, y0);
    let p01 = pixel(image_rgb, width, x0, y1);
    let p11 = pixel(image_rgb, width, x1, y1);

    let mix = |a: f64, b: f64, c: f64, d: f64| {
        let top = a * (1.0 - fx) + b * fx;
        let bottom = c * (1.0 - fx) + d * fx;
        top * (1.0 - fy) + bottom * fy
    };
    (
        mix(p00.0, p10.0, p01.0, p11.0),
        mix(p00.1, p10.1, p01.1, p11.1),
        mix(p00.2, p10.2, p01.2, p11.2),
    )
}

fn pixel(image_rgb: &[u8], width: usize, x: usize, y: usize) -> (f64, f64, f64) {
    let i = (y * width + x) * 3;
    (
        image_rgb[i] as f64,
        image_rgb[i + 1] as f64,
        image_rgb[i + 2] as f64,
    )
}

/// Cosine similarity of two embeddings.
pub(crate) fn cosine_similarity(a: &[f32], b: &[f32]) -> f32 {
    if a.is_empty() || a.len() != b.len() {
        return 0.0;
    }
    let mut dot = 0.0f32;
    let mut na = 0.0f32;
    let mut nb = 0.0f32;
    for i in 0..a.len() {
        dot += a[i] * b[i];
        na += a[i] * a[i];
        nb += b[i] * b[i];
    }
    if na <= 0.0 || nb <= 0.0 {
        return 0.0;
    }
    dot / (na.sqrt() * nb.sqrt())
}

/// Returns a unit-length copy of `values`.
pub(crate) fn l2_normalize(values: &[f32]) -> Vec<f32> {
    let mut sum = 0.0f32;
    for &v in values {
        sum += v * v;
    }
    let norm = sum.sqrt();
    if norm <= 1e-12 {
        return vec![0.0; values.len()];
    }
    values.iter().map(|&v| v / norm).collect()
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum FaceMatchOutcome {
    Match,
    Review,
    NoMatch,
}

/// Three-way decision from a cosine score and two thresholds.
/// `review_margin` is the band below `match_threshold` that still routes to
/// human review instead of a hard no-match.
pub(crate) fn decide_face_match(
    score: f32,
    match_threshold: f32,
    review_margin: f32,
) -> FaceMatchOutcome {
    if score >= match_threshold {
        FaceMatchOutcome::Match
    } else if score >= match_threshold - review_margin {
        FaceMatchOutcome::Review
    } else {
        FaceMatchOutcome::NoMatch
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn similarity_transform_maps_template_to_itself() {
        let t = estimate_similarity_transform(&ARC_FACE_TEMPLATE, &ARC_FACE_TEMPLATE).unwrap();
        assert!((t.a - 1.0).abs() < 1e-6);
        assert!(t.b.abs() < 1e-6);
        assert!(t.tx.abs() < 1e-6);
        assert!(t.ty.abs() < 1e-6);
        let p = FacePoint { x: 10.0, y: 20.0 };
        let q = t.apply(p);
        assert!((q.x - 10.0).abs() < 1e-6);
        assert!((q.y - 20.0).abs() < 1e-6);
        let back = t.invert(q);
        assert!((back.x - 10.0).abs() < 1e-6);
        assert!((back.y - 20.0).abs() < 1e-6);
    }

    #[test]
    fn alignment_returns_normalized_input() {
        let w = 240usize;
        let h = 240usize;
        let mut img = vec![0u8; w * h * 3];
        for i in 0..(w * h) {
            img[i * 3] = 120;
            img[i * 3 + 1] = 130;
            img[i * 3 + 2] = 140;
        }
        let landmarks: Vec<FacePoint> =
            ARC_FACE_TEMPLATE.iter().map(|p| FacePoint { x: p.x + 20.0, y: p.y + 30.0 }).collect();
        let input = align_face_to_input(&img, w, h, &landmarks, FACE_INPUT_SIZE).unwrap();
        assert_eq!(input.len(), FACE_INPUT_SIZE * FACE_INPUT_SIZE * 3);
        assert!((input[0] - (120.0 - 127.5) / 127.5).abs() < 0.02);
        assert!((input[1] - (130.0 - 127.5) / 127.5).abs() < 0.02);
        assert!((input[2] - (140.0 - 127.5) / 127.5).abs() < 0.02);
    }

    #[test]
    fn rejects_wrong_landmark_count() {
        let img = vec![0u8; 10 * 10 * 3];
        let landmarks = vec![FacePoint { x: 1.0, y: 1.0 }];
        assert!(align_face_to_input(&img, 10, 10, &landmarks, 112).is_err());
    }

    #[test]
    fn cosine_and_l2() {
        let a = l2_normalize(&[3.0f32, 4.0]);
        assert!((a[0] - 0.6).abs() < 1e-6);
        assert!((a[1] - 0.8).abs() < 1e-6);
        assert!((cosine_similarity(&a, &a) - 1.0).abs() < 1e-6);
        assert!((cosine_similarity(&[1.0, 0.0], &[0.0, 1.0]) - 0.0).abs() < 1e-6);
        assert!((cosine_similarity(&[1.0, 0.0], &[-1.0, 0.0]) + 1.0).abs() < 1e-6);
        let z = l2_normalize(&[0.0f32, 0.0]);
        assert_eq!(z, vec![0.0, 0.0]);
    }

    #[test]
    fn decide_thresholds() {
        assert_eq!(decide_face_match(0.5, 0.45, 0.05), FaceMatchOutcome::Match);
        assert_eq!(decide_face_match(0.42, 0.45, 0.05), FaceMatchOutcome::Review);
        assert_eq!(decide_face_match(0.30, 0.45, 0.05), FaceMatchOutcome::NoMatch);
    }
}

/// Runs AuraFace inference in Rust through tract-tflite and returns the
/// L2-normalised 512-d embedding. Synchronous; callers (the FRB API) are
/// responsible for offloading to a background thread.
pub(crate) fn compute_auraface_embedding_sync(
    model_path: &str,
    aligned_input: &[f32],
) -> Result<Vec<f32>, String> {
    use std::fs::File;
    use std::io::Read;
    use tract_tflite::prelude::*;

    if aligned_input.len() != FACE_INPUT_SIZE * FACE_INPUT_SIZE * 3 {
        return Err(format!(
            "Expected 112x112x3 values, got {}",
            aligned_input.len()
        ));
    }
    let mut file = File::open(model_path).map_err(|e| e.to_string())?;
    let mut buf = Vec::new();
    file.read_to_end(&mut buf).map_err(|e| e.to_string())?;
    let model = tract_tflite::tflite()
        .model_for_read(&mut &buf[..])
        .map_err(|e| e.to_string())?;
    let runnable = model.into_runnable().map_err(|e| e.to_string())?;
    let tensor = Tensor::from_shape(&[1, 112, 112, 3], aligned_input)
        .map_err(|e| e.to_string())?;
    let result = runnable
        .run(tvec![tensor.into()])
        .map_err(|e| e.to_string())?;
    let view = result[0]
        .to_plain_array_view::<f32>()
        .map_err(|e| e.to_string())?;
    let mut embedding: Vec<f32> = view.iter().copied().collect();
    embedding = l2_normalize(&embedding);
    if embedding.len() != FACE_EMBEDDING_LENGTH {
        return Err(format!(
            "Unexpected AuraFace output size: {}",
            embedding.len()
        ));
    }
    Ok(embedding)
}

#[cfg(test)]
mod inference_tests {
    use super::*;

    #[test]
    #[ignore]
    fn rust_inference_runs_on_real_model() {
        let input = vec![0.0f32; FACE_INPUT_SIZE * FACE_INPUT_SIZE * 3];
        let out = compute_auraface_embedding_sync("/tmp/model.tflite", &input);
        let v = out.expect("inference should succeed");
        assert_eq!(v.len(), FACE_EMBEDDING_LENGTH);
        assert!(v.iter().all(|x| x.is_finite()));
    }
}
