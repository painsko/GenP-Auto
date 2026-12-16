use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;
use tauri::State;

#[cfg(windows)]
use std::os::windows::process::CommandExt;

use crate::engine::{engine_command, run_cli};
#[cfg(windows)]
use crate::engine::CREATE_NO_WINDOW;
use crate::ini::safe_token;
use crate::state::AppState;
use crate::util::{read_json, short_text};

const TOPAZ_ACTIONS: [&str; 5] = [
    "patch",
    "restore",
    "install",
    "download-install",
    "download-model",
];

#[tauri::command]
pub(crate) fn topaz_status(state: State<AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    fs::create_dir_all(&state.cache_dir)
        .map_err(|error| format!("Cannot create the cache folder: {error}"))?;
    let out_path = state.cache_dir.join("topaz-status.json");
    let _ = fs::remove_file(&out_path);
    let output = run_cli(
        &engine,
        &[
            "-ui-topaz-status".to_string(),
            out_path.display().to_string(),
        ],
    )?;
    match read_json(&out_path) {
        Some(value) => Ok(value),
        None => Err(format!(
            "The Topaz status check did not return a result (exit code {:?}). {}",
            output.status.code(),
            short_text(&output)
        )),
    }
}

#[tauri::command]
pub(crate) fn start_topaz_action(
    state: State<AppState>,
    action: String,
    product: String,
    installer: Option<String>,
    version: Option<String>,
    model: Option<String>,
) -> Result<bool, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    if !TOPAZ_ACTIONS.contains(&action.as_str()) {
        return Err("Unknown Topaz action.".to_string());
    }
    if !safe_token(&product, "") {
        return Err("Invalid Topaz product id.".to_string());
    }
    if !action_is_installer(&action) && installer.as_deref().map(|v| !v.trim().is_empty()).unwrap_or(false) {
        return Err("This Topaz action does not take an installer.".to_string());
    }
    if !action_is_installer(&action) && action != "download-install" {
        if version.as_deref().map(|v| !v.trim().is_empty()).unwrap_or(false) {
            return Err("This Topaz action does not take a version.".to_string());
        }
    }
    if action != "download-model" && model.as_deref().map(|v| !v.trim().is_empty()).unwrap_or(false) {
        return Err("This Topaz action does not take a model.".to_string());
    }
    fs::create_dir_all(&state.cache_dir)
        .map_err(|error| format!("Cannot create the cache folder: {error}"))?;
    let status_path = state.cache_dir.join("topaz-action.json");
    let _ = fs::remove_file(&status_path);

    let mut args: Vec<String> = vec![format!("-ui-topaz-{}", action), product.clone()];
    if action == "install" {
        let installer = installer
            .filter(|value| !value.trim().is_empty())
            .ok_or_else(|| "Choose a Topaz .msi installer first.".to_string())?;
        let path = PathBuf::from(&installer);
        if !path.is_file() {
            return Err("The selected Topaz installer was not found.".to_string());
        }
        args.push(installer);
    }
    if action == "download-install" {
        let version = version
            .filter(|value| !value.trim().is_empty())
            .ok_or_else(|| "Choose a Topaz version to download.".to_string())?;
        if !safe_token(&version, "._") {
            return Err("Invalid Topaz version.".to_string());
        }
        args.push(version);
    }
    if action == "download-model" {
        let model = model
            .filter(|value| !value.trim().is_empty())
            .ok_or_else(|| "Choose a Topaz model to download.".to_string())?;
        if !safe_token(&model, "") {
            return Err("Invalid Topaz model id.".to_string());
        }
        args.push(model);
    }
    args.push(status_path.display().to_string());

    let mut command = engine_command(&engine);
    command.args(&args);
    #[cfg(windows)]
    command.creation_flags(CREATE_NO_WINDOW);
    let mut child = command
        .spawn()
        .map_err(|error| format!("Could not start the Topaz action: {error}"))?;
    let status_for_thread = status_path.clone();
    std::thread::spawn(move || {
        let exit_code = child.wait().ok().and_then(|status| status.code());
        let finished = read_json(&status_for_thread)
            .and_then(|value| value.get("done").and_then(Value::as_bool))
            .unwrap_or(false);
        if !finished {
            let message = format!(
                "The Topaz engine stopped unexpectedly (exit code {}).",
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

fn action_is_installer(action: &str) -> bool {
    action == "install"
}

#[tauri::command]
pub(crate) fn topaz_action_status(state: State<AppState>) -> Value {
    read_json(&state.cache_dir.join("topaz-action.json")).unwrap_or(Value::Null)
}

#[tauri::command]
pub(crate) async fn pick_installer(title: Option<String>) -> Result<Option<String>, String> {
    tauri::async_runtime::spawn_blocking(move || {
        let mut dialog = rfd::FileDialog::new();
        let text = title.filter(|value| !value.trim().is_empty());
        if let Some(title) = text {
            dialog = dialog.set_title(title);
        }
        dialog = dialog.add_filter("Topaz installer", &["msi"]);
        Ok::<Option<String>, String>(dialog.pick_file().map(|file| file.display().to_string()))
    })
    .await
    .map_err(|error| format!("File picker failed: {error}"))?
}
