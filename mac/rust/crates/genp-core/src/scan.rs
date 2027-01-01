//! Scan and patch-plan data types shared by the CLI and the platform crates.

use std::path::PathBuf;

use crate::backup::FileState;
use crate::profile::{Arch, Registry};

/// One scanned app bundle.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScannedApp {
    pub id: String,
    pub name: String,
    pub bundle_path: PathBuf,
    pub version: Option<String>,
    /// Bundle id from Info.plist, when available.
    pub bundle_id: Option<String>,
    /// Arch slices of the main executable.
    pub architectures: Vec<Arch>,
    pub files: Vec<ScannedFile>,
}

/// One scanned target file.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScannedFile {
    pub path: PathBuf,
    /// Path relative to the bundle root, forward slashes.
    pub relative_path: String,
    pub arch: Arch,
    pub size: u64,
    pub sha256: String,
    pub state: FileState,
}

/// Result of a scan.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct ScanResult {
    pub apps: Vec<ScannedApp>,
}

/// What the plan wants done with one file.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum PatchAction {
    /// Apply the named patterns (byte and script patches resolved by name).
    Patch { pattern_ids: Vec<String> },
    /// File already matches the patched hash: no-op.
    AlreadyPatched,
    /// No Mac profile matches the app bundle.
    NoProfile,
    /// The profile does not cover this architecture.
    UnsupportedArch(Arch),
}

/// Plan for one file.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilePlan {
    pub path: PathBuf,
    pub arch: Arch,
    pub action: PatchAction,
}

/// Plan for one app bundle.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AppPlan {
    pub app_id: String,
    pub bundle_path: PathBuf,
    pub files: Vec<FilePlan>,
    /// True when at least one file is patched and the bundle needs an
    /// ad-hoc re-sign afterwards.
    pub resign: bool,
}

/// Full plan plus the bundles that need re-signing.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct PatchPlan {
    pub apps: Vec<AppPlan>,
    pub resign_bundles: Vec<PathBuf>,
}

/// Build a patch plan from a scan and the Mac profile registry.
pub fn plan(scan: &ScanResult, registry: &Registry) -> PatchPlan {
    let mut apps = Vec::new();
    for app in &scan.apps {
        let profile = registry
            .by_id(&app.id)
            .or_else(|| registry.by_bundle(&app.name, app.bundle_id.as_deref()));
        let mut files = Vec::new();
        let mut needs_resign = false;
        for file in &app.files {
            let action = match profile {
                None => PatchAction::NoProfile,
                Some(profile) => {
                    let version = app.version.as_deref().unwrap_or("");
                    let resolved = profile.resolve(&file.relative_path, version);
                    let exact_patched = resolved
                        .exact
                        .as_ref()
                        .and_then(|exact| exact.patched_sha256.as_deref());
                    if exact_patched
                        .map(|hash| hash.eq_ignore_ascii_case(&file.sha256))
                        .unwrap_or(false)
                    {
                        PatchAction::AlreadyPatched
                    } else if file.state == FileState::Patched && resolved.pattern_ids.is_empty() && resolved.exact.is_none() {
                        PatchAction::AlreadyPatched
                    } else if !profile.supports_arch(file.arch) {
                        PatchAction::UnsupportedArch(file.arch)
                    } else {
                        needs_resign = true;
                        PatchAction::Patch {
                            pattern_ids: resolved.pattern_ids,
                        }
                    }
                }
            };
            files.push(FilePlan {
                path: file.path.clone(),
                arch: file.arch,
                action,
            });
        }
        if needs_resign {
            apps.push(AppPlan {
                app_id: app.id.clone(),
                bundle_path: app.bundle_path.clone(),
                files,
                resign: true,
            });
        } else {
            apps.push(AppPlan {
                app_id: app.id.clone(),
                bundle_path: app.bundle_path.clone(),
                files,
                resign: false,
            });
        }
    }
    let resign_bundles = apps
        .iter()
        .filter(|app| app.resign)
        .map(|app| app.bundle_path.clone())
        .collect();
    PatchPlan {
        apps,
        resign_bundles,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::profile::MacProfile;

    const PROFILE: &str = include_str!("../tests/fixtures/mac-profile-sample.ini");

    fn registry() -> Registry {
        Registry::new(vec![MacProfile::parse(PROFILE).unwrap()])
    }

    fn scan_app(id: &str, name: &str, version: &str, file_sha: &str, arch: Arch) -> ScanResult {
        ScanResult {
            apps: vec![ScannedApp {
                id: id.to_string(),
                name: name.to_string(),
                bundle_path: PathBuf::from("/Applications/Adobe Photoshop 2027.app"),
                version: Some(version.to_string()),
                bundle_id: (id == "photoshop").then(|| "com.adobe.Photoshop".to_string()),
                architectures: vec![arch],
                files: vec![ScannedFile {
                    path: PathBuf::from("/Applications/Adobe Photoshop 2027.app/Contents/MacOS/Adobe Photoshop 2027"),
                    relative_path: "Contents/MacOS/Adobe Photoshop 2027".to_string(),
                    arch,
                    size: 10,
                    sha256: file_sha.to_string(),
                    state: FileState::Original,
                }],
            }],
        }
    }

    #[test]
    fn plans_patch_and_resign_for_known_app() {
        let plan = plan(&scan_app("photoshop", "Adobe Photoshop 2027", "28.1.0.12", "ffff", Arch::Arm64), &registry());
        assert_eq!(plan.resign_bundles.len(), 1);
        assert!(plan.apps[0].resign);
        match &plan.apps[0].files[0].action {
            PatchAction::Patch { pattern_ids } => {
                assert_eq!(pattern_ids, &vec!["Generic".to_string(), "CmpEax63".to_string()]);
            }
            other => panic!("unexpected action: {other:?}"),
        }
    }

    #[test]
    fn repeated_patch_matching_exact_patched_hash_is_a_no_op() {
        let plan = plan(&scan_app("photoshop", "Adobe Photoshop 2027", "28.1.0.12", "BB", Arch::Arm64), &registry());
        assert!(!plan.apps[0].resign);
        assert!(plan.resign_bundles.is_empty());
        assert_eq!(plan.apps[0].files[0].action, PatchAction::AlreadyPatched);
    }

    #[test]
    fn unknown_app_and_unknown_arch_are_reported() {
        let unknown_app = plan(&scan_app("illustrator", "Adobe Illustrator.app", "31.0.1.8", "ff", Arch::Arm64), &registry());
        assert_eq!(unknown_app.apps[0].files[0].action, PatchAction::NoProfile);
        assert!(!unknown_app.apps[0].resign);

        let unknown_arch = plan(&scan_app("photoshop", "Adobe Photoshop 2027", "28.1.0.12", "ff", Arch::Unknown), &registry());
        assert_eq!(unknown_arch.apps[0].files[0].action, PatchAction::UnsupportedArch(Arch::Unknown));
        assert!(!unknown_arch.apps[0].resign);
    }
}
