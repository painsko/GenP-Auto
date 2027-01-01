//! OS boundary for the Rust engine.
//!
//! The scaffold only carries the application directories. Privileged
//! operations, codesign and process handling move into platform crates later.

use std::path::PathBuf;

/// Target platform name used in logs and profile selection.
pub const PLATFORM: &str = if cfg!(target_os = "macos") {
    "macos"
} else if cfg!(target_os = "windows") {
    "windows"
} else if cfg!(target_os = "linux") {
    "linux"
} else {
    "unknown"
};

fn env_dir(name: &str) -> Option<PathBuf> {
    std::env::var_os(name)
        .filter(|value| !value.is_empty())
        .map(PathBuf::from)
}

fn home_dir() -> Option<PathBuf> {
    env_dir("HOME").or_else(|| env_dir("USERPROFILE"))
}

/// Persistent application data directory.
///
/// `GENP_HOME` overrides it for tests and portable runs.
pub fn app_data_dir() -> PathBuf {
    if let Some(dir) = env_dir("GENP_HOME") {
        return dir;
    }
    let base = if cfg!(target_os = "macos") {
        home_dir().map(|dir| dir.join("Library").join("Application Support"))
    } else if cfg!(target_os = "windows") {
        env_dir("LOCALAPPDATA")
    } else {
        env_dir("XDG_DATA_HOME").or_else(|| home_dir().map(|dir| dir.join(".local").join("share")))
    };
    base.unwrap_or_else(std::env::temp_dir).join("GenP-Auto")
}

/// Non-essential cache directory for results and logs.
pub fn cache_dir() -> PathBuf {
    if let Some(dir) = env_dir("GENP_HOME") {
        return dir.join("cache");
    }
    let base = if cfg!(target_os = "macos") {
        home_dir().map(|dir| dir.join("Library").join("Caches"))
    } else if cfg!(target_os = "windows") {
        env_dir("LOCALAPPDATA")
    } else {
        env_dir("XDG_CACHE_HOME").or_else(|| home_dir().map(|dir| dir.join(".cache")))
    };
    base.unwrap_or_else(std::env::temp_dir).join("GenP-Auto")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn platform_name_matches_target() {
        if cfg!(target_os = "macos") {
            assert_eq!(PLATFORM, "macos");
        } else if cfg!(target_os = "windows") {
            assert_eq!(PLATFORM, "windows");
        } else if cfg!(target_os = "linux") {
            assert_eq!(PLATFORM, "linux");
        }
    }
}
