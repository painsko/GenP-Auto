use serde_json::{json, Value};
use std::fs;
use tauri::State;

#[cfg(windows)]
use std::os::windows::process::CommandExt;

use crate::engine::engine_command;
#[cfg(windows)]
use crate::engine::CREATE_NO_WINDOW;
use crate::ini::safe_token;
use crate::state::AppState;
use crate::util::read_json;

#[tauri::command]
pub(crate) fn start_install(
    state: State<AppState>,
    sap: String,
    version: String,
    lang: String,
) -> Result<bool, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    if !safe_token(&sap, "") {
        return Err("Invalid app code.".to_string());
    }
    if !safe_token(&version, ".") {
        return Err("Invalid version.".to_string());
    }
    if !safe_token(&lang, "") {
        return Err("Invalid language.".to_string());
    }
    fs::create_dir_all(&state.cache_dir)
        .map_err(|error| format!("Cannot create cache folder: {error}"))?;
    let status_path = state.cache_dir.join("install-status.json");
    let _ = fs::remove_file(&status_path);
    let mut command = engine_command(&engine);
    command
        .arg("-ui-install")
        .arg(&sap)
        .arg(&version)
        .arg(&lang)
        .arg(&status_path);
    #[cfg(windows)]
    command.creation_flags(CREATE_NO_WINDOW);
    let mut child = command
        .spawn()
        .map_err(|error| format!("Could not start the installation: {error}"))?;
    let status_for_thread = status_path.clone();
    std::thread::spawn(move || {
        let exit_code = child.wait().ok().and_then(|status| status.code());
        let finished = read_json(&status_for_thread)
            .and_then(|value| value.get("done").and_then(|done| done.as_bool()))
            .unwrap_or(false);
        if !finished {
            let message = format!(
                "The engine stopped unexpectedly (exit code {}).",
                exit_code
                    .map(|code| code.to_string())
                    .unwrap_or_else(|| "?".to_string())
            );
            let payload = json!({
                "done": true,
                "ok": false,
                "phase": "STOPPED",
                "message": message,
                "detail": message,
            });
            let _ = fs::write(&status_for_thread, payload.to_string());
        }
    });
    Ok(true)
}

#[tauri::command]
pub(crate) fn install_status(state: State<AppState>) -> Value {
    read_json(&state.cache_dir.join("install-status.json")).unwrap_or(Value::Null)
}
