//! `patch_states.ini` model and writer.
//!
//! The AutoIt ledger uses full file paths as keys in seven sections:
//! `App_Version`, `App_File`, `Patch_Status`, `MD5_Original`, `MD5_Patched`,
//! `WinTrust_Local`, `Info`. Sections are written in that order, keys sorted,
//! sections separated by one blank line and lines end with CRLF.

use std::collections::BTreeMap;
use std::fs;
use std::io;
use std::path::Path;

/// Section order used by `_StateSectionsText` in `config-state.au3`.
pub const SECTION_ORDER: [&str; 7] = [
    "App_Version",
    "App_File",
    "Patch_Status",
    "MD5_Original",
    "MD5_Patched",
    "WinTrust_Local",
    "Info",
];

/// Parsed ledger: section name (original spelling) to key/value map.
#[derive(Debug, Clone, Default, Eq)]
pub struct PatchStates {
    sections: Vec<(String, BTreeMap<String, String>)>,
}

impl PartialEq for PatchStates {
    fn eq(&self, other: &Self) -> bool {
        self.normalized() == other.normalized()
    }
}

impl PatchStates {
    /// Section content keyed by lowercase section name, order-insensitive.
    fn normalized(&self) -> BTreeMap<String, BTreeMap<String, String>> {
        let mut map = BTreeMap::new();
        for (name, values) in &self.sections {
            map.insert(name.to_ascii_lowercase(), values.clone());
        }
        map
    }

    /// Parse ledger text. A UTF-8 BOM and blank lines are ignored.
    pub fn parse(text: &str) -> Self {
        let text = text.strip_prefix('\u{feff}').unwrap_or(text);
        let mut sections: Vec<(String, BTreeMap<String, String>)> = Vec::new();
        let mut current: Option<usize> = None;
        for line in text.lines() {
            let trimmed = line.trim();
            if trimmed.is_empty() || trimmed.starts_with(';') {
                continue;
            }
            if trimmed.starts_with('[') && trimmed.ends_with(']') {
                let name = trimmed[1..trimmed.len() - 1].trim().to_string();
                if let Some(index) = sections
                    .iter()
                    .position(|(existing, _)| existing.eq_ignore_ascii_case(&name))
                {
                    current = Some(index);
                } else {
                    sections.push((name, BTreeMap::new()));
                    current = Some(sections.len() - 1);
                }
                continue;
            }
            let Some((key, value)) = line.split_once('=') else {
                continue;
            };
            if let Some(index) = current {
                sections[index]
                    .1
                    .insert(key.trim().to_string(), value.to_string());
            }
        }
        Self { sections }
    }

    pub fn load(path: &Path) -> io::Result<Self> {
        Ok(Self::parse(&fs::read_to_string(path)?))
    }

    fn section(&self, section: &str) -> Option<&BTreeMap<String, String>> {
        self.sections
            .iter()
            .find(|(name, _)| name.eq_ignore_ascii_case(section))
            .map(|(_, map)| map)
    }

    fn section_mut(&mut self, section: &str) -> &mut BTreeMap<String, String> {
        if let Some(index) = self
            .sections
            .iter()
            .position(|(name, _)| name.eq_ignore_ascii_case(section))
        {
            return &mut self.sections[index].1;
        }
        let canonical = SECTION_ORDER
            .iter()
            .find(|name| name.eq_ignore_ascii_case(section))
            .copied()
            .unwrap_or(section);
        self.sections.push((canonical.to_string(), BTreeMap::new()));
        &mut self.sections.last_mut().expect("just pushed").1
    }

    /// Value lookup, case-insensitive section, exact key.
    pub fn get(&self, section: &str, key: &str) -> Option<&str> {
        self.section(section)?.get(key).map(String::as_str)
    }

    /// Insert or replace a value.
    pub fn set(&mut self, section: &str, key: &str, value: &str) {
        self.section_mut(section)
            .insert(key.to_string(), value.to_string());
    }

    /// Keys of a section, sorted.
    pub fn keys(&self, section: &str) -> Vec<String> {
        self.section(section)
            .map(|map| map.keys().cloned().collect())
            .unwrap_or_default()
    }

    /// Patch status recorded for a file path.
    pub fn status_for(&self, path: &str) -> Option<&str> {
        self.get("Patch_Status", path)
    }

    /// Record one patched file the way `_QueueStateWrite` does.
    pub fn record_patch(
        &mut self,
        path: &str,
        app: &str,
        md5_original: &str,
        md5_patched: &str,
        status: &str,
    ) {
        self.set("App_File", path, app);
        self.set("MD5_Original", path, md5_original);
        self.set("MD5_Patched", path, md5_patched);
        self.set("Patch_Status", path, status);
    }

    /// Canonical ledger text, ready to write.
    pub fn to_text(&self) -> String {
        let mut order: Vec<&str> = SECTION_ORDER.to_vec();
        for (name, _) in &self.sections {
            if !order.iter().any(|known| known.eq_ignore_ascii_case(name)) {
                order.push(name.as_str());
            }
        }
        let mut out = String::new();
        for section in order {
            let Some(map) = self.section(section) else {
                continue;
            };
            if map.is_empty() {
                continue;
            }
            if !out.is_empty() {
                out.push_str("\r\n");
            }
            let canonical = self
                .sections
                .iter()
                .find(|(name, _)| name.eq_ignore_ascii_case(section))
                .map(|(name, _)| name.as_str())
                .unwrap_or(section);
            out.push('[');
            out.push_str(canonical);
            out.push_str("]\r\n");
            for (key, value) in map {
                out.push_str(key);
                out.push('=');
                out.push_str(value);
                out.push_str("\r\n");
            }
        }
        out
    }

    /// Atomically write the canonical ledger: temp file in the same folder,
    /// then rename over the target.
    pub fn save(&self, path: &Path) -> io::Result<()> {
        if let Some(parent) = path.parent() {
            if !parent.as_os_str().is_empty() {
                fs::create_dir_all(parent)?;
            }
        }
        let temp = path.with_extension(format!("ini.tmp.{}", std::process::id()));
        fs::write(&temp, self.to_text())?;
        match fs::rename(&temp, path) {
            Ok(()) => Ok(()),
            Err(error) => {
                let _ = fs::remove_file(&temp);
                Err(error)
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_and_normalises_section_order() {
        let text = include_str!("../tests/fixtures/patch-states-sample.ini");
        let states = PatchStates::parse(text);
        assert_eq!(
            states.status_for("/Applications/Adobe Photoshop 2027.app/Contents/MacOS/Adobe Photoshop 2027"),
            Some("Patched")
        );
        assert_eq!(states.get("Info", "GenPVersion"), Some("4.2.2.21"));
        assert_eq!(
            states.get("md5_original", "a"),
            Some("1111111111111111111111111111111111111111111111111111111111111111")
        );
    }

    #[test]
    fn record_patch_and_round_trip() {
        let mut states = PatchStates::parse("");
        states.record_patch("/x/y", "photoshop", "aa", "bb", "Patched");
        states.set("Info", "GenPVersion", "4.2.2.21");
        let text = states.to_text();
        let expected = "[App_File]\r\n/x/y=photoshop\r\n\r\n[Patch_Status]\r\n/x/y=Patched\r\n\r\n[MD5_Original]\r\n/x/y=aa\r\n\r\n[MD5_Patched]\r\n/x/y=bb\r\n\r\n[Info]\r\nGenPVersion=4.2.2.21\r\n";
        assert_eq!(text, expected);
        assert_eq!(PatchStates::parse(&text), states);
    }

    #[test]
    fn skips_empty_sections_and_unknown_sections_come_last() {
        let mut states = PatchStates::parse("[Zeta]\nk=v\n[App_File]\n");
        states.set("Info", "LastRun", "2027-01-01 10:00:00");
        assert_eq!(
            states.to_text(),
            "[Info]\r\nLastRun=2027-01-01 10:00:00\r\n\r\n[Zeta]\r\nk=v\r\n"
        );
    }

    #[test]
    fn save_and_load_round_trip() {
        let dir = std::env::temp_dir().join(format!("genp-core-state-{}", std::process::id()));
        fs::create_dir_all(&dir).unwrap();
        let path = dir.join("patch_states.ini");
        let mut states = PatchStates::default();
        states.record_patch("/a b/c", "ps", "o", "p", "Patched");
        states.save(&path).unwrap();
        let loaded = PatchStates::load(&path).unwrap();
        assert_eq!(loaded, states);
        fs::remove_dir_all(&dir).unwrap();
    }
}
