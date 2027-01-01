//! `genp-engine` CLI scaffold for the Rust engine.
//!
//! The Tauri host talks to the AutoIt engine through hidden `-ui-*` flags and
//! a JSON result file. The Rust engine keeps that contract. This binary only
//! implements help and version so far; every `-ui-*` mode exits with code 3
//! and writes a `done: false` result so the host reports the real state
//! instead of treating partial output as success.

use std::env;
use std::fs;
use std::path::Path;
use std::process::ExitCode;

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let Some(flag) = args.first().map(String::as_str) else {
        print_help();
        return ExitCode::from(2);
    };
    match flag {
        "-h" | "--help" | "-help" => {
            print_help();
            ExitCode::SUCCESS
        }
        "--version" | "-version" => {
            println!("genp-engine {}", env!("CARGO_PKG_VERSION"));
            ExitCode::SUCCESS
        }
        flag if flag.starts_with("-ui-") => not_implemented(flag, args.get(1)),
        other => {
            eprintln!("genp-engine: unknown argument: {other}");
            print_help();
            ExitCode::from(2)
        }
    }
}

fn print_help() {
    println!("genp-engine {}", env!("CARGO_PKG_VERSION"));
    println!("Rust engine scaffold for GenP-Auto. Contract: -ui-* flags and a JSON result file.");
    println!();
    println!("Usage:");
    println!("  genp-engine --help");
    println!("  genp-engine --version");
    println!("  genp-engine -ui-scan <result.json>");
    println!("  genp-engine -ui-patch <result.json> [apps...]");
    println!();
    println!("No -ui-* mode is implemented in this scaffold yet.");
}

fn not_implemented(flag: &str, output: Option<&String>) -> ExitCode {
    let message =
        format!("{flag} is not implemented in the Rust engine yet (mac/rust-port scaffold).");
    eprintln!("genp-engine: {message}");
    if let Some(path) = output {
        let path = Path::new(path);
        let json = format!(
            "{{\"done\":false,\"error\":\"{}\"}}\n",
            json_escape(&message)
        );
        if let Err(error) = write_result(path, &json) {
            eprintln!("genp-engine: cannot write {}: {error}", path.display());
        }
    }
    ExitCode::from(3)
}

fn write_result(path: &Path, text: &str) -> std::io::Result<()> {
    if let Some(parent) = path.parent() {
        if !parent.as_os_str().is_empty() {
            fs::create_dir_all(parent)?;
        }
    }
    fs::write(path, text)
}

fn json_escape(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    for ch in text.chars() {
        match ch {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            ch if ch.is_control() => out.push_str(&format!("\\u{:04x}", ch as u32)),
            ch => out.push(ch),
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::json_escape;

    #[test]
    fn escapes_quotes_backslashes_and_controls() {
        assert_eq!(json_escape("a\"b\\c\nd"), "a\\\"b\\\\c\\nd");
    }
}
