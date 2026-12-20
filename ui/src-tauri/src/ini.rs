use serde_json::Value;

pub(crate) fn safe_token(value: &str, extra: &str) -> bool {
    !value.is_empty()
        && value
            .chars()
            .all(|ch| ch.is_ascii_alphanumeric() || ch == '_' || ch == '-' || extra.contains(ch))
}

pub(crate) const OPTION_KEYS: [&str; 9] = [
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

pub(crate) const DEFAULT_INSTALL_DIR: &str = r"C:\Program Files\Adobe";

pub(crate) fn configured_install_dir(text: &str) -> String {
    ini_get(text, "Options", "InstallDir")
        .map(|value| value.trim().to_string())
        .filter(|value| !value.is_empty())
        .unwrap_or_else(|| DEFAULT_INSTALL_DIR.to_string())
}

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

pub(crate) fn ini_get(text: &str, section: &str, key: &str) -> Option<String> {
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

pub(crate) fn option_enabled(value: Option<String>) -> bool {
    matches!(
        value.as_deref(),
        Some("1") | Some("true") | Some("True") | Some("TRUE")
    )
}

pub(crate) fn options_json(text: &str) -> Value {
    let mut map = serde_json::Map::new();
    for key in OPTION_KEYS {
        map.insert(
            key.to_string(),
            Value::Bool(option_enabled(ini_get(text, "Options", key))),
        );
    }
    Value::Object(map)
}

pub(crate) fn set_ini_options(text: &str, updates: &[(String, String)]) -> String {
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
