//! Read-only inspection of macOS application bundles.
//!
//! Finds installed apps, reads the bundle version from `Contents/Info.plist`
//! (XML plists natively, binary plists through `plutil`), and lists Mach-O
//! code and UXP JavaScript files inside a bundle.

use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

use crate::macho;

/// Info.plist fields the engine needs.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct InfoPlist {
    pub fields: HashMap<String, String>,
}

impl InfoPlist {
    pub fn get(&self, key: &str) -> Option<&str> {
        self.fields.get(key).map(String::as_str)
    }

    /// CFBundleShortVersionString, for example `28.1.0`.
    pub fn short_version(&self) -> Option<&str> {
        self.get("CFBundleShortVersionString")
    }

    /// CFBundleVersion, the build number.
    pub fn build_version(&self) -> Option<&str> {
        self.get("CFBundleVersion")
    }

    pub fn bundle_id(&self) -> Option<&str> {
        self.get("CFBundleIdentifier")
    }

    pub fn executable(&self) -> Option<&str> {
        self.get("CFBundleExecutable")
    }
}

/// An installed application found on disk.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct InstalledApp {
    pub path: PathBuf,
    /// Display name without the `.app` suffix.
    pub name: String,
    pub bundle_id: Option<String>,
    pub version: Option<String>,
    pub build: Option<String>,
    /// Engine profile key, for example `photoshop`, when known.
    pub app_key: Option<String>,
}

/// Default read-only search directories.
pub fn default_search_dirs() -> Vec<PathBuf> {
    let mut dirs = vec![PathBuf::from("/Applications")];
    if let Some(home) = std::env::var_os("HOME") {
        dirs.push(PathBuf::from(home).join("Applications"));
    }
    dirs
}

/// Map a bundle display name to the engine profile key.
pub fn classify_app(name: &str) -> Option<&'static str> {
    let lower = name.to_ascii_lowercase();
    let lower = lower.strip_suffix(".app").unwrap_or(&lower);
    for (prefix, key) in [
        ("adobe photoshop", "photoshop"),
        ("adobe illustrator", "illustrator"),
        ("adobe premiere pro", "premiere-pro"),
        ("adobe after effects", "after-effects"),
        ("adobe indesign", "indesign"),
        ("adobe lightroom classic", "lightroom-classic"),
        ("adobe lightroom", "lightroom"),
        ("adobe acrobat", "acrobat"),
        ("adobe animate", "animate"),
        ("adobe audition", "audition"),
        ("adobe media encoder", "media-encoder"),
        ("adobe bridge", "bridge"),
    ] {
        if lower.starts_with(prefix) {
            return Some(key);
        }
    }
    None
}

/// Decode XML plist entities.
fn decode_entities(text: &str) -> String {
    text.replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&quot;", "\"")
        .replace("&apos;", "'")
        .replace("&amp;", "&")
}

/// Read the top-level string-ish keys of an XML plist in file order.
///
/// Nested dictionaries are flattened in document order; arrays are skipped.
/// Booleans become `true` / `false`.
pub fn parse_plist_xml(xml: &str) -> Vec<(String, String)> {
    let mut out = Vec::new();
    let mut rest = xml;
    while let Some(start) = rest.find("<key>") {
        let after = &rest[start + 5..];
        let Some(end) = after.find("</key>") else {
            break;
        };
        let key = decode_entities(after[..end].trim());
        let mut value_rest = after[end + 6..].trim_start();
        // Skip an array marker: values inside arrays are not top-level fields.
        if value_rest.starts_with("<array") {
            // Find matching </array> with a simple depth counter.
            value_rest = value_rest
                .find("</array>")
                .map(|i| &value_rest[i + 8..])
                .unwrap_or("");
            rest = value_rest;
            continue;
        }
        if value_rest.starts_with("<dict") {
            // Nested dict opening or self-closing: continue scanning inside it.
            let inner = &value_rest[5..];
            rest = inner;
            continue;
        }
        let Some(tag_end) = value_rest.find('>') else {
            break;
        };
        let tag = &value_rest[1..tag_end];
        let self_closing = tag.ends_with('/');
        let tag_name = tag.trim_end_matches('/').trim();
        if self_closing {
            if tag_name == "true" {
                out.push((key, "true".into()));
            } else if tag_name == "false" {
                out.push((key, "false".into()));
            }
            rest = &value_rest[tag_end + 1..];
            continue;
        }
        let body = &value_rest[tag_end + 1..];
        let close = format!("</{tag_name}>");
        let Some(close_at) = body.find(&close) else {
            rest = body;
            continue;
        };
        let raw_value = body[..close_at].trim();
        out.push((key, decode_entities(raw_value)));
        rest = &body[close_at + close.len()..];
    }
    out
}

/// Extract one string field from JSON text, without a JSON crate.
fn json_field(json: &str, key: &str) -> Option<String> {
    let needle = format!("\"{key}\"");
    let at = json.find(&needle)?;
    let after = &json[at + needle.len()..];
    let colon = after.find(':')?;
    let mut chars = after[colon + 1..].chars().peekable();
    while let Some(c) = chars.peek() {
        if c.is_whitespace() {
            chars.next();
        } else {
            break;
        }
    }
    if chars.next()? != '"' {
        return None;
    }
    let mut value = String::new();
    while let Some(c) = chars.next() {
        match c {
            '"' => return Some(value),
            '\\' => match chars.next()? {
                'n' => value.push('\n'),
                't' => value.push('\t'),
                'r' => value.push('\r'),
                'u' => {
                    let mut hex = String::new();
                    for _ in 0..4 {
                        hex.push(chars.next()?);
                    }
                    if let Ok(code) = u32::from_str_radix(&hex, 16) {
                        if let Some(ch) = char::from_u32(code) {
                            value.push(ch);
                        }
                    }
                }
                other => value.push(other),
            },
            c => value.push(c),
        }
    }
    None
}

/// Read `Contents/Info.plist` of an app bundle.
pub fn read_info_plist(app: &Path) -> Option<InfoPlist> {
    let plist = app.join("Contents").join("Info.plist");
    let bytes = fs::read(&plist).ok()?;
    if bytes.starts_with(b"bplist") {
        return read_binary_plist_via_plutil(&plist);
    }
    let xml = String::from_utf8_lossy(&bytes);
    let fields: HashMap<String, String> = parse_plist_xml(&xml).into_iter().collect();
    if fields.is_empty() {
        None
    } else {
        Some(InfoPlist { fields })
    }
}

/// Binary plists are converted with the system `plutil` tool.
fn read_binary_plist_via_plutil(plist: &Path) -> Option<InfoPlist> {
    let output = Command::new("/usr/bin/plutil")
        .args(["-convert", "json", "-o", "-"])
        .arg(plist)
        .output()
        .ok()?;
    if !output.status.success() {
        return None;
    }
    let json = String::from_utf8_lossy(&output.stdout);
    let mut fields = HashMap::new();
    for key in [
        "CFBundleShortVersionString",
        "CFBundleVersion",
        "CFBundleIdentifier",
        "CFBundleExecutable",
        "CFBundleName",
    ] {
        if let Some(value) = json_field(&json, key) {
            fields.insert(key.to_string(), value);
        }
    }
    if fields.is_empty() {
        None
    } else {
        Some(InfoPlist { fields })
    }
}

/// Recursively list files under `dir`, skipping symlinks.
fn walk_files(dir: &Path, out: &mut Vec<PathBuf>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        let path = entry.path();
        let Ok(ft) = entry.file_type() else {
            continue;
        };
        if ft.is_dir() {
            walk_files(&path, out);
        } else if ft.is_file() {
            out.push(path);
        }
    }
}

/// True when the file starts with a Mach-O magic value.
pub fn is_macho_file(path: &Path) -> bool {
    let Ok(mut file) = fs::File::open(path) else {
        return false;
    };
    let mut header = [0u8; 4];
    use std::io::Read;
    if file.read_exact(&mut header).is_err() {
        return false;
    }
    macho::is_macho(&header)
}

/// All Mach-O files inside a bundle, sorted.
pub fn list_macho_files(bundle: &Path) -> Vec<PathBuf> {
    let mut files = Vec::new();
    walk_files(bundle, &mut files);
    let mut result: Vec<PathBuf> = files.into_iter().filter(|p| is_macho_file(p)).collect();
    result.sort();
    result
}

/// True when the path is a UXP JavaScript file inside the bundle.
pub fn is_uxp_js(path: &Path) -> bool {
    let is_js = path
        .extension()
        .map(|e| e.eq_ignore_ascii_case("js"))
        .unwrap_or(false);
    if !is_js {
        return false;
    }
    let lower = path.to_string_lossy().to_ascii_lowercase();
    lower.contains("/uxp/") || lower.contains("/uxp ") || lower.contains("/com.adobe.")
}

/// UXP JavaScript files inside a bundle, sorted.
pub fn list_uxp_js(bundle: &Path) -> Vec<PathBuf> {
    let mut files = Vec::new();
    walk_files(bundle, &mut files);
    let mut result: Vec<PathBuf> = files.into_iter().filter(|p| is_uxp_js(p)).collect();
    result.sort();
    result
}

/// Main executable of a bundle, from Info.plist or the bundle name.
pub fn bundle_executable(app: &Path) -> Option<PathBuf> {
    let info = read_info_plist(app);
    let macos = app.join("Contents").join("MacOS");
    if let Some(name) = info.as_ref().and_then(|i| i.executable()) {
        let candidate = macos.join(name);
        if candidate.is_file() {
            return Some(candidate);
        }
    }
    let stem = app.file_stem()?.to_string_lossy().into_owned();
    let candidate = macos.join(&stem);
    if candidate.is_file() {
        return Some(candidate);
    }
    None
}

/// Read one installed app. Returns `None` when the path is not a bundle.
pub fn read_app(app: &Path) -> Option<InstalledApp> {
    if app.extension().map(|e| e != "app").unwrap_or(true) {
        return None;
    }
    let info = read_info_plist(app);
    let name = app
        .file_stem()
        .map(|s| s.to_string_lossy().into_owned())
        .unwrap_or_default();
    let version = info
        .as_ref()
        .and_then(|i| i.short_version())
        .map(str::to_string);
    let build = info
        .as_ref()
        .and_then(|i| i.build_version())
        .map(str::to_string);
    Some(InstalledApp {
        path: app.to_path_buf(),
        app_key: classify_app(&name).map(str::to_string),
        bundle_id: info.as_ref().and_then(|i| i.bundle_id()).map(str::to_string),
        name,
        version,
        build,
    })
}

/// Scan search directories (read-only) for `.app` bundles.
///
/// Finds bundles directly in each search dir and one product-folder level
/// below it, because Adobe installs apps as
/// `/Applications/Adobe After Effects 2027/Adobe After Effects 2027.app`.
pub fn find_installed_apps(search_dirs: &[PathBuf]) -> Vec<InstalledApp> {
    let mut apps = Vec::new();
    for dir in search_dirs {
        let Ok(entries) = fs::read_dir(dir) else {
            continue;
        };
        for entry in entries.flatten() {
            let path = entry.path();
            if let Some(app) = read_app(&path) {
                apps.push(app);
                continue;
            }
            if !path.is_dir() {
                continue;
            }
            let Ok(sub_entries) = fs::read_dir(&path) else {
                continue;
            };
            for sub_entry in sub_entries.flatten() {
                if let Some(app) = read_app(&sub_entry.path()) {
                    apps.push(app);
                }
            }
        }
    }
    apps.sort_by(|a, b| a.name.cmp(&b.name));
    apps
}

/// Installed Adobe apps found on this machine.
pub fn find_adobe_apps() -> Vec<InstalledApp> {
    find_installed_apps(&default_search_dirs())
        .into_iter()
        .filter(|a| a.app_key.is_some())
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;

    const SAMPLE_PLIST: &str = r#"<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Adobe Photoshop 2027</string>
    <key>CFBundleIdentifier</key>
    <string>com.adobe.Photoshop</string>
    <key>CFBundleShortVersionString</key>
    <string>28.1.0</string>
    <key>CFBundleVersion</key>
    <string>28.1.0.12</string>
    <key>CFBundleExecutable</key>
    <string>Adobe Photoshop 2027</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
</dict>
</plist>
"#;

    #[test]
    fn parses_xml_plist_fields() {
        let fields: HashMap<String, String> = parse_plist_xml(SAMPLE_PLIST).into_iter().collect();
        assert_eq!(fields.get("CFBundleShortVersionString").map(String::as_str), Some("28.1.0"));
        assert_eq!(fields.get("CFBundleVersion").map(String::as_str), Some("28.1.0.12"));
        assert_eq!(fields.get("CFBundleIdentifier").map(String::as_str), Some("com.adobe.Photoshop"));
        assert_eq!(fields.get("NSHighResolutionCapable").map(String::as_str), Some("true"));
    }

    #[test]
    fn skips_array_values_and_reads_later_keys() {
        let xml = "<plist><dict><key>CFBundleDocumentTypes</key><array><dict><key>CFBundleTypeName</key><string>PSD</string></dict></array><key>CFBundleShortVersionString</key><string>1.2.3</string></dict></plist>";
        let fields: HashMap<String, String> = parse_plist_xml(xml).into_iter().collect();
        assert_eq!(fields.get("CFBundleShortVersionString").map(String::as_str), Some("1.2.3"));
        assert!(!fields.contains_key("CFBundleTypeName"));
    }

    #[test]
    fn classifies_adobe_app_names() {
        assert_eq!(classify_app("Adobe Photoshop 2027"), Some("photoshop"));
        assert_eq!(classify_app("Adobe Illustrator 2027.app"), Some("illustrator"));
        assert_eq!(classify_app("Adobe Premiere Pro 2025"), Some("premiere-pro"));
        assert_eq!(classify_app("Adobe After Effects 2025"), Some("after-effects"));
        assert_eq!(classify_app("Adobe Lightroom Classic"), Some("lightroom-classic"));
        assert_eq!(classify_app("Safari"), None);
    }

    #[test]
    fn reads_info_plist_of_app_bundle() {
        let dir = std::env::temp_dir().join(format!("genp-bundle-test-{}", std::process::id()));
        let app = dir.join("Adobe Photoshop 2027.app");
        let contents = app.join("Contents");
        fs::create_dir_all(&contents).unwrap();
        fs::write(contents.join("Info.plist"), SAMPLE_PLIST).unwrap();

        let info = read_info_plist(&app).expect("info plist");
        assert_eq!(info.short_version(), Some("28.1.0"));
        assert_eq!(info.build_version(), Some("28.1.0.12"));
        assert_eq!(info.executable(), Some("Adobe Photoshop 2027"));

        let installed = read_app(&app).expect("app");
        assert_eq!(installed.name, "Adobe Photoshop 2027");
        assert_eq!(installed.app_key.as_deref(), Some("photoshop"));
        assert_eq!(installed.version.as_deref(), Some("28.1.0"));

        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn finds_app_inside_product_folder() {
        let dir = std::env::temp_dir().join(format!("genp-bundle-nested-{}", std::process::id()));
        let product = dir.join("Adobe After Effects 2027");
        let app = product.join("Adobe After Effects 2027.app");
        let contents = app.join("Contents");
        fs::create_dir_all(&contents).unwrap();
        fs::write(contents.join("Info.plist"), SAMPLE_PLIST).unwrap();

        let found = find_installed_apps(std::slice::from_ref(&dir));
        assert!(found.iter().any(|a| a.name == "Adobe After Effects 2027"));
        assert!(found.iter().any(|a| a.app_key.as_deref() == Some("after-effects")));

        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn finds_uxp_js_and_macho_files() {
        let dir = std::env::temp_dir().join(format!("genp-bundle-scan-{}", std::process::id()));
        let app = dir.join("Demo.app");
        let contents = app.join("Contents");
        let uxp = contents.join("Resources").join("UXP").join("extensions");
        fs::create_dir_all(&uxp).unwrap();
        fs::write(uxp.join("4.js"), "console.log(1);").unwrap();
        fs::write(contents.join("Resources").join("readme.txt"), "text").unwrap();
        // Synthetic Mach-O header bytes.
        fs::write(contents.join("MacOS"), "").ok();
        fs::write(contents.join("demo"), [0xcf, 0xfa, 0xed, 0xfe, 0, 0, 0, 0]).unwrap();

        let js = list_uxp_js(&app);
        assert_eq!(js.len(), 1);
        assert!(js[0].ends_with("4.js"));
        let mach = list_macho_files(&app);
        assert_eq!(mach.len(), 1);
        assert!(mach[0].ends_with("demo"));

        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn json_field_reads_plutil_output() {
        let json = r#"{"CFBundleShortVersionString":"28.1.0","CFBundleVersion":"28.1.0.12","Nested":"x"}"#;
        assert_eq!(json_field(json, "CFBundleShortVersionString").as_deref(), Some("28.1.0"));
        assert_eq!(json_field(json, "Missing"), None);
    }
}
