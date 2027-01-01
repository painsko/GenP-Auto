//! Read-only view of the shared `config.ini`.
//!
//! The Rust engine reads the Windows configuration file but never writes it.
//! Mac profile data lives in separate files (see [`crate::profile`]).

use std::collections::BTreeMap;
use std::fs;
use std::io;
use std::path::Path;

use crate::ini;

/// Typed options from `[Options]`, keeping the raw spellings for round trips.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Options {
    raw: BTreeMap<String, String>,
}

impl Options {
    pub fn from_pairs(pairs: &[(String, String)]) -> Self {
        let mut raw = BTreeMap::new();
        for (key, value) in pairs {
            raw.insert(key.to_ascii_lowercase(), ini::unquote(value).to_string());
        }
        Self { raw }
    }

    /// Value of an option, case-insensitive key.
    pub fn value(&self, key: &str) -> Option<&str> {
        self.raw.get(&key.to_ascii_lowercase()).map(String::as_str)
    }

    /// `1` or `true` in the host spellings.
    pub fn flag(&self, key: &str) -> bool {
        ini::option_enabled(self.value(key))
    }

    /// All known option keys in sorted order.
    pub fn keys(&self) -> impl Iterator<Item = &str> {
        self.raw.keys().map(String::as_str)
    }

    pub fn find_acc(&self) -> bool {
        self.flag("FindACC")
    }

    pub fn only_default_folders(&self) -> bool {
        self.flag("OnlyDefaultFolders")
    }

    pub fn show_beta_apps(&self) -> bool {
        self.flag("ShowBetaApps")
    }

    pub fn enable_good1(&self) -> bool {
        self.flag("EnableGood1")
    }

    pub fn clear_license_caches(&self) -> bool {
        self.flag("ClearLicenseCaches")
    }

    pub fn check_for_updates(&self) -> bool {
        self.flag("CheckForUpdates")
    }

    pub fn install_dir(&self) -> Option<&str> {
        self.value("InstallDir")
    }
}

/// Parsed `config.ini`, read-only.
#[derive(Debug, Clone, Default)]
pub struct Config {
    pub config_version: Option<String>,
    pub default_path: Option<String>,
    pub target_files: Vec<(String, String)>,
    pub default_patterns: Vec<String>,
    pub custom_patterns: Vec<(String, Vec<String>)>,
    pub patches: Vec<(String, String)>,
    pub exact_builds: Vec<(String, String)>,
    pub options: Options,
}

impl Config {
    pub fn parse(text: &str) -> Self {
        let pairs = |section: &str| ini::pairs(text, section);
        let mut default_patterns = Vec::new();
        for (key, value) in pairs("DefaultPatterns") {
            if key.eq_ignore_ascii_case("Values") {
                default_patterns = ini::quoted_list(&value);
            }
        }
        let mut custom_patterns = Vec::new();
        for (key, value) in pairs("CustomPatterns") {
            custom_patterns.push((key, ini::quoted_list(&value)));
        }
        Config {
            config_version: ini::get(text, "Info", "ConfigVer"),
            default_path: ini::get(text, "Default", "Path"),
            target_files: pairs("TargetFiles"),
            default_patterns,
            custom_patterns,
            patches: pairs("Patches"),
            exact_builds: pairs("ExactBuilds"),
            options: Options::from_pairs(&pairs("Options")),
        }
    }

    pub fn load(path: &Path) -> io::Result<Self> {
        Ok(Self::parse(&fs::read_to_string(path)?))
    }

    /// Pattern names for a `file|version` key, default patterns first.
    pub fn patterns_for(&self, key: &str) -> Vec<String> {
        let mut names = self.default_patterns.clone();
        for (pattern_key, list) in &self.custom_patterns {
            if pattern_key.eq_ignore_ascii_case(key) {
                names.extend(list.iter().cloned());
            }
        }
        names
    }

    /// Raw definition of a named pattern from `[Patches]`.
    pub fn patch_definition(&self, name: &str) -> Option<&str> {
        self.patches
            .iter()
            .find(|(key, _)| key.eq_ignore_ascii_case(name))
            .map(|(_, value)| value.as_str())
    }

    /// Counts the Windows tests assert (113 CustomPatterns, 38 ExactBuilds,
    /// 248 Patches for config version 4.2.2.21). Read-only helper.
    pub fn counts(&self) -> (usize, usize, usize) {
        (
            self.custom_patterns.len(),
            self.exact_builds.len(),
            self.patches.len(),
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const SAMPLE: &str = include_str!("../tests/fixtures/config-sample.ini");

    #[test]
    fn parses_sections_and_options() {
        let config = Config::parse(SAMPLE);
        assert_eq!(config.config_version.as_deref(), Some("4.2.2.21"));
        assert_eq!(
            config.default_path.as_deref(),
            Some("C:\\Program Files\\Adobe")
        );
        assert_eq!(config.target_files.len(), 3);
        assert_eq!(config.target_files[0].0, "1");
        assert_eq!(config.target_files[0].1, "28.js|com.adobe.ccx.start\\js\\28.js");
        assert!(config.options.find_acc());
        assert!(!config.options.show_beta_apps());
        assert!(config.options.enable_good1());
        assert_eq!(
            config.options.install_dir(),
            Some("C:\\Program Files\\Adobe")
        );
    }

    #[test]
    fn resolves_pattern_names_per_key() {
        let config = Config::parse(SAMPLE);
        assert_eq!(
            config.patterns_for("afterfxlib.dll|27.1.0.70"),
            vec!["ProfileExpired2", "CmpEax63", "ValidateLicense2"]
        );
        assert_eq!(config.patterns_for("unknown.dll|1.0"), vec!["ProfileExpired2"]);
        assert_eq!(
            config.patch_definition("cmpEax63"),
            Some("\"AB\"|\"CD\"")
        );
        assert_eq!(
            config.counts(),
            (config.custom_patterns.len(), 1, 1)
        );
    }

    #[test]
    fn keeps_quoted_exact_build_values() {
        let config = Config::parse(SAMPLE);
        assert_eq!(
            config.exact_builds[0].1,
            "AABB|CCDD"
        );
    }
}
