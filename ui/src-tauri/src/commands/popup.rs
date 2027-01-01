use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};
#[cfg(windows)]
use std::time::{Duration, Instant};
use tauri::State;

use crate::engine::run_cli;
use crate::state::AppState;
use crate::util::{read_json, short_text};

const POPUP_ACTIONS: [&str; 28] = [
    "hosts-update",
    "hosts-clean",
    "hosts-restore",
    "hosts-edit",
    "hosts-schedule-setup",
    "hosts-schedule-remove",
    "hosts-schedule-run",
    "hosts-set-url",
    "wintrust-on",
    "wintrust-off",
    "wintrust-reg-on",
    "wintrust-reg-off",
    "wintrust-trust-selected",
    "wintrust-untrust-selected",
    "wintrust-set-path",
    "proxy-setup",
    "proxy-start",
    "proxy-stop",
    "proxy-remove",
    "proxy-set-targeting",
    "firewall-create",
    "firewall-enable",
    "firewall-disable",
    "firewall-remove",
    "firewall-open",
    "ags-remove",
    "ags-dummy",
    "ags-restore",
];

#[cfg(windows)]
fn shell_execute_runas(engine: &Path, parameters: &str) -> Result<(), isize> {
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

    let operation = wide("runas");
    let file = wide(&engine.display().to_string());
    let params = wide(parameters);
    let directory_text = engine
        .parent()
        .map(|path| path.display().to_string())
        .unwrap_or_default();
    let directory = wide(&directory_text);
    let result = unsafe {
        ShellExecuteW(
            std::ptr::null_mut(),
            operation.as_ptr(),
            file.as_ptr(),
            params.as_ptr(),
            if directory_text.is_empty() {
                std::ptr::null()
            } else {
                directory.as_ptr()
            },
            0,
        )
    };
    let code = result as isize;
    if code == 0 || code <= 32 || code == 1223 {
        Err(code)
    } else {
        Ok(())
    }
}

fn run_popup_action(
    engine: &Path,
    cache_dir: &Path,
    action: &str,
    args: Option<&[String]>,
) -> Result<Value, String> {
    if action != "status" && action != "catalog" && !POPUP_ACTIONS.contains(&action) {
        return Err("Unknown pop-up action.".to_string());
    }
    fs::create_dir_all(cache_dir).map_err(|error| format!("Cannot create cache folder: {error}"))?;
    let out_path = cache_dir.join(format!("popup-{action}.json"));
    let log_path = cache_dir.join(format!("popup-{action}.json.log"));
    let args_path = cache_dir.join(format!("popup-{action}.args"));
    let _ = fs::remove_file(&out_path);
    let _ = fs::remove_file(&log_path);
    let _ = fs::remove_file(&args_path);
    if action == "status" || action == "catalog" {
        let output = run_cli(
            engine,
            &[
                "-ui-popup".to_string(),
                action.to_string(),
                out_path.display().to_string(),
            ],
        )?;
        return match read_json(&out_path) {
            Some(value) => Ok(value),
            None => Err(format!(
                "The engine did not return pop-up {action} data (exit code {:?}). {}",
                output.status.code(),
                short_text(&output)
            )),
        };
    }

    #[cfg(not(windows))]
    {
        let _ = engine;
        let _ = action;
        let _ = args;
        return Err("Pop-up fixes are only supported on Windows.".to_string());
    }

    #[cfg(windows)]
    {
        let mut has_args = false;
        if let Some(values) = args {
            let mut lines: Vec<String> = Vec::new();
            for value in values {
                let line = value
                    .replace('\r', " ")
                    .replace('\n', " ")
                    .trim()
                    .to_string();
                if !line.is_empty() {
                    lines.push(line);
                }
            }
            fs::write(&args_path, lines.join("\n"))
                .map_err(|error| format!("Cannot write pop-up action arguments: {error}"))?;
            has_args = true;
        }
        let mut parameters = format!("-ui-popup {action} \"{}\"", out_path.display());
        if has_args {
            parameters.push_str(&format!(" \"{}\"", args_path.display()));
        }
        shell_execute_runas(engine, &parameters).map_err(|code| {
            if code == 5 || code == 1223 {
                "Administrator approval was cancelled or denied.".to_string()
            } else {
                format!("Windows could not start the elevated engine (code {code}).")
            }
        })?;
        let timeout_secs = if action == "hosts-edit" { 330 } else { 180 };
        let deadline = Instant::now() + Duration::from_secs(timeout_secs);
        loop {
            if let Some(value) = read_json(&out_path) {
                return Ok(value);
            }
            if Instant::now() >= deadline {
                return Err(
                    "Timed out waiting for the elevated engine to finish the pop-up fix. Check the engine log or try again."
                        .to_string(),
                );
            }
            std::thread::sleep(Duration::from_millis(200));
        }
    }
}

#[tauri::command]
pub(crate) async fn popup_action(
    state: State<'_, AppState>,
    action: String,
    args: Option<Vec<String>>,
) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    let action = action.trim().to_lowercase();
    tauri::async_runtime::spawn_blocking(move || {
        run_popup_action(&engine, &cache_dir, &action, args.as_deref())
    })
    .await
    .map_err(|error| format!("Pop-up task failed: {error}"))?
}

#[tauri::command]
pub(crate) fn read_proxy_log() -> Result<Value, String> {
    let base = std::env::var_os("ProgramData")
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from(r"C:\ProgramData"));
    let path = base.join("GenP").join("mitmproxy").join("mitmdump.log");
    let text = fs::read(&path)
        .map(|bytes| String::from_utf8_lossy(&bytes).to_string())
        .unwrap_or_default();
    let total = text.chars().count();
    let tail: String = if total > 14000 {
        text.chars().skip(total - 14000).collect()
    } else {
        text
    };
    Ok(json!({
        "path": path.display().to_string(),
        "text": tail,
    }))
}
