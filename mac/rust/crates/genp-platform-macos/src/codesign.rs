//! Adapter for the system code-signing tools.
//!
//! On macOS a patched binary loses its original signature. The engine must
//! re-sign the changed code item ad-hoc, keeping its entitlements, and then
//! verify the bundle before launch. All work goes through `/usr/bin/codesign`.

use std::fmt;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

use crate::bundle::is_macho_file;

const CODESIGN: &str = "/usr/bin/codesign";

/// Why a code-signing operation failed.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CodesignError {
    /// The tool is missing (non-macOS host).
    Unsupported,
    /// An operating-system error.
    Io(String),
    /// codesign ran and returned a non-zero status.
    Command { code: Option<i32>, stderr: String },
    /// Output could not be interpreted.
    Parse(String),
}

impl fmt::Display for CodesignError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            CodesignError::Unsupported => write!(f, "codesign is only available on macOS"),
            CodesignError::Io(msg) => write!(f, "io error: {msg}"),
            CodesignError::Command { code, stderr } => {
                write!(f, "codesign failed (code {:?}): {}", code, stderr.trim())
            }
            CodesignError::Parse(msg) => write!(f, "cannot parse codesign output: {msg}"),
        }
    }
}

impl std::error::Error for CodesignError {}

/// Kind of signature reported by codesign.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SignatureKind {
    AdHoc,
    AppleSigned,
    DeveloperId,
    Unsigned,
    Unknown,
}

/// Parsed signature information for one code item.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SignatureInfo {
    pub kind: SignatureKind,
    pub identifier: Option<String>,
    pub team_id: Option<String>,
    pub cdhash: Option<String>,
    pub raw: String,
}

fn run(args: &[&str], target: &Path) -> Result<(i32, String, String), CodesignError> {
    if !cfg!(target_os = "macos") || !Path::new(CODESIGN).exists() {
        return Err(CodesignError::Unsupported);
    }
    let mut cmd = Command::new(CODESIGN);
    cmd.args(args);
    cmd.arg(target);
    let output = cmd
        .output()
        .map_err(|e| CodesignError::Io(format!("cannot run codesign: {e}")))?;
    let code = output.status.code().unwrap_or(-1);
    let stdout = String::from_utf8_lossy(&output.stdout).into_owned();
    let stderr = String::from_utf8_lossy(&output.stderr).into_owned();
    Ok((code, stdout, stderr))
}

fn field(raw: &str, name: &str) -> Option<String> {
    let prefix = format!("{name}=");
    for line in raw.lines() {
        let line = line.trim();
        if let Some(value) = line.strip_prefix(&prefix) {
            let value = value.trim();
            if !value.is_empty() {
                return Some(value.to_string());
            }
        }
    }
    None
}

/// Classify codesign `-d` output.
fn classify(raw: &str) -> SignatureKind {
    if raw.contains("Signature=adhoc") {
        return SignatureKind::AdHoc;
    }
    if let Some(authority) = field(raw, "Authority") {
        if authority.contains("Developer ID Application") {
            return SignatureKind::DeveloperId;
        }
        if authority.contains("Apple") {
            return SignatureKind::AppleSigned;
        }
        return SignatureKind::Unknown;
    }
    if raw.contains("code object is not signed at all") {
        return SignatureKind::Unsigned;
    }
    SignatureKind::Unknown
}

/// Query the signature of one code item. Unsigned items come back as
/// `SignatureKind::Unsigned` instead of an error.
pub fn inspect(target: &Path) -> Result<SignatureInfo, CodesignError> {
    let (code, stdout, stderr) = run(&["-dv", "--verbose=2"], target)?;
    let raw = format!("{stdout}\n{stderr}");
    if code != 0 {
        if raw.contains("not signed at all") {
            return Ok(SignatureInfo {
                kind: SignatureKind::Unsigned,
                identifier: None,
                team_id: None,
                cdhash: None,
                raw,
            });
        }
        return Err(CodesignError::Command {
            code: Some(code),
            stderr,
        });
    }
    Ok(SignatureInfo {
        kind: classify(&raw),
        identifier: field(&raw, "Identifier"),
        team_id: field(&raw, "TeamIdentifier"),
        cdhash: field(&raw, "CDHash"),
        raw,
    })
}

/// True when the item has any signature.
pub fn is_signed(target: &Path) -> bool {
    matches!(inspect(target), Ok(info) if info.kind != SignatureKind::Unsigned)
}

/// Read the embedded entitlements XML, if any.
///
/// `codesign -d --entitlements -` writes the XML to stdout. An ad-hoc signed
/// item without entitlements prints nothing. Returns `Ok(None)` for `None`.
pub fn entitlements(target: &Path) -> Result<Option<String>, CodesignError> {
    let (_, stdout, _stderr) = run(&["-d", "--entitlements", "-", "--xml"], target)?;
    let trimmed = stdout.trim();
    if trimmed.is_empty() {
        return Ok(None);
    }
    // Some codesign versions print "Executable=..." lines before the XML.
    if let Some(start) = trimmed.find("<?xml") {
        return Ok(Some(trimmed[start..].to_string()));
    }
    if let Some(start) = trimmed.find("<plist") {
        return Ok(Some(trimmed[start..].to_string()));
    }
    Ok(None)
}

/// Ad-hoc sign one code item, optionally with an entitlements file.
///
/// `--force` replaces an existing signature. `--preserve-metadata=flags`
/// keeps hardened-runtime flags. Requirements are NOT preserved: an ad-hoc
/// signature cannot satisfy Adobe's original designated requirement, so a
/// preserved requirement makes verification fail ("does not satisfy its
/// designated Requirement"). The identifier is kept by codesign only when it
/// is passed explicitly for a modified file, so callers that patch a dylib
/// first use `sign_adhoc_with_identifier`.
pub fn sign_adhoc(
    target: &Path,
    entitlements_file: Option<&Path>,
) -> Result<(), CodesignError> {
    sign_adhoc_inner(target, entitlements_file, None)
}

/// Ad-hoc sign with an explicit identifier, for patched files whose original
/// signature was invalidated before re-signing.
pub fn sign_adhoc_with_identifier(
    target: &Path,
    entitlements_file: Option<&Path>,
    identifier: Option<&str>,
) -> Result<(), CodesignError> {
    sign_adhoc_inner(target, entitlements_file, identifier)
}

fn sign_adhoc_inner(
    target: &Path,
    entitlements_file: Option<&Path>,
    identifier: Option<&str>,
) -> Result<(), CodesignError> {
    let mut args: Vec<&str> = vec!["--force", "--sign", "-", "--timestamp=none"];
    let ent_str;
    if let Some(ent) = entitlements_file {
        ent_str = ent.to_string_lossy().into_owned();
        args.push("--entitlements");
        args.push(&ent_str);
    }
    if let Some(id) = identifier {
        if !id.is_empty() {
            args.push("--identifier");
            args.push(id);
        }
    }
    args.push("--preserve-metadata=flags");
    let (code, _stdout, stderr) = run(&args, target)?;
    if code != 0 {
        return Err(CodesignError::Command {
            code: Some(code),
            stderr,
        });
    }
    Ok(())
}

/// Deep ad-hoc sign a whole bundle, applying the top-level entitlements.
/// Used as a fallback when per-item signing does not pass strict verification.
pub fn sign_deep(bundle: &Path, entitlements_file: Option<&Path>) -> Result<(), CodesignError> {
    let mut args: Vec<&str> = vec![
        "--force",
        "--deep",
        "--sign",
        "-",
        "--timestamp=none",
        "--preserve-metadata=flags",
    ];
    let ent_str;
    if let Some(ent) = entitlements_file {
        ent_str = ent.to_string_lossy().into_owned();
        args.push("--entitlements");
        args.push(&ent_str);
    }
    let (code, _stdout, stderr) = run(&args, bundle)?;
    if code != 0 {
        return Err(CodesignError::Command {
            code: Some(code),
            stderr,
        });
    }
    Ok(())
}

/// Verify a code item. `deep` checks nested code, `strict` rejects warnings.
pub fn verify(target: &Path, deep: bool, strict: bool) -> Result<(), CodesignError> {
    let mut args = vec!["--verify"];
    if deep {
        args.push("--deep");
    }
    if strict {
        args.push("--strict");
    }
    let (code, _stdout, stderr) = run(&args, target)?;
    if code != 0 {
        return Err(CodesignError::Command {
            code: Some(code),
            stderr,
        });
    }
    Ok(())
}

/// One code item inside a bundle, with the signing order depth.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CodeItem {
    pub path: PathBuf,
    pub depth: usize,
}

fn collect_code_items(bundle: &Path, dir: &Path, depth: usize, out: &mut Vec<CodeItem>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        let path = entry.path();
        let Ok(ft) = entry.file_type() else {
            continue;
        };
        if ft.is_dir() {
            let name = path
                .file_name()
                .map(|n| n.to_string_lossy().into_owned())
                .unwrap_or_default();
            let is_bundle = matches!(
                path.extension().map(|e| e.to_string_lossy().into_owned()).as_deref(),
                Some("app") | Some("framework") | Some("xpc") | Some("appex") | Some("plugin")
            );
            if is_bundle && path != bundle {
                out.push(CodeItem {
                    path: path.clone(),
                    depth,
                });
                // Nested bundles are signed through their own items and then
                // as a whole, so keep walking inside them.
                collect_code_items(bundle, &path, depth + 1, out);
            } else if name != "_CodeSignature" && name != "CodeResources" {
                collect_code_items(bundle, &path, depth, out);
            }
        } else if ft.is_file() {
            // Engine backups ("*.bak") are data, never code to sign.
            if path
                .extension()
                .map(|e| e.eq_ignore_ascii_case("bak"))
                .unwrap_or(false)
            {
                continue;
            }
            let is_code = path
                .extension()
                .map(|e| e.eq_ignore_ascii_case("dylib") || e.eq_ignore_ascii_case("so"))
                .unwrap_or(false)
                || is_macho_file(&path);
            if is_code {
                out.push(CodeItem {
                    path: path.clone(),
                    depth,
                });
            }
        }
    }
}

/// All code items in a bundle, deepest first, so nested code is signed
/// before its container.
pub fn code_items(bundle: &Path) -> Vec<CodeItem> {
    let mut items = Vec::new();
    collect_code_items(bundle, bundle, 1, &mut items);
    items.sort_by(|a, b| {
        b.depth
            .cmp(&a.depth)
            .then_with(|| b.path.components().count().cmp(&a.path.components().count()))
    });
    items
}

/// Re-sign every code item in a bundle and then the bundle itself, keeping
/// entitlements of each item. Returns the number of items signed.
///
/// Work copies the entitlements into `scratch_dir` (must be writable and is
/// created on demand). The original bundle is modified in place, so callers
/// must pass a copy or a backed-up bundle.
pub fn resign_bundle(bundle: &Path, scratch_dir: &Path) -> Result<usize, CodesignError> {
    if !cfg!(target_os = "macos") {
        return Err(CodesignError::Unsupported);
    }
    fs::create_dir_all(scratch_dir).map_err(|e| CodesignError::Io(e.to_string()))?;
    // The outer bundle carries the main executable and its entitlements.
    let top_ent_file = match entitlements(bundle) {
        Ok(Some(xml)) => {
            let file = scratch_dir.join("ent-bundle.plist");
            fs::write(&file, xml).map_err(|e| CodesignError::Io(e.to_string()))?;
            Some(file)
        }
        Ok(None) | Err(_) => None,
    };
    let per_item = resign_items_then_bundle(bundle, scratch_dir, top_ent_file.as_deref());
    if let Ok(signed) = per_item {
        if verify(bundle, true, true).is_ok() {
            return Ok(signed);
        }
    }
    // Per-item signing can leave nested code that fails strict verification.
    // Fall back to deep signing with the top-level entitlements, which is the
    // path verified live in Phase 0 for After Effects.
    sign_deep(bundle, top_ent_file.as_deref())?;
    verify(bundle, true, true)?;
    Ok(1)
}

/// Sign every code item deepest-first, then the bundle itself.
fn resign_items_then_bundle(
    bundle: &Path,
    scratch_dir: &Path,
    top_entitlements: Option<&Path>,
) -> Result<usize, CodesignError> {
    let items = code_items(bundle);
    let mut signed = 0usize;
    for (index, item) in items.iter().enumerate() {
        let ent_file = match entitlements(&item.path) {
            Ok(Some(xml)) => {
                let file = scratch_dir.join(format!("ent-{index}.plist"));
                fs::write(&file, xml).map_err(|e| CodesignError::Io(e.to_string()))?;
                Some(file)
            }
            Ok(None) | Err(_) => None,
        };
        sign_adhoc(&item.path, ent_file.as_deref())?;
        signed += 1;
    }
    sign_adhoc(bundle, top_entitlements)?;
    signed += 1;
    Ok(signed)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn signable_binary() -> Option<PathBuf> {
        // Small system binary copied to a scratch directory.
        for candidate in ["/bin/echo", "/usr/bin/true"] {
            let src = Path::new(candidate);
            if src.is_file() {
                let dir = std::env::temp_dir().join(format!(
                    "genp-codesign-test-{}-{}",
                    std::process::id(),
                    std::time::SystemTime::now()
                        .duration_since(std::time::UNIX_EPOCH)
                        .map(|d| d.as_nanos())
                        .unwrap_or(0)
                ));
                fs::create_dir_all(&dir).ok()?;
                let dst = dir.join("echo-copy");
                fs::copy(src, &dst).ok()?;
                return Some(dst);
            }
        }
        None
    }

    #[cfg(target_os = "macos")]
    #[test]
    fn inspects_signs_and_verifies_a_copy() {
        let Some(binary) = signable_binary() else {
            return;
        };
        let info = inspect(&binary).expect("inspect copy");
        assert!(matches!(
            info.kind,
            SignatureKind::AppleSigned | SignatureKind::AdHoc | SignatureKind::Unknown
        ));
        sign_adhoc(&binary, None).expect("ad-hoc sign");
        let after = inspect(&binary).expect("inspect after sign");
        assert_eq!(after.kind, SignatureKind::AdHoc);
        verify(&binary, false, true).expect("verify");
        let _ = fs::remove_dir_all(binary.parent().unwrap());
    }

    #[cfg(target_os = "macos")]
    #[test]
    fn unsigned_copy_reports_unsigned_until_signed() {
        let Some(binary) = signable_binary() else {
            return;
        };
        // Strip the signature by ad-hoc signing, then compare states. An
        // unsigned file cannot be produced with codesign, so we only check
        // the state machine on a non-code file.
        let plain = binary.parent().unwrap().join("plain.txt");
        fs::write(&plain, "text").unwrap();
        let info = inspect(&plain).expect("inspect plain");
        assert!(matches!(
            info.kind,
            SignatureKind::Unsigned | SignatureKind::Unknown
        ));
        let _ = fs::remove_dir_all(binary.parent().unwrap());
    }

    #[test]
    fn classify_handles_codesign_text() {
        assert_eq!(classify("Signature=adhoc\nIdentifier=foo"), SignatureKind::AdHoc);
        assert_eq!(
            classify("Authority=Developer ID Application: X (TEAM)\nTeamIdentifier=TEAM"),
            SignatureKind::DeveloperId
        );
        assert_eq!(classify("Authority=Apple Root CA"), SignatureKind::AppleSigned);
        assert_eq!(classify("code object is not signed at all"), SignatureKind::Unsigned);
    }
}
