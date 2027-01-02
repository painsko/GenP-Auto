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
const SAPPHIRE_PATTERN_X64: &str = "85 C9 7E 1D 85 C0 74 3A 4C 89 E7 E8 B2 53 16 01 89 D8 48 83 C4 58 5B 41 5C 41 5D 41 5E 41 5F 5D C3";
const CONTINUUM_COMMON_PATTERN: &str = "FA 67 BB A9 F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 09 28 82 52";
const CONTINUUM_COMMON_PATTERN_X64: &str = "55 48 89 E5 41 57 41 56 41 54 53 B8 50 11 00 00 E8 E7 4A A8 00 48 29 C4 48 8B 05 89 3D D0 00 48";
const CONTINUUM_PLUS_PATTERN: &str = "FC 6F BB A9 F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 FF 43 0C D1 F6 03 04 AA";
const CONTINUUM_PLUS_PATTERN_X64: &str = "55 48 89 E5 41 57 41 56 41 55 41 54 53 48 81 EC 38 03 00 00 4D 89 C6 49 89 D7 49 89 F4 48 89 FB";
const PIXEL_SORTER_PATTERN: &str = "FF 83 06 D1 FC 6F 17 A9 F4 4F 18 A9 FD 7B 19 A9";
const PIXEL_SORTER_PATTERN_X64: &str = "55 48 89 E5 41 56 53 48 81 EC 70 01 00 00 48 89";
const PIXEL_SORTER_CRASH_A: &str = "E0 5B 49 F9 60 00 00 B4 E0 5F 09 F9 2E 92 06 94";
const PIXEL_SORTER_CRASH_B: &str = "E0 47 49 F9 60 00 00 B4 E0 4B 09 F9 2A 92 06 94";
const PIXEL_SORTER_CRASH_C: &str = "E0 3B 49 F9 60 00 00 B4 E0 3F 09 F9 26 92 06 94";
const PIXEL_SORTER_CRASH_D: &str = "60 22 40 F9 60 00 00 B4 60 26 00 F9 C6 76 06 94";
const PIXEL_SORTER_CRASH_E: &str = "60 22 40 F9 E0 FD FF B5 F0 FF FF 17 FC 6F BE A9";
const PIXEL_SORTER_CRASH_X64: &str = "48 8B 7B 40 48 85 FF 74 09 48 89 7B 48 E8 E0 7A";
const DEEP_GLOW_ARM64_IS_LICENSED: &str = "68 0D 00 D0 08 A1 08 91 09 01 40 39 3F 01 00 71 08 05 40 B9 04 19 41 7A E0 07 9F 1A C0 03 5F D6";
const DEEP_GLOW_ARM64_DYNAMIC: &str = "E9 13 89 1A 08 01 09 2A 28 90 01 B9 00 00 80 52";
const DEEP_GLOW_ARM64_SETUP: &str = "E9 13 89 1A 28 01 08 2A 68 92 01 B9 AE FF FF 17";
const DEEP_GLOW_X64_IS_LICENSED: &str = "55 48 89 E5 80 3D 17 79 1C 00 00 0F 95 C0 83 3D";
const DEEP_GLOW_X64_DYNAMIC: &str = "C1 E0 14 09 D0 89 86 90 01 00 00 31 C0 5D C3";
const DEEP_GLOW_X64_SETUP: &str = "0F B6 C1 C1 E0 14 09 D0 89 86 90 01 00 00 E9 D3";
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

const PIXEL_SORTER_PLIST: &str = r#"<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.pss.AEPixelSorter3</string>
<key>CFBundleName</key><string>PixelSorter3</string>
<key>CFBundleExecutable</key><string>PixelSorter3</string>
<key>CFBundlePackageType</key><string>BNDL</string>
<key>CFBundleShortVersionString</key><string>3.1.0</string>
<key>CFBundleVersion</key><string>3.1.0</string>
</dict></plist>
"#;

const DEEP_GLOW_PLIST: &str = r#"<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.adobe.AfterEffects.DeepGlow2</string>
<key>CFBundleName</key><string>DeepGlow2</string>
<key>CFBundleExecutable</key><string>DeepGlow2</string>
<key>CFBundlePackageType</key><string>BNDL</string>
<key>CFBundleShortVersionString</key><string>1.1.0</string>
<key>CFBundleVersion</key><string>1.1.0</string>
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
    pixel_sorter_bundle: PathBuf,
    pixel_sorter_bin: PathBuf,
    deep_glow_bundle: PathBuf,
    deep_glow_bin: PathBuf,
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
            .join("Applications/BorisFX/Sapphire 2027 Adobe/config/libsapphire-ae.dylib");
        let continuum_common = root
            .join("Library/Application Support/BorisFX/Lib/BCCAE/BCC Common 64 AE.dylib");
        let continuum_plus_bundle = root.join(
            "Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/BorisFX/Continuum/BCCPlus.bundle",
        );
        let continuum_plus = continuum_plus_bundle.join("Contents/MacOS/BCCPlus");
        let pixel_sorter_bundle = root.join(
            "Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/PixelSorter3.plugin",
        );
        let pixel_sorter_bin = pixel_sorter_bundle.join("Contents/MacOS/PixelSorter3");
        let deep_glow_bundle = root.join(
            "Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/DeepGlow2.plugin",
        );
        let deep_glow_bin = deep_glow_bundle.join("Contents/MacOS/DeepGlow2");
        let maxon_app = root.join("Applications/Maxon App.app");
        let maxon_bin = maxon_app.join("Contents/MacOS/Maxon");

        write_macho(
            &sapphire,
            &[
                (0x4000, SAPPHIRE_PATTERN),
                (0x4100, SAPPHIRE_PATTERN_X64),
            ],
        );
        write_macho(
            &continuum_common,
            &[
                (0x4000, CONTINUUM_COMMON_PATTERN),
                (0x4100, CONTINUUM_COMMON_PATTERN_X64),
            ],
        );
        write_macho(
            &continuum_plus,
            &[
                (0x4000, CONTINUUM_PLUS_PATTERN),
                (0x4100, CONTINUUM_PLUS_PATTERN_X64),
            ],
        );
        fs::write(
            continuum_plus_bundle.join("Contents/Info.plist"),
            BCC_PLUS_PLIST,
        )
        .unwrap();
        let status = Command::new("/usr/bin/codesign")
            .args([
                "--force",
                "--sign",
                "-",
                "--timestamp=none",
                "--identifier",
                "test.bccplus",
            ])
            .arg(&continuum_plus_bundle)
            .status()
            .expect("codesign runs");
        assert!(status.success(), "fixture bundle signs");

        write_macho(
            &pixel_sorter_bin,
            &[
                (0x4000, PIXEL_SORTER_PATTERN),
                (0x4100, PIXEL_SORTER_PATTERN_X64),
                (0x4200, PIXEL_SORTER_CRASH_A),
                (0x4240, PIXEL_SORTER_CRASH_B),
                (0x4280, PIXEL_SORTER_CRASH_C),
                (0x42C0, PIXEL_SORTER_CRASH_D),
                (0x4300, PIXEL_SORTER_CRASH_E),
                (0x4340, PIXEL_SORTER_CRASH_X64),
            ],
        );
        fs::write(
            pixel_sorter_bundle.join("Contents/Info.plist"),
            PIXEL_SORTER_PLIST,
        )
        .unwrap();
        let status = Command::new("/usr/bin/codesign")
            .args([
                "--force",
                "--sign",
                "-",
                "--timestamp=none",
                "--identifier",
                "com.pss.AEPixelSorter3",
            ])
            .arg(&pixel_sorter_bundle)
            .status()
            .expect("codesign runs");
        assert!(status.success(), "pixel sorter fixture bundle signs");

        write_macho(
            &deep_glow_bin,
            &[
                (0x4500, DEEP_GLOW_ARM64_IS_LICENSED),
                (0x4540, DEEP_GLOW_ARM64_DYNAMIC),
                (0x4580, DEEP_GLOW_ARM64_SETUP),
                (0x45C0, DEEP_GLOW_X64_IS_LICENSED),
                (0x4600, DEEP_GLOW_X64_DYNAMIC),
                (0x4640, DEEP_GLOW_X64_SETUP),
            ],
        );
        fs::write(
            deep_glow_bundle.join("Contents/Info.plist"),
            DEEP_GLOW_PLIST,
        )
        .unwrap();
        let status = Command::new("/usr/bin/codesign")
            .args([
                "--force",
                "--sign",
                "-",
                "--timestamp=none",
                "--identifier",
                "com.adobe.AfterEffects.DeepGlow2",
            ])
            .arg(&deep_glow_bundle)
            .status()
            .expect("codesign runs");
        assert!(status.success(), "deep glow fixture bundle signs");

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
            pixel_sorter_bundle,
            pixel_sorter_bin,
            deep_glow_bundle,
            deep_glow_bin,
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

fn bundle_backup_dir(bundle: &Path) -> PathBuf {
    let mut name = bundle.as_os_str().to_os_string();
    name.push(".genp-backup");
    PathBuf::from(name)
}

#[test]
fn plugins_list_install_restore_roundtrip_with_fixture_root() {
    let Some(fixture) = Fixture::new("roundtrip") else {
        return;
    };

    // 1. Status: the five supported suites installed and not patched; planned
    // suites are listed without install or patch state.
    let (code, list) = fixture.run(&["-ui-plugins-list"]);
    assert_eq!(code, 0, "{list}");
    assert!(list.contains("\"schema\":1"), "{list}");
    assert_eq!(list.matches("\"installed\":true").count(), 5, "{list}");
    assert_eq!(
        list.matches("\"state\":\"Not patched\"").count(),
        5,
        "{list}"
    );
    assert_eq!(list.matches("\"planned\":true").count(), 10, "{list}");
    assert_eq!(list.matches("\"state\":\"Planned\"").count(), 10, "{list}");
    assert!(list.contains("\"id\":\"maxon-app-2027\""), "{list}");
    assert!(list.contains("\"id\":\"sapphire-2027\""), "{list}");
    assert!(list.contains("\"id\":\"continuum-2027\""), "{list}");
    assert!(list.contains("\"id\":\"pixel-sorter-3\""), "{list}");
    assert!(list.contains("\"id\":\"deep-glow-2\""), "{list}");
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
    let original_plus = fs::read(&fixture.continuum_plus).unwrap();
    let original_code_resources = fs::read(
        fixture
            .continuum_plus_bundle
            .join("Contents/_CodeSignature/CodeResources"),
    )
    .unwrap();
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
    let plus_backup =
        bundle_backup_dir(&fixture.continuum_plus_bundle).join("Contents/MacOS/BCCPlus.bak");
    assert!(plus_backup.is_file());
    assert!(
        !bak(&fixture.continuum_plus).exists(),
        "backup must stay outside the bundle"
    );
    assert_eq!(
        fs::read(&plus_backup).unwrap(),
        original_plus,
        "bundle re-sign must leave the backup untouched"
    );
    assert!(verify_codesign(&fixture.continuum_common, false));
    assert!(verify_codesign(&fixture.continuum_plus_bundle, true));

    // 5. Patch Pixel Sorter 3 (two slices, bundle-contained target).
    let original_pixel = fs::read(&fixture.pixel_sorter_bin).unwrap();
    let original_pixel_code_resources = fs::read(
        fixture
            .pixel_sorter_bundle
            .join("Contents/_CodeSignature/CodeResources"),
    )
    .unwrap();
    let (code, install) = fixture.run(&["-ui-plugins-install", "pixel-sorter-3"]);
    assert_eq!(code, 0, "{install}");
    assert!(install.contains("\"ok\":true"), "{install}");
    assert!(install.contains("Patched 1 file(s)"), "{install}");
    assert_eq!(
        install.matches("\"state\":\"Patched\"").count(),
        3,
        "{install}"
    );
    let pixel_backup = bundle_backup_dir(&fixture.pixel_sorter_bundle)
        .join("Contents/MacOS/PixelSorter3.bak");
    assert!(pixel_backup.is_file());
    assert!(!bak(&fixture.pixel_sorter_bin).exists());
    assert_eq!(
        fs::read(&pixel_backup).unwrap(),
        original_pixel,
        "pixel sorter backup must stay untouched"
    );
    assert!(verify_codesign(&fixture.pixel_sorter_bundle, true));

    // 6. Patch Deep Glow 2 (three patterns per slice, bundle-contained).
    let original_deep_glow = fs::read(&fixture.deep_glow_bin).unwrap();
    let original_deep_glow_code_resources = fs::read(
        fixture
            .deep_glow_bundle
            .join("Contents/_CodeSignature/CodeResources"),
    )
    .unwrap();
    let (code, install) = fixture.run(&["-ui-plugins-install", "deep-glow-2"]);
    assert_eq!(code, 0, "{install}");
    assert!(install.contains("\"ok\":true"), "{install}");
    assert!(install.contains("Patched 1 file(s)"), "{install}");
    assert_eq!(
        install.matches("\"state\":\"Patched\"").count(),
        4,
        "{install}"
    );
    let deep_glow_backup = bundle_backup_dir(&fixture.deep_glow_bundle)
        .join("Contents/MacOS/DeepGlow2.bak");
    assert!(deep_glow_backup.is_file());
    assert!(!bak(&fixture.deep_glow_bin).exists());
    assert_eq!(
        fs::read(&deep_glow_backup).unwrap(),
        original_deep_glow,
        "deep glow backup must stay untouched"
    );
    assert!(verify_codesign(&fixture.deep_glow_bundle, true));

    // 7. Patch Maxon App (bundle re-sign, three patterns).
    let (code, install) = fixture.run(&["-ui-plugins-install", "maxon-app-2027"]);
    assert_eq!(code, 0, "{install}");
    assert!(install.contains("\"ok\":true"), "{install}");
    assert_eq!(
        install.matches("\"state\":\"Patched\"").count(),
        5,
        "{install}"
    );
    let maxon_backup =
        bundle_backup_dir(&fixture.maxon_app).join("Contents/MacOS/Maxon.bak");
    assert!(maxon_backup.is_file());
    assert!(!bak(&fixture.maxon_bin).exists());
    assert!(verify_codesign(&fixture.maxon_app, true));

    // 8. Restore by profile id (what the UI sends from the restore button).
    for profile in [
        "sapphire-2027",
        "continuum-2027",
        "pixel-sorter-3",
        "deep-glow-2",
        "maxon-app",
    ] {
        let (code, restored) = fixture.run(&["-ui-plugins-restore", profile]);
        assert_eq!(code, 0, "{profile}: {restored}");
        assert!(restored.contains("\"ok\":true"), "{profile}: {restored}");
        assert!(restored.contains("\"action\":\"restore\""), "{profile}: {restored}");
    }
    let (code, list) = fixture.run(&["-ui-plugins-list"]);
    assert_eq!(code, 0, "{list}");
    assert_eq!(
        list.matches("\"state\":\"Not patched\"").count(),
        5,
        "{list}"
    );
    assert!(verify_codesign(&fixture.sapphire, false));
    assert!(verify_codesign(&fixture.continuum_common, false));
    assert!(verify_codesign(&fixture.continuum_plus_bundle, true));
    assert!(verify_codesign(&fixture.pixel_sorter_bundle, true));
    assert!(verify_codesign(&fixture.deep_glow_bundle, true));
    assert!(verify_codesign(&fixture.maxon_app, true));
    assert_eq!(
        fs::read(&fixture.continuum_plus).unwrap(),
        original_plus,
        "restore must return the original bundle binary"
    );
    assert_eq!(
        fs::read(
            fixture
                .continuum_plus_bundle
                .join("Contents/_CodeSignature/CodeResources")
        )
        .unwrap(),
        original_code_resources,
        "restore must return the original bundle signature"
    );
    assert_eq!(
        fs::read(&fixture.pixel_sorter_bin).unwrap(),
        original_pixel,
        "restore must return the original pixel sorter binary"
    );
    assert_eq!(
        fs::read(
            fixture
                .pixel_sorter_bundle
                .join("Contents/_CodeSignature/CodeResources")
        )
        .unwrap(),
        original_pixel_code_resources,
        "restore must return the original pixel sorter signature"
    );
    assert_eq!(
        fs::read(&fixture.deep_glow_bin).unwrap(),
        original_deep_glow,
        "restore must return the original deep glow binary"
    );
    assert_eq!(
        fs::read(
            fixture
                .deep_glow_bundle
                .join("Contents/_CodeSignature/CodeResources")
        )
        .unwrap(),
        original_deep_glow_code_resources,
        "restore must return the original deep glow signature"
    );
    assert!(!bundle_backup_dir(&fixture.continuum_plus_bundle).exists());
    assert!(!bundle_backup_dir(&fixture.pixel_sorter_bundle).exists());
    assert!(!bundle_backup_dir(&fixture.deep_glow_bundle).exists());
    assert!(!bundle_backup_dir(&fixture.maxon_app).exists());
    for path in [
        &fixture.sapphire,
        &fixture.continuum_common,
        &fixture.continuum_plus,
        &fixture.pixel_sorter_bin,
        &fixture.deep_glow_bin,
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
        5,
        "{list}"
    );
    assert_eq!(list.matches("\"planned\":true").count(), 10, "{list}");
    assert_eq!(list.matches("\"state\":\"Planned\"").count(), 10, "{list}");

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
