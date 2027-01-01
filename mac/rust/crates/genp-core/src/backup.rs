//! Backup, restore and status classification for patched files.
//!
//! Backups are `<file>.bak` next to the target, like the AutoIt engine.
//! Restore mirrors `config-state.au3`: a stale `.bak` (from an older app
//! version) is removed and reported, a matching `.bak` is moved over the
//! target.

use std::fs;
use std::io;
use std::path::{Path, PathBuf};

use crate::hash::sha256_file;

/// Classification of a live target file against the ledger.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FileState {
    /// Hash matches the recorded original: nothing to patch.
    Original,
    /// Hash matches the recorded patched result: repeat patch is a no-op.
    Patched,
    /// Hash matches neither, or no record exists.
    Modified,
}

/// Path of the `.bak` file for `target`.
pub fn backup_path(target: &Path) -> PathBuf {
    let mut name = target.as_os_str().to_os_string();
    name.push(".bak");
    PathBuf::from(name)
}

/// Create `<file>.bak` with the current bytes. Refuses to overwrite an
/// existing backup so an original is never lost.
pub fn make_backup(target: &Path) -> io::Result<PathBuf> {
    let bak = backup_path(target);
    if bak.exists() {
        return Err(io::Error::new(
            io::ErrorKind::AlreadyExists,
            format!("backup already exists: {}", bak.display()),
        ));
    }
    fs::copy(target, &bak)?;
    Ok(bak)
}

/// Classify a live file by hash.
pub fn classify(
    live_sha256: &str,
    original_sha256: Option<&str>,
    patched_sha256: Option<&str>,
) -> FileState {
    let live = live_sha256.to_ascii_lowercase();
    if original_sha256.map(|hash| hash.eq_ignore_ascii_case(&live)).unwrap_or(false) {
        return FileState::Original;
    }
    if patched_sha256.map(|hash| hash.eq_ignore_ascii_case(&live)).unwrap_or(false) {
        return FileState::Patched;
    }
    FileState::Modified
}

/// Outcome of [`restore_backup`].
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum RestoreOutcome {
    /// Backup moved over the target.
    Restored,
    /// No `.bak` next to the target.
    NoBackup,
    /// Backup was stale (reason) and was removed.
    Stale(String),
}

/// Restore `target` from its `.bak`. When the backup hash does not match the
/// expected original hash, the backup is stale and removed.
pub fn restore_backup(target: &Path, expected_original_sha256: Option<&str>) -> io::Result<RestoreOutcome> {
    let bak = backup_path(target);
    if !bak.exists() {
        return Ok(RestoreOutcome::NoBackup);
    }
    if let Some(expected) = expected_original_sha256 {
        let actual = sha256_file(&bak)?;
        if !actual.eq_ignore_ascii_case(expected) {
            fs::remove_file(&bak)?;
            return Ok(RestoreOutcome::Stale(format!(
                "backup hash {actual} does not match recorded original {expected}"
            )));
        }
    }
    fs::rename(&bak, target)?;
    Ok(RestoreOutcome::Restored)
}

/// Classify a live file against a ledger record using file paths.
pub fn classify_file(
    target: &Path,
    original_sha256: Option<&str>,
    patched_sha256: Option<&str>,
) -> io::Result<FileState> {
    let live = sha256_file(target)?;
    Ok(classify(&live, original_sha256, patched_sha256))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::hash::sha256_bytes;

    fn work_dir(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!(
            "genp-core-backup-{name}-{}",
            std::process::id()
        ));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(&dir).unwrap();
        dir
    }

    #[test]
    fn backup_restore_round_trip_and_no_overwrite() {
        let dir = work_dir("roundtrip");
        let target = dir.join("binary");
        fs::write(&target, b"original").unwrap();
        let bak = make_backup(&target).unwrap();
        assert_eq!(bak, backup_path(&target));
        assert!(make_backup(&target).is_err(), "second backup must fail");
        fs::write(&target, b"patched!").unwrap();
        let original_hash = sha256_bytes(b"original");
        assert_eq!(
            classify_file(&target, Some(&original_hash), Some(&sha256_bytes(b"patched!"))).unwrap(),
            FileState::Patched
        );
        assert_eq!(
            restore_backup(&target, Some(&original_hash)).unwrap(),
            RestoreOutcome::Restored
        );
        assert_eq!(fs::read(&target).unwrap(), b"original");
        assert!(!bak.exists());
        assert_eq!(restore_backup(&target, None).unwrap(), RestoreOutcome::NoBackup);
        fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn stale_backup_is_removed() {
        let dir = work_dir("stale");
        let target = dir.join("binary");
        fs::write(&target, b"old version").unwrap();
        let bak = make_backup(&target).unwrap();
        let outcome = restore_backup(&target, Some(&sha256_bytes(b"other version"))).unwrap();
        assert!(matches!(outcome, RestoreOutcome::Stale(_)));
        assert!(!bak.exists());
        fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn classifies_original_patched_modified() {
        assert_eq!(classify("AA", Some("aa"), Some("bb")), FileState::Original);
        assert_eq!(classify("bb", Some("aa"), Some("bb")), FileState::Patched);
        assert_eq!(classify("cc", Some("aa"), Some("bb")), FileState::Modified);
        assert_eq!(classify("cc", None, None), FileState::Modified);
    }
}
