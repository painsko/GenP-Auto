use serde_json::Value;
use std::fs;
use std::path::Path;
use std::process::Output;
use std::time::UNIX_EPOCH;

pub(crate) fn short_text(output: &Output) -> String {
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

pub(crate) fn read_json(path: &Path) -> Option<Value> {
    let text = fs::read_to_string(path).ok()?;
    serde_json::from_str::<Value>(&text).ok()
}

pub(crate) fn read_sidecar_error(path: &Path) -> String {
    let mut error_path = path.as_os_str().to_os_string();
    error_path.push(".error");
    fs::read_to_string(error_path)
        .map(|text| text.trim().to_string())
        .unwrap_or_default()
}

pub(crate) fn file_mtime_ms(path: &Path) -> Option<u64> {
    let modified = fs::metadata(path).ok()?.modified().ok()?;
    modified
        .duration_since(UNIX_EPOCH)
        .ok()
        .map(|duration| duration.as_millis() as u64)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_and_trims_sidecar_error() {
        let base = std::env::temp_dir().join(format!(
            "genp-sidecar-test-{}",
            std::process::id()
        ));
        let mut error_path = base.as_os_str().to_os_string();
        error_path.push(".error");
        fs::write(&error_path, "Could not connect to Adobe's servers.\r\n").unwrap();

        assert_eq!(
            read_sidecar_error(&base),
            "Could not connect to Adobe's servers."
        );

        let _ = fs::remove_file(&error_path);
        assert_eq!(read_sidecar_error(&base), "");
    }
}
