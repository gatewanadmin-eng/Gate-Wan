mod crypto;
mod db;
mod face;

#[tauri::command]
fn save_text_file(path: String, content: String) -> Result<(), String> {
    std::fs::write(&path, content).map_err(|e| e.to_string())
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .invoke_handler(tauri::generate_handler![
            crypto::generate_registration_bundle,
            db::save_registration_draft,
            db::load_registration_draft,
            face::face_models_present,
            face::face_models_dir,
            face::face_models_list,
            face::download_face_models,
            face::verify_face,
            save_text_file
        ])
        .run(tauri::generate_context!())
        .expect("error while running Gate Wan");
}
