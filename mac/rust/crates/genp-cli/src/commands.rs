//! `-ui-scan` and `-ui-patch` handlers. They keep the JSON result contract of
//! the AutoIt engine (`_UiBuildResultJson` in `ui-cli.au3`), so the Tauri host
//! reads the Rust result without changes.

use std::path::PathBuf;

use genp_core::backup::FileState;
use genp_core::hash::sha256_file;
use genp_core::scan::PatchAction;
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
            .map(|root| root.display().to_string())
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
                    let live_sha =
                        sha256_file(&scanned.path).unwrap_or_else(|_| scanned.sha256.clone());
                    let state = engine::classify_state(
                        &scanned.path,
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
                                &scanned.path,
                                profile,
                                &scanned.relative_path,
                                version,
                            ) {
                                Ok(ApplyOutcome::Changed(count)) => {
                                    let _ = count;
                                    changed += 1;
                                    app_changed = true;
                                    let post_sha = sha256_file(&scanned.path)
                                        .unwrap_or_else(|_| scanned.sha256.clone());
                                    let after = engine::classify_state(
                                        &scanned.path,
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
            let scratch = engine::sign_scratch_dir();
            match codesign::resign_bundle(&app.bundle_path, &scratch) {
                Ok(signed) => resign_rows.push(ResignRow {
                    bundle: app.bundle_path.display().to_string(),
                    ok: true,
                    signed,
                    error: None,
                }),
                Err(error) => resign_rows.push(ResignRow {
                    bundle: app.bundle_path.display().to_string(),
                    ok: false,
                    signed: 0,
                    error: Some(error.to_string()),
                }),
            }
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
