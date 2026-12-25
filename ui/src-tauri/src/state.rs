use std::fs;
use std::path::{Path, PathBuf};
use tauri::Manager;

pub(crate) struct AppState {
    pub(crate) engine: Option<PathBuf>,
    pub(crate) cache_dir: PathBuf,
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

pub(crate) fn find_engine(app: &tauri::AppHandle) -> Option<PathBuf> {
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

pub(crate) fn config_path(engine: &Path) -> PathBuf {
    engine
        .parent()
        .unwrap_or_else(|| Path::new("."))
        .join("config.ini")
}

/// Combine the logs written by the headless engine into the text shown on the
/// UI Log screen and in the classic full-log window. Files are decoded lossily
/// so one non-UTF-8 path cannot hide the whole log.
pub(crate) fn read_ui_logs(cache_dir: &Path) -> String {
    let mut parts: Vec<String> = Vec::new();
    for (label, file) in [
        ("Scan / patch log", "scan.json.log"),
        ("Selected patch log", "patch-selected.json.log"),
        ("Install log", "install-status.json.log"),
        ("Install detail log", "install-status.json.detail.log"),
        ("Topaz log", "topaz-action.json.log"),
        ("Plugins log", "plugins-action.json.log"),
    ] {
        let text = fs::read(cache_dir.join(file))
            .map(|bytes| String::from_utf8_lossy(&bytes).into_owned())
            .unwrap_or_default();
        if !text.trim().is_empty() {
            parts.push(format!("===== {label} =====\n{}", text.trim_end()));
        }
    }
    parts.join("\n\n")
}

#[cfg(test)]
mod tests {
    use super::read_ui_logs;
    use std::fs;

    #[test]
    fn ui_logs_include_install_detail_after_install_log() {
        let dir = std::env::temp_dir().join(format!("genp-auto-state-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(&dir).expect("create temp cache dir");
        fs::write(dir.join("install-status.json.log"), "INSTALLER DATA: failed\n").expect("write install log");
        fs::write(
            dir.join("install-status.json.detail.log"),
            "Could not fetch Application.json: fixture detail\n",
        )
        .expect("write install detail log");

        let text = read_ui_logs(&dir);
        let install = text.find("===== Install log =====").expect("install log header");
        let detail = text.find("===== Install detail log =====").expect("install detail header");
        assert!(install < detail, "install detail should follow the phase log");
        assert!(text.contains("Could not fetch Application.json: fixture detail"));

        let _ = fs::remove_dir_all(&dir);
    }
}
