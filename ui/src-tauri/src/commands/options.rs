use serde_json::{json, Value};
use std::fs;
use tauri::State;

use crate::ini::{option_enabled, options_json, set_ini_options, OPTION_KEYS};
use crate::state::{config_path, AppState};

#[tauri::command]
pub(crate) fn read_options(state: State<AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let path = config_path(&engine);
    let text = fs::read_to_string(&path)
        .map_err(|error| format!("Could not read config.ini: {error}"))?;
    Ok(json!({
        "config_path": path.display().to_string(),
        "options": options_json(&text),
    }))
}

#[tauri::command]
pub(crate) fn write_options(state: State<AppState>, options: Value) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let Some(map) = options.as_object() else {
        return Err("Invalid options payload.".to_string());
    };
    let mut updates: Vec<(String, String)> = Vec::new();
    for key in OPTION_KEYS {
        if let Some(value) = map.get(key) {
            let enabled = value.as_bool().unwrap_or_else(|| {
                value
                    .as_str()
                    .map(|text| option_enabled(Some(text.to_string())))
                    .unwrap_or(false)
            });
            updates.push((key.to_string(), if enabled { "1" } else { "0" }.to_string()));
        }
    }
    if updates.is_empty() {
        return Err("No supported options were provided.".to_string());
    }
    let path = config_path(&engine);
    let text = fs::read_to_string(&path)
        .map_err(|error| format!("Could not read config.ini: {error}"))?;
    let updated = set_ini_options(&text, &updates);
    fs::write(&path, updated).map_err(|error| format!("Could not write config.ini: {error}"))?;
    Ok(json!({
        "config_path": path.display().to_string(),
        "options": options_json(&fs::read_to_string(&path).unwrap_or_default()),
    }))
}

#[tauri::command]
pub(crate) fn read_logs(state: State<AppState>) -> Value {
    let mut parts: Vec<String> = Vec::new();
    for (label, file) in [
        ("Scan / patch log", "scan.json.log"),
        ("Selected patch log", "patch-selected.json.log"),
        ("Install log", "install-status.json.log"),
    ] {
        let text = fs::read_to_string(state.cache_dir.join(file)).unwrap_or_default();
        if !text.trim().is_empty() {
            parts.push(format!("===== {label} =====\n{}", text.trim_end()));
        }
    }
    json!({ "text": parts.join("\n\n") })
}
