//! On-device face verification API exposed to Dart via flutter_rust_bridge.
//!
//! Wraps the pure-Rust primitives in `crate::face`. Model inference itself
//! still runs through the bundled TFLite runtime on the Dart side; these
//! functions cover alignment, similarity and the three-way decision.

use crate::face;

#[flutter_rust_bridge::frb]
#[derive(Debug, Clone, Copy)]
pub struct FacePoint {
    pub x: f64,
    pub y: f64,
}

impl From<face::FacePoint> for FacePoint {
    fn from(p: face::FacePoint) -> Self {
        FacePoint { x: p.x, y: p.y }
    }
}

impl From<FacePoint> for face::FacePoint {
    fn from(p: FacePoint) -> Self {
        face::FacePoint { x: p.x, y: p.y }
    }
}

#[flutter_rust_bridge::frb]
#[derive(Debug, Clone, Copy)]
pub struct SimilarityTransform {
    pub a: f64,
    pub b: f64,
    pub tx: f64,
    pub ty: f64,
}

impl From<face::SimilarityTransform> for SimilarityTransform {
    fn from(t: face::SimilarityTransform) -> Self {
        SimilarityTransform { a: t.a, b: t.b, tx: t.tx, ty: t.ty }
    }
}

#[flutter_rust_bridge::frb]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FaceMatchOutcome {
    Match,
    Review,
    NoMatch,
}

impl From<face::FaceMatchOutcome> for FaceMatchOutcome {
    fn from(o: face::FaceMatchOutcome) -> Self {
        match o {
            face::FaceMatchOutcome::Match => FaceMatchOutcome::Match,
            face::FaceMatchOutcome::Review => FaceMatchOutcome::Review,
            face::FaceMatchOutcome::NoMatch => FaceMatchOutcome::NoMatch,
        }
    }
}

#[flutter_rust_bridge::frb(sync)]
pub fn face_input_size() -> i32 {
    face::FACE_INPUT_SIZE as i32
}

#[flutter_rust_bridge::frb(sync)]
pub fn face_embedding_length() -> i32 {
    face::FACE_EMBEDDING_LENGTH as i32
}

#[flutter_rust_bridge::frb(sync)]
pub fn estimate_similarity_transform(
    source: Vec<FacePoint>,
    destination: Vec<FacePoint>,
) -> Option<SimilarityTransform> {
    let src: Vec<face::FacePoint> = source.into_iter().map(Into::into).collect();
    let dst: Vec<face::FacePoint> = destination.into_iter().map(Into::into).collect();
    face::estimate_similarity_transform(&src, &dst).map(Into::into)
}

#[flutter_rust_bridge::frb(sync)]
pub fn cosine_similarity(a: Vec<f32>, b: Vec<f32>) -> f32 {
    face::cosine_similarity(&a, &b)
}

#[flutter_rust_bridge::frb(sync)]
pub fn l2_normalize(values: Vec<f32>) -> Vec<f32> {
    face::l2_normalize(&values)
}

#[flutter_rust_bridge::frb(sync)]
pub fn decide_face_match(
    score: f32,
    match_threshold: f32,
    review_margin: f32,
) -> FaceMatchOutcome {
    face::decide_face_match(score, match_threshold, review_margin).into()
}

#[flutter_rust_bridge::frb(sync)]
pub fn align_face_to_input(
    image_rgb: Vec<u8>,
    width: i32,
    height: i32,
    landmarks: Vec<FacePoint>,
    size: i32,
) -> Result<Vec<f32>, String> {
    let lm: Vec<face::FacePoint> = landmarks.into_iter().map(Into::into).collect();
    face::align_face_to_input(&image_rgb, width as usize, height as usize, &lm, size as usize)
}

#[flutter_rust_bridge::frb]
pub async fn compute_auraface_embedding(
    model_path: String,
    aligned_input: Vec<f32>,
) -> Result<Vec<f32>, String> {
    crate::face::compute_auraface_embedding_sync(&model_path, &aligned_input)
}
