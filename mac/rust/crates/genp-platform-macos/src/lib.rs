//! macOS platform boundary for the Rust engine.
//!
//! Modules: Mach-O parsing, app bundle inspection, ad-hoc code signing and
//! launch checks. Nothing here writes to `/Applications`; signing operates
//! on the path the caller passes.

pub mod bundle;
pub mod codesign;
pub mod launch;
pub mod macho;

/// Target platform name used in logs and profile selection.
pub const PLATFORM: &str = "macos";

/// True when the crate runs on macOS and the system tools exist.
pub fn supported() -> bool {
    cfg!(target_os = "macos") && std::path::Path::new("/usr/bin/codesign").exists()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn platform_constant_is_macos() {
        assert_eq!(PLATFORM, "macos");
    }

    #[test]
    fn macho_detection_matches_platform_expectation() {
        // A universal magic value is always detected, on every host.
        assert!(macho::is_macho(&[0xca, 0xfe, 0xba, 0xbe]));
        assert!(!macho::is_macho(b"plain text"));
    }
}
