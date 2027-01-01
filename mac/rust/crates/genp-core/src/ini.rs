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
            return Some(value.trim().trim_matches('"').to_string());
        }
    }
    None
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
}
