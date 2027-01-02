#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod commands;
mod engine;
mod ini;
mod state;
mod util;

use std::fs;
use std::path::PathBuf;
use tauri::Manager;

fn main() {
    tauri::Builder::default()
        .setup(|app| {
            // GENP_UI_CACHE_DIR keeps automated UI tests (and portable runs)
            // from writing scan/install/popup results to LocalAppData.
            let cache_dir = std::env::var("GENP_UI_CACHE_DIR")
                .ok()
                .filter(|value| !value.trim().is_empty())
                .map(PathBuf::from)
                .unwrap_or_else(|| {
                    app.path()
                        .app_cache_dir()
                        .unwrap_or_else(|_| std::env::temp_dir().join("genp-auto-ui"))
                });
            let settings_dir = std::env::var("GENP_UI_SETTINGS_DIR")
                .ok()
                .filter(|value| !value.trim().is_empty())
                .map(PathBuf::from)
                .unwrap_or_else(|| {
                    app.path()
                        .app_config_dir()
                        .unwrap_or_else(|_| cache_dir.join("settings"))
                });
            let _ = fs::create_dir_all(&cache_dir);
            let _ = fs::create_dir_all(&settings_dir);
            let engine = state::find_engine(app.handle());
            app.manage(state::AppState {
                engine,
                cache_dir,
                settings_dir,
            });
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            commands::app::bootstrap,
            commands::scan::run_scan,
            commands::scan::run_patch,
            commands::scan::run_patch_selected,
            commands::scan::read_scan_folder,
            commands::scan::set_scan_folder,
            commands::scan::fetch_manifest,
            commands::install::start_install,
            commands::install::install_status,
            commands::topaz::topaz_status,
            commands::topaz::start_topaz_action,
            commands::topaz::topaz_action_status,
            commands::topaz::pick_installer,
            commands::plugins::plugins_status,
            commands::plugins::start_plugins_action,
            commands::plugins::plugins_action_status,
            commands::options::read_options,
            commands::options::write_options,
            commands::options::read_logs,
            commands::app::open_classic,
            commands::app::open_downloads,
            commands::app::set_theme,
            commands::app::open_external,
            commands::popup::popup_action,
            commands::app::pick_folder,
            commands::popup::read_proxy_log,
            commands::update::check_update
        ])
        .run(tauri::generate_context!())
        .expect("error while running the GenP-Auto UI");
}
