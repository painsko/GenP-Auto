//! Scan and patch plumbing shared by the `-ui-scan` and `-ui-patch` modes.
//!
//! Everything here works on the paths the caller passes (or the search dirs
//! from `--apps-root` / `GENP_APPS_ROOT`). No hard-coded Adobe paths.

use std::fs;
use std::io;
use std::path::{Path, PathBuf};

use genp_core::backup::{backup_path, classify, make_backup, FileState};
use genp_core::hash::sha256_file;
use genp_core::profile::{Arch, BytePattern, MacProfile, Registry};
use genp_core::scan::{ScannedApp, ScannedFile, ScanResult};
use genp_platform_macos::bundle::{self, InstalledApp};

/// Status strings the Tauri UI knows (see `_UiBuildResultJson` in the AutoIt
/// engine). `Unpatched` and `Modified` both count as "needs patching".
pub const STATUS_PATCHED: &str = "Patched";
pub const STATUS_UNPATCHED: &str = "Unpatched";
pub const STATUS_MODIFIED: &str = "Modified";
pub const STATUS_UNVERIFIED: &str = "Unverified";
pub const STATUS_UNSUPPORTED: &str = "Unsupported";

/// Largest file read into memory for pattern work.
const MAX_PATTERN_FILE: u64 = 300 * 1024 * 1024;

#[derive(Debug, Clone, Default)]
pub struct ScanOptions {
    pub apps_root: Option<PathBuf>,
    pub profiles_dir: Option<PathBuf>,
}

pub struct Workspace {
    pub scan: ScanResult,
    pub registry: Registry,
    pub roots: Vec<PathBuf>,
}

fn non_empty_env(name: &str) -> Option<PathBuf> {
    std::env::var_os(name)
        .filter(|value| !value.is_empty())
        .map(PathBuf::from)
}

/// Search directories: `--apps-root`, `GENP_APPS_ROOT`, default Mac dirs.
pub fn search_dirs(options: &ScanOptions) -> Vec<PathBuf> {
    if let Some(root) = &options.apps_root {
        return vec![root.clone()];
    }
    if let Some(root) = non_empty_env("GENP_APPS_ROOT") {
        return vec![root];
    }
    bundle::default_search_dirs()
}

/// Profile directory: `--profiles-dir`, `GENP_MAC_PROFILES_DIR`, or a
/// `mac/profiles/macos` / `profiles/macos` folder next to the checkout.
pub fn profile_dir(options: &ScanOptions) -> Option<PathBuf> {
    if let Some(dir) = &options.profiles_dir {
        return Some(dir.clone());
    }
    if let Some(dir) = non_empty_env("GENP_MAC_PROFILES_DIR") {
        return Some(dir);
    }
    let mut bases = Vec::new();
    if let Ok(cwd) = std::env::current_dir() {
        bases.push(cwd);
    }
    if let Ok(exe) = std::env::current_exe() {
        if let Some(parent) = exe.parent() {
            bases.push(parent.to_path_buf());
        }
    }
    for base in bases {
        for ancestor in base.ancestors() {
            for rel in ["mac/profiles/macos", "profiles/macos"] {
                let candidate = ancestor.join(rel);
                if candidate.is_dir() {
                    return Some(candidate);
                }
            }
        }
    }
    None
}

pub fn load_registry(options: &ScanOptions) -> Result<Registry, String> {
    match profile_dir(options) {
        Some(dir) => Registry::load_dir(&dir)
            .map_err(|error| format!("cannot load Mac profiles from {}: {error}", dir.display())),
        None => Ok(Registry::default()),
    }
}

/// Scan every Adobe app in the search dirs and build the workspace.
pub fn workspace(options: &ScanOptions) -> Result<Workspace, String> {
    let registry = load_registry(options)?;
    let roots = search_dirs(options);
    let installed = bundle::find_installed_apps(&roots);
    let mut apps = Vec::new();
    for app in installed.into_iter().filter(|app| app.app_key.is_some()) {
        apps.push(scan_app(&app, &registry)?);
    }
    Ok(Workspace {
        scan: ScanResult { apps },
        registry,
        roots,
    })
}

/// Profile that applies to a scanned app (same rule as `genp_core::scan::plan`).
pub fn profile_for<'a>(registry: &'a Registry, app: &ScannedApp) -> Option<&'a MacProfile> {
    registry
        .by_id(&app.id)
        .or_else(|| registry.by_bundle(&app.name, app.bundle_id.as_deref()))
}

fn scan_app(app: &InstalledApp, registry: &Registry) -> Result<ScannedApp, String> {
    let app_id = app
        .app_key
        .clone()
        .unwrap_or_else(|| app.name.to_ascii_lowercase());
    let profile = registry
        .by_id(&app_id)
        .or_else(|| registry.by_bundle(&app.name, app.bundle_id.as_deref()));
    let version = app.build.clone().or_else(|| app.version.clone());
    let main_exe = bundle::bundle_executable(&app.path);
    let main_archs = main_exe.as_deref().map(detect_archs).unwrap_or_default();

    let mut rels: Vec<String> = Vec::new();
    if let Some(profile) = profile {
        rels.extend(profile.target_files.iter().cloned());
    }
    if rels.is_empty() {
        if let Some(exe) = &main_exe {
            if let Ok(relative) = exe.strip_prefix(&app.path) {
                rels.push(relative_string(relative));
            }
        }
    }

    let mut files = Vec::new();
    for rel in rels {
        let full = app.path.join(&rel);
        let Ok(meta) = fs::metadata(&full) else {
            continue;
        };
        if !meta.is_file() {
            continue;
        }
        let arch = if bundle::is_macho_file(&full) {
            detect_archs(&full).first().copied().unwrap_or(Arch::Unknown)
        } else {
            // Script files are architecture neutral: use the app's main arch.
            main_archs.first().copied().unwrap_or(Arch::Unknown)
        };
        let sha256 =
            sha256_file(&full).map_err(|error| format!("cannot hash {}: {error}", full.display()))?;
        let state = classify_state(
            &full,
            &rel,
            profile,
            version.as_deref().unwrap_or(""),
            &sha256,
        );
        files.push(ScannedFile {
            path: full,
            relative_path: rel,
            arch,
            size: meta.len(),
            sha256,
            state,
        });
    }

    Ok(ScannedApp {
        id: app_id,
        name: app.name.clone(),
        bundle_path: app.path.clone(),
        version,
        bundle_id: app.bundle_id.clone(),
        architectures: main_archs,
        files,
    })
}

fn relative_string(relative: &Path) -> String {
    relative
        .components()
        .map(|part| part.as_os_str().to_string_lossy().into_owned())
        .collect::<Vec<_>>()
        .join("/")
}

fn arch_from_name(name: &str) -> Arch {
    match name {
        "arm64" | "arm64e" => Arch::Arm64,
        "x86_64" => Arch::X86_64,
        _ => Arch::Unknown,
    }
}

/// Architecture slices of a Mach-O or universal file, header only.
pub fn detect_archs(path: &Path) -> Vec<Arch> {
    use std::io::Read;
    let Ok(mut file) = fs::File::open(path) else {
        return Vec::new();
    };
    let mut head = [0u8; 4096];
    let read = file.read(&mut head).unwrap_or(0);
    let head = &head[..read];
    if head.len() < 12 {
        return Vec::new();
    }
    let mut archs: Vec<Arch> = Vec::new();
    let mut push = |arch: Arch| {
        if !archs.contains(&arch) {
            archs.push(arch);
        }
    };
    let magic: [u8; 4] = head[..4].try_into().unwrap();
    if magic == [0xca, 0xfe, 0xba, 0xbe] || magic == [0xca, 0xfe, 0xba, 0xbf] {
        let is64 = magic == [0xca, 0xfe, 0xba, 0xbf];
        let count = u32::from_be_bytes(head[4..8].try_into().unwrap()) as usize;
        let stride = if is64 { 32 } else { 20 };
        for index in 0..count.min(16) {
            let base = 8 + index * stride;
            if base + 8 > head.len() {
                break;
            }
            let cputype = u32::from_be_bytes(head[base..base + 4].try_into().unwrap());
            let cpusubtype = u32::from_be_bytes(head[base + 4..base + 8].try_into().unwrap());
            push(arch_from_name(genp_platform_macos::macho::arch_name(
                cputype,
                cpusubtype,
            )));
        }
    } else if magic == [0xcf, 0xfa, 0xed, 0xfe] || magic == [0xce, 0xfa, 0xed, 0xfe] {
        let cputype = u32::from_le_bytes(head[4..8].try_into().unwrap());
        let cpusubtype = u32::from_le_bytes(head[8..12].try_into().unwrap());
        push(arch_from_name(genp_platform_macos::macho::arch_name(
            cputype,
            cpusubtype,
        )));
    }
    archs
}

/// Live state of a target file: exact-build hash first, then patterns.
pub fn classify_state(
    path: &Path,
    rel: &str,
    profile: Option<&MacProfile>,
    version: &str,
    sha256: &str,
) -> FileState {
    let Some(profile) = profile else {
        return FileState::Modified;
    };
    let resolved = profile.resolve(rel, version);
    if let Some(exact) = resolved.exact.as_ref() {
        if exact.original_sha256.is_some() || exact.patched_sha256.is_some() {
            return classify(
                sha256,
                exact.original_sha256.as_deref(),
                exact.patched_sha256.as_deref(),
            );
        }
    }
    match pattern_state(path, profile, rel, version) {
        PatternState::Applied => FileState::Patched,
        PatternState::PendingMatch => FileState::Original,
        PatternState::NeedsPatch | PatternState::NoPatterns => FileState::Modified,
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PatternState {
    /// Every resolved pattern is already in its patched form.
    Applied,
    /// A pattern search still matches unpatched bytes: the build is original.
    PendingMatch,
    /// No pattern matched and nothing is patched yet.
    NeedsPatch,
    /// No pattern of the right kind is defined for this file.
    NoPatterns,
}

fn contains(data: &[u8], needle: &[u8]) -> bool {
    if needle.is_empty() || needle.len() > data.len() {
        return false;
    }
    data.windows(needle.len()).any(|window| window == needle)
}

/// Check whether the resolved patterns are applied. Mach-O files use byte
/// patterns from `[Patches]`, other files use `[ScriptPatches]`.
pub fn pattern_state(path: &Path, profile: &MacProfile, rel: &str, version: &str) -> PatternState {
    let is_macho = bundle::is_macho_file(path);
    let ids = profile.resolve(rel, version).pattern_ids;
    let Ok(meta) = fs::metadata(path) else {
        return PatternState::NeedsPatch;
    };
    if meta.len() > MAX_PATTERN_FILE {
        return PatternState::NeedsPatch;
    }
    let Ok(data) = fs::read(path) else {
        return PatternState::NeedsPatch;
    };
    if is_macho {
        let patterns: Vec<&BytePattern> = ids
            .iter()
            .filter_map(|id| profile.patches.get(id))
            .collect();
        if patterns.is_empty() {
            return PatternState::NoPatterns;
        }
        let mut applied = true;
        let mut pending_hit = false;
        for pattern in patterns {
            if pattern.search.is_empty() {
                return PatternState::NeedsPatch;
            }
            let hits = pattern.find_all(&data);
            if hits.iter().any(|&offset| !pattern.is_applied_at(&data, offset)) {
                pending_hit = true;
                applied = false;
                continue;
            }
            let applied_hit = hits
                .iter()
                .any(|&offset| pattern.is_applied_at(&data, offset));
            if !applied_hit && !contains(&data, &pattern.replace) {
                applied = false;
            }
        }
        if applied {
            PatternState::Applied
        } else if pending_hit {
            PatternState::PendingMatch
        } else {
            PatternState::NeedsPatch
        }
    } else {
        let scripts: Vec<&genp_core::profile::ScriptPatch> = ids
            .iter()
            .filter_map(|id| profile.script_patches.get(id))
            .collect();
        if scripts.is_empty() {
            return PatternState::NoPatterns;
        }
        let mut applied = true;
        let mut pending_hit = false;
        for patch in scripts {
            if patch.search.is_empty() {
                return PatternState::NeedsPatch;
            }
            if contains(&data, patch.search.as_bytes()) {
                pending_hit = true;
                applied = false;
                continue;
            }
            if !contains(&data, patch.replace.as_bytes()) {
                applied = false;
            }
        }
        if applied {
            PatternState::Applied
        } else if pending_hit {
            PatternState::PendingMatch
        } else {
            PatternState::NeedsPatch
        }
    }
}

#[derive(Debug)]
pub enum ApplyOutcome {
    /// Replacements written; the file was backed up first when needed.
    Changed(usize),
    /// Nothing to do: everything is already in patched form.
    AlreadyApplied,
    /// Patterns exist but none matched this build.
    NoChange(String),
    /// No pattern of the right kind for this file.
    NoPatterns,
}

fn replace_bytes(data: &[u8], search: &[u8], replace: &[u8]) -> (Vec<u8>, usize) {
    if search.is_empty() || search == replace {
        return (data.to_vec(), 0);
    }
    let mut out = Vec::with_capacity(data.len());
    let mut count = 0usize;
    let mut index = 0usize;
    while index < data.len() {
        if index + search.len() <= data.len() && &data[index..index + search.len()] == search {
            out.extend_from_slice(replace);
            count += 1;
            index += search.len();
        } else {
            out.push(data[index]);
            index += 1;
        }
    }
    (out, count)
}

/// Apply the resolved patterns to one file: byte patterns for Mach-O, text
/// patterns for other files. Creates `<file>.bak` before the first write.
pub fn apply_patch(
    path: &Path,
    profile: &MacProfile,
    rel: &str,
    version: &str,
) -> io::Result<ApplyOutcome> {
    let is_macho = bundle::is_macho_file(path);
    let ids = profile.resolve(rel, version).pattern_ids;
    let mut data = fs::read(path)?;
    let mut changes = 0usize;
    let mut missing: Vec<String> = Vec::new();

    if is_macho {
        let patterns: Vec<&BytePattern> = ids
            .iter()
            .filter_map(|id| profile.patches.get(id))
            .collect();
        if patterns.is_empty() {
            return Ok(ApplyOutcome::NoPatterns);
        }
        for pattern in patterns {
            if pattern.search.is_empty() {
                continue;
            }
            let hits = pattern.find_all(&data);
            let mut pending = 0usize;
            for offset in hits {
                if pattern.is_applied_at(&data, offset) {
                    continue;
                }
                if offset + pattern.replace.len() > data.len() {
                    continue;
                }
                data[offset..offset + pattern.replace.len()].copy_from_slice(&pattern.replace);
                changes += 1;
                pending += 1;
            }
            if pending == 0 && !contains(&data, &pattern.replace) {
                missing.push(pattern.name.clone());
            }
        }
    } else {
        let scripts: Vec<&genp_core::profile::ScriptPatch> = ids
            .iter()
            .filter_map(|id| profile.script_patches.get(id))
            .collect();
        if scripts.is_empty() {
            return Ok(ApplyOutcome::NoPatterns);
        }
        for patch in scripts {
            if patch.search.is_empty() || patch.search == patch.replace {
                continue;
            }
            let (updated, count) =
                replace_bytes(&data, patch.search.as_bytes(), patch.replace.as_bytes());
            if count > 0 {
                data = updated;
                changes += count;
            } else if !contains(&data, patch.replace.as_bytes()) {
                missing.push(patch.name.clone());
            }
        }
    }

    if changes == 0 {
        return Ok(if missing.is_empty() {
            ApplyOutcome::AlreadyApplied
        } else {
            ApplyOutcome::NoChange(format!("no match for: {}", missing.join(", ")))
        });
    }
    if !backup_path(path).exists() {
        make_backup(path)?;
    }
    fs::write(path, &data)?;
    Ok(ApplyOutcome::Changed(changes))
}

/// Scratch directory for entitlements while re-signing.
pub fn sign_scratch_dir() -> PathBuf {
    if let Some(dir) = non_empty_env("GENP_UI_CACHE_DIR") {
        return dir.join("sign-scratch");
    }
    std::env::temp_dir().join("genp-engine-sign-scratch")
}
