use serde_json::{json, Value};
use std::fs;
use tauri::State;

use crate::engine::{parse_manifest, run_cli, run_scan_like};
use crate::state::AppState;
use crate::util::{read_sidecar_error, short_text};

#[tauri::command]
pub(crate) async fn run_scan(state: State<'_, AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    tauri::async_runtime::spawn_blocking(move || run_scan_like(&engine, &cache_dir, false, None))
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
    tauri::async_runtime::spawn_blocking(move || run_scan_like(&engine, &cache_dir, true, None))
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
    tauri::async_runtime::spawn_blocking(move || {
        run_scan_like(&engine, &cache_dir, true, Some(&apps))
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
