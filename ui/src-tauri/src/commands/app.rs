use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;
use std::process::Command;
use tauri::State;

use crate::engine::engine_command;
use crate::ini::{configured_install_dir, ini_get, DEFAULT_INSTALL_DIR};
use crate::state::{config_path, read_ui_logs, AppState, PLATFORM};
use crate::util::{file_mtime_ms, read_json};

#[cfg(windows)]
fn system_language() -> String {
    #[link(name = "kernel32")]
    extern "system" {
        fn GetUserDefaultLocaleName(lpLocaleName: *mut u16, cchLocaleName: i32) -> i32;
    }

    let mut buffer = [0u16; 128];
    let length = unsafe { GetUserDefaultLocaleName(buffer.as_mut_ptr(), buffer.len() as i32) };
    if length > 0 {
        let name = String::from_utf16_lossy(&buffer[..(length as usize).saturating_sub(1)]);
        return name.replace('-', "_");
    }
    "en_US".to_string()
}

#[cfg(target_os = "macos")]
fn system_language() -> String {
    // AppleLocale uses the same form as Adobe language ids, for example de_DE.
    let output = Command::new("defaults")
        .args(["read", "-g", "AppleLocale"])
        .output();
    if let Ok(output) = output {
        let raw = String::from_utf8_lossy(&output.stdout).trim().replace('-', "_");
        if raw.len() >= 5 && raw.contains('_') {
            return raw;
        }
    }
    "en_US".to_string()
}

#[cfg(not(any(windows, target_os = "macos")))]
fn system_language() -> String {
    "en_US".to_string()
}

#[tauri::command]
pub(crate) fn bootstrap(state: State<AppState>) -> Value {
    let scan_path = state.cache_dir.join("scan.json");
    let cached_scan = read_json(&scan_path).filter(|value| {
        value.get("done").and_then(Value::as_bool) == Some(true) && value.get("files").is_some()
    });
    let config_text = state
        .engine
        .as_ref()
        .and_then(|engine| fs::read_to_string(config_path(engine)).ok());
    let config_version = config_text
        .as_ref()
        .and_then(|text| ini_get(text, "Info", "ConfigVer"));
    let check_for_updates = config_text
        .as_ref()
        .map(|text| {
            ini_get(text, "Options", "CheckForUpdates")
                .map(|value| value.trim() == "1")
                .unwrap_or(true)
        })
        .unwrap_or(false);
    let install_dir = config_text
        .as_deref()
        .map(configured_install_dir)
        .unwrap_or_else(|| DEFAULT_INSTALL_DIR.to_string());
    json!({
        "engine_found": state.engine.is_some(),
        "engine_path": state.engine.as_ref().map(|path| path.display().to_string()),
        "platform": PLATFORM,
        "cache_dir": state.cache_dir.display().to_string(),
        "cached_scan": cached_scan,
        "scan_mtime": file_mtime_ms(&scan_path),
        "system_language": system_language(),
        "config_version": config_version,
        "check_for_updates": check_for_updates,
        "install_dir": install_dir,
    })
}

#[tauri::command]
pub(crate) fn open_classic(state: State<AppState>, tab: Option<String>) -> Result<(), String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let ui_log = if tab.as_deref() == Some("log") {
        let combined = read_ui_logs(&state.cache_dir);
        if combined.trim().is_empty() {
            None
        } else {
            let path = state.cache_dir.join("ui-full-log.txt");
            fs::write(&path, &combined)
                .map_err(|error| format!("Could not prepare the full log: {error}"))?;
            Some(path)
        }
    } else {
        None
    };
    let mut command = engine_command(&engine);
    if let Some(tab) = tab {
        let allowed = [
            "main",
            "patch",
            "downloads",
            "install",
            "options",
            "wintrust",
            "hosts",
            "proxy",
            "firewall",
            "ags",
            "log",
        ];
        if allowed.contains(&tab.as_str()) {
            command.arg("-tab").arg(tab);
        }
    }
    if let Some(path) = ui_log {
        command
            .arg("-uilog")
            .arg(path.display().to_string());
    }
    command.arg("-nosplash");
    command
        .spawn()
        .map(|_| ())
        .map_err(|error| format!("Could not open the classic window: {error}"))
}

#[tauri::command]
pub(crate) fn open_downloads(state: State<AppState>) -> Result<(), String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let downloads = engine
        .parent()
        .map(|dir| dir.join("Adobe Downloads"))
        .unwrap_or_else(|| PathBuf::from("Adobe Downloads"));
    let _ = fs::create_dir_all(&downloads);
    #[cfg(windows)]
    let mut opener = {
        let mut command = Command::new("explorer.exe");
        command.arg(&downloads);
        command
    };
    // macOS opens Finder via `open`; other Unix systems use xdg-open.
    #[cfg(target_os = "macos")]
    let mut opener = {
        let mut command = Command::new("open");
        command.arg(&downloads);
        command
    };
    #[cfg(not(any(windows, target_os = "macos")))]
    let mut opener = {
        let mut command = Command::new("xdg-open");
        command.arg(&downloads);
        command
    };
    opener
        .spawn()
        .map(|_| ())
        .map_err(|error| format!("Could not open the downloads folder: {error}"))
}

#[tauri::command]
pub(crate) fn set_theme(window: tauri::WebviewWindow, theme: String) -> Result<(), String> {
    let value = match theme.as_str() {
        "dark" => Some(tauri::Theme::Dark),
        "light" => Some(tauri::Theme::Light),
        _ => None,
    };
    window
        .set_theme(value)
        .map_err(|error| format!("Could not switch the window theme: {error}"))
}

#[cfg(windows)]
fn open_external_url(url: &str) -> Result<(), String> {
    use std::ffi::{c_void, OsStr};
    use std::os::windows::ffi::OsStrExt;

    #[link(name = "shell32")]
    extern "system" {
        fn ShellExecuteW(
            hwnd: *mut c_void,
            operation: *const u16,
            file: *const u16,
            parameters: *const u16,
            directory: *const u16,
            show_cmd: i32,
        ) -> *mut c_void;
    }

    fn wide(text: &str) -> Vec<u16> {
        OsStr::new(text)
            .encode_wide()
            .chain(std::iter::once(0))
            .collect()
    }

    let operation = wide("open");
    let file = wide(url);
    let result = unsafe {
        ShellExecuteW(
            std::ptr::null_mut(),
            operation.as_ptr(),
            file.as_ptr(),
            std::ptr::null(),
            std::ptr::null(),
            1,
        )
    };
    if (result as isize) <= 32 {
        return Err("Windows could not open the link.".to_string());
    }
    Ok(())
}

#[tauri::command]
pub(crate) fn open_external(url: String) -> Result<(), String> {
    if !url.starts_with("https://")
        || url.len() > 2048
        || url
            .chars()
            .any(|ch| ch.is_whitespace() || ch == '"' || ch == '\'')
    {
        return Err("Only https links can be opened.".to_string());
    }
    #[cfg(windows)]
    {
        open_external_url(&url)
    }
    #[cfg(target_os = "macos")]
    {
        Command::new("open")
            .arg(&url)
            .spawn()
            .map(|_| ())
            .map_err(|error| format!("Could not open the link: {error}"))
    }
    #[cfg(not(any(windows, target_os = "macos")))]
    {
        let _ = url;
        Err("Opening links is only supported on Windows and macOS.".to_string())
    }
}

#[tauri::command]
pub(crate) async fn pick_folder(
    title: Option<String>,
    start: Option<String>,
) -> Result<Option<String>, String> {
    tauri::async_runtime::spawn_blocking(move || {
        let mut dialog = rfd::FileDialog::new();
        if let Some(title) = title {
            if !title.trim().is_empty() {
                dialog = dialog.set_title(title);
            }
        }
        if let Some(start) = start {
            let path = PathBuf::from(start);
            if path.is_dir() {
                dialog = dialog.set_directory(path);
            }
        }
        Ok::<Option<String>, String>(dialog
            .pick_folder()
            .map(|folder| folder.display().to_string()))
    })
    .await
    .map_err(|error| format!("Folder picker failed: {error}"))?
}
