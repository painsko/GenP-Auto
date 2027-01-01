//! CLI integration tests for `genp-engine -ui-scan` and `-ui-patch`.
//!
//! Fixtures are built in a temp dir. The bundle executable is a copy of
//! `/bin/echo` (real thin/universal Mach-O) so the Mach-O checks and the
//! ad-hoc re-sign run for real. No `/Applications` path is touched.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

fn engine() -> PathBuf {
    PathBuf::from(env!("CARGO_BIN_EXE_genp-engine"))
}

struct Fixture {
    root: PathBuf,
    apps: PathBuf,
    profiles: PathBuf,
    out: PathBuf,
}

fn temp_root(name: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("genp-cli-test-{name}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(&dir).unwrap();
    dir
}

const PLIST: &str = r#"<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
<key>CFBundleName</key><string>Adobe Photoshop 2027</string>
<key>CFBundleIdentifier</key><string>com.adobe.Photoshop</string>
<key>CFBundleShortVersionString</key><string>28.1.0</string>
<key>CFBundleVersion</key><string>28.1.0.12</string>
<key>CFBundleExecutable</key><string>Adobe Photoshop 2027</string>
</dict>
</plist>
"#;

const PROFILE: &str = r#"[Info]
Version=1

[App]
Id=photoshop
Name=Adobe Photoshop 2027
BundleId=com.adobe.Photoshop
Bundles=Adobe Photoshop 2027.app
Architectures=arm64,x86_64

[TargetFiles]
1=Contents/Required/UXP/com.adobe.ccx.start/js/28.js

[DefaultPatterns]
Values="LicenseCheck"

[ScriptPatches]
LicenseCheck="oldLicenseCheck()"|"newLicenseCheck()"
"#;

const JS_REL: &str = "Contents/Required/UXP/com.adobe.ccx.start/js/28.js";
const JS_OLD: &str = "var lic = oldLicenseCheck();\n";
const JS_NEW: &str = "var lic = newLicenseCheck();\n";

fn write_bundle(apps: &Path, bundle_name: &str, plist: &str) {
    let app = apps.join(bundle_name);
    fs::create_dir_all(app.join("Contents/MacOS")).unwrap();
    fs::create_dir_all(app.join("Contents/Required/UXP/com.adobe.ccx.start/js")).unwrap();
    let exe_name = bundle_name.trim_end_matches(".app");
    fs::copy("/bin/echo", app.join("Contents/MacOS").join(exe_name)).unwrap();
    fs::write(app.join("Contents/Info.plist"), plist).unwrap();
    fs::write(app.join(JS_REL), JS_OLD).unwrap();
}

fn fixture(name: &str) -> Option<Fixture> {
    if !Path::new("/bin/echo").is_file() {
        eprintln!("skip: /bin/echo not found");
        return None;
    }
    let root = temp_root(name);
    let apps = root.join("Applications");
    let profiles = root.join("profiles");
    fs::create_dir_all(&apps).unwrap();
    fs::create_dir_all(&profiles).unwrap();
    write_bundle(&apps, "Adobe Photoshop 2027.app", PLIST);
    fs::write(profiles.join("photoshop-2027.ini"), PROFILE).unwrap();
    Some(Fixture {
        out: root.join("out").join("result.json"),
        root,
        apps,
        profiles,
    })
}

impl Fixture {
    fn app(&self) -> PathBuf {
        self.apps.join("Adobe Photoshop 2027.app")
    }

    fn js(&self) -> PathBuf {
        self.app().join(JS_REL)
    }

    fn run(&self, mode: &str, extra: &[&str]) -> (i32, String) {
        let mut command = Command::new(engine());
        command
            .arg(mode)
            .arg(&self.out)
            .arg("--apps-root")
            .arg(&self.apps)
            .arg("--profiles-dir")
            .arg(&self.profiles);
        command.args(extra);
        let output = command.output().expect("genp-engine runs");
        let text = fs::read_to_string(&self.out).unwrap_or_default();
        (output.status.code().unwrap_or(-1), text)
    }
}

impl Drop for Fixture {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.root);
    }
}

fn field<'a>(json: &'a str, name: &str) -> &'a str {
    let needle = format!("\"{name}\":");
    let start = json.find(&needle).unwrap_or_else(|| panic!("missing {name} in {json}")) + needle.len();
    let rest = &json[start..];
    let end = rest
        .find(|ch| ch == ',' || ch == '}')
        .unwrap_or(rest.len());
    &rest[..end]
}

#[test]
fn scan_reports_unpatched_js_file_and_valid_json() {
    let Some(f) = fixture("scan") else { return };
    let (code, text) = f.run("-ui-scan", &[]);
    assert_eq!(code, 2, "pending files give exit 2: {text}");
    assert!(text.contains("\"done\":true"), "{text}");
    assert!(text.contains("\"kind\":\"scan\""), "{text}");
    assert_eq!(field(&text, "ok"), "false");
    assert_eq!(field(&text, "total"), "1");
    assert_eq!(field(&text, "needed"), "1");
    assert_eq!(field(&text, "changed"), "0");
    assert!(text.contains("\"status\":\"Unpatched\""), "{text}");
    assert!(text.contains("28.js"), "{text}");
    assert!(text.contains("\"app\":\"Adobe Photoshop 2027\""), "{text}");
    assert!(text.contains("\"phase\":\"DONE\""), "{text}");
}

#[test]
fn scan_with_empty_apps_root_is_ok_and_has_files_array() {
    let f = fixture("empty").unwrap();
    let empty = f.root.join("EmptyApplications");
    fs::create_dir_all(&empty).unwrap();
    let out = f.root.join("out").join("empty.json");
    let output = Command::new(engine())
        .args(["-ui-scan", out.to_str().unwrap(), "--apps-root", empty.to_str().unwrap()])
        .arg("--profiles-dir")
        .arg(&f.profiles)
        .output()
        .unwrap();
    let text = fs::read_to_string(&out).unwrap();
    assert_eq!(output.status.code(), Some(0), "{text}");
    assert!(text.contains("\"done\":true"), "{text}");
    assert_eq!(field(&text, "ok"), "true");
    assert!(text.contains("\"files\":[]"), "{text}");
    assert!(text.contains("No patchable Adobe files were found."), "{text}");
}

#[test]
fn unknown_adobe_app_is_unverified_not_crash() {
    let f = fixture("unknown").unwrap();
    let plist = PLIST
        .replace("com.adobe.Photoshop", "com.adobe.illustrator")
        .replace("Adobe Photoshop 2027", "Adobe Illustrator 2027");
    write_bundle(&f.apps, "Adobe Illustrator 2027.app", &plist);
    let (code, text) = f.run("-ui-scan", &[]);
    assert_eq!(code, 2, "{text}");
    assert!(text.contains("\"app\":\"Adobe Illustrator 2027\""), "{text}");
    assert!(text.contains("\"status\":\"Unverified\"") || text.contains("\"status\":\"Unsupported\""), "{text}");
    assert_eq!(field(&text, "unverified"), "1", "{text}");
}

#[test]
fn patch_dry_run_changes_nothing() {
    let Some(f) = fixture("dryrun") else { return };
    let (code, text) = f.run("-ui-patch", &["--dry-run"]);
    assert_eq!(code, 2, "{text}");
    assert_eq!(field(&text, "changed"), "0");
    assert_eq!(field(&text, "dry_run"), "true");
    assert!(text.contains("Dry run:"), "{text}");
    assert_eq!(fs::read_to_string(f.js()).unwrap(), JS_OLD);
    assert!(!f.app().join(format!("{JS_REL}.bak")).exists());
    assert!(text.contains("\"resign\":[]"), "{text}");
}

#[test]
fn patch_applies_script_creates_backup_and_resigns() {
    let Some(f) = fixture("patch") else { return };
    let (code, text) = f.run("-ui-patch", &["photoshop"]);
    assert_eq!(code, 0, "{text}");
    assert_eq!(field(&text, "ok"), "true");
    assert_eq!(field(&text, "changed"), "1");
    assert_eq!(field(&text, "patched"), "1");
    assert_eq!(field(&text, "needed"), "0");
    assert!(text.contains("\"status\":\"Patched\""), "{text}");
    assert_eq!(fs::read_to_string(f.js()).unwrap(), JS_NEW);
    let bak = f.app().join(format!("{JS_REL}.bak"));
    assert_eq!(fs::read_to_string(&bak).unwrap(), JS_OLD);
    if genp_platform_macos::supported() {
        assert!(text.contains("\"resign\":[{\"bundle\":"), "{text}");
        assert!(text.contains("\"ok\":true,\"signed\":"), "{text}");
        assert!(!text.contains("Re-signing failed"), "{text}");
    }
}

#[test]
fn second_patch_is_a_no_op() {
    let Some(f) = fixture("repeat") else { return };
    let (first_code, first) = f.run("-ui-patch", &[]);
    assert_eq!(first_code, 0, "{first}");
    let (second_code, second) = f.run("-ui-patch", &[]);
    assert_eq!(second_code, 0, "{second}");
    assert_eq!(field(&second, "changed"), "0", "{second}");
    assert_eq!(field(&second, "ok"), "true", "{second}");
    assert!(second.contains("\"status\":\"Patched\""), "{second}");
    assert_eq!(fs::read_to_string(f.js()).unwrap(), JS_NEW);
    assert!(second.contains("\"resign\":[]"), "{second}");
}

#[test]
fn scan_after_patch_reports_patched() {
    let Some(f) = fixture("postscan") else { return };
    let (code, _) = f.run("-ui-patch", &[]);
    assert_eq!(code, 0);
    let (code, text) = f.run("-ui-scan", &[]);
    assert_eq!(code, 0, "{text}");
    assert_eq!(field(&text, "ok"), "true");
    assert_eq!(field(&text, "patched"), "1");
    assert!(text.contains("\"status\":\"Patched\""), "{text}");
}

#[test]
fn unimplemented_ui_mode_keeps_done_false_and_exit_3() {
    let f = fixture("stub").unwrap();
    let out = f.root.join("stub.json");
    let output = Command::new(engine())
        .args(["-ui-topaz-status", out.to_str().unwrap()])
        .output()
        .unwrap();
    assert_eq!(output.status.code(), Some(3));
    let text = fs::read_to_string(&out).unwrap();
    assert!(text.contains("\"done\":false"), "{text}");
}

#[test]
fn missing_result_path_is_a_usage_error() {
    let output = Command::new(engine()).args(["-ui-scan"]).output().unwrap();
    assert_eq!(output.status.code(), Some(2));
}
