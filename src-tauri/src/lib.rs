mod crypto;
mod db;
mod face;

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            crypto::generate_registration_bundle,
            db::save_registration_draft,
            db::load_registration_draft,
            face::face_models_present,
            face::face_models_dir,
            face::download_face_models,
            face::verify_face
        ])
        .run(tauri::generate_context!())
        .expect("error while running Gate Wan");
}