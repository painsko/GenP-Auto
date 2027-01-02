//! End-to-end CLI tests for the macOS plugin modes (`-ui-plugins-*`).
//!
//! Fixtures live under `GENP_PLUGINS_ROOT` and use copies of `/bin/echo`
//! (real signed Mach-O, universal) with the real profile search patterns
//! written into the file, so scan/patch/restore + ad-hoc re-sign run for real.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

fn engine() -> PathBuf {
    PathBuf::from(env!("CARGO_BIN_EXE_genp-engine"))
}

fn profiles_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("../../../../mac/profiles/macos")
        .canonicalize()
        .expect("repository profile dir exists")
}

fn temp_root(name: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!(
        "genp-plugins-cli-{name}-{}",
        std::process::id()
    ));
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn hex_bytes(text: &str) -> Vec<u8> {
    text.split_whitespace()
        .map(|part| u8::from_str_radix(part, 16).expect("hex byte"))
        .collect()
}

/// Copy `/bin/echo` and overwrite bytes at the given offsets with patterns.
/// `/bin/echo` is a fat binary whose first slice starts at 0x4000; writing
/// there (instead of appending) keeps the file size and lets
/// `codesign --force --sign -` re-sign it with strict verification.
fn write_macho(dest: &Path, writes: &[(u64, &str)]) {
    fs::create_dir_all(dest.parent().unwrap()).unwrap();
    fs::copy("/bin/echo", dest).unwrap();
    let mut file = fs::OpenOptions::new()
        .read(true)
        .write(true)
        .open(dest)
        .unwrap();
    use std::io::{Seek, SeekFrom, Write};
    for (offset, pattern) in writes {
        file.seek(SeekFrom::Start(*offset)).unwrap();
        file.write_all(&hex_bytes(pattern)).unwrap();
    }
}

const SAPPHIRE_PATTERN: &str = "E0 03 14 AA FD 7B 4A A9 F4 4F 49 A9 F6 57 48 A9 F8 5F 47 A9 FA 67 46 A9 FC 6F 45 A9 FF C3 02 91 C0 03 5F D6 14 00 80 52";
const CONTINUUM_COMMON_PATTERN: &str = "FA 67 BB A9 F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 09 28 82 52";
const CONTINUUM_PLUS_PATTERN: &str = "FC 6F BB A9 F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 FF 43 0C D1 F6 03 04 AA";
const MAXON_MY: &str = "74 65 00 6D 79 2E 6D 61 78 6F 6E 2E 6E 65 74 00 77 65 62 44 6F 6D 61 69";
const MAXON_ID: &str = "3A 2F 2F 69 64 2E 6D 61 78 6F 6E 2E 6E 65 74 00 42 30 30 31 41 33 31 30";
const MAXON_ROOT: &str = "65 73 74 65 64 00 6D 61 78 6F 6E 2E 6E 65 74 00 3F 00 6D 61 2E 75 73 65";

const BCC_PLUS_PLIST: &str = r#"<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.bccplus</string>
<key>CFBundleName</key><string>BCCPlus</string>
<key>CFBundleExecutable</key><string>BCCPlus</string>
<key>CFBundlePackageType</key><string>BNDL</string>
<key>CFBundleShortVersionString</key><string>20.0.2</string>
<key>CFBundleVersion</key><string>20.0.2</string>
</dict></plist>
"#;

const MAXON_PLIST: &str = r#"<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>net.maxon.app-manager</string>
<key>CFBundleName</key><string>Maxon App</string>
<key>CFBundleExecutable</key><string>Maxon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2027.1.1</string>
<key>CFBundleVersion</key><string>2027.1.1</string>
</dict></plist>
"#;

struct Fixture {
    root: PathBuf,
    out: PathBuf,
    cache: PathBuf,
    sapphire: PathBuf,
    continuum_common: PathBuf,
    continuum_plus: PathBuf,
    continuum_plus_bundle: PathBuf,
    maxon_bin: PathBuf,
    maxon_app: PathBuf,
}

impl Fixture {
    fn new(name: &str) -> Option<Self> {
        if !Path::new("/bin/echo").is_file() {
            eprintln!("skip: /bin/echo not found");
            return None;
        }
        let root = temp_root(name);
        let sapphire = root
            .join("Applications/BorisFX/Sapphire 2027 AE/config/libsapphire-ae.dylib");
        let continuum_common = root
            .join("Library/Application Support/BorisFX/Lib/BCCAE/BCC Common 64 AE.dylib");
        let continuum_plus_bundle = root.join(
            "Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/BorisFX/Continuum/BCCPlus.bundle",
        );
        let continuum_plus = continuum_plus_bundle.join("Contents/MacOS/BCCPlus");
        let maxon_app = root.join("Applications/Maxon App.app");
        let maxon_bin = maxon_app.join("Contents/MacOS/Maxon");

        write_macho(&sapphire, &[(0x4000, SAPPHIRE_PATTERN)]);
        write_macho(&continuum_common, &[(0x4000, CONTINUUM_COMMON_PATTERN)]);
        write_macho(&continuum_plus, &[(0x4000, CONTINUUM_PLUS_PATTERN)]);
        fs::write(
            continuum_plus_bundle.join("Contents/Info.plist"),
            BCC_PLUS_PLIST,
        )
        .unwrap();

        write_macho(
            &maxon_bin,
            &[
                (0x4000, MAXON_MY),
                (0x4024, MAXON_ID),
                (0x4048, MAXON_ROOT),
            ],
        );
        fs::write(maxon_app.join("Contents/Info.plist"), MAXON_PLIST).unwrap();

        Some(Fixture {
            out: root.join("out.json"),
            cache: root.join("cache"),
            root,
            sapphire,
            continuum_common,
            continuum_plus,
            continuum_plus_bundle,
            maxon_bin,
            maxon_app,
        })
    }

    fn run(&self, args: &[&str]) -> (i32, String) {
        let output = Command::new(engine())
            .args(args)
            .arg(&self.out)
            .env("GENP_PLUGINS_ROOT", &self.root)
            .env("GENP_MAC_PROFILES_DIR", profiles_dir())
            .env("GENP_UI_CACHE_DIR", &self.cache)
            .output()
            .expect("genp-engine runs");
        let text = fs::read_to_string(&self.out).unwrap_or_default();
        (output.status.code().unwrap_or(-1), text)
    }

    fn cleanup(self) {
        let _ = fs::remove_dir_all(&self.root);
    }
}

fn verify_codesign(path: &Path, deep: bool) -> bool {
    let mut command = Command::new("/usr/bin/codesign");
    command.arg("--verify");
    if deep {
        command.arg("--deep");
    }
    command.arg("--strict").arg(path);
    let output = command.output().expect("codesign runs");
    if !output.status.success() {
        eprintln!(
            "codesign verify failed for {}: {}",
            path.display(),
            String::from_utf8_lossy(&output.stderr)
        );
    }
    output.status.success()
}

fn bak(path: &Path) -> PathBuf {
    let mut name = path.as_os_str().to_os_string();
    name.push(".bak");
    PathBuf::from(name)
}

#[test]
fn plugins_list_install_restore_roundtrip_with_fixture_root() {
    let Some(fixture) = Fixture::new("roundtrip") else {
        return;
    };

    // 1. Status: the three supported suites installed and not patched; planned
    // suites are listed without install or patch state.
    let (code, list) = fixture.run(&["-ui-plugins-list"]);
    assert_eq!(code, 0, "{list}");
    assert!(list.contains("\"schema\":1"), "{list}");
    assert_eq!(list.matches("\"installed\":true").count(), 3, "{list}");
    assert_eq!(
        list.matches("\"state\":\"Not patched\"").count(),
        3,
        "{list}"
    );
    assert_eq!(list.matches("\"planned\":true").count(), 12, "{list}");
    assert_eq!(list.matches("\"state\":\"Planned\"").count(), 12, "{list}");
    assert!(list.contains("\"id\":\"maxon-app-2027\""), "{list}");
    assert!(list.contains("\"id\":\"sapphire-2027\""), "{list}");
    assert!(list.contains("\"id\":\"continuum-2027\""), "{list}");
    assert!(list.contains("\"id\":\"laforge-suite\""), "{list}");

    let (code, planned) = fixture.run(&["-ui-plugins-install", "laforge-suite"]);
    assert_eq!(code, 2, "{planned}");
    assert!(planned.contains("\"ok\":false"), "{planned}");
    assert!(planned.contains("planned and not available"), "{planned}");

    // 2. Patch Sapphire via its suite id (install action on installed suite).
    let (code, install) = fixture.run(&["-ui-plugins-install", "sapphire-2027"]);
    assert_eq!(code, 0, "{install}");
    assert!(install.contains("\"ok\":true"), "{install}");
    assert!(install.contains("\"action\":\"install\""), "{install}");
    assert_eq!(
        install.matches("\"state\":\"Patched\"").count(),
        1,
        "{install}"
    );
    assert!(bak(&fixture.sapphire).is_file());
    assert!(verify_codesign(&fixture.sapphire, false));
    let patched = fs::read(&fixture.sapphire).unwrap();
    let saved = fs::read(bak(&fixture.sapphire)).unwrap();
    assert_ne!(patched, saved);

    // 3. Idempotent second run.
    let (code, again) = fixture.run(&["-ui-plugins-install", "sapphire-2027"]);
    assert_eq!(code, 0, "{again}");
    assert!(again.contains("\"ok\":true"), "{again}");
    assert!(again.contains("already applied"), "{again}");
    assert_eq!(
        again.matches("\"state\":\"Patched\"").count(),
        1,
        "{again}"
    );

    // 4. Patch Continuum (two targets, one inside a .bundle).
    let (code, install) = fixture.run(&["-ui-plugins-install", "continuum-2027"]);
    assert_eq!(code, 0, "{install}");
    assert!(install.contains("\"ok\":true"), "{install}");
    assert!(
        install.contains("Patched 2 file(s)"),
        "unexpected message: {install}"
    );
    assert_eq!(
        install.matches("\"state\":\"Patched\"").count(),
        2,
        "{install}"
    );
    assert!(bak(&fixture.continuum_common).is_file());
    assert!(bak(&fixture.continuum_plus).is_file());
    assert!(verify_codesign(&fixture.continuum_common, false));
    assert!(verify_codesign(&fixture.continuum_plus_bundle, true));

    // 5. Patch Maxon App (bundle re-sign, three patterns).
    let (code, install) = fixture.run(&["-ui-plugins-install", "maxon-app-2027"]);
    assert_eq!(code, 0, "{install}");
    assert!(install.contains("\"ok\":true"), "{install}");
    assert_eq!(
        install.matches("\"state\":\"Patched\"").count(),
        3,
        "{install}"
    );
    assert!(bak(&fixture.maxon_bin).is_file());
    assert!(verify_codesign(&fixture.maxon_app, true));

    // 6. Restore by profile id (what the UI sends from the restore button).
    for profile in ["sapphire-2027", "continuum-2027", "maxon-app"] {
        let (code, restored) = fixture.run(&["-ui-plugins-restore", profile]);
        assert_eq!(code, 0, "{profile}: {restored}");
        assert!(restored.contains("\"ok\":true"), "{profile}: {restored}");
        assert!(restored.contains("\"action\":\"restore\""), "{profile}: {restored}");
    }
    let (code, list) = fixture.run(&["-ui-plugins-list"]);
    assert_eq!(code, 0, "{list}");
    assert_eq!(
        list.matches("\"state\":\"Not patched\"").count(),
        3,
        "{list}"
    );
    assert!(verify_codesign(&fixture.sapphire, false));
    assert!(verify_codesign(&fixture.continuum_common, false));
    assert!(verify_codesign(&fixture.continuum_plus_bundle, true));
    assert!(verify_codesign(&fixture.maxon_app, true));
    for path in [
        &fixture.sapphire,
        &fixture.continuum_common,
        &fixture.continuum_plus,
        &fixture.maxon_bin,
    ] {
        assert!(!bak(path).exists(), "backup still present: {}", path.display());
    }

    fixture.cleanup();
}

#[test]
fn plugins_list_reports_not_installed_and_install_fails_cleanly() {
    let Some(fixture) = Fixture::new("missing") else {
        return;
    };
    // Remove the fixture install tree so nothing is installed.
    fs::remove_dir_all(fixture.root.join("Applications")).unwrap();
    fs::remove_dir_all(fixture.root.join("Library")).unwrap();

    let (code, list) = fixture.run(&["-ui-plugins-list"]);
    assert_eq!(code, 0, "{list}");
    assert_eq!(list.matches("\"installed\":false").count(), 15, "{list}");
    assert_eq!(
        list.matches("\"state\":\"Not installed\"").count(),
        3,
        "{list}"
    );
    assert_eq!(list.matches("\"planned\":true").count(), 12, "{list}");
    assert_eq!(list.matches("\"state\":\"Planned\"").count(), 12, "{list}");

    let (code, install) = fixture.run(&["-ui-plugins-install", "sapphire-2027"]);
    assert_eq!(code, 2, "{install}");
    assert!(install.contains("\"ok\":false"), "{install}");
    assert!(install.contains("Not installed"), "{install}");
    assert!(install.contains("\"status\":{"), "{install}");

    let (code, download) = fixture.run(&["-ui-plugins-download", "sapphire-2027"]);
    assert_eq!(code, 2, "{download}");
    assert!(download.contains("\"ok\":false"), "{download}");

    fixture.cleanup();
}
