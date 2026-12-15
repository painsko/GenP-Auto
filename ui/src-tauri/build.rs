fn main() {
    // Release builds request administrator rights in the UI manifest so the
    // AutoIt engine it starts for scan/patch/install inherits elevation.
    // Automation tests can set GENP_UI_NO_ADMIN=1 to build a non-elevated
    // variant and point it at a no-admin engine test build via GENP_ENGINE.
    println!("cargo:rerun-if-env-changed=GENP_UI_NO_ADMIN");
    let manifest = if std::env::var_os("GENP_UI_NO_ADMIN").is_some() {
        include_str!("manifest-nonadmin.xml")
    } else {
        include_str!("manifest.xml")
    };
    let windows = tauri_build::WindowsAttributes::new().app_manifest(manifest);
    let attributes = tauri_build::Attributes::new().windows_attributes(windows);
    tauri_build::try_build(attributes).expect("failed to run the Tauri build script");
}
