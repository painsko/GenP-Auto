//! Minimal INI reader matching the Windows Tauri host semantics:
//! section and key names are ASCII case-insensitive, values are trimmed and
//! surrounding double quotes are removed.

/// Lines belonging to `section`, in file order.
pub fn section_lines<'a>(text: &'a str, section: &str) -> Vec<&'a str> {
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

/// First value for `key` in `section`.
pub fn get(text: &str, section: &str, key: &str) -> Option<String> {
    for line in section_lines(text, section) {
        let Some((name, value)) = line.trim().split_once('=') else {
            continue;
        };
        if name.trim().eq_ignore_ascii_case(key) {
            return Some(unquote(value.trim()).to_string());
        }
    }
    None
}

/// `(key, raw value)` pairs of `section` in file order. Blank lines and
/// `;` comments are skipped. Values keep their quotes; use [`unquote`].
pub fn pairs(text: &str, section: &str) -> Vec<(String, String)> {
    let mut result = Vec::new();
    for line in section_lines(text, section) {
        let trimmed = line.trim();
        if trimmed.is_empty() || trimmed.starts_with(';') || trimmed.starts_with('#') {
            continue;
        }
        let Some((name, value)) = trimmed.split_once('=') else {
            continue;
        };
        result.push((name.trim().to_string(), value.trim().to_string()));
    }
    result
}

/// Names of all sections in file order.
pub fn sections(text: &str) -> Vec<String> {
    let mut result = Vec::new();
    for line in text.lines() {
        let trimmed = line.trim();
        if trimmed.starts_with('[') && trimmed.ends_with(']') {
            result.push(trimmed[1..trimmed.len() - 1].trim().to_string());
        }
    }
    result
}

/// Remove one pair of surrounding double quotes.
pub fn unquote(value: &str) -> &str {
    let trimmed = value.trim();
    trimmed
        .strip_prefix('"')
        .and_then(|rest| rest.strip_suffix('"'))
        .unwrap_or(trimmed)
}

/// Parse `"a","b","c"` style lists used across `config.ini`.
pub fn quoted_list(value: &str) -> Vec<String> {
    let mut result = Vec::new();
    let mut current = String::new();
    let mut in_quotes = false;
    for ch in value.trim().chars() {
        match ch {
            '"' => {
                if in_quotes {
                    result.push(std::mem::take(&mut current));
                }
                in_quotes = !in_quotes;
            }
            ',' | ' ' if !in_quotes => {}
            _ => {
                if in_quotes {
                    current.push(ch);
                }
            }
        }
    }
    if in_quotes && !current.is_empty() {
        result.push(current);
    }
    result
}

/// Option flag: `1` or `true` in any of the spellings the host accepts.
pub fn option_enabled(value: Option<&str>) -> bool {
    matches!(value, Some("1" | "true" | "True" | "TRUE"))
}

#[cfg(test)]
mod tests {
    use super::*;

    const SAMPLE: &str = "[Options]\r\nEnableGood1=1\r\nInstallDir=\"C:\\Program Files\\Adobe\"\r\n\r\n[CustomPatterns]\r\nEnableGood1=0\r\n";

    #[test]
    fn reads_section_and_key_case_insensitively() {
        assert_eq!(get(SAMPLE, "options", "enablegood1").as_deref(), Some("1"));
        assert_eq!(
            get(SAMPLE, "OPTIONS", "INSTALLDIR").as_deref(),
            Some("C:\\Program Files\\Adobe")
        );
    }

    #[test]
    fn ignores_other_sections_and_missing_keys() {
        assert_eq!(
            get(SAMPLE, "CustomPatterns", "EnableGood1").as_deref(),
            Some("0")
        );
        assert_eq!(get(SAMPLE, "Options", "Missing"), None);
        assert_eq!(get(SAMPLE, "Missing", "EnableGood1"), None);
    }

    #[test]
    fn section_lines_keep_file_order_and_blank_lines() {
        assert_eq!(
            section_lines(SAMPLE, "Options"),
            vec![
                "EnableGood1=1",
                "InstallDir=\"C:\\Program Files\\Adobe\"",
                ""
            ]
        );
    }

    #[test]
    fn option_flags_match_host_spellings() {
        assert!(option_enabled(Some("1")));
        assert!(option_enabled(Some("true")));
        assert!(option_enabled(Some("True")));
        assert!(option_enabled(Some("TRUE")));
        assert!(!option_enabled(Some("0")));
        assert!(!option_enabled(Some("yes")));
        assert!(!option_enabled(None));
    }

    #[test]
    fn pairs_skip_comments_and_keep_raw_values() {
        let text = "[A]\n; comment\nk1= \"v=1\" \n\n k2 =x\n[B]\nk1=y\n";
        assert_eq!(
            pairs(text, "a"),
            vec![
                ("k1".to_string(), "\"v=1\"".to_string()),
                ("k2".to_string(), "x".to_string())
            ]
        );
        assert_eq!(sections(text), vec!["A", "B"]);
    }

    #[test]
    fn quoted_lists_parse_pattern_names() {
        assert_eq!(
            quoted_list("\"CmpEax63\",\"Profile2\",\"ValidateLicense2\""),
            vec!["CmpEax63", "Profile2", "ValidateLicense2"]
        );
        assert!(quoted_list("").is_empty());
    }
}
