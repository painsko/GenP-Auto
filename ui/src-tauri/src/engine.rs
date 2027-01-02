use serde_json::{json, Value};
use std::fs;
use std::path::Path;
use std::process::{Command, Output};

#[cfg(windows)]
use std::os::windows::process::CommandExt;

use crate::util::{read_json, short_text};

#[cfg(windows)]
pub(crate) const CREATE_NO_WINDOW: u32 = 0x0800_0000;

pub(crate) fn engine_command(engine: &Path) -> Command {
    let mut command = Command::new(engine);
    if let Some(dir) = engine.parent() {
        command.current_dir(dir);
    }
    command
}

pub(crate) fn run_cli(engine: &Path, args: &[String]) -> Result<Output, String> {
    let mut command = engine_command(engine);
    command.args(args);
    #[cfg(windows)]
    command.creation_flags(CREATE_NO_WINDOW);
    command
        .output()
        .map_err(|error| format!("Could not start the GenP engine: {error}"))
}

pub(crate) fn run_scan_like(
    engine: &Path,
    cache_dir: &Path,
    patch: bool,
    selected_apps: Option<&[String]>,
    apps_root: Option<&Path>,
) -> Result<Value, String> {
    fs::create_dir_all(cache_dir).map_err(|error| format!("Cannot create cache folder: {error}"))?;
    let output_path = if patch && selected_apps.is_some() {
        cache_dir.join("patch-selected.json")
    } else {
        cache_dir.join("scan.json")
    };
    let _ = fs::remove_file(&output_path);
    let flag = if patch { "-ui-patch" } else { "-ui-scan" };
    let mut args = vec![flag.to_string(), output_path.display().to_string()];
    if let Some(apps) = selected_apps {
        args.extend(apps.iter().cloned());
    }
    if let Some(root) = apps_root {
        args.push("--apps-root".to_string());
        args.push(root.display().to_string());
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

pub(crate) fn parse_manifest(text: &str) -> Vec<Value> {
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
