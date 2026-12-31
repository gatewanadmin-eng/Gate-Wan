//! Gate Wan core. Step 1: empty Tauri shell. Security logic is added in later steps.

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .run(tauri::generate_context!())
        .expect("error while running Gate Wan");
}
