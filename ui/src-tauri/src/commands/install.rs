use serde_json::{json, Value};
use std::fs;
use std::path::{Component, Path};
use tauri::State;

#[cfg(windows)]
use std::os::windows::process::CommandExt;

use crate::engine::engine_command;
#[cfg(windows)]
use crate::engine::CREATE_NO_WINDOW;
use crate::ini::{safe_token, set_ini_options};
use crate::state::{config_path, AppState};
use crate::util::read_json;

fn normalize_install_dir(raw: &str) -> Result<String, String> {
    let trimmed = raw.trim().trim_matches('"');
    if trimmed.is_empty() {
        return Err("Choose an installation folder.".to_string());
    }
    if trimmed.chars().any(|ch| {
        ch.is_control() || matches!(ch, '<' | '>' | '"' | '|' | '?' | '*')
    }) {
        return Err(
            "The installation folder contains characters that are not allowed in a Windows path."
                .to_string(),
        );
    }
    let path = Path::new(trimmed);
    if !path.is_absolute() {
        return Err(
            "The installation folder must be an absolute path, for example C:\\Program Files\\Adobe."
                .to_string(),
        );
    }
    if path
        .components()
        .any(|part| matches!(part, Component::ParentDir))
    {
        return Err("The installation folder cannot contain '..' path segments.".to_string());
    }
    let mut result = trimmed.replace('/', "\\");
    while result.len() > 3 && result.ends_with('\\') {
        result.pop();
    }
    Ok(result)
}

#[tauri::command]
pub(crate) fn start_install(
    state: State<AppState>,
    sap: String,
    version: String,
    lang: String,
    install_dir: Option<String>,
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
    let install_dir = install_dir
        .as_deref()
        .map(normalize_install_dir)
        .transpose()?;
    fs::create_dir_all(&state.cache_dir)
        .map_err(|error| format!("Cannot create cache folder: {error}"))?;
    let status_path = state.cache_dir.join("install-status.json");
    let _ = fs::remove_file(&status_path);
    if let Some(dir) = &install_dir {
        let path = config_path(&engine);
        let text = fs::read_to_string(&path)
            .map_err(|error| format!("Could not read config.ini: {error}"))?;
        let updated = set_ini_options(&text, &[("InstallDir".to_string(), dir.clone())]);
        fs::write(&path, updated).map_err(|error| format!("Could not write config.ini: {error}"))?;
    }
    let mut command = engine_command(&engine);
    command
        .arg("-ui-install")
        .arg(&sap)
        .arg(&version)
        .arg(&lang)
        .arg(&status_path);
    if let Some(dir) = &install_dir {
        command.arg(dir);
    }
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

#[cfg(test)]
mod tests {
    use super::normalize_install_dir;

    #[test]
    fn install_dir_accepts_drive_and_unc_paths() {
        assert_eq!(
            normalize_install_dir(" D:/Adobe/Apps/ ").unwrap(),
            "D:\\Adobe\\Apps"
        );
        assert_eq!(normalize_install_dir("C:\\").unwrap(), "C:\\");
        assert_eq!(
            normalize_install_dir(r"\\server\share\Adobe\\").unwrap(),
            r"\\server\share\Adobe"
        );
    }

    #[test]
    fn install_dir_rejects_relative_traversal_and_invalid_input() {
        assert!(normalize_install_dir("").is_err());
        assert!(normalize_install_dir("Adobe\\Apps").is_err());
        assert!(normalize_install_dir("C:\\Adobe\\..\\Windows").is_err());
        assert!(normalize_install_dir("C:\\Adobe<bad>").is_err());
    }
}
