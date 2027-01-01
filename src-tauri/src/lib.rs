mod crypto;
mod db;
mod face;

use std::io::Write;
use tauri_plugin_fs::{FilePath, FsExt, OpenOptions};

#[tauri::command]
fn save_text_file(app: tauri::AppHandle, path: String, content: String) -> Result<(), String> {
    if path.starts_with("content://") {
        // Android's save dialog returns a content:// URI. The fs plugin can
        // open it through the app's content resolver.
        let file_path: FilePath = path
            .parse()
            .map_err(|_| "invalid file path".to_string())?;
        let mut opts = OpenOptions::new();
        opts.write(true).truncate(true).create(true);
        let mut file = app
            .fs()
            .open(file_path, opts)
            .map_err(|e| e.to_string())?;
        file.write_all(content.as_bytes())
            .map_err(|e| e.to_string())?;
        file.flush().map_err(|e| e.to_string())?;
        Ok(())
    } else {
        std::fs::write(&path, content).map_err(|e| e.to_string())
    }
}

#[tauri::command]
fn open_location_settings(app: tauri::AppHandle) -> Result<(), String> {
    tauri_plugin_location_settings::open(&app)
}

#[tauri::command]
fn get_current_location(app: tauri::AppHandle) -> Result<serde_json::Value, String> {
    tauri_plugin_location_settings::get_location(&app)
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_fs::init())
        .plugin(tauri_plugin_geolocation::init())
        .plugin(tauri_plugin_location_settings::init())
        .invoke_handler(tauri::generate_handler![
            crypto::generate_registration_bundle,
            db::save_registration_draft,
            db::load_registration_draft,
            face::face_models_present,
            face::face_models_dir,
            face::face_models_list,
            face::download_face_models,
            face::verify_face,
            save_text_file,
            open_location_settings,
            get_current_location
        ])
        .run(tauri::generate_context!())
        .expect("error while running Gate Wan");
}
