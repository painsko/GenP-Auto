//! `-ui-scan` and `-ui-patch` handlers. They keep the JSON result contract of
//! the AutoIt engine (`_UiBuildResultJson` in `ui-cli.au3`), so the Tauri host
//! reads the Rust result without changes.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command as ProcessCommand;

use genp_core::backup::FileState;
use genp_core::hash::sha256_file;
use genp_core::profile::MacProfile;
use genp_core::scan::{PatchAction, ScannedApp};
use genp_platform_macos::codesign;

use crate::engine::{
    self, ApplyOutcome, ScanOptions, STATUS_MODIFIED, STATUS_PATCHED, STATUS_UNPATCHED,
    STATUS_UNSUPPORTED, STATUS_UNVERIFIED,
};
use crate::json;

pub struct FileRow {
    pub path: String,
    pub app: String,
    pub status: String,
}

#[derive(Default)]
pub struct Counts {
    pub total: usize,
    pub patched: usize,
    pub needed: usize,
    pub unknown: usize,
    pub unverified: usize,
    pub skipped: usize,
    pub not_required: usize,
    pub unsupported: usize,
    pub other: usize,
}

impl Counts {
    pub fn from_rows(rows: &[FileRow]) -> Self {
        let mut counts = Counts::default();
        for row in rows {
            counts.total += 1;
            match row.status.as_str() {
                "Patched" => counts.patched += 1,
                "Unpatched" | "Modified" => counts.needed += 1,
                "Unknown" => counts.unknown += 1,
                "Unverified" => counts.unverified += 1,
                "Skipped" => counts.skipped += 1,
                "Not required" => counts.not_required += 1,
                "Unsupported" => counts.unsupported += 1,
                _ => counts.other += 1,
            }
        }
        counts
    }
}

pub struct ResignRow {
    pub bundle: String,
    pub ok: bool,
    pub signed: usize,
    pub error: Option<String>,
}

pub struct Outcome {
    pub kind: &'static str,
    pub ok: bool,
    pub message: String,
    pub roots: Vec<PathBuf>,
    pub files: Vec<FileRow>,
    pub counts: Counts,
    pub changed: usize,
    pub dry_run: Option<bool>,
    pub resign: Option<Vec<ResignRow>>,
}

impl Outcome {
    pub fn to_json(&self) -> String {
        let mut out = String::new();
        out.push_str(&format!(
            "{{\"kind\":{},\"done\":true,\"ok\":{},\"phase\":\"DONE\",\"message\":{},\"changed\":{}",
            json::string(self.kind),
            json::bool_text(self.ok),
            json::string(&self.message),
            self.changed
        ));
        if let Some(dry_run) = self.dry_run {
            out.push_str(&format!(",\"dry_run\":{}", json::bool_text(dry_run)));
        }
        let roots: Vec<String> = self
            .roots
            .iter()
            .map(|root| json::string(&root.display().to_string()))
            .collect();
        out.push_str(&format!(",\"roots\":{}", json::array(&roots)));
        let files: Vec<String> = self
            .files
            .iter()
            .map(|row| {
                format!(
                    "{{\"path\":{},\"app\":{},\"status\":{}}}",
                    json::string(&row.path),
                    json::string(&row.app),
                    json::string(&row.status)
                )
            })
            .collect();
        out.push_str(&format!(",\"files\":{}", json::array(&files)));
        let c = &self.counts;
        out.push_str(&format!(
            ",\"counts\":{{\"total\":{},\"patched\":{},\"needed\":{},\"unknown\":{},\"unverified\":{},\"skipped\":{},\"not_required\":{},\"unsupported\":{},\"other\":{}}}",
            c.total, c.patched, c.needed, c.unknown, c.unverified, c.skipped, c.not_required, c.unsupported, c.other
        ));
        if let Some(resign) = &self.resign {
            let items: Vec<String> = resign
                .iter()
                .map(|row| {
                    let mut item = format!(
                        "{{\"bundle\":{},\"ok\":{},\"signed\":{}",
                        json::string(&row.bundle),
                        json::bool_text(row.ok),
                        row.signed
                    );
                    if let Some(error) = &row.error {
                        item.push_str(&format!(",\"error\":{}", json::string(error)));
                    }
                    item.push('}');
                    item
                })
                .collect();
            out.push_str(&format!(",\"resign\":{}", json::array(&items)));
        }
        out.push('}');
        out
    }
}

/// Scan-only status for a plan action.
fn scan_status(action: &PatchAction, state: FileState) -> &'static str {
    match action {
        PatchAction::AlreadyPatched => STATUS_PATCHED,
        PatchAction::NoProfile => STATUS_UNVERIFIED,
        PatchAction::UnsupportedArch(_) => STATUS_UNSUPPORTED,
        PatchAction::Patch { .. } => match state {
            FileState::Patched => STATUS_PATCHED,
            FileState::Original => STATUS_UNPATCHED,
            FileState::Modified => STATUS_MODIFIED,
        },
    }
}

fn filter_matches(filter: &str, app_id: &str, app_name: &str) -> bool {
    let filter = filter.to_ascii_lowercase();
    app_id.eq_ignore_ascii_case(&filter)
        || app_name.to_ascii_lowercase().contains(&filter)
        || app_id.to_ascii_lowercase().contains(&filter)
}

pub fn run_scan(options: &ScanOptions) -> Result<Outcome, String> {
    let workspace = engine::workspace(options)?;
    let plan = genp_core::scan::plan(&workspace.scan, &workspace.registry);
    let mut files = Vec::new();
    for app in &workspace.scan.apps {
        let app_plan = plan.apps.iter().find(|entry| entry.app_id == app.id);
        let profile = engine::profile_for(&workspace.registry, app);
        let version = app.version.as_deref().unwrap_or("");
        for scanned in &app.files {
            let action = app_plan
                .and_then(|entry| entry.files.iter().find(|file| file.path == scanned.path))
                .map(|file| file.action.clone())
                .unwrap_or(PatchAction::NoProfile);
            let state = engine::classify_state(
                &scanned.path,
                &scanned.relative_path,
                profile,
                version,
                &scanned.sha256,
            );
            files.push(FileRow {
                path: scanned.path.display().to_string(),
                app: app.name.clone(),
                status: scan_status(&action, state).to_string(),
            });
        }
    }
    let counts = Counts::from_rows(&files);
    let ok = counts.needed == 0 && counts.unknown == 0;
    let message = if counts.total == 0 {
        "No patchable Adobe files were found.".to_string()
    } else if counts.needed > 0 {
        format!("{} file(s) need patching.", counts.needed)
    } else if counts.patched > 0 {
        format!(
            "Done. All {} found file(s) are already patched.",
            counts.patched
        )
    } else if counts.unverified + counts.unsupported > 0 {
        format!(
            "No verified patch is available for this build; {} file(s) were left unchanged.",
            counts.unverified + counts.unsupported
        )
    } else {
        "No verified patches are needed for the found files.".to_string()
    };
    Ok(Outcome {
        kind: "scan",
        ok,
        message,
        roots: workspace.roots,
        files,
        counts,
        changed: 0,
        dry_run: None,
        resign: None,
    })
}

/// True when every existing target file can be opened for writing. Root-owned
/// apps in /Applications fail here and are patched through a writable copy.
fn app_files_writable(app: &ScannedApp) -> bool {
    let mut found = false;
    for scanned in &app.files {
        if !scanned.path.is_file() {
            continue;
        }
        found = true;
        if fs::OpenOptions::new().write(true).open(&scanned.path).is_err() {
            return false;
        }
    }
    found
}

/// Copy an app bundle (APFS clone via ditto) into a hidden staging bundle in
/// the same product folder. The staging name ends in `.app` so codesign treats
/// it as a bundle; it is removed or renamed before the patch run returns.
fn stage_bundle_copy(bundle: &Path) -> Result<PathBuf, String> {
    let parent = bundle
        .parent()
        .ok_or_else(|| "bundle has no parent folder".to_string())?;
    let staging = parent.join(format!(".GenP-Staging-{}.app", std::process::id()));
    if staging.exists() {
        let _ = fs::remove_dir_all(&staging);
    }
    let status = ProcessCommand::new("/usr/bin/ditto")
        .arg(bundle)
        .arg(&staging)
        .status()
        .map_err(|error| format!("cannot run ditto: {error}"))?;
    if !status.success() {
        let _ = fs::remove_dir_all(&staging);
        return Err(format!(
            "could not copy {} for patching (ditto exit {:?})",
            bundle.display(),
            status.code()
        ));
    }
    Ok(staging)
}

/// Replace a read-only app bundle with its patched staging copy. The original
/// is kept next to it as `<name>.genp-original` (extension is not `.app`, so
/// scans ignore it). Returns the backup path.
fn swap_staged_bundle(original: &Path, staging: &Path) -> Result<PathBuf, String> {
    let parent = original
        .parent()
        .ok_or_else(|| "bundle has no parent folder".to_string())?;
    let name = original
        .file_name()
        .map(|value| value.to_string_lossy().into_owned())
        .ok_or_else(|| "bundle has no file name".to_string())?;
    let mut backup = parent.join(format!("{name}.genp-original"));
    let mut counter = 2usize;
    while backup.exists() {
        backup = parent.join(format!("{name}.genp-original-{counter}"));
        counter += 1;
    }
    fs::rename(original, &backup).map_err(|error| {
        format!("could not move the original bundle aside: {error}")
    })?;
    if let Err(error) = fs::rename(staging, original) {
        let _ = fs::rename(&backup, original);
        return Err(format!(
            "could not move the patched copy into place: {error}"
        ));
    }
    Ok(backup)
}

/// Recompute result rows from the installed files after a failed staging run.
fn installed_rows(
    app: &ScannedApp,
    profile: Option<&MacProfile>,
    version: &str,
) -> Vec<FileRow> {
    app.files
        .iter()
        .map(|scanned| {
            let status = if profile.is_none() {
                STATUS_UNVERIFIED.to_string()
            } else {
                let sha =
                    sha256_file(&scanned.path).unwrap_or_else(|_| scanned.sha256.clone());
                match engine::classify_state(
                    &scanned.path,
                    &scanned.relative_path,
                    profile,
                    version,
                    &sha,
                ) {
                    FileState::Patched => STATUS_PATCHED.to_string(),
                    FileState::Original => STATUS_UNPATCHED.to_string(),
                    FileState::Modified => STATUS_MODIFIED.to_string(),
                }
            };
            FileRow {
                path: scanned.path.display().to_string(),
                app: app.name.clone(),
                status,
            }
        })
        .collect()
}

pub fn run_patch(
    options: &ScanOptions,
    filters: &[String],
    dry_run: bool,
) -> Result<Outcome, String> {
    let workspace = engine::workspace(options)?;
    let plan = genp_core::scan::plan(&workspace.scan, &workspace.registry);
    let mut files = Vec::new();
    let mut changed = 0usize;
    let mut resign_rows: Vec<ResignRow> = Vec::new();
    let mut notes: Vec<String> = Vec::new();

    for app in &workspace.scan.apps {
        if !filters.is_empty()
            && !filters
                .iter()
                .any(|filter| filter_matches(filter, &app.id, &app.name))
        {
            continue;
        }
        let profile = engine::profile_for(&workspace.registry, app);
        let version = app.version.as_deref().unwrap_or("");
        let app_plan = plan.apps.iter().find(|entry| entry.app_id == app.id);
        let mut app_changed = false;
        let row_start = files.len();
        let changed_before = changed;

        let needs_change = !dry_run
            && app.files.iter().any(|scanned| {
                let action = app_plan
                    .and_then(|entry| {
                        entry
                            .files
                            .iter()
                            .find(|file| file.path == scanned.path)
                    })
                    .map(|file| file.action.clone());
                if !matches!(action, Some(PatchAction::Patch { .. })) {
                    return false;
                }
                let live_sha =
                    sha256_file(&scanned.path).unwrap_or_else(|_| scanned.sha256.clone());
                engine::classify_state(
                    &scanned.path,
                    &scanned.relative_path,
                    profile,
                    version,
                    &live_sha,
                ) != FileState::Patched
            });

        // Root-owned apps (the normal Adobe install in /Applications) cannot be
        // written by the user. Patch a user-owned copy inside the product
        // folder, re-sign it, then swap it into place and keep the original.
        let mut staging: Option<PathBuf> = None;
        if needs_change && !app_files_writable(app) {
            match stage_bundle_copy(&app.bundle_path) {
                Ok(path) => staging = Some(path),
                Err(error) => notes.push(format!(
                    "{}: writable-copy patch unavailable: {error}",
                    app.bundle_path.display()
                )),
            }
        }

        for scanned in &app.files {
            let action = app_plan
                .and_then(|entry| entry.files.iter().find(|file| file.path == scanned.path))
                .map(|file| file.action.clone())
                .unwrap_or(PatchAction::NoProfile);
            let status: String = match &action {
                PatchAction::NoProfile => STATUS_UNVERIFIED.to_string(),
                PatchAction::UnsupportedArch(_) => STATUS_UNSUPPORTED.to_string(),
                PatchAction::AlreadyPatched => STATUS_PATCHED.to_string(),
                PatchAction::Patch { .. } => {
                    let target_path = staging
                        .as_ref()
                        .map(|root| root.join(&scanned.relative_path))
                        .unwrap_or_else(|| scanned.path.clone());
                    let live_sha =
                        sha256_file(&target_path).unwrap_or_else(|_| scanned.sha256.clone());
                    let state = engine::classify_state(
                        &target_path,
                        &scanned.relative_path,
                        profile,
                        version,
                        &live_sha,
                    );
                    if state == FileState::Patched {
                        STATUS_PATCHED.to_string()
                    } else {
                        let planned = if state == FileState::Original {
                            STATUS_UNPATCHED
                        } else {
                            STATUS_MODIFIED
                        };
                        if dry_run {
                            planned.to_string()
                        } else if let Some(profile) = profile {
                            match engine::apply_patch(
                                &target_path,
                                profile,
                                &scanned.relative_path,
                                version,
                            ) {
                                Ok(ApplyOutcome::Changed(count)) => {
                                    let _ = count;
                                    changed += 1;
                                    app_changed = true;
                                    let post_sha = sha256_file(&target_path)
                                        .unwrap_or_else(|_| scanned.sha256.clone());
                                    let after = engine::classify_state(
                                        &target_path,
                                        &scanned.relative_path,
                                        Some(profile),
                                        version,
                                        &post_sha,
                                    );
                                    if after == FileState::Patched {
                                        STATUS_PATCHED.to_string()
                                    } else {
                                        STATUS_MODIFIED.to_string()
                                    }
                                }
                                Ok(ApplyOutcome::AlreadyApplied) => STATUS_PATCHED.to_string(),
                                Ok(ApplyOutcome::NoChange(reason)) => {
                                    notes.push(format!("{}: {reason}", scanned.path.display()));
                                    STATUS_MODIFIED.to_string()
                                }
                                Ok(ApplyOutcome::NoPatterns) => STATUS_UNVERIFIED.to_string(),
                                Err(error) => {
                                    notes.push(format!(
                                        "{}: patch failed: {error}",
                                        scanned.path.display()
                                    ));
                                    if state == FileState::Original {
                                        STATUS_UNPATCHED.to_string()
                                    } else {
                                        STATUS_MODIFIED.to_string()
                                    }
                                }
                            }
                        } else {
                            planned.to_string()
                        }
                    }
                }
            };
            files.push(FileRow {
                path: scanned.path.display().to_string(),
                app: app.name.clone(),
                status,
            });
        }

        if app_changed && !dry_run && genp_platform_macos::supported() {
            let sign_target = staging.as_deref().unwrap_or(&app.bundle_path);
            let scratch = engine::sign_scratch_dir();
            match codesign::resign_bundle(sign_target, &scratch) {
                Ok(signed) => {
                    let mut swap_error: Option<String> = None;
                    if let Some(staging_dir) = staging.as_deref() {
                        match swap_staged_bundle(&app.bundle_path, staging_dir) {
                            Ok(backup) => notes.push(format!(
                                "{}: patched a writable copy and swapped it in; original saved as {}",
                                app.bundle_path.display(),
                                backup.display()
                            )),
                            Err(error) => {
                                let _ = fs::remove_dir_all(staging_dir);
                                swap_error = Some(error);
                            }
                        }
                    }
                    match swap_error {
                        None => resign_rows.push(ResignRow {
                            bundle: app.bundle_path.display().to_string(),
                            ok: true,
                            signed,
                            error: None,
                        }),
                        Some(error) => {
                            notes.push(format!(
                                "{}: patched copy was not installed: {error}",
                                app.bundle_path.display()
                            ));
                            resign_rows.push(ResignRow {
                                bundle: app.bundle_path.display().to_string(),
                                ok: false,
                                signed: 0,
                                error: Some(error),
                            });
                            files.truncate(row_start);
                            files.extend(installed_rows(app, profile, version));
                            changed = changed_before;
                        }
                    }
                }
                Err(error) => {
                    if let Some(staging_dir) = staging.as_deref() {
                        let _ = fs::remove_dir_all(staging_dir);
                    }
                    notes.push(format!(
                        "{}: re-sign failed: {error}",
                        app.bundle_path.display()
                    ));
                    resign_rows.push(ResignRow {
                        bundle: app.bundle_path.display().to_string(),
                        ok: false,
                        signed: 0,
                        error: Some(error.to_string()),
                    });
                    if staging.is_some() {
                        files.truncate(row_start);
                        files.extend(installed_rows(app, profile, version));
                        changed = changed_before;
                    }
                }
            }
        } else if let Some(staging_dir) = staging.as_deref() {
            let _ = fs::remove_dir_all(staging_dir);
        }
    }

    let counts = Counts::from_rows(&files);
    let resign_ok = resign_rows.iter().all(|row| row.ok);
    let pending = counts.needed + counts.unknown;
    let ok = pending == 0 && resign_ok;
    let mut message = if counts.total == 0 {
        "No patchable Adobe files were found.".to_string()
    } else if changed > 0 {
        if counts.needed > 0 {
            format!(
                "Patched {changed} file(s), but {} file(s) still need patching.",
                counts.needed
            )
        } else if counts.unverified + counts.unsupported > 0 {
            format!(
                "Patched {changed} file(s); {} file(s) have no verified patch for this build.",
                counts.unverified + counts.unsupported
            )
        } else {
            format!(
                "Done. {changed} file(s) patched; no further verified patches are needed."
            )
        }
    } else if counts.needed > 0 {
        format!(
            "Patch finished; no files were changed and {} file(s) still need patching.",
            counts.needed
        )
    } else {
        "Patch finished; no files were changed.".to_string()
    };
    if dry_run && counts.total > 0 {
        message = format!("Dry run: {message}");
    }
    if !resign_ok {
        message.push_str(" Re-signing failed after patch.");
    }
    if !notes.is_empty() {
        message.push_str(&format!(" Notes: {}", notes.join("; ")));
    }

    Ok(Outcome {
        kind: "patch",
        ok,
        message,
        roots: workspace.roots,
        files,
        counts,
        changed,
        dry_run: Some(dry_run),
        resign: Some(resign_rows),
    })
}
