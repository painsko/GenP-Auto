#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};
use std::time::UNIX_EPOCH;
use tauri::{Manager, State};

#[cfg(windows)]
use std::os::windows::process::CommandExt;
#[cfg(windows)]
const CREATE_NO_WINDOW: u32 = 0x0800_0000;

struct AppState {
    engine: Option<PathBuf>,
    cache_dir: PathBuf,
}

fn find_engine(app: &tauri::AppHandle) -> Option<PathBuf> {
    let mut candidates: Vec<PathBuf> = Vec::new();
    if let Ok(value) = std::env::var("GENP_ENGINE") {
        if !value.trim().is_empty() {
            candidates.push(PathBuf::from(value));
        }
    }
    if let Ok(exe) = std::env::current_exe() {
        if let Some(dir) = exe.parent() {
            candidates.push(dir.join("GenP-Auto.exe"));
            candidates.push(dir.join("engine").join("GenP-Auto.exe"));
        }
    }
    candidates.push(
        PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("engine")
            .join("GenP-Auto.exe"),
    );
    candidates.push(
        PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("..")
            .join("..")
            .join("GenP-Auto")
            .join("GenP-Auto.exe"),
    );
    if let Ok(resource_dir) = app.path().resource_dir() {
        candidates.push(resource_dir.join("engine").join("GenP-Auto.exe"));
        candidates.push(resource_dir.join("GenP-Auto.exe"));
    }
    // Development fallbacks. Release builds use the bundled engine path above.
    candidates.push(PathBuf::from(
        r"F:\Projekte\Apps\AfterEffectsTry-main\work\GenP-clitest\GenP-clitest.exe",
    ));
    candidates.push(PathBuf::from(
        r"F:\Projekte\Apps\AfterEffectsTry-main\GenP-Auto\GenP-Auto.exe",
    ));
    candidates.push(PathBuf::from(
        r"F:\Projekte\Apps\AfterEffectsTry\work\GenP-clitest\GenP-clitest.exe",
    ));
    candidates.into_iter().find(|candidate| candidate.is_file())
}

fn engine_command(engine: &Path) -> Command {
    let mut command = Command::new(engine);
    if let Some(dir) = engine.parent() {
        command.current_dir(dir);
    }
    command
}

fn run_cli(engine: &Path, args: &[String]) -> Result<Output, String> {
    let mut command = engine_command(engine);
    command.args(args);
    #[cfg(windows)]
    command.creation_flags(CREATE_NO_WINDOW);
    command
        .output()
        .map_err(|error| format!("Could not start the GenP engine: {error}"))
}

fn short_text(output: &Output) -> String {
    let mut text = String::new();
    if !output.stdout.is_empty() {
        text.push_str(&String::from_utf8_lossy(&output.stdout));
    }
    if !output.stderr.is_empty() {
        if !text.is_empty() {
            text.push(' ');
        }
        text.push_str(&String::from_utf8_lossy(&output.stderr));
    }
    text.trim().chars().take(500).collect()
}

fn read_json(path: &Path) -> Option<Value> {
    let text = fs::read_to_string(path).ok()?;
    serde_json::from_str::<Value>(&text).ok()
}

fn file_mtime_ms(path: &Path) -> Option<u64> {
    let modified = fs::metadata(path).ok()?.modified().ok()?;
    modified
        .duration_since(UNIX_EPOCH)
        .ok()
        .map(|duration| duration.as_millis() as u64)
}

fn run_scan_like(engine: &Path, cache_dir: &Path, patch: bool) -> Result<Value, String> {
    fs::create_dir_all(cache_dir).map_err(|error| format!("Cannot create cache folder: {error}"))?;
    let output_path = cache_dir.join("scan.json");
    let _ = fs::remove_file(&output_path);
    let flag = if patch { "-clara-patch" } else { "-clara-scan" };
    let output = run_cli(
        engine,
        &[flag.to_string(), output_path.display().to_string()],
    )?;
    match read_json(&output_path) {
        Some(mut value) => {
            if let Some(object) = value.as_object_mut() {
                object.insert("exit_code".to_string(), json!(output.status.code()));
            }
            Ok(value)
        }
        None => Err(format!(
            "The engine did not return a result (exit code {:?}). {}",
            output.status.code(),
            short_text(&output)
        )),
    }
}

fn parse_manifest(text: &str) -> Vec<Value> {
    text.lines()
        .filter_map(|line| {
            let parts: Vec<&str> = line.split('\t').collect();
            if parts.len() < 3 {
                return None;
            }
            let versions: Vec<&str> = parts[2]
                .split(',')
                .map(|value| value.trim())
                .filter(|value| !value.is_empty())
                .collect();
            Some(json!({
                "sap": parts[0].trim(),
                "name": parts[1].trim(),
                "versions": versions,
            }))
        })
        .collect()
}

fn safe_token(value: &str, extra: &str) -> bool {
    !value.is_empty()
        && value
            .chars()
            .all(|ch| ch.is_ascii_alphanumeric() || ch == '_' || ch == '-' || extra.contains(ch))
}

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

#[cfg(not(windows))]
fn system_language() -> String {
    "en_US".to_string()
}

#[tauri::command]
fn bootstrap(state: State<AppState>) -> Value {
    let scan_path = state.cache_dir.join("scan.json");
    let cached_scan = read_json(&scan_path);
    json!({
        "engine_found": state.engine.is_some(),
        "engine_path": state.engine.as_ref().map(|path| path.display().to_string()),
        "cache_dir": state.cache_dir.display().to_string(),
        "cached_scan": cached_scan,
        "scan_mtime": file_mtime_ms(&scan_path),
        "system_language": system_language(),
    })
}

#[tauri::command]
async fn run_scan(state: State<'_, AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    tauri::async_runtime::spawn_blocking(move || run_scan_like(&engine, &cache_dir, false))
        .await
        .map_err(|error| format!("Scan task failed: {error}"))?
}

#[tauri::command]
async fn run_patch(state: State<'_, AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    tauri::async_runtime::spawn_blocking(move || run_scan_like(&engine, &cache_dir, true))
        .await
        .map_err(|error| format!("Patch task failed: {error}"))?
}

#[tauri::command]
async fn fetch_manifest(state: State<'_, AppState>) -> Result<Value, String> {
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
        let output = run_cli(
            &engine,
            &[
                "-manifestfetch".to_string(),
                path.display().to_string(),
            ],
        )?;
        let text = fs::read_to_string(&path).map_err(|_| {
            format!(
                "The Adobe app list could not be loaded (exit code {:?}). {}",
                output.status.code(),
                short_text(&output)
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

#[tauri::command]
fn start_install(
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
        .arg("-clara-install")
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
fn install_status(state: State<AppState>) -> Value {
    read_json(&state.cache_dir.join("install-status.json")).unwrap_or(Value::Null)
}

#[tauri::command]
fn open_classic(state: State<AppState>) -> Result<(), String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let mut command = engine_command(&engine);
    command
        .spawn()
        .map(|_| ())
        .map_err(|error| format!("Could not open the classic window: {error}"))
}

#[tauri::command]
fn open_downloads(state: State<AppState>) -> Result<(), String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let downloads = engine
        .parent()
        .map(|dir| dir.join("Adobe Downloads"))
        .unwrap_or_else(|| PathBuf::from("Adobe Downloads"));
    let _ = fs::create_dir_all(&downloads);
    Command::new("explorer.exe")
        .arg(&downloads)
        .spawn()
        .map(|_| ())
        .map_err(|error| format!("Could not open the downloads folder: {error}"))
}

fn main() {
    tauri::Builder::default()
        .setup(|app| {
            let cache_dir = app
                .path()
                .app_cache_dir()
                .unwrap_or_else(|_| std::env::temp_dir().join("genp-clara"));
            let _ = fs::create_dir_all(&cache_dir);
            let engine = find_engine(app.handle());
            app.manage(AppState { engine, cache_dir });
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            bootstrap,
            run_scan,
            run_patch,
            fetch_manifest,
            start_install,
            install_status,
            open_classic,
            open_downloads
        ])
        .run(tauri::generate_context!())
        .expect("error while running the GenP-Auto Clara UI");
}
