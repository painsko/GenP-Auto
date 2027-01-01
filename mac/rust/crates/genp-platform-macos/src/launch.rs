//! Launch checks for app bundles. Used by the Phase 0 gate and the patch
//! status flow: start the app and report whether it stays alive.

use std::fmt;
use std::path::Path;
use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

use crate::bundle;

/// Why a launch failed.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum LaunchError {
    Unsupported,
    /// Bundle or executable not found.
    NotFound(String),
    Io(String),
    /// The process exited before the settle time.
    ExitedEarly { code: Option<i32>, stderr_tail: String },
}

impl fmt::Display for LaunchError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            LaunchError::Unsupported => write!(f, "launch checks are only available on macOS"),
            LaunchError::NotFound(what) => write!(f, "not found: {what}"),
            LaunchError::Io(msg) => write!(f, "io error: {msg}"),
            LaunchError::ExitedEarly { code, stderr_tail } => write!(
                f,
                "process exited early (code {:?}): {}",
                code,
                stderr_tail.trim()
            ),
        }
    }
}

impl std::error::Error for LaunchError {}

/// Result of a launch check.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LaunchReport {
    pub pid: u32,
    /// True when the process was still running after the settle time.
    pub stayed_alive: bool,
    pub exit_code: Option<i32>,
    pub stderr_tail: String,
}

fn stderr_tail(path: &Path) -> String {
    let Ok(bytes) = std::fs::read(path) else {
        return String::new();
    };
    let text = String::from_utf8_lossy(&bytes);
    let lines: Vec<&str> = text.lines().rev().take(20).collect();
    lines.into_iter().rev().collect::<Vec<_>>().join("\n")
}

/// Start the bundle's main executable directly and watch it for `settle`.
///
/// A patched app that keeps running for `settle` counts as launched; it is
/// terminated afterwards. An app that exits sooner is reported as
/// `ExitedEarly` with the stderr tail.
pub fn launch_and_check(
    app: &Path,
    args: &[String],
    settle: Duration,
) -> Result<LaunchReport, LaunchError> {
    if !cfg!(target_os = "macos") {
        return Err(LaunchError::Unsupported);
    }
    let exe = bundle::bundle_executable(app)
        .ok_or_else(|| LaunchError::NotFound(format!("executable of {}", app.display())))?;
    let log = std::env::temp_dir().join(format!(
        "genp-launch-{}-{}.log",
        std::process::id(),
        std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map(|d| d.as_nanos())
            .unwrap_or(0)
    ));
    let log_file = std::fs::File::create(&log).map_err(|e| LaunchError::Io(e.to_string()))?;
    let log_err = log_file
        .try_clone()
        .map_err(|e| LaunchError::Io(e.to_string()))?;

    let mut child = Command::new(&exe)
        .args(args)
        .stdout(Stdio::from(log_file))
        .stderr(Stdio::from(log_err))
        .stdin(Stdio::null())
        .spawn()
        .map_err(|e| LaunchError::Io(format!("cannot start {}: {e}", exe.display())))?;
    let pid = child.id();

    let started = Instant::now();
    let mut exit_code = None;
    while started.elapsed() < settle {
        match child.try_wait() {
            Ok(Some(status)) => {
                exit_code = status.code();
                break;
            }
            Ok(None) => std::thread::sleep(Duration::from_millis(100)),
            Err(e) => return Err(LaunchError::Io(e.to_string())),
        }
    }
    if exit_code.is_none() {
        let _ = child.kill();
        let _ = child.wait();
    }
    let tail = stderr_tail(&log);
    let _ = std::fs::remove_file(&log);
    Ok(LaunchReport {
        pid,
        stayed_alive: exit_code.is_none(),
        exit_code,
        stderr_tail: tail,
    })
}

/// Open an app bundle through LaunchServices (`open -a`).
pub fn open_app(app: &Path) -> Result<(), LaunchError> {
    if !cfg!(target_os = "macos") {
        return Err(LaunchError::Unsupported);
    }
    if !app.exists() {
        return Err(LaunchError::NotFound(app.display().to_string()));
    }
    let output = Command::new("/usr/bin/open")
        .arg("-a")
        .arg(app)
        .output()
        .map_err(|e| LaunchError::Io(e.to_string()))?;
    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr).into_owned();
        return Err(LaunchError::Io(stderr.trim().to_string()));
    }
    Ok(())
}

/// Terminate a running app by bundle path pattern (`pkill -f`).
///
/// Returns true when a process was signalled. Only use this on a process the
/// engine started itself.
pub fn terminate(app: &Path) -> Result<bool, LaunchError> {
    if !cfg!(target_os = "macos") {
        return Err(LaunchError::Unsupported);
    }
    let pattern = app.to_string_lossy().into_owned();
    let status = Command::new("/usr/bin/pkill")
        .arg("-f")
        .arg(&pattern)
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map_err(|e| LaunchError::Io(e.to_string()))?;
    Ok(status.success())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;
    use std::path::PathBuf;

    #[test]
    fn missing_bundle_is_not_found() {
        let missing = PathBuf::from("/Applications/Definitely Not Installed 9999.app");
        match launch_and_check(&missing, &[], Duration::from_millis(200)) {
            Err(LaunchError::NotFound(_)) | Err(LaunchError::Unsupported) => {}
            other => panic!("unexpected launch result: {other:?}"),
        }
    }

    #[test]
    fn helper_can_write_stderr_tail() {
        let path = std::env::temp_dir().join(format!("genp-tail-{}.log", std::process::id()));
        let mut file = std::fs::File::create(&path).unwrap();
        writeln!(file, "line one\nline two").unwrap();
        let tail = stderr_tail(&path);
        assert!(tail.contains("line two"));
        let _ = std::fs::remove_file(&path);
    }
}
