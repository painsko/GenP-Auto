#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};
use std::time::{Duration, Instant, UNIX_EPOCH};
use tauri::{Manager, State};

#[cfg(windows)]
use std::os::windows::process::CommandExt;
#[cfg(windows)]
const CREATE_NO_WINDOW: u32 = 0x0800_0000;

struct AppState {
    engine: Option<PathBuf>,
    cache_dir: PathBuf,
}

fn is_current_exe(path: &Path) -> bool {
    match (
        fs::canonicalize(path),
        std::env::current_exe().and_then(|current| fs::canonicalize(current)),
    ) {
        (Ok(candidate), Ok(current)) => candidate == current,
        _ => false,
    }
}

fn find_engine(app: &tauri::AppHandle) -> Option<PathBuf> {
    let mut candidates: Vec<PathBuf> = Vec::new();
    if let Ok(value) = std::env::var("GENP_ENGINE") {
        if !value.trim().is_empty() {
            candidates.push(PathBuf::from(value));
        }
    }
    // Release layout: GenP-Auto.exe (this UI) and GenP-Auto-engine.exe (AutoIt
    // engine + classic window) live in the same folder. The nested engine/
    // folder remains supported for older bundles and development layouts.
    if let Ok(exe) = std::env::current_exe() {
        if let Some(dir) = exe.parent() {
            candidates.push(dir.join("GenP-Auto-engine.exe"));
            candidates.push(dir.join("engine").join("GenP-Auto-engine.exe"));
            candidates.push(dir.join("engine").join("GenP-Auto.exe"));
        }
    }
    let manifest_dir = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    candidates.push(manifest_dir.join("engine").join("GenP-Auto-engine.exe"));
    candidates.push(manifest_dir.join("engine").join("GenP-Auto.exe"));
    candidates.push(
        manifest_dir
            .join("..")
            .join("..")
            .join("GenP-Auto")
            .join("GenP-Auto-engine.exe"),
    );
    if let Ok(resource_dir) = app.path().resource_dir() {
        candidates.push(resource_dir.join("engine").join("GenP-Auto-engine.exe"));
        candidates.push(resource_dir.join("GenP-Auto-engine.exe"));
        candidates.push(resource_dir.join("engine").join("GenP-Auto.exe"));
    }
    candidates
        .into_iter()
        .find(|candidate| candidate.is_file() && !is_current_exe(candidate))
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

fn run_scan_like(
    engine: &Path,
    cache_dir: &Path,
    patch: bool,
    selected_apps: Option<&[String]>,
) -> Result<Value, String> {
    fs::create_dir_all(cache_dir).map_err(|error| format!("Cannot create cache folder: {error}"))?;
    let output_path = if patch && selected_apps.is_some() {
        cache_dir.join("patch-selected.json")
    } else {
        cache_dir.join("scan.json")
    };
    let _ = fs::remove_file(&output_path);
    let flag = if patch { "-clara-patch" } else { "-clara-scan" };
    let mut args = vec![flag.to_string(), output_path.display().to_string()];
    if let Some(apps) = selected_apps {
        args.extend(apps.iter().cloned());
    }
    let output = run_cli(engine, &args)?;
    match read_json(&output_path) {
        Some(mut value) => {
            let complete = value.get("done").and_then(Value::as_bool) == Some(true)
                && value.get("files").is_some();
            if !complete {
                return Err(format!(
                    "The engine stopped before the scan/patch finished (exit code {:?}).",
                    output.status.code()
                ));
            }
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

const OPTION_KEYS: [&str; 9] = [
    "FindACC",
    "OnlyDefaultFolders",
    "ShowBetaApps",
    "EnableGood1",
    "ClearLicenseCaches",
    "NGLFirewall",
    "ShowLaunchBar",
    "CheckForUpdates",
    "DeleteSourcesAfterInstall",
];

fn ini_section_lines<'a>(text: &'a str, section: &str) -> Vec<&'a str> {
    let mut result = Vec::new();
    let mut in_section = false;
    for line in text.lines() {
        let trimmed = line.trim();
        if trimmed.starts_with('[') && trimmed.ends_with(']') {
            in_section = trimmed[1..trimmed.len() - 1]
                .trim()
                .eq_ignore_ascii_case(section);
            continue;
        }
        if in_section {
            result.push(line);
        }
    }
    result
}

fn ini_get(text: &str, section: &str, key: &str) -> Option<String> {
    for line in ini_section_lines(text, section) {
        let Some((name, value)) = line.trim().split_once('=') else {
            continue;
        };
        if name.trim().eq_ignore_ascii_case(key) {
            return Some(value.trim().trim_matches('"').to_string());
        }
    }
    None
}

fn option_enabled(value: Option<String>) -> bool {
    matches!(
        value.as_deref(),
        Some("1") | Some("true") | Some("True") | Some("TRUE")
    )
}

fn options_json(text: &str) -> Value {
    let mut map = serde_json::Map::new();
    for key in OPTION_KEYS {
        map.insert(
            key.to_string(),
            Value::Bool(option_enabled(ini_get(text, "Options", key))),
        );
    }
    Value::Object(map)
}

fn set_ini_options(text: &str, updates: &[(String, String)]) -> String {
    let mut lines: Vec<String> = text.lines().map(|line| line.to_string()).collect();
    let mut section_start: Option<usize> = None;
    let mut section_end: Option<usize> = None;
    for (index, line) in lines.iter().enumerate() {
        let trimmed = line.trim();
        if trimmed.starts_with('[') && trimmed.ends_with(']') {
            if section_start.is_some() {
                section_end = Some(index);
                break;
            }
            if trimmed[1..trimmed.len() - 1]
                .trim()
                .eq_ignore_ascii_case("Options")
            {
                section_start = Some(index);
            }
        }
    }
    if section_start.is_none() {
        lines.push("[Options]".to_string());
        section_start = Some(lines.len() - 1);
    }
    let start = section_start.unwrap_or(0);
    let mut insert_pos = section_end.unwrap_or(lines.len());
    for (key, value) in updates {
        let mut found = false;
        for line in lines.iter_mut().take(insert_pos).skip(start + 1) {
            let trimmed = line.trim();
            if let Some((name, _)) = trimmed.split_once('=') {
                if name.trim().eq_ignore_ascii_case(key) {
                    *line = format!("{key}={value}");
                    found = true;
                    break;
                }
            }
        }
        if !found {
            lines.insert(insert_pos, format!("{key}={value}"));
            insert_pos += 1;
        }
    }
    let mut result = lines.join("\r\n");
    result.push_str("\r\n");
    result
}

fn config_path(engine: &Path) -> PathBuf {
    engine
        .parent()
        .unwrap_or_else(|| Path::new("."))
        .join("config.ini")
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
    let cached_scan = read_json(&scan_path).filter(|value| {
        value.get("done").and_then(Value::as_bool) == Some(true) && value.get("files").is_some()
    });
    let config_version = state.engine.as_ref().and_then(|engine| {
        fs::read_to_string(config_path(engine))
            .ok()
            .and_then(|text| ini_get(&text, "Info", "ConfigVer"))
    });
    let check_for_updates = state.engine.as_ref().and_then(|engine| {
        fs::read_to_string(config_path(engine)).ok().map(|text| {
            ini_get(&text, "Options", "CheckForUpdates")
                .map(|value| value.trim() == "1")
                .unwrap_or(true)
        })
    }).unwrap_or(false);
    json!({
        "engine_found": state.engine.is_some(),
        "engine_path": state.engine.as_ref().map(|path| path.display().to_string()),
        "cache_dir": state.cache_dir.display().to_string(),
        "cached_scan": cached_scan,
        "scan_mtime": file_mtime_ms(&scan_path),
        "system_language": system_language(),
        "config_version": config_version,
        "check_for_updates": check_for_updates,
    })
}

#[tauri::command]
async fn run_scan(state: State<'_, AppState>) -> Result<Value, String> {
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
async fn run_patch(state: State<'_, AppState>) -> Result<Value, String> {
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
async fn run_patch_selected(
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
fn read_options(state: State<AppState>) -> Result<Value, String> {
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
fn write_options(state: State<AppState>, options: Value) -> Result<Value, String> {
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
fn read_logs(state: State<AppState>) -> Value {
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

#[tauri::command]
fn open_classic(state: State<AppState>, tab: Option<String>) -> Result<(), String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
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
    command.arg("-nosplash");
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

#[tauri::command]
fn set_theme(window: tauri::WebviewWindow, theme: String) -> Result<(), String> {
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
fn open_external(url: String) -> Result<(), String> {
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
    #[cfg(not(windows))]
    {
        let _ = url;
        Err("Opening links is only supported on Windows.".to_string())
    }
}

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
                "-clara-popup".to_string(),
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
        let mut parameters = format!("-clara-popup {action} \"{}\"", out_path.display());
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
async fn popup_action(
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
async fn pick_folder(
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

#[tauri::command]
fn read_proxy_log() -> Result<Value, String> {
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

fn run_update_check(engine: &Path, cache_dir: &Path) -> Result<Value, String> {
    fs::create_dir_all(cache_dir)
        .map_err(|error| format!("Cannot create cache folder for the update check: {error}"))?;
    let out_path = cache_dir.join("update-check.txt");
    let _ = fs::remove_file(&out_path);
    let output = run_cli(
        engine,
        &[
            "-updatecheck".to_string(),
            out_path.display().to_string(),
        ],
    )?;
    let text = fs::read_to_string(&out_path).unwrap_or_default();
    let field = |name: &str| {
        text.lines().find_map(|line| {
            line.strip_prefix(&format!("{name}="))
                .map(str::trim)
                .filter(|value| !value.is_empty())
                .map(str::to_string)
        })
    };
    let ok = text.lines().any(|line| line.trim() == "status=ok");
    if ok {
        if let (Some(tag), Some(url)) = (field("tag"), field("url")) {
            return Ok(json!({ "tag": tag, "url": url }));
        }
    }
    let error = field("error").unwrap_or_else(|| {
        let detail = short_text(&output);
        if detail.trim().is_empty() {
            "Update check failed.".to_string()
        } else {
            format!("Update check failed: {}", detail.trim())
        }
    });
    Err(error)
}

#[tauri::command]
async fn check_update(state: State<'_, AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    tauri::async_runtime::spawn_blocking(move || run_update_check(&engine, &cache_dir))
        .await
        .map_err(|error| format!("Update check task failed: {error}"))?
}

fn main() {
    tauri::Builder::default()
        .setup(|app| {
            // GENP_UI_CACHE_DIR keeps automated UI tests (and portable runs)
            // from writing scan/install/popup results to LocalAppData.
            let cache_dir = std::env::var("GENP_UI_CACHE_DIR")
                .ok()
                .filter(|value| !value.trim().is_empty())
                .map(PathBuf::from)
                .unwrap_or_else(|| {
                    app.path()
                        .app_cache_dir()
                        .unwrap_or_else(|_| std::env::temp_dir().join("genp-auto-ui"))
                });
            let _ = fs::create_dir_all(&cache_dir);
            let engine = find_engine(app.handle());
            app.manage(AppState { engine, cache_dir });
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            bootstrap,
            run_scan,
            run_patch,
            run_patch_selected,
            fetch_manifest,
            start_install,
            install_status,
            read_options,
            write_options,
            read_logs,
            open_classic,
            open_downloads,
            set_theme,
            open_external,
            popup_action,
            pick_folder,
            read_proxy_log,
            check_update
        ])
        .run(tauri::generate_context!())
        .expect("error while running the GenP-Auto UI");
}
