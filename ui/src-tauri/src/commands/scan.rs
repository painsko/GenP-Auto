use serde_json::{json, Value};
use std::fs;
use tauri::State;

use crate::engine::{parse_manifest, run_cli, run_scan_like};
use crate::state::{stored_scan_folder, AppState, SCAN_FOLDER_FILE};
use crate::util::{read_sidecar_error, short_text};

#[tauri::command]
pub(crate) fn read_scan_folder(state: State<AppState>) -> Value {
    let path = stored_scan_folder(&state.settings_dir);
    json!({
        "path": path.map(|folder| folder.display().to_string()),
    })
}

#[tauri::command]
pub(crate) fn set_scan_folder(
    state: State<AppState>,
    path: Option<String>,
) -> Result<Value, String> {
    let file = state.settings_dir.join(SCAN_FOLDER_FILE);
    let cleaned = path
        .map(|value| value.trim().to_string())
        .filter(|value| !value.is_empty());
    match cleaned {
        Some(text) => {
            let folder = std::path::PathBuf::from(&text);
            if !folder.is_dir() {
                return Err(format!("Folder not found: {text}"));
            }
            fs::create_dir_all(&state.settings_dir)
                .map_err(|error| format!("Could not create settings folder: {error}"))?;
            fs::write(&file, format!("{}\n", folder.display()))
                .map_err(|error| format!("Could not save apps folder: {error}"))?;
            Ok(json!({ "path": folder.display().to_string() }))
        }
        None => {
            match fs::remove_file(&file) {
                Ok(()) => {}
                Err(error) if error.kind() == std::io::ErrorKind::NotFound => {}
                Err(error) => return Err(format!("Could not reset apps folder: {error}")),
            }
            Ok(json!({ "path": Value::Null }))
        }
    }
}

#[tauri::command]
pub(crate) async fn run_scan(state: State<'_, AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    let apps_root = stored_scan_folder(&state.settings_dir);
    tauri::async_runtime::spawn_blocking(move || {
        run_scan_like(&engine, &cache_dir, false, None, apps_root.as_deref())
    })
    .await
    .map_err(|error| format!("Scan task failed: {error}"))?
}

#[tauri::command]
pub(crate) async fn run_patch(state: State<'_, AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    let apps_root = stored_scan_folder(&state.settings_dir);
    tauri::async_runtime::spawn_blocking(move || {
        run_scan_like(&engine, &cache_dir, true, None, apps_root.as_deref())
    })
    .await
    .map_err(|error| format!("Patch task failed: {error}"))?
}

#[tauri::command]
pub(crate) async fn run_patch_selected(
    state: State<'_, AppState>,
    apps: Vec<String>,
) -> Result<Value, String> {
    if apps.is_empty() {
        return Err("Select at least one app to patch.".to_string());
    }
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    let apps_root = stored_scan_folder(&state.settings_dir);
    tauri::async_runtime::spawn_blocking(move || {
        run_scan_like(&engine, &cache_dir, true, Some(&apps), apps_root.as_deref())
    })
    .await
    .map_err(|error| format!("Patch task failed: {error}"))?
}

#[tauri::command]
pub(crate) async fn fetch_manifest(state: State<'_, AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    tauri::async_runtime::spawn_blocking(move || {
        fs::create_dir_all(&cache_dir)
            .map_err(|error| format!("Cannot create cache folder: {error}"))?;
        let path = cache_dir.join("apps.tsv");
        let _ = fs::remove_file(&path);
        let mut error_path = path.as_os_str().to_os_string();
        error_path.push(".error");
        let _ = fs::remove_file(&error_path);
        let output = run_cli(
            &engine,
            &[
                "-manifestfetch".to_string(),
                path.display().to_string(),
            ],
        )?;
        let text = fs::read_to_string(&path).map_err(|_| {
            let sidecar = read_sidecar_error(&path);
            let detail = if sidecar.is_empty() {
                short_text(&output)
            } else {
                sidecar
            };
            let detail = if detail.is_empty() {
                String::new()
            } else {
                format!(" {detail}")
            };
            format!(
                "The Adobe app list could not be loaded (exit code {:?}).{}",
                output.status.code(),
                detail
            )
        })?;
        let apps = parse_manifest(&text);
        if apps.is_empty() {
            return Err("The Adobe app list was empty.".to_string());
        }
        Ok(json!({ "apps": apps }))
    })
    .await
    .map_err(|error| format!("Manifest task failed: {error}"))?
}
