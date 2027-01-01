//! Platform-neutral domain logic for the GenP-Auto Rust engine.
//!
//! Keep this crate free of OS APIs. System work belongs in the platform
//! crates. The AutoIt engine stays the Windows default until the Rust
//! implementation passes the existing fixtures.

pub mod backup;
pub mod config;
pub mod hash;
pub mod ini;
pub mod profile;
pub mod scan;
pub mod state;
