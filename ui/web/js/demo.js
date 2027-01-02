/* GenP-Auto UI - demo backend, lets the UI be previewed in a plain browser. */

import { NEEDS_ATTEMPT, OPTION_KEYS, scanCounts } from "./state.js";


/* ------------------------------------------------------------------ */
/* Demo backend: lets the UI be previewed in a plain browser.          */
/* ------------------------------------------------------------------ */

export const DEMO_BASE_FILES = [
  ["After Effects 2027", "AfterFXLib.dll", "Patched"],
  ["After Effects 2027", "dvaappsupport.dll", "Skipped"],
  ["After Effects 2027", "SweetPeaSupport.dll", "Skipped"],
  ["After Effects 2027", "RuntimeInstaller.dll", "Unknown"],
  ["After Effects 2027", "5.js", "Patched"],
  ["After Effects 2027", "dynamic-torqnative.dll", "Skipped"],
  ["Photoshop 2027", "Photoshop.exe", "Patched"],
  ["Photoshop 2027", "dvaappsupport.dll", "Skipped"],
  ["Photoshop 2027", "RuntimeInstaller.dll", "Skipped"],
  ["Photoshop 2027", "SweetPeaSupport.dll", "Skipped"],
  ["Photoshop 2027", "5.js", "Patched"],
  ["Photoshop 2027", "143.js", "Skipped"],
  ["Creative Cloud", "HDPIM.dll", "Patched"],
  ["Creative Cloud", "ContainerBL.dll", "Patched"],
  ["Creative Cloud", "AppsPanelBL.dll", "Patched"],
  ["Creative Cloud", "5.js", "Unverified"],
  ["Creative Cloud", "desktop.js", "Unverified"],
  ["Acrobat", "Acrobat.dll", "Unverified"],
  ["Acrobat", "AcroDistDll.dll", "Unverified"],
  ["Acrobat", "AcroTray.exe", "Unverified"],
  ["Acrobat", "adobe_licensing_wf_acro.exe", "Unverified"],
  ["Media Encoder 2027", "Adobe Media Encoder.exe", "Patched"],
  ["Premiere Pro 2027", "Adobe Premiere Pro.exe", "Patched"],
  ["Premiere Pro 2027", "manifest.json", "Skipped"],
  ["Premiere Pro 2027", "5.js", "Skipped"],
];

export const DEMO_APP_NAMES = {
  AEFT: "After Effects",
  PHSP: "Photoshop",
  PPRO: "Premiere Pro",
  AME: "Media Encoder",
  ILST: "Illustrator",
  IDSN: "InDesign",
  AUDT: "Audition",
};

export const demoOptions = {
  FindACC: true,
  OnlyDefaultFolders: true,
  ShowBetaApps: false,
  EnableGood1: false,
  ClearLicenseCaches: true,
  NGLFirewall: false,
  ShowLaunchBar: false,
  CheckForUpdates: true,
  DeleteSourcesAfterInstall: false,
  InstallDir: "C:\\Program Files\\Adobe",
};
export const demoPopupState = {
  hosts: {
    active: false,
    entries: 0,
    backup: false,
    schedule: "none",
    listUrl: "https://a.dove.isdumb.one/list.txt",
  },
  wintrust: {
    enabled: false,
    trusted: 0,
    untrusted: 3,
    path: "C:\\Program Files\\Adobe",
    dev: { ifeo: false, sxs: false, wt64: false, wt32: false },
  },
  proxy: {
    installed: false,
    running: false,
    windowsProxy: false,
    certTrusted: false,
    mode: "Global",
    apps: "Global",
  },
  firewall: { rules: 0, enabled: 0 },
  ags: { services: 2, files: 3, dummy: false, present: true },
};
export const demoCatalog = {
  wintrust: {
    path: "C:\\Program Files\\Adobe",
    untrustedApps: [
      "C:\\Program Files\\Adobe\\Adobe After Effects 2027\\Support Files\\AfterFX.exe",
      "C:\\Program Files\\Adobe\\Adobe Photoshop 2028\\Photoshop.exe",
      "C:\\Program Files\\Adobe\\Adobe Premiere Pro 2027\\Adobe Premiere Pro.exe",
    ],
    trustedApps: [],
  },
  firewall: {
    apps: [
      "C:\\Program Files\\Adobe\\Adobe After Effects 2027\\Support Files\\AfterFX.exe",
      "C:\\Program Files\\Adobe\\Adobe Photoshop 2028\\Photoshop.exe",
      "C:\\Program Files\\Adobe\\Adobe Premiere Pro 2027\\Adobe Premiere Pro.exe",
      "C:\\Program Files\\Adobe\\Adobe Media Encoder 2027\\Adobe Media Encoder.exe",
    ],
  },
  proxy: {
    availableApps: ["After Effects", "Photoshop", "Premiere Pro", "Media Encoder", "Illustrator", "InDesign", "Audition"],
  },
};
export let demoPatchedApps = new Set();
export let demoInstall = null;
export let demoLogs = ["[demo] GenP-Auto interface preview."];
export const demoTopaz = {
  schema: 1,
  done: true,
  ok: true,
  phase: "DONE",
  topaz_dir: "Topaz",
  catalog_found: true,
  installed_count: 1,
  message: "1 installed Topaz product(s) found.",
  products: [
    {
      id: "video-ai",
      name: "Topaz Video AI",
      installed: true,
      version: "1.8.0",
      file_version: "1.8.0.0",
      install_path: "C:\\Program Files\\Topaz Labs LLC\\Topaz Video",
      exe_path: "C:\\Program Files\\Topaz Labs LLC\\Topaz Video\\Topaz Video.exe",
      models_path: "C:\\ProgramData\\Topaz Labs LLC\\Topaz Video\\models",
      data_path: "C:\\ProgramData\\Topaz Labs LLC\\Topaz Video",
      patch: {
        state: "Not patched",
        verified: 0,
        total: 0,
        applied: "",
        applied_pack_name: "",
        applied_pack_version: "",
        pack_available: true,
        pack_version: "1.8.0",
        pack_name: "Topaz Video 1.8.0 custom patch",
        pack_path: "Topaz\\patches\\video-ai\\1.8.0",
      },
      downloads: [
        {
          version: "1.8.0",
          url: "https://downloads.topazlabs.com/deploy/TopazVideoStudio/1.8.0/TopazVideo-1.8.0.msi",
          sha256: "9ffda35fab0f7755300cd642462040ee51faee66eac602785d2eae28339d067e",
          size: 322076672,
          file: "TopazVideo-1.8.0.msi",
        },
      ],
      models: [
        {
          id: "slm",
          name: "Starlight mini",
          size: 3020624263,
          installed: false,
          app_ready: false,
          present: 0,
          expected: 3,
          status: "Not installed",
        },
        {
          id: "slm-rtx",
          name: "Starlight mini (RTX 20 GB+)",
          size: 3089532204,
          installed: false,
          app_ready: false,
          present: 0,
          expected: 4,
          status: "Not installed",
        },
        {
          id: "slp",
          name: "Starlight 2.6 + Starlight Fast 3",
          size: 8144817442,
          installed: false,
          app_ready: false,
          present: 0,
          expected: 47,
          status: "Not installed",
        },
        {
          id: "hdr",
          name: "Hyperion 2.5",
          size: 7324577842,
          installed: false,
          app_ready: false,
          present: 0,
          expected: 42,
          status: "Not installed",
        },
        {
          id: "sls",
          name: "Starlight Sharp",
          size: 3096502241,
          installed: false,
          app_ready: false,
          present: 0,
          expected: 3,
          status: "Not installed",
        },
        {
          id: "slhq",
          name: "Starlight HQ",
          size: 3028372048,
          installed: true,
          app_ready: true,
          present: 3,
          expected: 3,
          status: "Installed",
        },
      ],
    },
    {
      id: "photo-ai",
      name: "Topaz Photo AI",
      installed: false,
      version: "",
      file_version: "",
      install_path: "",
      exe_path: "",
      models_path: "",
      data_path: "",
      patch: {
        state: "Not patched",
        verified: 0,
        total: 0,
        applied: "",
        applied_pack_name: "",
        applied_pack_version: "",
        pack_available: true,
        pack_version: "1.8.2",
        pack_name: "Topaz Photo 1.8.2 custom patch",
        pack_path: "Topaz\\patches\\photo-ai\\1.8.2",
      },
      downloads: [
        {
          version: "1.8.2",
          url: "https://downloads.topazlabs.com/deploy/TopazPhoto/1.8.2/TopazPhoto-1.8.2.msi",
          sha256: "5f850bad6a706742e7a2bd8901805e0c8a1e04d733b4122addf7c235062137b8",
          size: 1481469952,
          file: "TopazPhoto-1.8.2.msi",
        },
      ],
      models: [],
    },
  ],
};
export let demoTopazAction = null;

const demoPlannedSuite = (id, name, vendor, note, includes = "") => ({
  id,
  name,
  vendor,
  version: "",
  hosts: ["after-effects"],
  installed: false,
  installed_version: "",
  install_path: "",
  patch_profile: "",
  required: false,
  planned: true,
  note,
  includes,
  downloaded: false,
  download_path: "",
  installer: { file: "", url: "", sha256: "", size: 0 },
  patch: { profile: "", state: "Planned", verified: 0, total: 0, applied: "" },
});

export const demoPlugins = {
  schema: 1,
  done: true,
  ok: true,
  phase: "DONE",
  plugins_dir: "Plugins",
  catalog_found: true,
  message: "16 plugin suite(s), 2 installed.",
  running_hosts: [],
  hosts: [
    { id: "after-effects", name: "After Effects", order: 1, process: "AfterFX.exe", running: false },
    { id: "premiere-pro", name: "Premiere Pro", order: 2, process: "Adobe Premiere Pro.exe", running: false },
    { id: "davinci-resolve", name: "DaVinci Resolve", order: 3, process: "Resolve.exe", running: false },
    { id: "cinema4d", name: "Cinema 4D", order: 4, process: "Cinema 4D.exe", running: false },
  ],
  suites: [
    {
      id: "maxon-app-2027",
      name: "Maxon App",
      vendor: "Maxon",
      version: "2027.1.1",
      hosts: ["after-effects", "premiere-pro", "davinci-resolve", "cinema4d"],
      installed: false,
      installed_version: "",
      install_path: "",
      patch_profile: "maxon",
      required: true,
      planned: false,
      note: "",
      includes: "",
      downloaded: false,
      download_path: "",
      installer: {
        file: "Maxon_App_2027.1.1_Windows.exe",
        url: "https://mx-app-blob-prod.maxon.net/mx-package-production/website/windows/maxon/maxonapp/releases/2027.1.1/Maxon_App_2027.1.1_Windows.exe",
        sha256: "921f0be313a8f9bc14222fef340423a6ee1bb6c335ace90e5ea317d6757eabb7",
        size: 45472512,
      },
      patch: { profile: "maxon", state: "Not installed", verified: 0, total: 0, applied: "" },
    },
    {
      id: "redgiant-2027",
      name: "Red Giant",
      vendor: "Maxon",
      version: "2027.1.0",
      hosts: ["after-effects", "premiere-pro", "davinci-resolve", "cinema4d"],
      installed: true,
      installed_version: "2027.1.0",
      install_path: "C:\\Program Files\\Red Giant\\Red Giant",
      patch_profile: "maxon",
      planned: false,
      note: "",
      includes: "Universe, Red Giant VFX, Trapcode, Magic Bullet, Maxon Studio",
      downloaded: false,
      download_path: "",
      installer: {
        file: "RedGiant-2027.1.0_Win.exe",
        url: "https://mx-app-blob-prod.maxon.net/mx-package-production/installer/windows/maxon/redgiant/releases/2027.1.0/RedGiant-2027.1.0_Win.exe",
        sha256: "61b27cac7b9bd9488b1c6ee2206001d3c5884a177e0431307b326d97c3915679",
        size: 3794906616,
      },
      patch: { profile: "maxon", state: "Not patched", verified: 0, total: 0, applied: "" },
    },
    {
      id: "cinema4d-2027",
      name: "Cinema 4D",
      vendor: "Maxon",
      version: "2027.1.1",
      hosts: ["cinema4d"],
      installed: true,
      installed_version: "2026.3.4",
      install_path: "C:\\Program Files\\Maxon Cinema 4D 2026",
      patch_profile: "maxon",
      planned: false,
      note: "",
      includes: "",
      downloaded: false,
      download_path: "",
      installer: {
        file: "Cinema4D_2027_2027.1.1_Win.exe",
        url: "https://mx-app-blob-prod.maxon.net/mx-package-production/installer/windows/maxon/cinema4d/releases/2027.1.1/Cinema4D_2027_2027.1.1_Win.exe",
        sha256: "44de4b902e8c0b8d78f23d3a70d09e64dc7cdd186e4a916479d3d68ab3c3fbce",
        size: 1318997728,
      },
      patch: { profile: "maxon", state: "Not patched", verified: 0, total: 0, applied: "" },
    },
    {
      id: "sapphire-2027",
      name: "Sapphire",
      vendor: "Boris FX",
      version: "2027.0.1",
      hosts: ["after-effects", "premiere-pro"],
      installed: false,
      installed_version: "",
      install_path: "",
      patch_profile: "sapphire-2027",
      planned: false,
      note: "",
      includes: "",
      downloaded: false,
      download_path: "",
      installer: {
        file: "sapphire-ae-install-2027.01.exe",
        url: "https://borisfxdownloads.com/borisfx/store/sapphire-adobe/sapphire-ae-install-2027.01.exe",
        sha256: "ba0907af1cb41b222b4d637ad5b437d8aa1439e1685b35b42932b041933c4855",
        size: 1851318712,
      },
      patch: { profile: "sapphire-2027", state: "Not installed", verified: 0, total: 0, applied: "" },
    },
    {
      id: "continuum-2027",
      name: "Continuum",
      vendor: "Boris FX",
      version: "2027.0.2",
      hosts: ["after-effects", "premiere-pro"],
      installed: false,
      installed_version: "",
      install_path: "",
      patch_profile: "continuum-2027",
      planned: false,
      note: "",
      includes: "",
      downloaded: false,
      download_path: "",
      installer: {
        file: "Continuum_2027_Adobe_20_0_2_Windows.zip",
        url: "https://borisfxdownloads.com/borisfx/store/continuum-adobe/Continuum_2027_Adobe_20_0_2_Windows.zip",
        sha256: "816b292d1d4fdcf4a194dfbf6a1141d7e55d21380d2ce5458700992ace0c3215",
        size: 3710125195,
      },
      patch: { profile: "continuum-2027", state: "Not installed", verified: 0, total: 0, applied: "" },
    },
    demoPlannedSuite("laforge-suite", "LaForge Suite", "LaForge", "37 effects: Crates effects, CRT Factory, VHS, Hologram, Aurora"),
    demoPlannedSuite("revision", "RE:Vision", "RE:Vision", "Twixtor, RSMB, DEFlicker, DE:Noise, FieldsKit, RE:Fill, RE:Flex, RE:Grade, RE:Lens, RE:Map, RE:Match, REZup, ShadeShape, SmoothKit, Video Gogh, PVFeather (disabled)"),
    demoPlannedSuite("videocopilot-optical-flares", "Video Copilot Optical Flares", "Video Copilot", "Optical Flares for After Effects"),
    demoPlannedSuite("videocopilot-fx-console", "Video Copilot FX Console", "Video Copilot", "Free script and panel (ScriptUI)"),
    demoPlannedSuite("deep-glow-2", "Deep Glow 2", "Plugin Everything", "Deep Glow 2 for After Effects"),
    demoPlannedSuite("twitch", "twitch", "Video Copilot", "Glitch effect"),
    demoPlannedSuite("glitchify", "Glitchify", "Glitchify", "Glitch effect"),
    demoPlannedSuite("crates-godrays", "Crate's Godrays", "Crates", "Light rays effect"),
    demoPlannedSuite("pixel-sorter-3", "Pixel Sorter 3", "Pixel Sorter Studio", "Pixel Sorter Studio 3"),
    demoPlannedSuite("animation-composer-4", "Animation Composer 4", "Mister Horse", "Animation tool and panel"),
    demoPlannedSuite("flow-1-5-2", "Flow 1.5.2", "aescripts", "Easing panel (CEP extension)"),
  ],
};
export let demoPluginsAction = null;

export function demoLog(message) {
  demoLogs.push(`[${new Date().toLocaleTimeString()}] ${message}`);
}

export function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

export function demoScan(patchedApps = demoPatchedApps, filterApps = null) {
  const files = DEMO_BASE_FILES
    .filter(([app]) => !filterApps || filterApps.has(app))
    .map(([app, file, status]) => ({
      app,
      path: `C:\\Program Files\\Adobe\\${app}\\Support Files\\${file}`,
      status: patchedApps.has(app) && NEEDS_ATTEMPT.has(status) ? "Patched" : status,
    }));
  const counts = scanCounts({ files });
  const pending = counts.needed + counts.unknown;
  let message = "Done. All found files are already patched.";
  if (pending > 0) message = `${pending} file(s) need patching or verification.`;
  else if (counts.notVerified > 0) message = `No verified patches are pending; ${counts.notVerified} file(s) are not verified for this build.`;
  return {
    kind: "scan",
    done: true,
    ok: pending === 0,
    phase: "DONE",
    message,
    changed: 0,
    roots: ["C:\\Program Files\\Adobe", "C:\\Program Files\\Common Files\\Adobe"],
    files,
    counts,
  };
}

export async function demoInvoke(cmd, args = {}) {
  if (cmd === "bootstrap") {
    await sleep(250);
    return {
      engine_found: true,
      engine_path: "demo-engine",
      cache_dir: "demo-cache",
      cached_scan: null,
      scan_mtime: null,
      system_language: "de_DE",
      config_version: "4.2.2.21",
      check_for_updates: true,
      install_dir: demoOptions.InstallDir,
    };
  }
  if (cmd === "check_update") {
    await sleep(700);
    return {
      tag: "v4.2.2.21",
      url: "https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.21",
    };
  }
  if (cmd === "run_scan") {
    await sleep(1400);
    demoLog("=== scan ===");
    const result = demoScan();
    demoLog(result.message);
    return result;
  }
  if (cmd === "run_patch") {
    await sleep(1700);
    const before = new Map(demoScan().files.map((file) => [file.path, file.status]));
    for (const [app] of DEMO_BASE_FILES) demoPatchedApps.add(app);
    const result = demoScan();
    result.kind = "patch";
    result.changed = result.files.filter(
      (file) => file.status === "Patched" && before.get(file.path) !== "Patched",
    ).length;
    result.message = result.changed
      ? `Patched ${result.changed} file(s).`
      : result.counts.notVerified
        ? `No files were changed; ${result.counts.notVerified} file(s) have no verified patch for this build.`
        : "No files were changed; no verified patches were needed.";
    demoLog("=== patch ===");
    demoLog(result.message);
    return result;
  }
  if (cmd === "run_patch_selected") {
    await sleep(1200);
    const apps = new Set(Array.isArray(args.apps) ? args.apps : []);
    const before = new Map(demoScan().files.map((file) => [file.path, file.status]));
    for (const app of apps) demoPatchedApps.add(app);
    const result = demoScan(demoPatchedApps, apps);
    result.kind = "patch";
    result.changed = result.files.filter(
      (file) => file.status === "Patched" && before.get(file.path) !== "Patched",
    ).length;
    result.message = result.changed
      ? `Patched ${result.changed} file(s) in the selected apps.`
      : result.counts.notVerified
        ? `No files were changed; ${result.counts.notVerified} file(s) have no verified patch for this build.`
        : "No files were changed; no verified patches were needed.";
    demoLog("=== patch selected ===");
    demoLog(result.message);
    return result;
  }
  if (cmd === "fetch_manifest") {
    await sleep(500);
    return {
      apps: [
        { sap: "AEFT", name: "After Effects", versions: ["27.0.1", "27.0.0"] },
        { sap: "PHSP", name: "Photoshop", versions: ["28.0.0", "27.11.0"] },
        { sap: "PPRO", name: "Premiere Pro", versions: ["27.0.0", "26.5.2"] },
        { sap: "AME", name: "Media Encoder", versions: ["27.0.0"] },
        { sap: "ILST", name: "Illustrator", versions: ["31.0.0"] },
        { sap: "IDSN", name: "InDesign", versions: ["22.0.0"] },
        { sap: "AUDT", name: "Audition", versions: ["27.0.0"] },
      ],
    };
  }
  if (cmd === "start_install") {
    demoInstall = {
      started: Date.now(),
      sap: args.sap,
      version: args.version,
      lang: args.lang,
      installDir: args.installDir || null,
      lastPhase: "",
    };
    if (typeof args.installDir === "string" && args.installDir.trim()) {
      demoOptions.InstallDir = args.installDir.trim();
    }
    demoLog(`=== install ${args.sap} ${args.version} ${args.lang} ${args.installDir || ""} ===`);
    return true;
  }
  if (cmd === "install_status") {
    if (!demoInstall) return null;
    const t = (Date.now() - demoInstall.started) / 1000;
    const appName = DEMO_APP_NAMES[demoInstall.sap] || "Adobe app";
    const label = `${appName} ${demoInstall.version}`;
    let status;
    if (t < 1.1) {
      status = { done: false, ok: false, phase: "PREPARE", message: "Preparing installation…", detail: "Starting the GenP engine…" };
    } else if (t < 2.4) {
      status = { done: false, ok: false, phase: "DOWNLOAD", message: `Downloading ${label}…`, detail: "Downloading Adobe packages..." };
    } else if (t < 3.4) {
      status = { done: false, ok: false, phase: "INSTALLER DATA", message: "Completing the installer…", detail: "Fetching Adobe application data and the installer set." };
    } else if (t < 5.0) {
      status = { done: false, ok: false, phase: "INSTALL", message: `Installing ${label}…`, detail: "Adobe's installer is running silently." };
    } else if (t < 6.0) {
      status = { done: false, ok: false, phase: "MIGRATE", message: "Keeping your plugins and presets…", detail: "Migrating supported third-party files." };
    } else if (t < 7.2) {
      status = { done: false, ok: false, phase: "PATCH", message: "Patching Adobe files…", detail: "Applying verified patches." };
    } else {
      for (const [app] of DEMO_BASE_FILES) demoPatchedApps.add(app);
      status = {
        done: true,
        ok: true,
        phase: "DONE",
        message: `Done. ${label} is installed and patched.`,
        detail: "Everything is ready.",
      };
    }
    if (status.phase !== demoInstall.lastPhase) {
      demoInstall.lastPhase = status.phase;
      demoLog(`${status.phase}: ${status.message}`);
    }
    return status;
  }
  if (cmd === "topaz_status") {
    await sleep(220);
    return JSON.parse(JSON.stringify(demoTopaz));
  }
  if (cmd === "start_topaz_action") {
    const action = String(args.action || "");
    const product = String(args.product || "");
    if (!["patch", "restore", "install", "download-install", "download-model"].includes(action)) {
      throw new Error("Unknown Topaz action.");
    }
    demoTopazAction = {
      started: Date.now(),
      finished: false,
      action,
      product,
      installer: args.installer || null,
      version: args.version || null,
      model: args.model || null,
    };
    demoLog(`=== Topaz ${action} ${product} ===`);
    return true;
  }
  if (cmd === "topaz_action_status") {
    if (!demoTopazAction) return null;
    const t = (Date.now() - demoTopazAction.started) / 1000;
    if (t < 1.2) {
      return {
        done: false,
        ok: false,
        phase: "WORKING",
        message:
          demoTopazAction.action === "download-model"
            ? "Installing a Topaz model…"
            : `${demoTopazAction.action === "download-install" ? "Downloading and installing" : demoTopazAction.action === "install" ? "Installing" : "Working on"} ${demoTopazAction.product}…`,
        detail: "",
      };
    }
    if (!demoTopazAction.finished) {
      demoTopazAction.finished = true;
      const product = demoTopaz.products.find((item) => item.id === demoTopazAction.product);
      const action = demoTopazAction.action;
      demoTopazAction.ok = true;
      demoTopazAction.message = "";
      if (!product) {
        demoTopazAction.ok = false;
        demoTopazAction.message = "Unknown Topaz product.";
      } else if (action === "patch") {
        if (!product.installed) {
          demoTopazAction.ok = false;
          demoTopazAction.message = `${product.name} is not installed.`;
        } else if (!product.patch.pack_available) {
          demoTopazAction.ok = false;
          demoTopazAction.message = `No custom patch pack matches ${product.name} ${product.version}.`;
        } else {
          product.patch.state = "Patched";
          product.patch.verified = 1;
          product.patch.total = 1;
          product.patch.applied = new Date().toLocaleString();
          product.patch.applied_pack_name = product.patch.pack_name;
          product.patch.applied_pack_version = product.patch.pack_version;
          demoTopazAction.message = "Applied the custom patch (1 file(s)).";
        }
      } else if (action === "restore") {
        product.patch.state = "Not patched";
        product.patch.verified = 0;
        product.patch.total = 0;
        product.patch.applied = "";
        product.patch.applied_pack_name = "";
        product.patch.applied_pack_version = "";
        demoTopazAction.message = "Restored 1 file(s) from the patch backup.";
      } else if (action === "install" || action === "download-install") {
        const installedVersion =
          (Array.isArray(product.downloads) && product.downloads[0] && product.downloads[0].version) || "1.8.0";
        const productFolder = product.name.replace(/ AI$/, "");
        product.installed = true;
        product.version = installedVersion;
        product.file_version = `${installedVersion}.0`;
        product.install_path = `C:\\Program Files\\Topaz Labs LLC\\${productFolder}`;
        product.exe_path = `${product.install_path}\\${productFolder}.exe`;
        product.patch.state = "Not patched";
        demoTopaz.installed_count = demoTopaz.products.filter((item) => item.installed).length;
        demoTopaz.message = `${demoTopaz.installed_count} installed Topaz product(s) found.`;
        demoTopazAction.message = `Installed ${product.name} ${installedVersion}.`;
      } else if (action === "download-model") {
        const model = Array.isArray(product.models)
          ? product.models.find((entry) => entry.id === demoTopazAction.model)
          : null;
        if (!product.installed) {
          demoTopazAction.ok = false;
          demoTopazAction.message = `${product.name} is not installed.`;
        } else if (!model) {
          demoTopazAction.ok = false;
          demoTopazAction.message = "Unknown Topaz model.";
        } else {
          model.installed = true;
          model.app_ready = true;
          model.present = model.expected;
          model.status = "Installed";
          demoTopazAction.message = `Installed the ${model.name} model.`;
        }
      }
      if (demoTopazAction.ok) {
        demoTopaz.installed_count = demoTopaz.products.filter((item) => item.installed).length;
        demoTopaz.message = `${demoTopaz.installed_count} installed Topaz product(s) found.`;
      }
      demoLog(`Topaz ${action}: ${demoTopazAction.message}`);
    }
    return {
      done: true,
      ok: demoTopazAction.ok,
      phase: demoTopazAction.ok ? "DONE" : "FAILED",
      action: demoTopazAction.action,
      product: demoTopazAction.product,
      model: demoTopazAction.model,
      message: demoTopazAction.message,
      detail: "",
      status: JSON.parse(JSON.stringify(demoTopaz)),
    };
  }
  if (cmd === "plugins_status") {
    await sleep(180);
    return JSON.parse(JSON.stringify(demoPlugins));
  }
  if (cmd === "start_plugins_action") {
    const action = String(args.action || "");
    const id = String(args.id || "");
    if (!["download", "install", "patch", "restore"].includes(action)) {
      throw new Error("Unknown Plugins action.");
    }
    demoPluginsAction = { started: Date.now(), finished: false, action, id };
    demoLog(`=== Plugins ${action} ${id} ===`);
    return true;
  }
  if (cmd === "plugins_action_status") {
    if (!demoPluginsAction) return null;
    const elapsed = (Date.now() - demoPluginsAction.started) / 1000;
    if (elapsed < 0.9) {
      return {
        done: false,
        ok: false,
        phase: "WORKING",
        message: "Working on the Plugins action…",
        detail: "",
      };
    }
    if (!demoPluginsAction.finished) {
      demoPluginsAction.finished = true;
      const action = demoPluginsAction.action;
      const id = demoPluginsAction.id;
      const suite = demoPlugins.suites.find((item) => item.id === id);
      const setPatchState = (state) => {
        for (const item of demoPlugins.suites) {
          if (!item.installed) continue;
          item.patch.state = state === "Patched" ? "Patched" : "Not patched";
          item.patch.verified = state === "Patched" ? 10 : 0;
          item.patch.total = state === "Patched" ? 10 : 0;
          item.patch.applied = state === "Patched" ? new Date().toLocaleString() : "";
        }
      };
      let ok = true;
      let message = "";
      if ((action === "download" || action === "install") && suite && suite.planned) {
        ok = false;
        message = "This plugin package is planned and not available yet.";
      } else if (action === "download") {
        if (!suite) {
          ok = false;
          message = "Unknown plugin suite.";
        } else {
          suite.downloaded = true;
          suite.download_path = `C:\\ProgramData\\GenP-Auto\\Plugins\\downloads\\${suite.installer.file}`;
          message = `Downloaded ${suite.name} ${suite.version}.`;
        }
      } else if (action === "install") {
        if (!suite) {
          ok = false;
          message = "Unknown plugin suite.";
        } else {
          const wasInstalled = suite.installed;
          if (!wasInstalled) {
            suite.downloaded = true;
            suite.download_path = `C:\\ProgramData\\GenP-Auto\\Plugins\\downloads\\${suite.installer.file}`;
            suite.installed = true;
            suite.installed_version = suite.version;
            suite.install_path = `C:\\Program Files\\${suite.name}`;
          }
          setPatchState("Patched");
          message = wasInstalled
            ? `Already installed. Patch applied to ${suite.name}.`
            : `Installed ${suite.name} ${suite.version} and applied the patch.`;
        }
        demoPlugins.message = `${demoPlugins.suites.length} plugin suite(s), ${demoPlugins.suites.filter((item) => item.installed).length} installed.`;
      } else if (action === "patch") {
        setPatchState("Patched");
        message = "Patched 10 file(s); 1 already patched, 3 skipped.";
      } else if (action === "restore") {
        setPatchState("Restored");
        message = "Restored 10 file(s); 0 were already original, 0 skipped.";
      }
      demoPluginsAction.ok = ok;
      demoPluginsAction.message = message;
      demoLog(`Plugins ${action}: ${message}`);
    }
    return {
      done: true,
      ok: demoPluginsAction.ok,
      phase: demoPluginsAction.ok ? "DONE" : "FAILED",
      action: demoPluginsAction.action,
      id: demoPluginsAction.id,
      message: demoPluginsAction.message,
      detail: "",
      status: JSON.parse(JSON.stringify(demoPlugins)),
    };
  }
  if (cmd === "read_options") {
    return { config_path: "demo-config.ini", options: { ...demoOptions } };
  }
  if (cmd === "write_options") {
    if (args.options && typeof args.options === "object") {
      for (const key of OPTION_KEYS) {
        if (Object.prototype.hasOwnProperty.call(args.options, key)) {
          demoOptions[key] = Boolean(args.options[key]);
        }
      }
      demoLog("Options saved.");
    }
    return { config_path: "demo-config.ini", options: { ...demoOptions } };
  }
  if (cmd === "read_logs") {
    return { text: demoLogs.join("\n") };
  }
  if (cmd === "open_external") {
    demoLog(`Open link: ${args.url || ""}`);
    return true;
  }
  if (cmd === "popup_action") {
    await sleep(300);
    const action = String(args.action || "");
    const actionArgs = Array.isArray(args.args) ? args.args.map(String) : [];
    const s = demoPopupState;
    const clone = (value) => JSON.parse(JSON.stringify(value));
    const syncWinTrust = () => {
      s.wintrust.trusted = demoCatalog.wintrust.trustedApps.length;
      s.wintrust.untrusted = demoCatalog.wintrust.untrustedApps.length;
      s.wintrust.path = demoCatalog.wintrust.path;
    };
    const moveApps = (from, to, values) => {
      let moved = 0;
      for (const value of values) {
        const index = from.indexOf(value);
        if (index >= 0) {
          from.splice(index, 1);
          to.push(value);
          moved += 1;
        }
      }
      return moved;
    };
    const devAll = (on) => {
      s.wintrust.dev = { ifeo: on, sxs: on, wt64: on, wt32: on };
      s.wintrust.enabled = on;
    };
    syncWinTrust();
    if (action === "status") {
      return { done: true, ok: true, action: "status", message: "Status loaded.", detail: "", status: clone(s) };
    }
    if (action === "catalog") {
      return {
        done: true,
        ok: true,
        action: "catalog",
        message: "Catalog loaded.",
        detail: "",
        catalog: clone(demoCatalog),
      };
    }
    let ok = true;
    let message = "";
    switch (action) {
      case "hosts-update":
        s.hosts = { ...s.hosts, active: true, entries: 180, backup: true };
        message = "Hosts blocklist updated (180 entries).";
        break;
      case "hosts-clean":
        s.hosts = { ...s.hosts, active: false, entries: 0 };
        message = "Adobe blocklist removed from the hosts file.";
        break;
      case "hosts-restore":
        s.hosts = { ...s.hosts, active: false, entries: 0, backup: false };
        message = "Hosts file restored from the backup.";
        break;
      case "hosts-edit":
        message = "Hosts file editing finished.";
        break;
      case "hosts-schedule-setup": {
        const method = actionArgs[0] === "advanced" ? "advanced" : "basic";
        s.hosts.schedule = method;
        message = method === "advanced"
          ? "Hosts schedule installed (every 3 hours)."
          : "Hosts schedule installed (daily at 00:00).";
        break;
      }
      case "hosts-schedule-remove":
        s.hosts.schedule = "none";
        message = "Hosts schedule removed.";
        break;
      case "hosts-schedule-run":
        if (s.hosts.schedule === "none") {
          ok = false;
          message = "No hosts schedule is installed.";
        } else {
          message = "The scheduled hosts update was started.";
        }
        break;
      case "hosts-set-url":
        if (!/^https?:\/\//i.test(actionArgs[0] || "")) {
          ok = false;
          message = "Enter a valid http:// or https:// list URL.";
        } else {
          s.hosts.listUrl = actionArgs[0];
          message = "Hosts list URL saved.";
        }
        break;
      case "wintrust-on":
        moveApps(demoCatalog.wintrust.untrustedApps, demoCatalog.wintrust.trustedApps, [...demoCatalog.wintrust.untrustedApps]);
        devAll(true);
        syncWinTrust();
        message = `WinTrust enabled. Trusted apps: ${s.wintrust.trusted}; not trusted: ${s.wintrust.untrusted}.`;
        break;
      case "wintrust-off":
        moveApps(demoCatalog.wintrust.trustedApps, demoCatalog.wintrust.untrustedApps, [...demoCatalog.wintrust.trustedApps]);
        devAll(false);
        syncWinTrust();
        message = "WinTrust disabled and trusted app files removed.";
        break;
      case "wintrust-reg-on":
        devAll(true);
        message = "WinTrust registry keys enabled. A restart may be required.";
        break;
      case "wintrust-reg-off":
        devAll(false);
        message = "WinTrust registry keys restored. A restart may be required.";
        break;
      case "wintrust-trust-selected": {
        const moved = moveApps(demoCatalog.wintrust.untrustedApps, demoCatalog.wintrust.trustedApps, actionArgs);
        if (moved > 0) devAll(true);
        syncWinTrust();
        ok = moved === actionArgs.length && moved > 0;
        message = ok
          ? `Trusted ${moved} of ${actionArgs.length} selected app(s).`
          : "No selected app could be trusted.";
        break;
      }
      case "wintrust-untrust-selected": {
        const moved = moveApps(demoCatalog.wintrust.trustedApps, demoCatalog.wintrust.untrustedApps, actionArgs);
        syncWinTrust();
        ok = moved === actionArgs.length && moved > 0;
        message = ok
          ? `Untrusted ${moved} of ${actionArgs.length} selected app(s).`
          : "No selected app could be untrusted.";
        break;
      }
      case "wintrust-set-path":
        if (!actionArgs[0]) {
          ok = false;
          message = "The selected WinTrust path is not a valid folder.";
        } else {
          demoCatalog.wintrust.path = actionArgs[0];
          s.wintrust.path = actionArgs[0];
          message = `WinTrust path set to: ${actionArgs[0]}`;
        }
        break;
      case "proxy-setup":
        s.proxy.installed = true;
        s.proxy.certTrusted = true;
        message = "mitmproxy installed and its certificate trusted.";
        break;
      case "proxy-start":
        s.proxy.running = true;
        s.proxy.windowsProxy = true;
        message = "Proxy started and the Windows proxy is enabled.";
        break;
      case "proxy-stop":
        s.proxy.running = false;
        s.proxy.windowsProxy = false;
        message = "Proxy stopped and the Windows proxy is disabled.";
        break;
      case "proxy-remove":
        s.proxy = {
          ...s.proxy,
          installed: false,
          running: false,
          windowsProxy: false,
          certTrusted: false,
        };
        message = "mitmproxy and its certificate were removed.";
        break;
      case "proxy-set-targeting":
        if (String(actionArgs[0]).toLowerCase() === "target") {
          const apps = String(actionArgs[1] || "")
            .split(",")
            .map((name) => name.trim())
            .filter(Boolean);
          if (apps.length < 1 || apps.length > 4) {
            ok = false;
            message = "Select between 1 and 4 apps for targeted proxy mode.";
          } else {
            s.proxy.mode = "Target";
            s.proxy.apps = apps.join(", ");
            message = `Proxy targeting saved: ${s.proxy.apps}. Restart the proxy to apply it.`;
          }
        } else {
          s.proxy.mode = "Global";
          s.proxy.apps = "Global";
          message = "Proxy targeting saved: Global (all Adobe traffic).";
        }
        break;
      case "firewall-create":
        if (actionArgs.length === 0) {
          s.firewall = { rules: demoCatalog.firewall.apps.length, enabled: demoCatalog.firewall.apps.length };
        } else {
          s.firewall = { rules: actionArgs.length, enabled: actionArgs.length };
        }
        ok = s.firewall.rules > 0;
        message = ok
          ? `Adobe block rules are in place (${s.firewall.rules} rules).`
          : "No firewall rules could be created.";
        break;
      case "firewall-enable":
        s.firewall.enabled = s.firewall.rules;
        message = `All ${s.firewall.rules} Adobe block rules are enabled.`;
        break;
      case "firewall-disable":
        s.firewall.enabled = 0;
        message = `All ${s.firewall.rules} Adobe block rules are disabled.`;
        break;
      case "firewall-remove":
        s.firewall = { rules: 0, enabled: 0 };
        message = "All Adobe block rules were removed.";
        break;
      case "firewall-open":
        message = "Windows Firewall opened.";
        break;
      case "ags-remove":
        s.ags = { services: 0, files: 0, dummy: false, present: false };
        message = "Adobe Genuine Service components removed.";
        break;
      case "ags-dummy":
        s.ags = { services: 2, files: 3, dummy: true, present: true };
        message = "AGS dummy mode installed. Some Adobe apps may need a restart.";
        break;
      case "ags-restore":
        s.ags = { services: 2, files: 3, dummy: false, present: true };
        message = "AGS files restored.";
        break;
      default:
        return { done: true, ok: false, action, message: "Unknown pop-up action.", detail: "" };
    }
    demoLog(`Pop-up fix: ${message}`);
    return { done: true, ok, action, message, detail: "" };
  }
  if (cmd === "read_proxy_log") {
    return {
      path: "C:\\ProgramData\\GenP\\mitmproxy\\mitmdump.log",
      text: "[mitmproxy] waiting for traffic...\n[mitmproxy] listening on 127.0.0.1:8080",
    };
  }
  if (cmd === "pick_folder") {
    if (String(args.title || "").toLowerCase().includes("wintrust")) {
      return demoCatalog.wintrust.path;
    }
    return "D:\\Adobe";
  }
  if (cmd === "pick_installer") {
    return "C:\\Users\\pyno\\Downloads\\TopazVideo-1.8.0.msi";
  }
  if (cmd === "open_classic" || cmd === "open_downloads") return true;
  throw new Error(`Unknown command: ${cmd}`);
}
