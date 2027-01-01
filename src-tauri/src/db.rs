use rand::RngCore;
use rusqlite::{params, Connection};
use std::fs;
use std::path::{Path, PathBuf};
use std::time::{SystemTime, UNIX_EPOCH};
use tauri::{AppHandle, Manager};

fn key_path(dir: &Path) -> PathBuf {
    dir.join("registration.key")
}

fn db_path(dir: &Path) -> PathBuf {
    dir.join("registration.db")
}

fn load_or_create_key(dir: &Path) -> Result<String, String> {
    fs::create_dir_all(dir)
        .map_err(|error| format!("cannot create app data directory: {error}"))?;
    let path = key_path(dir);
    if path.exists() {
        let key = fs::read_to_string(&path)
            .map_err(|error| format!("cannot read database key: {error}"))?;
        let key = key.trim().to_string();
        if key.len() == 64 && key.chars().all(|ch| ch.is_ascii_hexdigit()) {
            return Ok(key);
        }
    }
    let mut bytes = [0u8; 32];
    rand::thread_rng().fill_bytes(&mut bytes);
    let key = bytes
        .iter()
        .map(|byte| format!("{byte:02x}"))
        .collect::<String>();
    fs::write(&path, &key).map_err(|error| format!("cannot write database key: {error}"))?;
    Ok(key)
}

fn open_database(dir: &Path) -> Result<Connection, String> {
    fs::create_dir_all(dir)
        .map_err(|error| format!("cannot create app data directory: {error}"))?;
    let path = db_path(dir);
    let key = load_or_create_key(dir)?;
    let connection =
        Connection::open(path).map_err(|error| format!("cannot open database: {error}"))?;
    connection
        .execute_batch(&format!("PRAGMA key = \"x'{key}'\";"))
        .map_err(|error| format!("cannot set database key: {error}"))?;
    connection
        .execute_batch(
            "CREATE TABLE IF NOT EXISTS registration_drafts (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                data TEXT NOT NULL,
                updated_at INTEGER NOT NULL
            );",
        )
        .map_err(|error| format!("cannot create draft table: {error}"))?;
    Ok(connection)
}

pub fn save_draft_to_dir(dir: &Path, draft: &str) -> Result<(), String> {
    let connection = open_database(dir)?;
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|value| value.as_secs() as i64)
        .unwrap_or(0);
    connection
        .execute(
            "INSERT INTO registration_drafts (id, data, updated_at)
             VALUES (1, ?1, ?2)
             ON CONFLICT(id) DO UPDATE SET data = excluded.data, updated_at = excluded.updated_at",
            params![draft, now],
        )
        .map_err(|error| format!("cannot save draft: {error}"))?;
    Ok(())
}

pub fn load_draft_from_dir(dir: &Path) -> Result<Option<String>, String> {
    let connection = open_database(dir)?;
    let mut statement = connection
        .prepare("SELECT data FROM registration_drafts WHERE id = 1")
        .map_err(|error| format!("cannot prepare draft query: {error}"))?;
    let mut rows = statement
        .query([])
        .map_err(|error| format!("cannot query draft: {error}"))?;
    if let Some(row) = rows
        .next()
        .map_err(|error| format!("cannot read draft: {error}"))?
    {
        let value: String = row
            .get(0)
            .map_err(|error| format!("cannot read draft value: {error}"))?;
        Ok(Some(value))
    } else {
        Ok(None)
    }
}

fn app_data_dir(app: &AppHandle) -> Result<PathBuf, String> {
    app.path()
        .app_data_dir()
        .map_err(|error| format!("cannot resolve app data directory: {error}"))
}

#[tauri::command]
pub fn save_registration_draft(app: AppHandle, draft: String) -> Result<(), String> {
    let dir = app_data_dir(&app)?;
    save_draft_to_dir(&dir, &draft)
}

#[tauri::command]
pub fn load_registration_draft(app: AppHandle) -> Result<Option<String>, String> {
    let dir = app_data_dir(&app)?;
    load_draft_from_dir(&dir)
}
