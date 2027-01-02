//! `genp-engine` CLI for the Rust engine on macOS.
//!
//! The Tauri host talks to the AutoIt engine through hidden `-ui-*` flags and
//! a JSON result file. The Rust engine keeps that contract. `-ui-scan`,
//! `-ui-patch` and the `-ui-plugins-*` modes are implemented for macOS
//! (Mach-O / UXP JS targets of Mac profiles). Every other `-ui-*` mode exits
//! with code 3 and writes a `done: false` result so the host reports the real
//! state.

mod commands;
mod engine;
mod json;
mod plugins;

use std::env;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::ExitCode;

use engine::ScanOptions;

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let Some(flag) = args.first().map(String::as_str) else {
        print_help();
        return ExitCode::from(2);
    };
    let lower = flag.to_ascii_lowercase();
    match lower.as_str() {
        "-h" | "--help" | "-help" => {
            print_help();
            ExitCode::SUCCESS
        }
        "--version" | "-version" => {
            println!("genp-engine {}", env!("CARGO_PKG_VERSION"));
            ExitCode::SUCCESS
        }
        "-ui-scan" => run_command(Command::Scan, &args[1..]),
        "-ui-patch" => run_command(Command::Patch, &args[1..]),
        "-ui-plugins-list" => plugins::cli_list(&args[1..]),
        "-ui-plugins-download" => plugins::cli_download(&args[1..]),
        "-ui-plugins-install" => plugins::cli_install(&args[1..]),
        "-ui-plugins-patch" => plugins::cli_patch(&args[1..]),
        "-ui-plugins-restore" => plugins::cli_restore(&args[1..]),
        flag if flag.starts_with("-ui-") => not_implemented(flag, args.get(1)),
        other => {
            eprintln!("genp-engine: unknown argument: {other}");
            print_help();
            ExitCode::from(2)
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Command {
    Scan,
    Patch,
}

struct ParsedArgs {
    out: PathBuf,
    options: ScanOptions,
    filters: Vec<String>,
    dry_run: bool,
}

fn parse_args(command: Command, rest: &[String]) -> Result<ParsedArgs, String> {
    let Some(out) = rest.first() else {
        return Err("missing result file argument".to_string());
    };
    let mut parsed = ParsedArgs {
        out: PathBuf::from(out),
        options: ScanOptions::default(),
        filters: Vec::new(),
        dry_run: false,
    };
    let mut index = 1usize;
    while index < rest.len() {
        let arg = &rest[index];
        match arg.as_str() {
            "--apps-root" => {
                let Some(value) = rest.get(index + 1) else {
                    return Err("--apps-root needs a directory".to_string());
                };
                parsed.options.apps_root = Some(PathBuf::from(value));
                index += 2;
            }
            "--profiles-dir" => {
                let Some(value) = rest.get(index + 1) else {
                    return Err("--profiles-dir needs a directory".to_string());
                };
                parsed.options.profiles_dir = Some(PathBuf::from(value));
                index += 2;
            }
            "--dry-run" if command == Command::Patch => {
                parsed.dry_run = true;
                index += 1;
            }
            other if other.starts_with('-') => {
                return Err(format!("unknown option: {other}"));
            }
            other if command == Command::Patch => {
                parsed.filters.push(other.to_string());
                index += 1;
            }
            other => {
                return Err(format!("unexpected argument: {other}"));
            }
        }
    }
    Ok(parsed)
}

fn run_command(command: Command, rest: &[String]) -> ExitCode {
    let parsed = match parse_args(command, rest) {
        Ok(parsed) => parsed,
        Err(error) => {
            eprintln!("genp-engine: {error}");
            print_help();
            return ExitCode::from(2);
        }
    };
    let outcome = match command {
        Command::Scan => commands::run_scan(&parsed.options),
        Command::Patch => commands::run_patch(&parsed.options, &parsed.filters, parsed.dry_run),
    };
    match outcome {
        Ok(outcome) => {
            let text = format!("{}\n", outcome.to_json());
            if let Err(error) = write_result(&parsed.out, &text) {
                eprintln!(
                    "genp-engine: cannot write {}: {error}",
                    parsed.out.display()
                );
                return ExitCode::from(3);
            }
            if outcome.ok {
                ExitCode::SUCCESS
            } else {
                ExitCode::from(2)
            }
        }
        Err(message) => {
            eprintln!("genp-engine: {message}");
            let text = format!(
                "{{\"done\":false,\"ok\":false,\"error\":{}}}\n",
                json::string(&message)
            );
            if let Err(error) = write_result(&parsed.out, &text) {
                eprintln!(
                    "genp-engine: cannot write {}: {error}",
                    parsed.out.display()
                );
            }
            ExitCode::from(3)
        }
    }
}

fn print_help() {
    println!("genp-engine {}", env!("CARGO_PKG_VERSION"));
    println!("Rust engine for GenP-Auto. Contract: -ui-* flags and a JSON result file.");
    println!();
    println!("Usage:");
    println!("  genp-engine --help");
    println!("  genp-engine --version");
    println!("  genp-engine -ui-scan <result.json> [--apps-root <dir>] [--profiles-dir <dir>]");
    println!("  genp-engine -ui-patch <result.json> [apps...] [--dry-run] [--apps-root <dir>] [--profiles-dir <dir>]");
    println!("  genp-engine -ui-plugins-list <result.json>");
    println!("  genp-engine -ui-plugins-install <suiteId> <result.json> [installer]");
    println!("  genp-engine -ui-plugins-patch <profileOrSuiteId> <result.json>");
    println!("  genp-engine -ui-plugins-restore <profileOrSuiteId> <result.json>");
    println!("  genp-engine -ui-plugins-download <suiteId> <result.json>");
    println!();
    println!("Environment:");
    println!("  GENP_APPS_ROOT          search dir for .app bundles (default /Applications, ~/Applications)");
    println!("  GENP_MAC_PROFILES_DIR   directory with Mac profile *.ini files");
    println!("  GENP_UI_CACHE_DIR       scratch dir for re-sign entitlements");
    println!();
    println!("Other -ui-* modes are not implemented on macOS yet.");
}

fn not_implemented(flag: &str, output: Option<&String>) -> ExitCode {
    let message =
        format!("{flag} is not implemented in the Rust engine yet (mac/rust-port scaffold).");
    eprintln!("genp-engine: {message}");
    if let Some(path) = output {
        let path = Path::new(path);
        let text = format!(
            "{{\"done\":false,\"error\":{}}}\n",
            json::string(&message)
        );
        if let Err(error) = write_result(path, &text) {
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
