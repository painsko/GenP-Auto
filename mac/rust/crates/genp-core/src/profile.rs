//! Mac patch profiles.
//!
//! Mac profiles live in their own files, separate from Windows `config.ini`,
//! so the Windows counts (113 CustomPatterns / 38 ExactBuilds / 248 Patches)
//! stay untouched. A profile is one INI file with these sections:
//!
//! ```ini
//! [Info]
//! Version=1
//!
//! [App]
//! Id=photoshop
//! Name=Adobe Photoshop 2027
//! BundleId=com.adobe.Photoshop
//! Bundles=Adobe Photoshop 2027.app,Adobe Photoshop 2026.app
//! Architectures=arm64,x86_64
//!
//! [TargetFiles]
//! 1=Contents/MacOS/Adobe Photoshop 2027
//!
//! [DefaultPatterns]
//! Values="GenericA","GenericB"
//!
//! [CustomPatterns]
//! Adobe Photoshop 2027|28.1.0.12="CmpEax63"
//!
//! [Patches]
//! CmpEax63="C6 40 ?? 63 00"|"C6 40 ?? 00 00"
//!
//! [ScriptPatches]
//! Home6.js="old text"|"new text"
//!
//! [ExactBuilds]
//! Adobe Photoshop 2027|28.1.0.12=SHA256_ORIGINAL|SHA256_PATCHED
//! ```
//!
//! `[Patches]` values are hex byte strings. `??` (or a single `?` nibble)
//! matches any byte. `[ScriptPatches]` values are plain text for UXP JS files.

use std::collections::BTreeMap;
use std::fmt;
use std::fs;
use std::io;
use std::path::{Path, PathBuf};

use crate::ini;

/// Architecture slice a profile applies to.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Arch {
    Arm64,
    X86_64,
    Unknown,
}

impl Arch {
    pub fn parse(value: &str) -> Self {
        match value.trim().to_ascii_lowercase().as_str() {
            "arm64" | "aarch64" => Arch::Arm64,
            "x86_64" | "x64" | "x86-64" | "amd64" => Arch::X86_64,
            _ => Arch::Unknown,
        }
    }

    pub fn name(self) -> &'static str {
        match self {
            Arch::Arm64 => "arm64",
            Arch::X86_64 => "x86_64",
            Arch::Unknown => "unknown",
        }
    }
}

/// One byte of a search pattern.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PatternByte {
    /// Fully known byte.
    Exact(u8),
    /// `?` on one nibble: only the high or low half is known.
    Half { value: u8, high: bool },
    /// `??`: any byte.
    Any,
}

impl PatternByte {
    pub fn matches(self, byte: u8) -> bool {
        match self {
            PatternByte::Exact(value) => byte == value,
            PatternByte::Half { value, high: true } => byte & 0xf0 == value,
            PatternByte::Half { value, high: false } => byte & 0x0f == value,
            PatternByte::Any => true,
        }
    }
}

/// Byte search/replace pattern from `[Patches]`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BytePattern {
    pub name: String,
    pub search: Vec<PatternByte>,
    pub replace: Vec<u8>,
}

impl BytePattern {
    /// Parse a `"search"|"replace"` definition.
    pub fn parse(name: &str, definition: &str) -> Result<Self, ParseError> {
        let (search_text, replace_text) = split_definition(definition)?;
        let search = parse_search_hex(search_text)?;
        let replace = parse_plain_hex(replace_text)?;
        if search.len() != replace.len() {
            return Err(ParseError(format!(
                "pattern {name}: search length {} does not match replace length {}",
                search.len(),
                replace.len()
            )));
        }
        Ok(Self {
            name: name.to_string(),
            search,
            replace,
        })
    }

    /// Offsets in `data` where the pattern matches.
    pub fn find_all(&self, data: &[u8]) -> Vec<usize> {
        let mut hits = Vec::new();
        if self.search.is_empty() || data.len() < self.search.len() {
            return hits;
        }
        'outer: for start in 0..=data.len() - self.search.len() {
            for (index, pattern_byte) in self.search.iter().enumerate() {
                if !pattern_byte.matches(data[start + index]) {
                    continue 'outer;
                }
            }
            hits.push(start);
        }
        hits
    }

    /// True when the bytes at `offset` already equal the replacement.
    pub fn is_applied_at(&self, data: &[u8], offset: usize) -> bool {
        data.get(offset..offset + self.replace.len()) == Some(self.replace.as_slice())
    }
}

/// Text search/replace for UXP JS files from `[ScriptPatches]`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScriptPatch {
    pub name: String,
    pub search: String,
    pub replace: String,
}

impl ScriptPatch {
    pub fn parse(name: &str, definition: &str) -> Result<Self, ParseError> {
        let (search, replace) = split_definition(definition)?;
        Ok(Self {
            name: name.to_string(),
            search: search.to_string(),
            replace: replace.to_string(),
        })
    }
}

/// Exact-build hash pair for one file and app version.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExactBuild {
    pub file: String,
    pub version: String,
    pub original_sha256: Option<String>,
    pub patched_sha256: Option<String>,
}

/// App identity from `[App]`.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct AppInfo {
    pub id: String,
    pub name: String,
    pub bundle_id: String,
    pub bundles: Vec<String>,
    pub architectures: Vec<Arch>,
}

/// Parsed Mac profile.
#[derive(Debug, Clone, Default)]
pub struct MacProfile {
    pub info_version: Option<String>,
    pub app: AppInfo,
    /// Paths inside the app bundle, forward-slash separated.
    pub target_files: Vec<String>,
    pub default_patterns: Vec<String>,
    /// `file|appversion` to pattern names.
    pub custom_patterns: Vec<(String, Vec<String>)>,
    pub patches: BTreeMap<String, BytePattern>,
    pub script_patches: BTreeMap<String, ScriptPatch>,
    pub exact_builds: Vec<ExactBuild>,
}

/// Patterns resolved for one target file and app version.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct ResolvedTarget {
    /// Pattern names for this file: default patterns, then key matches.
    pub pattern_ids: Vec<String>,
    /// Exact-build record for this file and version, if the profile has one.
    pub exact: Option<ExactBuild>,
}

impl MacProfile {
    pub fn parse(text: &str) -> Result<Self, ParseError> {
        let app_pairs = ini::pairs(text, "App");
        let app_value = |key: &str| -> Option<String> {
            app_pairs
                .iter()
                .find(|(name, _)| name.eq_ignore_ascii_case(key))
                .map(|(_, value)| ini::unquote(value).to_string())
        };
        let id = app_value("Id")
            .filter(|value| !value.is_empty())
            .ok_or_else(|| ParseError("profile is missing [App] Id".to_string()))?;
        let name = app_value("Name").unwrap_or_else(|| id.clone());
        let bundle_id = app_value("BundleId").unwrap_or_default();
        let bundles = app_value("Bundles")
            .map(|value| csv(&value))
            .unwrap_or_default();
        let architectures = app_value("Architectures")
            .map(|value| csv(&value).iter().map(|name| Arch::parse(name)).collect())
            .unwrap_or_default();

        let target_files = ini::pairs(text, "TargetFiles")
            .into_iter()
            .map(|(_, value)| ini::unquote(&value).to_string())
            .filter(|value| !value.is_empty())
            .collect();

        let mut default_patterns = Vec::new();
        for (key, value) in ini::pairs(text, "DefaultPatterns") {
            if key.eq_ignore_ascii_case("Values") {
                default_patterns = ini::quoted_list(&value);
            }
        }

        let custom_patterns = ini::pairs(text, "CustomPatterns")
            .into_iter()
            .map(|(key, value)| (key, ini::quoted_list(&value)))
            .collect();

        let mut patches = BTreeMap::new();
        for (key, value) in ini::pairs(text, "Patches") {
            let pattern = BytePattern::parse(&key, &value)?;
            patches.insert(key, pattern);
        }

        let mut script_patches = BTreeMap::new();
        for (key, value) in ini::pairs(text, "ScriptPatches") {
            let patch = ScriptPatch::parse(&key, &value)?;
            script_patches.insert(key, patch);
        }

        let mut exact_builds = Vec::new();
        for (key, value) in ini::pairs(text, "ExactBuilds") {
            let Some((file, version)) = key.split_once('|') else {
                return Err(ParseError(format!("ExactBuilds key is not file|version: {key}")));
            };
            let hashes: Vec<String> = value
                .split('|')
                .map(|part| ini::unquote(part).trim().to_ascii_lowercase())
                .filter(|part| !part.is_empty())
                .collect();
            exact_builds.push(ExactBuild {
                file: file.to_string(),
                version: version.to_string(),
                original_sha256: hashes.first().cloned(),
                patched_sha256: hashes.get(1).cloned(),
            });
        }

        Ok(MacProfile {
            info_version: ini::get(text, "Info", "Version"),
            app: AppInfo {
                id,
                name,
                bundle_id,
                bundles,
                architectures,
            },
            target_files,
            default_patterns,
            custom_patterns,
            patches,
            script_patches,
            exact_builds,
        })
    }

    pub fn supports_arch(&self, arch: Arch) -> bool {
        self.app.architectures.is_empty() || self.app.architectures.contains(&arch)
    }

    /// Match a bundle file name (for example `Adobe Photoshop 2027.app`)
    /// or a bundle id against `[App]`.
    pub fn matches_bundle(&self, bundle_name: &str, bundle_id: Option<&str>) -> bool {
        if let Some(id) = bundle_id {
            if !self.app.bundle_id.is_empty() && self.app.bundle_id.eq_ignore_ascii_case(id) {
                return true;
            }
        }
        self.app
            .bundles
            .iter()
            .any(|bundle| bundle.eq_ignore_ascii_case(bundle_name))
    }

    /// Patterns for one target file (either the relative path or the file
    /// name) at `app_version`.
    pub fn resolve(&self, target_file: &str, app_version: &str) -> ResolvedTarget {
        let file_name = target_file.rsplit('/').next().unwrap_or(target_file);
        let mut pattern_ids = self.default_patterns.clone();
        for (key, names) in &self.custom_patterns {
            let Some((key_file, key_version)) = key.split_once('|') else {
                continue;
            };
            let file_matches =
                key_file.eq_ignore_ascii_case(file_name) || key_file.eq_ignore_ascii_case(target_file);
            if file_matches && key_version.eq_ignore_ascii_case(app_version) {
                pattern_ids.extend(names.iter().cloned());
            }
        }
        let exact = self
            .exact_builds
            .iter()
            .find(|entry| {
                entry.file.eq_ignore_ascii_case(file_name)
                    || entry.file.eq_ignore_ascii_case(target_file)
            })
            .filter(|entry| entry.version.eq_ignore_ascii_case(app_version))
            .cloned();
        ResolvedTarget {
            pattern_ids,
            exact,
        }
    }
}

/// Loaded Mac profiles.
#[derive(Debug, Clone, Default)]
pub struct Registry {
    profiles: Vec<MacProfile>,
}

impl Registry {
    pub fn new(profiles: Vec<MacProfile>) -> Self {
        Self { profiles }
    }

    /// Load every `*.ini` in `dir`, sorted by file name.
    pub fn load_dir(dir: &Path) -> Result<Self, ParseError> {
        let entries = fs::read_dir(dir).map_err(|error| {
            ParseError(format!("cannot read profile directory {}: {error}", dir.display()))
        })?;
        let mut paths: Vec<PathBuf> = entries
            .filter_map(|entry| entry.ok().map(|entry| entry.path()))
            .filter(|path| {
                path.extension()
                    .map(|ext| ext.eq_ignore_ascii_case("ini"))
                    .unwrap_or(false)
            })
            .collect();
        paths.sort();
        let mut profiles = Vec::new();
        for path in paths {
            let text = fs::read_to_string(&path).map_err(|error| {
                ParseError(format!("cannot read {}: {error}", path.display()))
            })?;
            profiles.push(MacProfile::parse(&text)?);
        }
        Ok(Self { profiles })
    }

    /// `GENP_MAC_PROFILES_DIR`, else `mac/profiles/macos` next to a checkout.
    pub fn default_dir() -> Option<PathBuf> {
        if let Some(dir) = std::env::var_os("GENP_MAC_PROFILES_DIR") {
            if !dir.is_empty() {
                return Some(PathBuf::from(dir));
            }
        }
        None
    }

    pub fn load_default() -> Result<Self, ParseError> {
        match Self::default_dir() {
            Some(dir) => Self::load_dir(&dir),
            None => Ok(Self::default()),
        }
    }

    pub fn profiles(&self) -> &[MacProfile] {
        &self.profiles
    }

    pub fn by_id(&self, app_id: &str) -> Option<&MacProfile> {
        self.profiles
            .iter()
            .find(|profile| profile.app.id.eq_ignore_ascii_case(app_id))
    }

    pub fn by_bundle(&self, bundle_name: &str, bundle_id: Option<&str>) -> Option<&MacProfile> {
        self.profiles
            .iter()
            .find(|profile| profile.matches_bundle(bundle_name, bundle_id))
    }

    pub fn load_profile_file(path: &Path) -> Result<MacProfile, ParseError> {
        let text = fs::read_to_string(path)
            .map_err(|error| ParseError(format!("cannot read {}: {error}", path.display())))?;
        MacProfile::parse(&text)
    }
}

/// Error raised while parsing a profile or reading profile files.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ParseError(pub String);

impl fmt::Display for ParseError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.0)
    }
}

impl std::error::Error for ParseError {}

impl From<ParseError> for io::Error {
    fn from(error: ParseError) -> Self {
        io::Error::new(io::ErrorKind::InvalidData, error.0)
    }
}

fn csv(value: &str) -> Vec<String> {
    value
        .split(',')
        .map(str::trim)
        .filter(|item| !item.is_empty())
        .map(str::to_string)
        .collect()
}

/// Split `"left"|"right"` into its two unquoted parts.
fn split_definition(definition: &str) -> Result<(&str, &str), ParseError> {
    let trimmed = definition.trim();
    let (left, right) = trimmed
        .split_once('|')
        .ok_or_else(|| ParseError(format!("definition needs search|replace: {definition}")))?;
    Ok((ini::unquote(left), ini::unquote(right)))
}

fn parse_search_hex(text: &str) -> Result<Vec<PatternByte>, ParseError> {
    let compact: String = text.chars().filter(|ch| !ch.is_whitespace()).collect();
    if compact.len() % 2 != 0 {
        return Err(ParseError(format!("odd hex digit count: {text}")));
    }
    let bytes = compact.as_bytes();
    let mut out = Vec::with_capacity(compact.len() / 2);
    for pair in bytes.chunks_exact(2) {
        let high = pair[0] as char;
        let low = pair[1] as char;
        out.push(match (high, low) {
            ('?', '?') => PatternByte::Any,
            ('?', digit) => PatternByte::Half {
                value: hex_digit(digit)?,
                high: false,
            },
            (digit, '?') => PatternByte::Half {
                value: hex_digit(digit)? << 4,
                high: true,
            },
            (high, low) => PatternByte::Exact((hex_digit(high)? << 4) | hex_digit(low)?),
        });
    }
    Ok(out)
}

fn parse_plain_hex(text: &str) -> Result<Vec<u8>, ParseError> {
    let compact: String = text.chars().filter(|ch| !ch.is_whitespace()).collect();
    if compact.len() % 2 != 0 {
        return Err(ParseError(format!("odd hex digit count: {text}")));
    }
    let bytes = compact.as_bytes();
    let mut out = Vec::with_capacity(compact.len() / 2);
    for pair in bytes.chunks_exact(2) {
        let high = hex_digit(pair[0] as char)?;
        let low = hex_digit(pair[1] as char)?;
        out.push((high << 4) | low);
    }
    Ok(out)
}

fn hex_digit(ch: char) -> Result<u8, ParseError> {
    ch.to_digit(16)
        .map(|value| value as u8)
        .ok_or_else(|| ParseError(format!("invalid hex digit: {ch}")))
}

#[cfg(test)]
mod tests {
    use super::*;

    const PROFILE: &str = include_str!("../tests/fixtures/mac-profile-sample.ini");

    #[test]
    fn parses_app_and_targets() {
        let profile = MacProfile::parse(PROFILE).unwrap();
        assert_eq!(profile.info_version.as_deref(), Some("1"));
        assert_eq!(profile.app.id, "photoshop");
        assert_eq!(profile.app.bundle_id, "com.adobe.Photoshop");
        assert_eq!(profile.app.bundles, vec!["Adobe Photoshop 2027.app"]);
        assert_eq!(profile.app.architectures, vec![Arch::Arm64, Arch::X86_64]);
        assert_eq!(
            profile.target_files,
            vec![
                "Contents/MacOS/Adobe Photoshop 2027",
                "Contents/Required/UXP/com.adobe.ccx.start/js/28.js"
            ]
        );
        assert!(profile.supports_arch(Arch::Arm64));
        assert!(!profile.supports_arch(Arch::Unknown));
        assert!(profile.matches_bundle("adobe photoshop 2027.app", None));
        assert!(profile.matches_bundle("anything.app", Some("com.adobe.Photoshop")));
    }

    #[test]
    fn parses_patterns_with_wildcards_and_finds_hits() {
        let profile = MacProfile::parse(PROFILE).unwrap();
        let pattern = profile.patches.get("CmpEax63").unwrap();
        assert_eq!(pattern.search.len(), 5);
        assert_eq!(pattern.replace, vec![0xC6, 0x40, 0x00, 0x63, 0x00]);
        assert_eq!(pattern.search[2], PatternByte::Any);
        assert_eq!(
            pattern.search[3],
            PatternByte::Half {
                value: 0x60,
                high: true
            }
        );
        let data = [0x00, 0xC6, 0x40, 0x12, 0x6F, 0x00, 0xFF];
        assert_eq!(pattern.find_all(&data), vec![1]);
        assert!(pattern.is_applied_at(&data, 1) == false);
    }

    #[test]
    fn resolves_exact_build_and_generic_patterns() {
        let profile = MacProfile::parse(PROFILE).unwrap();
        let resolved = profile.resolve("Contents/MacOS/Adobe Photoshop 2027", "28.1.0.12");
        assert_eq!(resolved.pattern_ids, vec!["Generic", "CmpEax63"]);
        let exact = resolved.exact.expect("exact build record");
        assert_eq!(exact.original_sha256.as_deref(), Some("aa"));
        assert_eq!(exact.patched_sha256.as_deref(), Some("bb"));
        let other = profile.resolve("Contents/MacOS/Adobe Photoshop 2027", "28.2.0.1");
        assert_eq!(other.pattern_ids, vec!["Generic"]);
        assert!(other.exact.is_none());
    }

    #[test]
    fn registry_loads_directory_and_looks_up() {
        let dir = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/mac-profiles");
        let registry = Registry::load_dir(&dir).unwrap();
        assert_eq!(registry.profiles().len(), 1);
        assert!(registry.by_id("PHOTOSHOP").is_some());
        assert!(registry.by_bundle("Adobe Photoshop 2027.app", None).is_some());
        assert!(registry.by_id("illustrator").is_none());
    }

    #[test]
    fn rejects_bad_definitions() {
        assert!(MacProfile::parse("[App]\nId=x\n[Patches]\nP=\"ABC\"|\"AB\"").is_err());
        assert!(MacProfile::parse("[Info]\nVersion=1").is_err());
        assert!(MacProfile::parse("[App]\nId=x\n[Patches]\nP=\"AB\"").is_err());
    }
}
