use serde_json::{json, Value};
use std::fs;
use std::path::Path;
use tauri::State;

use crate::engine::run_cli;
use crate::state::AppState;
use crate::util::short_text;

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
pub(crate) async fn check_update(state: State<'_, AppState>) -> Result<Value, String> {
    let engine = state
        .engine
        .clone()
        .ok_or_else(|| "GenP-Auto engine not found.".to_string())?;
    let cache_dir = state.cache_dir.clone();
    tauri::async_runtime::spawn_blocking(move || run_update_check(&engine, &cache_dir))
        .await
        .map_err(|error| format!("Update check task failed: {error}"))?
}
