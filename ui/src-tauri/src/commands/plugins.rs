use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};
use tauri::State;

#[cfg(windows)]
use std::os::windows::process::CommandExt;

use crate::engine::{engine_command, run_cli};
#[cfg(windows)]
use crate::engine::CREATE_NO_WINDOW;
use crate::ini::safe_token;
use crate::state::AppState;
use crate::util::{read_json, short_text};

const PLUGIN_ACTIONS: [&str; 4] = ["download", "install", "patch", "restore"];

#[tauri::command]
pub(crate) fn plugins_status(state: State<AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    fs::create_dir_all(&state.cache_dir)
        .map_err(|error| format!("Cannot create the cache folder: {error}"))?;
    let out_path = state.cache_dir.join("plugins-status.json");
    let _ = fs::remove_file(&out_path);
    let output = run_cli(
        &engine,
        &[
            "-ui-plugins-list".to_string(),
            out_path.display().to_string(),
        ],
    )?;
    match read_json(&out_path) {
        Some(value) => Ok(value),
        None => Err(format!(
            "The Plugins status check did not return a result (exit code {:?}). {}",
            output.status.code(),
            short_text(&output)
        )),
    }
}

#[tauri::command]
pub(crate) fn start_plugins_action(
    state: State<AppState>,
    action: String,
    id: String,
    installer: Option<String>,
) -> Result<bool, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    if !PLUGIN_ACTIONS.contains(&action.as_str()) {
        return Err("Unknown Plugins action.".to_string());
    }
    if !safe_token(&id, "") {
        return Err("Invalid plugin id.".to_string());
    }
    if action != "install" && installer.as_deref().map(|v| !v.trim().is_empty()).unwrap_or(false) {
        return Err("This Plugins action does not take an installer.".to_string());
    }
    let installer_path: Option<PathBuf> = installer
        .map(|value| value.trim().to_string())
        .filter(|value| !value.is_empty())
        .map(PathBuf::from);
    if action == "install" {
        if let Some(path) = installer_path.as_deref() {
            if !Path::new(path).is_file() {
                return Err("The selected plugin installer was not found.".to_string());
            }
        }
    }
    fs::create_dir_all(&state.cache_dir)
        .map_err(|error| format!("Cannot create the cache folder: {error}"))?;
    let status_path = state.cache_dir.join("plugins-action.json");
    let _ = fs::remove_file(&status_path);

    let mut args: Vec<String> = vec![format!("-ui-plugins-{}", action), id.clone()];
    args.push(status_path.display().to_string());
    if action == "install" {
        if let Some(path) = installer_path.as_deref() {
            args.push(path.display().to_string());
        }
    }

    let mut command = engine_command(&engine);
    command.args(&args);
    #[cfg(windows)]
    command.creation_flags(CREATE_NO_WINDOW);
    let mut child = command
        .spawn()
        .map_err(|error| format!("Could not start the Plugins action: {error}"))?;
    let status_for_thread = status_path.clone();
    std::thread::spawn(move || {
        let exit_code = child.wait().ok().and_then(|status| status.code());
        let finished = read_json(&status_for_thread)
            .and_then(|value| value.get("done").and_then(Value::as_bool))
            .unwrap_or(false);
        if !finished {
            let message = format!(
                "The Plugins engine stopped unexpectedly (exit code {}).",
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
pub(crate) fn plugins_action_status(state: State<AppState>) -> Value {
    read_json(&state.cache_dir.join("plugins-action.json")).unwrap_or(Value::Null)
}
