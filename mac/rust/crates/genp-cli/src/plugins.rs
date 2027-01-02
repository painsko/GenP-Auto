//! `-ui-plugins-*` handlers for the macOS Rust engine.
//!
//! The Tauri Plugins screen reads the same JSON contract as the Windows AutoIt
//! engine (`_PluginsStatusJson` / `_PluginsActionJson` in `includes/plugins.au3`).
//! On macOS there is no installer download; the engine detects installed
//! plugin suites at their fixed install locations and applies the verified
//! Mac profiles from `mac/profiles/macos/*.ini`.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, ExitCode};

use genp_core::backup::{backup_path, restore_backup, FileState, RestoreOutcome};
use genp_core::hash::sha256_file;
use genp_core::profile::{MacProfile, Registry};
use genp_platform_macos::codesign;

use crate::engine::{self, ApplyOutcome, ScanOptions};
use crate::json;

const NOT_INSTALLED: &str = "Not installed. Install the official macOS package first.";
const DOWNLOAD_UNAVAILABLE: &str =
    "Downloading plugin installers is not available in the macOS engine. Install the official macOS package, then use Install to patch it.";
const PLANNED_UNAVAILABLE: &str = "This plugin package is planned and not available yet.";

struct HostDef {
    id: &'static str,
    name: &'static str,
    order: u32,
    process: &'static str,
}

const HOSTS: &[HostDef] = &[
    HostDef {
        id: "after-effects",
        name: "After Effects",
        order: 1,
        process: "After Effects",
    },
    HostDef {
        id: "premiere-pro",
        name: "Premiere Pro",
        order: 2,
        process: "Adobe Premiere Pro",
    },
    HostDef {
        id: "davinci-resolve",
        name: "DaVinci Resolve",
        order: 3,
        process: "DaVinci Resolve",
    },
    HostDef {
        id: "cinema4d",
        name: "Cinema 4D",
        order: 4,
        process: "Cinema 4D",
    },
];

#[derive(Clone, Copy, Debug)]
enum Base {
    /// Target files are relative to the installed Maxon App bundle.
    MaxonBundle,
    /// Target files are relative to this fixed install directory.
    Fixed(&'static str),
    /// Target files are absolute paths.
    Absolute,
}

#[derive(Debug)]
struct SuiteDef {
    id: &'static str,
    name: &'static str,
    vendor: &'static str,
    version: &'static str,
    hosts: &'static [&'static str],
    profile_id: &'static str,
    /// Version key used by the profile `[CustomPatterns]` file|version keys.
    pattern_version: &'static str,
    base: Base,
    required: bool,
    planned: bool,
    note: &'static str,
    includes: &'static str,
}

const SUITES: &[SuiteDef] = &[
    SuiteDef {
        id: "maxon-app-2027",
        name: "Maxon App",
        vendor: "Maxon",
        version: "2027.1.1",
        hosts: &["after-effects", "premiere-pro", "davinci-resolve", "cinema4d"],
        profile_id: "maxon-app",
        pattern_version: "2027.1.1",
        base: Base::MaxonBundle,
        required: false,
        planned: false,
        note: "",
        includes: "",
    },
    SuiteDef {
        id: "sapphire-2027",
        name: "Boris FX Sapphire",
        vendor: "Boris FX",
        version: "2027.0.1",
        hosts: &["after-effects", "premiere-pro"],
        profile_id: "sapphire-2027",
        pattern_version: "2027.01",
        base: Base::Fixed("/Applications/BorisFX/Sapphire 2027 Adobe"),
        required: false,
        planned: false,
        note: "",
        includes: "",
    },
    SuiteDef {
        id: "continuum-2027",
        name: "Boris FX Continuum 2027 Adobe",
        vendor: "Boris FX",
        version: "2027.0.2",
        hosts: &["after-effects", "premiere-pro"],
        profile_id: "continuum-2027",
        pattern_version: "2027.0.2",
        base: Base::Absolute,
        required: false,
        planned: false,
        note: "",
        includes: "",
    },
    SuiteDef {
        id: "redgiant-2027",
        name: "Red Giant 2027",
        vendor: "Maxon",
        version: "2027.1.0",
        hosts: &["after-effects", "premiere-pro"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "macOS support is planned; the Windows catalogue already ships Red Giant 2027.1.0",
        includes: "Universe, Red Giant VFX, Trapcode, Magic Bullet, Maxon Studio",
    },
    SuiteDef {
        id: "laforge-suite",
        name: "LaForge Suite",
        vendor: "LaForge",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "37 effects: Crates effects, CRT Factory, VHS, Hologram, Aurora",
        includes: "",
    },
    SuiteDef {
        id: "revision",
        name: "RE:Vision",
        vendor: "RE:Vision",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "Twixtor, RSMB, DEFlicker, DE:Noise, FieldsKit, RE:Fill, RE:Flex, RE:Grade, RE:Lens, RE:Map, RE:Match, REZup, ShadeShape, SmoothKit, Video Gogh, PVFeather (disabled)",
        includes: "",
    },
    SuiteDef {
        id: "videocopilot-optical-flares",
        name: "Video Copilot Optical Flares",
        vendor: "Video Copilot",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "Optical Flares for After Effects",
        includes: "",
    },
    SuiteDef {
        id: "videocopilot-fx-console",
        name: "Video Copilot FX Console",
        vendor: "Video Copilot",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "Free script and panel (ScriptUI)",
        includes: "",
    },
    SuiteDef {
        id: "deep-glow-2",
        name: "Deep Glow 2",
        vendor: "Plugin Everything",
        version: "1.1.0",
        hosts: &["after-effects"],
        profile_id: "deep-glow-2",
        pattern_version: "1.1.0",
        base: Base::Absolute,
        required: false,
        planned: false,
        note: "",
        includes: "",
    },
    SuiteDef {
        id: "twitch",
        name: "twitch",
        vendor: "Video Copilot",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "Glitch effect",
        includes: "",
    },
    SuiteDef {
        id: "glitchify",
        name: "Glitchify",
        vendor: "Glitchify",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "Glitch effect",
        includes: "",
    },
    SuiteDef {
        id: "crates-godrays",
        name: "Crate's Godrays",
        vendor: "Crates",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "Light rays effect",
        includes: "",
    },
    SuiteDef {
        id: "pixel-sorter-3",
        name: "Pixel Sorter 3",
        vendor: "Pixel Sorter Studio",
        version: "3.1.0",
        hosts: &["after-effects", "premiere-pro"],
        profile_id: "pixel-sorter-3",
        pattern_version: "3.1.0",
        base: Base::Absolute,
        required: false,
        planned: false,
        note: "",
        includes: "",
    },
    SuiteDef {
        id: "animation-composer-4",
        name: "Animation Composer 4",
        vendor: "Mister Horse",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "Animation tool and panel",
        includes: "",
    },
    SuiteDef {
        id: "flow-1-5-2",
        name: "Flow 1.5.2",
        vendor: "aescripts",
        version: "",
        hosts: &["after-effects"],
        profile_id: "",
        pattern_version: "",
        base: Base::Absolute,
        required: false,
        planned: true,
        note: "Easing panel (CEP extension)",
        includes: "",
    },
];

struct TargetFile {
    /// Profile target string (relative to base or absolute), used for pattern
    /// lookups (`MacProfile::resolve`).
    rel: String,
    path: PathBuf,
    /// Enclosing `.app`, `.bundle` or `.plugin` code item, when the target lives in one.
    code_item: Option<PathBuf>,
}

struct PatchInfo {
    state: &'static str,
    verified: usize,
    total: usize,
}

fn safe_id(value: &str) -> bool {
    !value.is_empty()
        && value.len() <= 64
        && value
            .chars()
            .all(|ch| ch.is_ascii_alphanumeric() || ch == '-' || ch == '_')
}

/// Root used to resolve hard-coded install paths. Tests set
/// `GENP_PLUGINS_ROOT` to a temp fixture tree; production uses `/`.
fn plugins_root() -> PathBuf {
    std::env::var_os("GENP_PLUGINS_ROOT")
        .filter(|value| !value.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("/"))
}

fn remap_with_root(root: &Path, absolute: &str) -> PathBuf {
    root.join(absolute.trim_start_matches('/'))
}

fn host_running(id: &str) -> bool {
    let needle = match id {
        "after-effects" => "after effects",
        "premiere-pro" => "adobe premiere pro",
        "davinci-resolve" => "davinci resolve",
        "cinema4d" => "cinema 4d",
        _ => return false,
    };
    let Ok(output) = Command::new("/bin/ps").args(["-ax", "-o", "comm="]).output() else {
        return false;
    };
    let text = String::from_utf8_lossy(&output.stdout);
    text.lines().any(|line| {
        let lower = line.trim().to_ascii_lowercase();
        lower.contains(needle) && lower.contains(".app/contents/macos/")
    })
}

fn maxon_app_path(root: &Path) -> Option<PathBuf> {
    for rel in ["Applications/Maxon App.app", "Applications/Maxon App/Maxon App.app"] {
        let candidate = root.join(rel);
        if candidate.is_dir() {
            return Some(candidate);
        }
    }
    let apps_dir = root.join("Applications");
    if !apps_dir.is_dir() {
        return None;
    }
    for app in genp_platform_macos::bundle::find_installed_apps(std::slice::from_ref(&apps_dir)) {
        if app.bundle_id.as_deref() == Some("net.maxon.app-manager") {
            return Some(app.path);
        }
    }
    None
}

fn enclosing_bundle(path: &Path) -> Option<PathBuf> {
    let mut current = path.parent();
    while let Some(dir) = current {
        if let Some(ext) = dir.extension().and_then(|value| value.to_str()) {
            let lower = ext.to_ascii_lowercase();
            if lower == "app" || lower == "bundle" || lower == "plugin" {
                return Some(dir.to_path_buf());
            }
        }
        current = dir.parent();
    }
    None
}

fn bundle_backup_dir(bundle: &Path) -> PathBuf {
    let mut name = bundle.as_os_str().to_os_string();
    name.push(".genp-backup");
    PathBuf::from(name)
}

fn bundle_target_backup_path(bundle: &Path, target: &Path) -> Option<PathBuf> {
    let rel = target.strip_prefix(bundle).ok()?;
    let mut name = bundle_backup_dir(bundle).join(rel).into_os_string();
    name.push(".bak");
    Some(PathBuf::from(name))
}

fn target_backup_path(target: &TargetFile) -> PathBuf {
    match &target.code_item {
        Some(bundle) => bundle_target_backup_path(bundle, &target.path)
            .unwrap_or_else(|| backup_path(&target.path)),
        None => backup_path(&target.path),
    }
}

fn copy_dir_all(src: &Path, dst: &Path) -> std::io::Result<()> {
    fs::create_dir_all(dst)?;
    for entry in fs::read_dir(src)? {
        let entry = entry?;
        let file_type = entry.file_type()?;
        let dest = dst.join(entry.file_name());
        if file_type.is_dir() {
            copy_dir_all(&entry.path(), &dest)?;
        } else if file_type.is_file() {
            fs::copy(entry.path(), &dest)?;
        }
    }
    Ok(())
}

/// Move the freshly created backup of a bundle-contained target outside the
/// bundle before re-signing, and keep the bundle's original `_CodeSignature`.
/// Codesign seals files inside the bundle, so a `.bak` there would either be
/// re-signed with the bundle or break strict verification.
fn externalize_bundle_backup(
    target: &TargetFile,
    backed_up_bundles: &mut Vec<PathBuf>,
) -> Result<(), String> {
    let Some(bundle) = &target.code_item else {
        return Ok(());
    };
    let inside = backup_path(&target.path);
    let outside = target_backup_path(target);
    if outside != inside {
        if let Some(parent) = outside.parent() {
            fs::create_dir_all(parent).map_err(|error| {
                format!("Could not create backup dir {}: {error}", parent.display())
            })?;
        }
        if outside.exists() {
            if inside.exists() {
                fs::remove_file(&inside).map_err(|error| {
                    format!("Could not remove {}: {error}", inside.display())
                })?;
            }
        } else if inside.exists() {
            fs::rename(&inside, &outside).map_err(|error| {
                format!(
                    "Could not move backup {} to {}: {error}",
                    inside.display(),
                    outside.display()
                )
            })?;
        }
    }
    if !backed_up_bundles.iter().any(|item| item == bundle) {
        let live_sig = bundle.join("Contents/_CodeSignature");
        let backup_sig = bundle_backup_dir(bundle).join("Contents/_CodeSignature");
        if live_sig.is_dir() && !backup_sig.exists() {
            copy_dir_all(&live_sig, &backup_sig)
                .map_err(|error| format!("Could not back up {}: {error}", live_sig.display()))?;
        }
        backed_up_bundles.push(bundle.clone());
    }
    Ok(())
}

fn restore_bundle_signature(bundle: &Path) -> Result<(), String> {
    let backup_sig = bundle_backup_dir(bundle).join("Contents/_CodeSignature");
    if !backup_sig.is_dir() {
        return Ok(());
    }
    let live_sig = bundle.join("Contents/_CodeSignature");
    if live_sig.exists() {
        fs::remove_dir_all(&live_sig)
            .map_err(|error| format!("Could not clear {}: {error}", live_sig.display()))?;
    }
    copy_dir_all(&backup_sig, &live_sig)
        .map_err(|error| format!("Could not restore {}: {error}", live_sig.display()))
}

fn suite_targets_with_root(def: &SuiteDef, profile: &MacProfile, root: &Path) -> Vec<TargetFile> {
    let mut targets = Vec::new();
    match def.base {
        Base::MaxonBundle => {
            let Some(app) = maxon_app_path(root) else {
                return targets;
            };
            for rel in &profile.target_files {
                let path = app.join(rel);
                targets.push(TargetFile {
                    rel: rel.clone(),
                    code_item: enclosing_bundle(&path),
                    path,
                });
            }
        }
        Base::Fixed(dir) => {
            let base = remap_with_root(root, dir);
            for rel in &profile.target_files {
                let path = if Path::new(rel).is_absolute() {
                    remap_with_root(root, rel)
                } else {
                    base.join(rel)
                };
                targets.push(TargetFile {
                    rel: rel.clone(),
                    code_item: enclosing_bundle(&path),
                    path,
                });
            }
        }
        Base::Absolute => {
            for rel in &profile.target_files {
                let path = remap_with_root(root, rel);
                targets.push(TargetFile {
                    rel: rel.clone(),
                    code_item: enclosing_bundle(&path),
                    path,
                });
            }
        }
    }
    targets
}

fn suite_installed_with_root(def: &SuiteDef, targets: &[TargetFile], root: &Path) -> bool {
    match def.base {
        Base::MaxonBundle => maxon_app_path(root).is_some(),
        Base::Fixed(_) | Base::Absolute => targets.iter().any(|target| target.path.is_file()),
    }
}

fn suite_install_path(def: &SuiteDef, targets: &[TargetFile], root: &Path) -> String {
    match def.base {
        Base::MaxonBundle => maxon_app_path(root)
            .map(|path| path.display().to_string())
            .unwrap_or_default(),
        Base::Fixed(dir) => remap_with_root(root, dir).display().to_string(),
        Base::Absolute => targets
            .iter()
            .find(|target| target.path.is_file())
            .map(|target| target.path.display().to_string())
            .unwrap_or_default(),
    }
}

fn patch_info(def: &SuiteDef, profile: &MacProfile, targets: &[TargetFile], installed: bool) -> PatchInfo {
    let total = profile.target_files.len();
    if !installed {
        return PatchInfo {
            state: "Not installed",
            verified: 0,
            total,
        };
    }
    let mut present: Vec<FileState> = Vec::new();
    for target in targets {
        if !target.path.is_file() {
            continue;
        }
        let Ok(sha) = sha256_file(&target.path) else {
            continue;
        };
        present.push(engine::classify_state(
            &target.path,
            &target.rel,
            Some(profile),
            def.pattern_version,
            &sha,
        ));
    }
    let patched = present
        .iter()
        .filter(|state| **state == FileState::Patched)
        .count();
    let original = present
        .iter()
        .filter(|state| **state == FileState::Original)
        .count();
    let state = if present.is_empty() {
        "Untracked"
    } else if patched == total {
        "Patched"
    } else if original > 0 && patched > 0 {
        "Modified"
    } else if original > 0 {
        "Not patched"
    } else if patched > 0 {
        "Modified"
    } else {
        "Untracked"
    };
    PatchInfo {
        state,
        verified: patched,
        total,
    }
}

fn json_string_array(items: &[&str]) -> String {
    let escaped: Vec<String> = items.iter().map(|item| json::string(item)).collect();
    json::array(&escaped)
}

fn suite_json(def: &SuiteDef, registry: &Registry, root: &Path) -> (String, bool) {
    let profile = registry.by_id(def.profile_id);
    let patch_profile = if !def.planned && profile.is_some() {
        def.profile_id
    } else {
        ""
    };
    let (installed, install_path, installed_version, info) = if def.planned {
        (
            false,
            String::new(),
            String::new(),
            PatchInfo {
                state: "Planned",
                verified: 0,
                total: 0,
            },
        )
    } else {
        match profile {
            Some(profile) => {
                let targets = suite_targets_with_root(def, profile, root);
                let installed = suite_installed_with_root(def, &targets, root);
                let info = patch_info(def, profile, &targets, installed);
                let install_path = if installed {
                    suite_install_path(def, &targets, root)
                } else {
                    String::new()
                };
                let installed_version = if installed {
                    def.version.to_string()
                } else {
                    String::new()
                };
                (installed, install_path, installed_version, info)
            }
            None => (
                false,
                String::new(),
                String::new(),
                PatchInfo {
                    state: "Not installed",
                    verified: 0,
                    total: 0,
                },
            ),
        }
    };
    let json = format!(
        "{{\"id\":{},\"name\":{},\"vendor\":{},\"version\":{},\"hosts\":{},\"installed\":{},\"installed_version\":{},\"install_path\":{},\"patch_profile\":{},\"required\":{},\"planned\":{},\"note\":{},\"includes\":{},\"downloaded\":false,\"download_path\":\"\",\"installer\":{{\"file\":\"\",\"url\":\"\",\"sha256\":\"\",\"size\":0}},\"patch\":{{\"profile\":{},\"state\":{},\"verified\":{},\"total\":{},\"applied\":\"\"}}}}",
        json::string(def.id),
        json::string(def.name),
        json::string(def.vendor),
        json::string(def.version),
        json_string_array(def.hosts),
        json::bool_text(installed),
        json::string(&installed_version),
        json::string(&install_path),
        json::string(patch_profile),
        json::bool_text(def.required),
        json::bool_text(def.planned),
        json::string(def.note),
        json::string(def.includes),
        json::string(patch_profile),
        json::string(info.state),
        info.verified,
        info.total,
    );
    (json, installed)
}

fn status_json_for(registry: &Registry, root: &Path, plugins_dir: &str) -> String {
    let hosts: Vec<String> = HOSTS
        .iter()
        .map(|host| {
            format!(
                "{{\"id\":{},\"name\":{},\"order\":{},\"process\":{},\"running\":{}}}",
                json::string(host.id),
                json::string(host.name),
                host.order,
                json::string(host.process),
                json::bool_text(host_running(host.id)),
            )
        })
        .collect();
    let running: Vec<&str> = HOSTS
        .iter()
        .filter(|host| host_running(host.id))
        .map(|host| host.id)
        .collect();
    let mut suites = Vec::new();
    let mut installed_count = 0usize;
    for def in SUITES {
        let (entry, installed) = suite_json(def, registry, root);
        if installed {
            installed_count += 1;
        }
        suites.push(entry);
    }
    let message = format!(
        "{} plugin suite(s), {} installed.",
        SUITES.len(),
        installed_count
    );
    format!(
        "{{\"schema\":1,\"done\":true,\"ok\":true,\"phase\":\"DONE\",\"plugins_dir\":{},\"catalog_found\":true,\"message\":{},\"running_hosts\":{},\"hosts\":[{}],\"suites\":[{}]}}",
        json::string(plugins_dir),
        json::string(&message),
        json_string_array(&running),
        hosts.join(","),
        suites.join(","),
    )
}

fn error_status_json(error: &str, plugins_dir: &str) -> String {
    format!(
        "{{\"schema\":1,\"done\":true,\"ok\":false,\"phase\":\"DONE\",\"plugins_dir\":{},\"catalog_found\":false,\"message\":{},\"running_hosts\":[],\"hosts\":[],\"suites\":[]}}",
        json::string(plugins_dir),
        json::string(error),
    )
}

fn plugins_dir_display() -> String {
    engine::profile_dir(&ScanOptions::default())
        .map(|dir| dir.display().to_string())
        .unwrap_or_default()
}

fn status_json() -> String {
    let dir = plugins_dir_display();
    match engine::load_registry(&ScanOptions::default()) {
        Ok(registry) => status_json_for(&registry, &plugins_root(), &dir),
        Err(error) => error_status_json(&error, &dir),
    }
}

fn action_json(action: &str, id: &str, ok: bool, message: &str, detail: &str) -> String {
    format!(
        "{{\"done\":true,\"ok\":{},\"phase\":{},\"action\":{},\"id\":{},\"message\":{},\"detail\":{},\"status\":{}}}",
        json::bool_text(ok),
        json::string(if ok { "DONE" } else { "FAILED" }),
        json::string(action),
        json::string(id),
        json::string(message),
        json::string(detail),
        status_json(),
    )
}

fn write_result(path: &Path, text: &str) -> std::io::Result<()> {
    if let Some(parent) = path.parent() {
        if !parent.as_os_str().is_empty() {
            fs::create_dir_all(parent)?;
        }
    }
    fs::write(path, text)
}

fn write_action_result(
    out: &Path,
    action: &str,
    id: &str,
    result: Result<(String, String), String>,
) -> ExitCode {
    let (ok, message, detail) = match result {
        Ok((message, detail)) => (true, message, detail),
        Err(error) => (false, error, String::new()),
    };
    let text = format!("{}\n", action_json(action, id, ok, &message, &detail));
    if let Err(error) = write_result(out, &text) {
        eprintln!("genp-engine: cannot write {}: {error}", out.display());
        return ExitCode::from(3);
    }
    if ok {
        ExitCode::SUCCESS
    } else {
        ExitCode::from(2)
    }
}

fn resign_changed_target(
    target: &TargetFile,
    identifier: Option<&str>,
    signed_bundles: &mut Vec<PathBuf>,
) -> Result<(), String> {
    if let Some(bundle) = &target.code_item {
        if signed_bundles.iter().any(|item| item == bundle) {
            return Ok(());
        }
        codesign::resign_bundle(bundle, &engine::sign_scratch_dir()).map_err(|error| {
            format!("Could not re-sign {}: {error}", bundle.display())
        })?;
        signed_bundles.push(bundle.clone());
    } else {
        codesign::sign_adhoc_with_identifier(&target.path, None, identifier).map_err(|error| {
            format!("Could not re-sign {}: {error}", target.path.display())
        })?;
        codesign::verify(&target.path, false, true).map_err(|error| {
            format!(
                "Re-signed file failed verification {}: {error}",
                target.path.display()
            )
        })?;
    }
    Ok(())
}

fn ensure_valid_signature(target: &TargetFile) -> Result<(), String> {
    if codesign::verify(&target.path, false, true).is_ok() {
        return Ok(());
    }
    codesign::sign_adhoc(&target.path, None).map_err(|error| {
        format!("Could not re-sign {}: {error}", target.path.display())
    })?;
    codesign::verify(&target.path, false, true).map_err(|error| {
        format!(
            "Restored file failed signature verification {}: {error}",
            target.path.display()
        )
    })
}

fn apply_profile_with_root(
    def: &SuiteDef,
    profile: &MacProfile,
    root: &Path,
) -> Result<(String, String), String> {
    let targets = suite_targets_with_root(def, profile, root);
    if targets.is_empty() || !suite_installed_with_root(def, &targets, root) {
        return Err(NOT_INSTALLED.to_string());
    }
    let mut changed = 0usize;
    let mut already = 0usize;
    let mut skipped = 0usize;
    let mut signed_bundles: Vec<PathBuf> = Vec::new();
    let mut backed_up_bundles: Vec<PathBuf> = Vec::new();
    for target in &targets {
        if !target.path.is_file() {
            skipped += 1;
            continue;
        }
        let sha = sha256_file(&target.path)
            .map_err(|error| format!("Could not hash {}: {error}", target.path.display()))?;
        let state = engine::classify_state(
            &target.path,
            &target.rel,
            Some(profile),
            def.pattern_version,
            &sha,
        );
        if state == FileState::Patched {
            already += 1;
            continue;
        }
        let identifier = codesign::inspect(&target.path)
            .ok()
            .and_then(|info| info.identifier);
        match engine::apply_patch(&target.path, profile, &target.rel, def.pattern_version) {
            Ok(ApplyOutcome::Changed(_)) => {
                externalize_bundle_backup(target, &mut backed_up_bundles)?;
                resign_changed_target(target, identifier.as_deref(), &mut signed_bundles)?;
                changed += 1;
            }
            Ok(ApplyOutcome::AlreadyApplied) => already += 1,
            Ok(ApplyOutcome::NoChange(reason)) => {
                return Err(format!(
                    "Untracked version: no pattern match in {} ({reason})",
                    target.path.display()
                ));
            }
            Ok(ApplyOutcome::NoPatterns) => {
                return Err(format!("No patch patterns are defined for {}", target.rel));
            }
            Err(error) => {
                return Err(format!("Could not patch {}: {error}", target.path.display()));
            }
        }
    }
    if changed == 0 && already == 0 {
        return Ok(("No plugin files were found to patch.".to_string(), String::new()));
    }
    let message = if changed > 0 {
        format!("Patched {changed} file(s); {already} already patched, {skipped} skipped.")
    } else {
        format!("The plugin patch is already applied ({already} verified).")
    };
    let detail = if skipped > 0 {
        format!("{skipped} profile target file(s) were not present.")
    } else {
        String::new()
    };
    Ok((message, detail))
}

fn apply_profile(def: &SuiteDef, profile: &MacProfile) -> Result<(String, String), String> {
    apply_profile_with_root(def, profile, &plugins_root())
}

fn restore_profile_with_root(
    def: &SuiteDef,
    profile: &MacProfile,
    root: &Path,
) -> Result<(String, String), String> {
    let targets = suite_targets_with_root(def, profile, root);
    let mut restored = 0usize;
    let mut already = 0usize;
    let mut skipped = 0usize;
    let mut touched_bundles: Vec<PathBuf> = Vec::new();
    for target in &targets {
        if !target.path.is_file() {
            skipped += 1;
            continue;
        }
        let bak = target_backup_path(target);
        if !bak.is_file() {
            let sha = sha256_file(&target.path)
                .map_err(|error| format!("Could not hash {}: {error}", target.path.display()))?;
            let state = engine::classify_state(
                &target.path,
                &target.rel,
                Some(profile),
                def.pattern_version,
                &sha,
            );
            match state {
                FileState::Original => already += 1,
                FileState::Patched => {
                    return Err(format!("The backup is missing for {}", target.path.display()));
                }
                FileState::Modified => {
                    return Err(format!(
                        "Refusing to restore an untracked version: {}",
                        target.path.display()
                    ));
                }
            }
            continue;
        }
        if target.code_item.is_some() {
            fs::rename(&bak, &target.path)
                .map_err(|error| format!("Could not restore {}: {error}", target.path.display()))?;
        } else {
            match restore_backup(&target.path, None)
                .map_err(|error| format!("Could not restore {}: {error}", target.path.display()))?
            {
                RestoreOutcome::Restored => {}
                RestoreOutcome::NoBackup => {
                    skipped += 1;
                    continue;
                }
                RestoreOutcome::Stale(reason) => {
                    return Err(format!(
                        "Backup for {} was stale: {reason}",
                        target.path.display()
                    ));
                }
            }
        }
        if let Some(bundle) = &target.code_item {
            restore_bundle_signature(bundle)?;
            if !touched_bundles.iter().any(|item| item == bundle) {
                touched_bundles.push(bundle.clone());
            }
        } else {
            ensure_valid_signature(target)?;
        }
        restored += 1;
    }
    for bundle in &touched_bundles {
        if codesign::verify(bundle, true, true).is_err() {
            codesign::resign_bundle(bundle, &engine::sign_scratch_dir()).map_err(|error| {
                format!(
                    "Restored bundle but could not re-sign {}: {error}",
                    bundle.display()
                )
            })?;
        }
        let backup_dir = bundle_backup_dir(bundle);
        if backup_dir.exists() {
            fs::remove_dir_all(&backup_dir).map_err(|error| {
                format!(
                    "Could not remove backup dir {}: {error}",
                    backup_dir.display()
                )
            })?;
        }
    }
    if restored + already + skipped == 0 {
        return Ok(("Nothing to restore for this profile.".to_string(), String::new()));
    }
    let message = if restored + already == 0 {
        "Nothing to restore for this profile.".to_string()
    } else {
        format!("Restored {restored} file(s); {already} were already original, {skipped} skipped.")
    };
    Ok((message, String::new()))
}

fn restore_profile(def: &SuiteDef, profile: &MacProfile) -> Result<(String, String), String> {
    restore_profile_with_root(def, profile, &plugins_root())
}

fn find_suite(id: &str) -> Option<&'static SuiteDef> {
    SUITES.iter().find(|suite| suite.id.eq_ignore_ascii_case(id))
}

fn resolve_profile_def<'a>(
    id: &str,
    registry: &'a Registry,
) -> Result<(&'static SuiteDef, &'a MacProfile), String> {
    if let Some(def) = find_suite(id) {
        if def.planned {
            return Err(PLANNED_UNAVAILABLE.to_string());
        }
        let profile = registry
            .by_id(def.profile_id)
            .ok_or_else(|| format!("Patch profile {} is not available.", def.profile_id))?;
        return Ok((def, profile));
    }
    if let Some(profile) = registry.by_id(id) {
        if let Some(def) = SUITES
            .iter()
            .find(|suite| !suite.planned && suite.profile_id.eq_ignore_ascii_case(id))
        {
            return Ok((def, profile));
        }
    }
    Err("Unknown patch profile.".to_string())
}

fn action_args<'a>(
    flag: &str,
    rest: &'a [String],
) -> Result<(&'a str, &'a Path, Option<&'a str>), ExitCode> {
    if rest.len() < 2 {
        eprintln!("genp-engine: {flag} needs an id and a result file");
        return Err(ExitCode::from(2));
    }
    Ok((
        rest[0].as_str(),
        Path::new(rest[1].as_str()),
        rest.get(2).map(String::as_str),
    ))
}

pub fn cli_list(rest: &[String]) -> ExitCode {
    let Some(out) = rest.first() else {
        eprintln!("genp-engine: -ui-plugins-list needs a result file");
        return ExitCode::from(2);
    };
    let out = Path::new(out.as_str());
    let text = format!("{}\n", status_json());
    if let Err(error) = write_result(out, &text) {
        eprintln!("genp-engine: cannot write {}: {error}", out.display());
        return ExitCode::from(3);
    }
    ExitCode::SUCCESS
}

pub fn cli_patch(rest: &[String]) -> ExitCode {
    let (raw_id, out, _) = match action_args("-ui-plugins-patch", rest) {
        Ok(parsed) => parsed,
        Err(code) => return code,
    };
    let id = raw_id.trim().to_ascii_lowercase();
    let result = if !safe_id(&id) {
        Err("Invalid patch profile id.".to_string())
    } else {
        match engine::load_registry(&ScanOptions::default()) {
            Ok(registry) => match resolve_profile_def(&id, &registry) {
                Ok((def, profile)) => apply_profile(def, profile),
                Err(error) => Err(error),
            },
            Err(error) => Err(error),
        }
    };
    write_action_result(out, "patch", &id, result)
}

pub fn cli_restore(rest: &[String]) -> ExitCode {
    let (raw_id, out, _) = match action_args("-ui-plugins-restore", rest) {
        Ok(parsed) => parsed,
        Err(code) => return code,
    };
    let id = raw_id.trim().to_ascii_lowercase();
    let result = if !safe_id(&id) {
        Err("Invalid patch profile id.".to_string())
    } else {
        match engine::load_registry(&ScanOptions::default()) {
            Ok(registry) => match resolve_profile_def(&id, &registry) {
                Ok((def, profile)) => restore_profile(def, profile),
                Err(error) => Err(error),
            },
            Err(error) => Err(error),
        }
    };
    write_action_result(out, "restore", &id, result)
}

pub fn cli_install(rest: &[String]) -> ExitCode {
    let (raw_id, out, _installer) = match action_args("-ui-plugins-install", rest) {
        Ok(parsed) => parsed,
        Err(code) => return code,
    };
    let id = raw_id.trim().to_ascii_lowercase();
    let result = if !safe_id(&id) {
        Err("Invalid plugin suite id.".to_string())
    } else {
        match find_suite(&id) {
            None => Err("Unknown plugin suite.".to_string()),
            Some(def) if def.planned => Err(PLANNED_UNAVAILABLE.to_string()),
            Some(def) => match engine::load_registry(&ScanOptions::default()) {
                Ok(registry) => match registry.by_id(def.profile_id) {
                    Some(profile) => apply_profile(def, profile),
                    None => Err(format!(
                        "Patch profile {} is not available.",
                        def.profile_id
                    )),
                },
                Err(error) => Err(error),
            },
        }
    };
    write_action_result(out, "install", &id, result)
}

pub fn cli_download(rest: &[String]) -> ExitCode {
    let (raw_id, out, _) = match action_args("-ui-plugins-download", rest) {
        Ok(parsed) => parsed,
        Err(code) => return code,
    };
    let id = raw_id.trim().to_ascii_lowercase();
    let result = if !safe_id(&id) {
        Err("Invalid plugin suite id.".to_string())
    } else if find_suite(&id).is_none() {
        Err("Unknown plugin suite.".to_string())
    } else if find_suite(&id).map(|def| def.planned).unwrap_or(false) {
        Err(PLANNED_UNAVAILABLE.to_string())
    } else {
        Err(DOWNLOAD_UNAVAILABLE.to_string())
    };
    write_action_result(out, "download", &id, result)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn test_root(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!(
            "genp-plugins-test-{name}-{}",
            std::process::id()
        ));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(&dir).unwrap();
        dir
    }

    #[test]
    fn escapes_json_and_lists_all_suites() {
        let registry = Registry::new(Vec::new());
        let root = test_root("empty");
        let json = status_json_for(&registry, &root, "profiles");
        assert!(json.contains("\"schema\":1"), "{json}");
        for id in ["maxon-app-2027", "sapphire-2027", "continuum-2027", "redgiant-2027", "laforge-suite"] {
            assert!(json.contains(&format!("\"id\":\"{id}\"")), "{json}");
        }
        assert_eq!(json.matches("\"installed\":false").count(), 15, "{json}");
        assert_eq!(json.matches("\"planned\":true").count(), 10, "{json}");
        assert_eq!(json.matches("\"state\":\"Planned\"").count(), 10, "{json}");
        assert!(json.contains("\"id\":\"pixel-sorter-3\""), "{json}");
        assert!(json.contains("\"includes\":\"Universe, Red Giant VFX, Trapcode, Magic Bullet, Maxon Studio\""), "{json}");
        assert!(json.contains("\"catalog_found\":true"), "{json}");
        let _ = fs::remove_dir_all(&root);
    }

    #[test]
    fn planned_suites_refuse_patch_and_install() {
        let profile = MacProfile::parse("[App]\nId=maxon-app\nName=Maxon App\n").unwrap();
        let registry = Registry::new(vec![profile]);
        for id in ["redgiant-2027", "laforge-suite", "revision", "videocopilot-fx-console"] {
            let def = find_suite(id).expect("planned suite exists");
            assert!(def.planned, "{id}");
            assert_eq!(
                resolve_profile_def(id, &registry).unwrap_err(),
                PLANNED_UNAVAILABLE
            );
        }
        assert!(!find_suite("sapphire-2027").unwrap().planned);
        assert!(!find_suite("pixel-sorter-3").unwrap().planned);
        assert!(!find_suite("deep-glow-2").unwrap().planned);
    }

    #[test]
    fn remaps_absolute_paths_under_root() {
        let root = Path::new("/tmp/genp-root");
        assert_eq!(
            remap_with_root(root, "/Library/Application Support/BorisFX/x.dylib"),
            root.join("Library/Application Support/BorisFX/x.dylib")
        );
        assert_eq!(remap_with_root(Path::new("/"), "/Applications"), Path::new("/Applications"));
    }

    #[test]
    fn resolves_profile_and_suite_ids() {
        let profile = MacProfile::parse("[App]\nId=maxon-app\nName=Maxon App\n").unwrap();
        let registry = Registry::new(vec![profile]);
        assert!(resolve_profile_def("maxon-app-2027", &registry).is_ok());
        assert!(resolve_profile_def("maxon-app", &registry).is_ok());
        assert!(resolve_profile_def("sapphire-2027", &registry).is_err());
        assert!(resolve_profile_def("bogus", &registry).is_err());
    }

    #[test]
    fn patch_and_restore_roundtrip_on_fixture() {
        if !cfg!(target_os = "macos") || !Path::new("/bin/echo").is_file() {
            return;
        }
        let root = test_root("roundtrip");
        let target_path = remap_with_root(&root, "/Library/Application Support/BorisFX/Lib/BCCAE/BCC Common 64 AE.dylib");
        fs::create_dir_all(target_path.parent().unwrap()).unwrap();
        fs::copy("/bin/echo", &target_path).unwrap();
        let original = fs::read(&target_path).unwrap();
        // Find a 16-byte window inside a code slice (not the fat header, the
        // Mach-O load commands or the signature blob) that occurs exactly
        // once in the binary.
        let len = original.len();
        let (offset, window) = [(20480usize, 40000usize), (60000, 90000), (4096, len.saturating_sub(16))]
            .iter()
            .find_map(|(start, end)| {
                let end = (*end).min(len.saturating_sub(16));
                ((*start).min(end)..end).find_map(|index| {
                    let window = &original[index..index + 16];
                    if window.iter().any(|byte| *byte != 0)
                        && original.windows(16).filter(|other| *other == window).count() == 1
                    {
                        Some((index, window.to_vec()))
                    } else {
                        None
                    }
                })
            })
            .expect("unique code window");
        let mut replace = window.clone();
        replace[0] ^= 0x01;
        let hex = |bytes: &[u8]| -> String {
            bytes.iter().map(|byte| format!("{byte:02X}")).collect::<Vec<_>>().join(" ")
        };
        let profile_text = format!(
            "[Info]\nVersion=1\n\n[App]\nId=continuum-2027\nName=Boris FX Continuum 2027 Adobe\nBundleId=\nBundles=\nArchitectures=arm64\n\n[TargetFiles]\n1=/Library/Application Support/BorisFX/Lib/BCCAE/BCC Common 64 AE.dylib\n\n[CustomPatterns]\nBCC Common 64 AE.dylib|2027.0.2=\"TestPattern\"\n\n[Patches]\nTestPattern=\"{}\"|\"{}\"\n",
            hex(&window),
            hex(&replace)
        );
        let profile = MacProfile::parse(&profile_text).unwrap();
        let registry = Registry::new(vec![profile.clone()]);
        let def = find_suite("continuum-2027").unwrap();

        let before = status_json_for(&registry, &root, "profiles");
        assert!(before.contains("\"installed\":true"), "{before}");
        assert!(before.contains("\"state\":\"Not patched\""), "{before}");

        let (message, _) = apply_profile_with_root(def, &profile, &root).expect("patch applies");
        assert!(message.contains("Patched 1 file(s)"), "{message}");
        let patched = fs::read(&target_path).unwrap();
        assert_ne!(patched[offset..offset + 16], original[offset..offset + 16]);
        assert_eq!(&patched[offset + 1..offset + 16], &window[1..]);
        assert!(backup_path(&target_path).is_file());
        assert!(codesign::verify(&target_path, false, true).is_ok());
        let after = status_json_for(&registry, &root, "profiles");
        assert!(after.contains("\"state\":\"Patched\""), "{after}");

        let (again, _) = apply_profile_with_root(def, &profile, &root).expect("idempotent");
        assert!(again.contains("already applied"), "{again}");

        let (restored, _) = restore_profile_with_root(def, &profile, &root).expect("restore");
        assert!(restored.contains("Restored 1 file(s)"), "{restored}");
        assert_eq!(fs::read(&target_path).unwrap(), original);
        assert!(!backup_path(&target_path).is_file());
        let final_status = status_json_for(&registry, &root, "profiles");
        assert!(final_status.contains("\"state\":\"Not patched\""), "{final_status}");
        let _ = fs::remove_dir_all(&root);
    }

    #[test]
    fn uninstalled_suite_refuses_patch() {
        let root = test_root("uninstalled");
        let registry = Registry::new(vec![
            MacProfile::parse(
                "[App]\nId=sapphire-2027\nName=Boris FX Sapphire\n[TargetFiles]\n1=config/libsapphire-ae.dylib\n",
            )
            .unwrap(),
        ]);
        let profile = registry.by_id("sapphire-2027").unwrap();
        let def = find_suite("sapphire-2027").unwrap();
        let error = apply_profile_with_root(def, profile, &root).unwrap_err();
        assert_eq!(error, NOT_INSTALLED);
        let status = status_json_for(&registry, &root, "profiles");
        assert!(status.contains("\"state\":\"Not installed\""), "{status}");
        let _ = fs::remove_dir_all(&root);
    }
}
