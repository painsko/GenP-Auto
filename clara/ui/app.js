/* GenP-Auto desktop UI. Plain JS, no bundler required. */

const tauriCore = window.__TAURI__ && window.__TAURI__.core;
const tauriInternals = window.__TAURI_INTERNALS__;
const DEMO = !(
  (tauriCore && typeof tauriCore.invoke === "function") ||
  (tauriInternals && typeof tauriInternals.invoke === "function")
);

const LANGUAGES = [
  ["en_US", "English (US)"],
  ["en_GB", "English (UK)"],
  ["de_DE", "German"],
  ["fr_FR", "French"],
  ["es_ES", "Spanish"],
  ["it_IT", "Italian"],
  ["nl_NL", "Dutch"],
  ["pl_PL", "Polish"],
  ["pt_BR", "Portuguese (Brazil)"],
  ["ja_JP", "Japanese"],
  ["ko_KR", "Korean"],
  ["zh_CN", "Chinese (Simplified)"],
  ["zh_TW", "Chinese (Traditional)"],
  ["ru_RU", "Russian"],
  ["sv_SE", "Swedish"],
  ["tr_TR", "Turkish"],
  ["ALL", "All languages"],
];

const NEEDS_PATCH = new Set(["Unpatched", "Modified", "Unknown"]);
const STEP_NAMES = ["Download", "Installer data", "Install", "Migrate", "Patch"];
const PHASE_INDEX = {
  PREPARE: 0,
  DOWNLOAD: 0,
  "INSTALLER DATA": 1,
  INSTALL: 2,
  MIGRATE: 3,
  PATCH: 4,
  DONE: 5,
};
const SCAN_OPTION_KEYS = new Set(["FindACC", "OnlyDefaultFolders", "ShowBetaApps"]);
const OPTION_KEYS = [
  "FindACC",
  "OnlyDefaultFolders",
  "ShowBetaApps",
  "EnableGood1",
  "ClearLicenseCaches",
  "NGLFirewall",
  "ShowLaunchBar",
  "CheckForUpdates",
  "DeleteSourcesAfterInstall",
];
const RING_CIRCUMFERENCE = 2 * Math.PI * 21;
const SCREENS = ["home", "install", "options", "popups", "help", "log"];
const THEME_KEY = "genp-auto-theme";
const THEME_CHOICES = ["system", "light", "dark"];
const systemDark = window.matchMedia ? window.matchMedia("(prefers-color-scheme: dark)") : null;
const reducedMotionQuery = window.matchMedia
  ? window.matchMedia("(prefers-reduced-motion: reduce)")
  : null;
if (typeof document.startViewTransition === "function") {
  document.documentElement.classList.add("has-view-transitions");
}

function prefersReducedMotion() {
  return Boolean(reducedMotionQuery && reducedMotionQuery.matches);
}

const POPUP_TOOLS = {
  hosts: {
    title: "Hosts",
    lead: "Blocks the Adobe domains that trigger licence and service pop-ups.",
    points: [
      "Merges the current Adobe block list into the Windows hosts file.",
      "Keeps existing entries and creates a backup before it writes.",
      "Useful when an Adobe update resets or extends the block list.",
    ],
    note: "Update rewrites the blocklist, Remove drops it without touching the rest of the hosts file, and Restore copies the original backup back. Manual editing and scheduled updates are available below.",
    action: "Open full Hosts tool",
    classicTab: "hosts",
  },
  wintrust: {
    title: "WinTrust",
    lead: "Trusts redirected DLLs so Adobe stops repeating its security prompt.",
    points: [
      "Toggles the WinTrust registry entry GenP needs for DLL redirection.",
      "Keeps one trust path so you can add or remove it again later.",
      "Reduces repeated prompts after an Adobe update changes the target.",
    ],
    note: "Enable trusts all eligible apps; Disable removes the override and trusted app files. Pick individual apps, change the trust path, or toggle only the registry keys below.",
    action: "Open full WinTrust tool",
    classicTab: "wintrust",
  },
  proxy: {
    title: "Proxy",
    lead: "Neutralises Adobe heartbeat traffic through a local mitmproxy.",
    points: [
      "Routes matching Adobe licence requests through the bundled proxy.",
      "Answers the matching pop-up requests locally instead of online.",
      "Shows the current proxy status and lets you switch it off again.",
    ],
    note: "Setup installs mitmproxy and trusts its certificate; Start and Stop switch the Windows proxy. Targeting and the proxy log are available below.",
    action: "Open full Proxy tool",
    classicTab: "proxy",
  },
  firewall: {
    title: "Firewall",
    lead: "Creates outbound Windows Firewall rules for selected Adobe processes.",
    points: [
      "Adds or removes outbound rules for the Adobe executables you pick.",
      "Lets you enable or disable individual rules again.",
      "Removes every GenP-managed rule in one step when you need a clean slate.",
    ],
    note: "Add rules creates outbound block rules for the detected Adobe apps; Remove drops every Adobe-Block rule. Pick individual apps or open Windows Firewall below.",
    action: "Open full Firewall tool",
    classicTab: "firewall",
  },
  ags: {
    title: "Adobe Genuine Service",
    lead: "Stops 'Genuine Service Alert' pop-ups by removing or dummying the service.",
    points: [
      "Removes the Adobe Genuine Service components that trigger the alert.",
      "Alternatively dummies the service files to stop the background activity.",
      "Restore AGS removes the dummies and brings the originals back.",
    ],
    note: "Use dummy replaces the AGS executables with placeholders and disables the services. Remove AGS deletes the components; Restore AGS brings the backups back. A restart may be required.",
    action: "Open full AGS tool",
    classicTab: "ags",
  },
};

const state = {
  boot: null,
  engineFound: true,
  scan: null,
  scanAt: null,
  scanning: false,
  patching: false,
  patchTarget: null,
  selectedApps: new Set(),
  scanError: null,
  screen: "home",
  theme: initialThemePreference(),
  popupTool: null,
  popupStatus: null,
  popupStatusRequest: 0,
  popupStatusLoading: false,
  popupStatusError: null,
  popupBusy: false,
  popupBusyTool: null,
  popupBusyAction: "",
  popupBusyLabel: "",
  popupResult: null,
  popupCatalog: null,
  popupCatalogRequest: 0,
  popupCatalogLoading: false,
  popupCatalogError: null,
  proxyLog: null,
  proxyLogLoading: false,
  proxyLogError: null,
  manifest: null,
  manifestLoading: false,
  manifestError: null,
  selectedSap: null,
  selectedVersion: null,
  selectedLang: null,
  options: null,
  optionsLoaded: false,
  optionsLoading: false,
  optionsSaving: false,
  optionsError: null,
  logs: "",
  logsLoaded: false,
  logsLoading: false,
  logsError: null,
  update: {
    loading: false,
    checked: false,
    available: false,
    tag: "",
    url: "",
    error: "",
    dismissed: false,
  },
  install: {
    running: false,
    starting: false,
    status: null,
    error: null,
    appName: "",
    version: "",
    lang: "",
    pollTimer: null,
    maxPhase: 0,
  },
};

const $ = (id) => document.getElementById(id);
const requestedScreen = new URLSearchParams(window.location.search).get("screen");
if (SCREENS.includes(requestedScreen)) {
  state.screen = requestedScreen;
}
const requestedAutoInstall =
  DEMO && new URLSearchParams(window.location.search).get("autostart") === "1";

function initialThemePreference() {
  const query = new URLSearchParams(window.location.search).get("theme");
  if (THEME_CHOICES.includes(query)) return query;
  try {
    const stored = localStorage.getItem(THEME_KEY);
    if (THEME_CHOICES.includes(stored)) return stored;
  } catch (error) {}
  return "system";
}

function resolveTheme(preference) {
  if (preference === "dark") return "dark";
  if (preference === "light") return "light";
  return systemDark && systemDark.matches ? "dark" : "light";
}

function applyTheme(preference, persist = false) {
  const pref = THEME_CHOICES.includes(preference) ? preference : "system";
  const resolved = resolveTheme(pref);
  state.theme = pref;
  const root = document.documentElement;
  root.dataset.theme = resolved;
  root.dataset.themePreference = pref;
  root.style.colorScheme = resolved;
  if (persist) {
    try {
      localStorage.setItem(THEME_KEY, pref);
    } catch (error) {}
  }
  document.querySelectorAll("[data-theme-choice]").forEach((button) => {
    button.setAttribute("aria-pressed", button.dataset.themeChoice === pref ? "true" : "false");
  });
  if (!DEMO) {
    invoke("set_theme", { theme: pref }).catch(() => {});
  }
}

/* ------------------------------------------------------------------ */
/* Demo backend: lets the UI be previewed in a plain browser.          */
/* ------------------------------------------------------------------ */

const DEMO_BASE_FILES = [
  ["After Effects 2027", "AfterFXLib.dll", "Patched"],
  ["After Effects 2027", "dvaappsupport.dll", "Unpatched"],
  ["After Effects 2027", "SweetPeaSupport.dll", "Unpatched"],
  ["After Effects 2027", "RuntimeInstaller.dll", "Unpatched"],
  ["After Effects 2027", "5.js", "Unpatched"],
  ["Photoshop 2028", "Photoshop.exe", "Patched"],
  ["Photoshop 2028", "5.js", "Patched"],
  ["Photoshop 2028", "desktop.js", "Patched"],
  ["Creative Cloud", "HDPIM.dll", "Unpatched"],
];

const DEMO_APP_NAMES = {
  AEFT: "After Effects",
  PHSP: "Photoshop",
  PPRO: "Premiere Pro",
  AME: "Media Encoder",
  ILST: "Illustrator",
  IDSN: "InDesign",
  AUDT: "Audition",
};

const demoOptions = {
  FindACC: true,
  OnlyDefaultFolders: true,
  ShowBetaApps: false,
  EnableGood1: false,
  ClearLicenseCaches: true,
  NGLFirewall: false,
  ShowLaunchBar: false,
  CheckForUpdates: true,
  DeleteSourcesAfterInstall: false,
};
const demoPopupState = {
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
const demoCatalog = {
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
let demoPatchedApps = new Set();
let demoInstall = null;
let demoLogs = ["[demo] GenP-Auto interface preview."];

function demoLog(message) {
  demoLogs.push(`[${new Date().toLocaleTimeString()}] ${message}`);
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function demoScan(patchedApps = demoPatchedApps, filterApps = null) {
  const files = DEMO_BASE_FILES
    .filter(([app]) => !filterApps || filterApps.has(app))
    .map(([app, file, status]) => ({
      app,
      path: `C:\\Program Files\\Adobe\\${app}\\Support Files\\${file}`,
      status: patchedApps.has(app) ? "Patched" : status,
    }));
  const counts = { total: files.length, patched: 0, needed: 0, other: 0 };
  for (const file of files) {
    if (file.status === "Patched") counts.patched += 1;
    else if (NEEDS_PATCH.has(file.status)) counts.needed += 1;
    else counts.other += 1;
  }
  return {
    kind: "scan",
    done: true,
    ok: counts.needed === 0,
    phase: "DONE",
    message: counts.needed ? `${counts.needed} file(s) need patching.` : "Done. All found files are already patched.",
    roots: ["C:\\Program Files\\Adobe", "C:\\Program Files\\Common Files\\Adobe"],
    files,
    counts,
  };
}

async function demoInvoke(cmd, args = {}) {
  if (cmd === "bootstrap") {
    await sleep(250);
    return {
      engine_found: true,
      engine_path: "demo-engine",
      cache_dir: "demo-cache",
      cached_scan: null,
      scan_mtime: null,
      system_language: "de_DE",
      config_version: "4.2.2.7",
      check_for_updates: true,
    };
  }
  if (cmd === "check_update") {
    await sleep(700);
    return {
      tag: "v4.2.2.8",
      url: "https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.8",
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
    for (const [app] of DEMO_BASE_FILES) demoPatchedApps.add(app);
    const result = demoScan();
    result.ok = true;
    result.message = "Done. All found files are patched.";
    demoLog("=== patch ===");
    demoLog(result.message);
    return result;
  }
  if (cmd === "run_patch_selected") {
    await sleep(1200);
    const apps = new Set(Array.isArray(args.apps) ? args.apps : []);
    for (const app of apps) demoPatchedApps.add(app);
    const result = demoScan(demoPatchedApps, apps);
    result.ok = true;
    result.message = "Done. Selected app files are patched.";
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
      lastPhase: "",
    };
    demoLog(`=== install ${args.sap} ${args.version} ${args.lang} ===`);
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
    return demoCatalog.wintrust.path;
  }
  if (cmd === "open_classic" || cmd === "open_downloads") return true;
  throw new Error(`Unknown command: ${cmd}`);
}

function invoke(cmd, args) {
  if (DEMO) return demoInvoke(cmd, args);
  if (tauriCore && typeof tauriCore.invoke === "function") return tauriCore.invoke(cmd, args);
  return tauriInternals.invoke(cmd, args);
}

/* ------------------------------------------------------------------ */
/* State helpers                                                       */
/* ------------------------------------------------------------------ */

function scanCounts(scan) {
  const counts = { total: 0, patched: 0, needed: 0, other: 0 };
  if (!scan || !Array.isArray(scan.files)) return counts;
  for (const file of scan.files) {
    counts.total += 1;
    if (file.status === "Patched") counts.patched += 1;
    else if (NEEDS_PATCH.has(file.status)) counts.needed += 1;
    else counts.other += 1;
  }
  return counts;
}

function friendlyGroupName(name) {
  const aliases = {
    "Desktop Common": "Creative Cloud",
    "Creative Cloud Experience": "Creative Cloud",
    "Adobe Desktop Common": "Creative Cloud",
  };
  return aliases[name] || name;
}

function appGroups(scan) {
  const groups = new Map();
  if (!scan || !Array.isArray(scan.files)) return [];
  for (const file of scan.files) {
    const app = friendlyGroupName(file.app || "Adobe");
    let group = groups.get(app);
    if (!group) {
      group = { app, total: 0, patched: 0, needed: 0, other: 0 };
      groups.set(app, group);
    }
    group.total += 1;
    if (file.status === "Patched") group.patched += 1;
    else if (NEEDS_PATCH.has(file.status)) group.needed += 1;
    else group.other += 1;
  }
  return [...groups.values()].sort((a, b) => a.app.localeCompare(b.app));
}

function relativeTime(timestamp) {
  if (!timestamp) return "not checked yet";
  const seconds = Math.max(0, Math.round((Date.now() - timestamp) / 1000));
  if (seconds < 10) return "just now";
  if (seconds < 60) return `${seconds}s ago`;
  const minutes = Math.round(seconds / 60);
  if (minutes < 60) return `${minutes} min ago`;
  return new Date(timestamp).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
}

function appBadge(name) {
  const words = name
    .replace(/\b(19|20)\d{2}\b/g, "")
    .replace(/\(Beta\)/gi, "")
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (words.length === 0) return "Ad";
  if (words.length === 1) return words[0].slice(0, 2);
  return (words[0][0] + words[1][0]).toUpperCase();
}

const APP_ICON_RULES = [
  { pattern: /after effects/i, label: "Ae", background: "#160B3D", foreground: "#B7A6FF" },
  { pattern: /media encoder/i, label: "Me", background: "#2C0A45", foreground: "#E0A8FF" },
  { pattern: /premiere/i, label: "Pr", background: "#30103D", foreground: "#E6A4FF" },
  { pattern: /photoshop elements|elements .*organizer/i, label: "El", background: "#0E3B2D", foreground: "#7FE3B0" },
  { pattern: /photoshop/i, label: "Ps", background: "#001E36", foreground: "#31A8FF" },
  { pattern: /illustrator/i, label: "Ai", background: "#330000", foreground: "#FF9A00" },
  { pattern: /indesign/i, label: "Id", background: "#49021F", foreground: "#FF3366" },
  { pattern: /audition/i, label: "Au", background: "#0B2B27", foreground: "#36E2C2" },
  { pattern: /lightroom/i, label: "Lr", background: "#002D42", foreground: "#4CB8FF" },
  { pattern: /acrobat|reader/i, label: "Ac", background: "#320000", foreground: "#FF5C5C" },
  { pattern: /creative cloud|desktop common|ccx|acc/i, label: "Cc", background: "#2A1018", foreground: "#FF6BCB" },
  { pattern: /adobe xd/i, label: "Xd", background: "#2E113D", foreground: "#F4A8FF" },
  { pattern: /substance/i, label: "St", background: "#2B1B0C", foreground: "#FFB454" },
];

function appIcon(name) {
  const rule = APP_ICON_RULES.find((entry) => entry.pattern.test(name));
  if (rule) return rule;
  return { label: appBadge(name), background: "#283244", foreground: "#9FC7FF" };
}

function patchableGroups(scan) {
  return appGroups(scan).filter((group) => group.needed > 0);
}

function selectedPatchGroups() {
  if (!state.scan) return [];
  return patchableGroups(state.scan).filter((group) => state.selectedApps.has(group.app));
}

function pruneSelectedApps() {
  const valid = new Set(patchableGroups(state.scan).map((group) => group.app));
  for (const app of [...state.selectedApps]) {
    if (!valid.has(app)) state.selectedApps.delete(app);
  }
}

function rawAppNamesForSelection(selection) {
  const raw = new Set();
  if (!state.scan || !Array.isArray(state.scan.files)) return [];
  for (const file of state.scan.files) {
    const app = file.app || "Adobe";
    if (selection.has(friendlyGroupName(app))) raw.add(app);
  }
  return [...raw];
}

function mergeScanWithPatch(base, patch) {
  if (!base || !Array.isArray(base.files)) return patch;
  if (!patch || !Array.isArray(patch.files)) return base;
  const updates = new Map(patch.files.map((file) => [file.path, file]));
  const seen = new Set();
  const files = base.files.map((file) => {
    seen.add(file.path);
    const update = updates.get(file.path);
    return update ? { ...file, ...update } : file;
  });
  for (const file of patch.files) {
    if (!seen.has(file.path)) files.push(file);
  }
  const counts = scanCounts({ files });
  return {
    ...base,
    files,
    counts,
    ok: counts.needed === 0,
    message: patch.message || base.message,
  };
}

function selectedApp() {
  if (!state.manifest) return null;
  return state.manifest.find((app) => app.sap === state.selectedSap) || null;
}

function syncSelection() {
  if (state.manifest) {
    const app = selectedApp() || state.manifest[0] || null;
    state.selectedSap = app ? app.sap : null;
    const versions = app && Array.isArray(app.versions) ? app.versions : [];
    if (!state.selectedVersion || !versions.includes(state.selectedVersion)) {
      state.selectedVersion = versions[0] || null;
    }
  }
  if (!state.selectedLang || !LANGUAGES.some(([code]) => code === state.selectedLang)) {
    const system = state.boot && state.boot.system_language;
    state.selectedLang = LANGUAGES.some(([code]) => code === system) ? system : "en_US";
  }
}

function toast(message, isError = false) {
  const element = $("toast");
  const text = $("toastText");
  if (text) text.textContent = message;
  else element.textContent = message;
  element.classList.toggle("error", isError);
  element.classList.add("show");
  clearTimeout(toast.timer);
  toast.timer = setTimeout(() => element.classList.remove("show"), 4200);
}

function makeSpinner() {
  const spinner = document.createElement("span");
  spinner.className = "spinner";
  spinner.setAttribute("aria-hidden", "true");
  return spinner;
}

function makeLoading(label, className = "") {
  const wrapper = document.createElement("span");
  wrapper.className = `loading-inline${className ? ` ${className}` : ""}`;
  wrapper.setAttribute("role", "status");
  const text = document.createElement("span");
  text.textContent = label;
  wrapper.append(makeSpinner(), text);
  return wrapper;
}

function setButtonLoading(button, loading, busyLabel = "Working…") {
  if (!button) return;
  if (loading) {
    if (!button.dataset.idleLabel) {
      button.dataset.idleLabel = button.textContent.trim();
    }
    button.disabled = true;
    button.classList.add("is-loading");
    button.setAttribute("aria-busy", "true");
    if (button.dataset.busyLabel === busyLabel && button.querySelector(".spinner")) return;
    button.dataset.busyLabel = busyLabel;
    const text = document.createElement("span");
    text.textContent = busyLabel;
    button.replaceChildren(makeSpinner(), text);
    return;
  }
  button.classList.remove("is-loading");
  button.removeAttribute("aria-busy");
  delete button.dataset.busyLabel;
  if (button.dataset.idleLabel && button.textContent.trim() !== button.dataset.idleLabel) {
    button.textContent = button.dataset.idleLabel;
  }
}

function currentVersion() {
  return (state.boot && state.boot.config_version) || "4.2.2.7";
}

function versionParts(value) {
  return String(value || "")
    .trim()
    .replace(/^v/i, "")
    .replace(/[-+].*$/, "")
    .split(".")
    .slice(0, 4)
    .map((part) => {
      const number = Number.parseInt(part, 10);
      return Number.isFinite(number) ? number : 0;
    });
}

function isNewerVersion(candidate, current) {
  const candidateParts = versionParts(candidate);
  const currentParts = versionParts(current);
  if (candidateParts.length === 0) return false;
  for (let index = 0; index < 4; index += 1) {
    const next = candidateParts[index] || 0;
    const old = currentParts[index] || 0;
    if (next > old) return true;
    if (next < old) return false;
  }
  return false;
}

function renderUpdateState() {
  const banner = $("updateBanner");
  const text = $("updateBannerText");
  if (banner) {
    const show = Boolean(state.update.available && state.update.tag && !state.update.dismissed);
    banner.hidden = !show;
    if (show && text) {
      text.textContent = `GenP-Auto ${state.update.tag} is available. You are on v${currentVersion()}.`;
    }
  }
  const button = $("helpCheckUpdateBtn");
  if (button) {
    setButtonLoading(button, state.update.loading, "Checking…");
    if (!state.update.loading) button.disabled = false;
  }
}

async function checkForUpdates(manual = false) {
  if (state.update.loading) return;
  state.update.loading = true;
  state.update.error = "";
  renderUpdateState();
  try {
    const result = await invoke("check_update");
    const available = Boolean(
      result && result.tag && result.url && isNewerVersion(result.tag, currentVersion()),
    );
    state.update.checked = true;
    state.update.available = available;
    state.update.tag = available ? result.tag : "";
    state.update.url = available ? result.url : "";
    if (available) state.update.dismissed = false;
    if (manual) {
      toast(available
        ? `Update available: ${result.tag}`
        : `You are using the latest version (v${currentVersion()}).`);
    }
  } catch (error) {
    const message = error && error.message ? error.message : String(error);
    state.update.checked = true;
    state.update.available = false;
    state.update.error = message;
    if (manual) toast(`Update check failed: ${message}`, true);
  } finally {
    state.update.loading = false;
    renderUpdateState();
  }
}

function makeNode(tag, className = "", text = null) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (text !== null) element.textContent = text;
  return element;
}

function makePopupActionButton(action, label, primary = false, options = {}) {
  const button = makeNode("button", primary ? "primary" : "secondary");
  button.type = "button";
  button.dataset.popupAction = action;
  button.dataset.popupLabel = options.popupLabel || label;
  if (options.arg !== undefined) button.dataset.popupArg = options.arg;
  if (options.list) button.dataset.popupList = options.list;
  if (options.input) button.dataset.popupInput = options.input;
  if (options.alwaysDisabled) button.dataset.alwaysDisabled = "true";
  if (options.title) button.title = options.title;
  button.appendChild(makeNode("span", "", label));
  return button;
}

function animateNumber(element, target) {
  if (!element) return;
  const next = String(target);
  if (element.dataset.value === next) return;
  const from = Number(element.dataset.value || 0);
  element.dataset.value = next;
  const start = performance.now();
  const duration = 420;
  function tick(now) {
    const progress = Math.max(0, Math.min(1, (now - start) / duration));
    const eased = 1 - Math.pow(1 - progress, 3);
    element.textContent = String(Math.round(from + (target - from) * eased));
    if (progress < 1) requestAnimationFrame(tick);
  }
  requestAnimationFrame(tick);
}

function clearNumber(element) {
  if (!element) return;
  element.dataset.value = "";
  element.textContent = "–";
}

/* ------------------------------------------------------------------ */
/* Actions                                                             */
/* ------------------------------------------------------------------ */

function setScreen(name) {
  state.screen = name;
  if (name === "popups") closePopupTool();
  document.querySelectorAll(".screen").forEach((element) => {
    element.classList.toggle("active", element.id === `screen-${name}`);
  });
  document.querySelectorAll(".nav-item").forEach((element) => {
    element.classList.toggle("active", element.dataset.screen === name);
  });
  if (name === "install" && !state.manifest && !state.manifestLoading && !state.manifestError) {
    loadManifest();
  }
  if (name === "options" && !state.optionsLoaded && !state.optionsLoading) {
    loadOptions();
  }
  if (name === "log") {
    loadLogs();
  }
  render();
}

async function startScan(silent = false) {
  if (state.scanning || state.patching) return;
  state.scanning = true;
  state.scanError = null;
  render();
  try {
    const scan = await invoke("run_scan");
    state.scan = scan;
    state.scanAt = Date.now();
    pruneSelectedApps();
  } catch (error) {
    if (!silent || !state.scan) state.scanError = String(error);
    if (!silent) toast(`Check failed: ${error}`, true);
  } finally {
    state.scanning = false;
    render();
    if (state.screen === "log") loadLogs();
  }
}

async function startPatch(target = "all") {
  if (state.scanning || state.patching) return;
  const selected = target === "selected" ? selectedPatchGroups() : [];
  if (target === "selected" && selected.length === 0) {
    toast("Select at least one app to patch.", true);
    return;
  }
  state.patching = true;
  state.patchTarget = target;
  state.scanError = null;
  render();
  try {
    if (target === "selected") {
      const apps = rawAppNamesForSelection(new Set(selected.map((group) => group.app)));
      if (apps.length === 0) throw new Error("No patchable files were found for the selected apps.");
      const patch = await invoke("run_patch_selected", { apps });
      state.scan = mergeScanWithPatch(state.scan, patch);
      state.scanAt = Date.now();
      pruneSelectedApps();
      if (patch.message) toast(patch.message, !patch.ok);
    } else {
      const scan = await invoke("run_patch");
      state.scan = scan;
      state.scanAt = Date.now();
      pruneSelectedApps();
      if (!scan.ok) toast(scan.message || "Some files still need patching.", true);
    }
  } catch (error) {
    state.scanError = String(error);
    toast(`Patch failed: ${error}`, true);
  } finally {
    state.patching = false;
    state.patchTarget = null;
    render();
    if (state.screen === "log") loadLogs();
  }
}

async function loadManifest() {
  if (state.manifestLoading) return;
  state.manifestLoading = true;
  state.manifestError = null;
  render();
  try {
    const result = await invoke("fetch_manifest");
    state.manifest = Array.isArray(result.apps) ? result.apps : [];
    state.manifestLoading = false;
    if (!state.manifest.some((app) => app.sap === state.selectedSap)) {
      const afterEffects = state.manifest.find((app) => /after effects/i.test(app.name));
      state.selectedSap = (afterEffects || state.manifest[0] || {}).sap || null;
      state.selectedVersion = null;
    }
    syncSelection();
    render();
  } catch (error) {
    state.manifestLoading = false;
    state.manifestError = String(error);
    render();
  }
}

function stopPolling() {
  if (state.install.pollTimer) {
    clearInterval(state.install.pollTimer);
    state.install.pollTimer = null;
  }
}

async function pollInstall() {
  if (!state.install.running) {
    stopPolling();
    return;
  }
  try {
    const status = await invoke("install_status");
    if (status && typeof status === "object") {
      state.install.status = status;
      if (typeof status.phase === "string" && PHASE_INDEX[status.phase] !== undefined) {
        state.install.maxPhase = Math.max(state.install.maxPhase, PHASE_INDEX[status.phase]);
      }
      if (status.done) {
        state.install.running = false;
        state.install.starting = false;
        stopPolling();
        render();
        if (status.ok) {
          startScan(true);
        } else {
          toast(status.message || "The installation did not finish.", true);
        }
        return;
      }
      render();
    }
  } catch (error) {
    state.install.error = String(error);
  }
}

function startPolling() {
  stopPolling();
  state.install.pollTimer = setInterval(pollInstall, 600);
  pollInstall();
}

async function startInstall() {
  if (state.install.running || state.install.starting) return;
  const app = selectedApp();
  if (!app || !state.selectedVersion || !state.selectedLang) return;
  state.install = {
    running: true,
    starting: true,
    status: null,
    error: null,
    appName: app.name,
    version: state.selectedVersion,
    lang: state.selectedLang,
    pollTimer: null,
    maxPhase: 0,
  };
  render();
  try {
    await invoke("start_install", {
      sap: app.sap,
      version: state.selectedVersion,
      lang: state.selectedLang,
    });
    if (!state.install.running) return;
    state.install.starting = false;
    startPolling();
    render();
  } catch (error) {
    state.install.running = false;
    state.install.starting = false;
    state.install.error = String(error);
    render();
    toast(`Install could not start: ${error}`, true);
  }
}

function resetInstallState() {
  stopPolling();
  state.install = {
    running: false,
    starting: false,
    status: null,
    error: null,
    appName: "",
    version: "",
    lang: "",
    pollTimer: null,
    maxPhase: 0,
  };
}

async function loadOptions() {
  if (state.optionsLoading) return;
  state.optionsLoading = true;
  state.optionsError = null;
  renderOptions();
  try {
    const result = await invoke("read_options");
    state.options = result.options || {};
    state.optionsLoaded = true;
  } catch (error) {
    state.optionsError = String(error);
    state.optionsLoaded = false;
  } finally {
    state.optionsLoading = false;
    renderOptions();
  }
}

async function saveOptions(changedKey) {
  if (!state.options || state.optionsSaving) return;
  state.optionsSaving = true;
  state.optionsError = null;
  renderOptions();
  try {
    const result = await invoke("write_options", { options: state.options });
    if (result && result.options) state.options = result.options;
    if (SCAN_OPTION_KEYS.has(changedKey)) {
      setTimeout(() => startScan(Boolean(state.scan)), 250);
    }
  } catch (error) {
    state.optionsError = String(error);
    toast(`Could not save options: ${error}`, true);
  } finally {
    state.optionsSaving = false;
    renderOptions();
  }
}

async function loadLogs() {
  if (state.logsLoading) return;
  state.logsLoading = true;
  state.logsError = null;
  renderLogs();
  try {
    const result = await invoke("read_logs");
    state.logs = result && typeof result.text === "string" ? result.text : "";
    state.logsLoaded = true;
  } catch (error) {
    state.logsError = String(error);
    state.logsLoaded = true;
  } finally {
    state.logsLoading = false;
    renderLogs();
  }
}

async function openClassic(tab = null) {
  try {
    await invoke("open_classic", { tab });
    toast(tab ? "Opened in the full GenP-Auto window." : "GenP-Auto window opened.");
  } catch (error) {
    toast(String(error), true);
  }
}

/* ------------------------------------------------------------------ */
/* Rendering                                                           */
/* ------------------------------------------------------------------ */

function renderBrand() {
  const brandVersion = $("brandVersion");
  if (!brandVersion) return;
  if (!state.boot) {
    brandVersion.replaceChildren(makeLoading("Loading…"));
    return;
  }
  const version = state.boot.config_version ? `v${state.boot.config_version}` : "GenP-Auto";
  brandVersion.textContent = version;
  const helpVersion = $("helpVersion");
  if (helpVersion) {
    helpVersion.textContent = state.boot.config_version ? `GenP-Auto v${state.boot.config_version} · ` : "GenP-Auto · ";
  }
}

function heroAction(label, action, primary = false) {
  return { label, action, primary };
}

function renderHero() {
  const hero = $("hero");
  const icon = $("heroIcon");
  const ring = $("heroRing");
  const ringFill = $("heroRingFill");
  const ringText = $("heroRingText");
  const title = $("heroTitle");
  const detail = $("heroDetail");
  const actions = $("heroActions");
  let view;
  let showRing = false;
  let ringRatio = 0;
  let ringLabel = "0/0";

  if (!state.engineFound) {
    view = {
      state: "error",
      icon: "×",
      title: "Engine not found",
      detail: "Put GenP-Auto-engine.exe next to the app or set the GENP_ENGINE environment variable.",
      actions: [],
    };
  } else if (state.patching) {
    view = {
      state: "active",
      icon: '<span class="spinner"></span>',
      title: "Patching…",
      detail:
        state.patchTarget === "selected"
          ? "Applying patches to the apps you selected."
          : "Applying patches to every unpatched Adobe file.",
      actions: [],
    };
  } else if (state.scanning) {
    view = {
      state: "loading",
      icon: '<span class="spinner"></span>',
      title: "Checking your Adobe apps…",
      detail: state.scan
        ? "Refreshing installed apps and patch status."
        : "Looking for installed Adobe apps and their patch status.",
      actions: [],
    };
  } else if (!state.scan) {
    view = {
      state: "error",
      icon: "!",
      title: "Could not check your apps",
      detail: state.scanError || "Please try again.",
      actions: [heroAction("Try again", "check", true)],
    };
  } else {
    const counts = scanCounts(state.scan);
    if (counts.total === 0) {
      view = {
        state: "warning",
        icon: "!",
        title: "No Adobe apps found",
        detail: "Install an app to get started.",
        actions: [heroAction("Install an app", "install", true)],
      };
    } else if (counts.needed > 0) {
      const needing = appGroups(state.scan).filter((group) => group.needed > 0);
      const selected = selectedPatchGroups();
      const names = needing.map((group) => group.app).join(", ");
      view = {
        state: "warning",
        icon: "!",
        title: `${counts.needed} file${counts.needed === 1 ? "" : "s"} need patching`,
        detail: `${names} — not patched yet.`,
        actions:
          selected.length > 0
            ? [
                heroAction(`Patch selected (${selected.length})`, "patch-selected", true),
                heroAction("Patch all", "patch-all", false),
              ]
            : [heroAction("Patch all", "patch-all", true)],
      };
      showRing = true;
      ringRatio = counts.total > 0 ? counts.patched / counts.total : 0;
      ringLabel = `${counts.patched}/${counts.total}`;
    } else {
      view = {
        state: "success",
        icon: "✓",
        title: "All set — everything is patched",
        detail: `Last checked ${relativeTime(state.scanAt)}.`,
        actions: [heroAction("Check again", "check", false)],
      };
      showRing = true;
      ringRatio = 1;
      ringLabel = `${counts.patched}/${counts.total}`;
    }
  }

  const previousState = hero.dataset.state;
  hero.dataset.state = view.state;
  if (previousState && previousState !== view.state) {
    hero.classList.remove("hero-swap");
    void hero.offsetWidth;
    hero.classList.add("hero-swap");
  }
  hero.setAttribute("aria-busy", state.scanning || state.patching ? "true" : "false");
  icon.innerHTML = view.icon;
  icon.hidden = showRing;
  ring.hidden = !showRing;
  if (showRing) {
    ringFill.style.strokeDashoffset = String(RING_CIRCUMFERENCE * (1 - Math.max(0, Math.min(1, ringRatio))));
    ringText.textContent = ringLabel;
  }
  title.textContent = view.title;
  detail.textContent = view.detail;
  actions.innerHTML = "";
  for (const action of view.actions) {
    const button = document.createElement("button");
    button.className = action.primary ? "primary" : "secondary";
    button.dataset.action = action.action;
    button.textContent = action.label;
    actions.appendChild(button);
  }
  const checkButton = $("homeCheckBtn");
  if (checkButton) {
    setButtonLoading(checkButton, state.scanning, "Checking…");
    if (!state.scanning) checkButton.disabled = state.patching;
  }
}

function renderStats() {
  const stats = $("stats");
  if (stats) stats.setAttribute("aria-busy", state.scanning || state.patching ? "true" : "false");
  const appNode = $("statApps");
  const patchedNode = $("statPatched");
  const openNode = $("statOpen");
  if (!appNode || !patchedNode || !openNode) return;
  if (!state.scan) {
    clearNumber(appNode);
    clearNumber(patchedNode);
    clearNumber(openNode);
    return;
  }
  const counts = scanCounts(state.scan);
  animateNumber(appNode, appGroups(state.scan).length);
  animateNumber(patchedNode, counts.patched);
  animateNumber(openNode, counts.needed);
}

function renderAppToolbar() {
  const toolbar = $("appToolbar");
  if (!toolbar) return;
  const groups = state.scan ? patchableGroups(state.scan) : [];
  toolbar.hidden = groups.length === 0;
  if (groups.length === 0) return;
  const selected = groups.filter((group) => state.selectedApps.has(group.app));
  const selectAll = $("selectAllBtn");
  const count = $("selectionCount");
  if (selectAll) {
    selectAll.disabled = state.scanning || state.patching;
    const allSelected = selected.length === groups.length;
    selectAll.textContent = allSelected ? "Clear selection" : "Select all";
    selectAll.setAttribute("aria-pressed", allSelected ? "true" : "false");
  }
  if (count) count.textContent = `${selected.length} of ${groups.length} selected`;
}

function renderSelectionState() {
  document.querySelectorAll("#appGrid .app-card[data-app]").forEach((card) => {
    const selected = state.selectedApps.has(card.dataset.app);
    card.dataset.selected = selected ? "true" : "false";
    if (card.dataset.selectable === "true") {
      card.title = selected
        ? `Click to remove ${card.dataset.app} from the selection`
        : `Click to include ${card.dataset.app} when patching`;
    }
    const check = card.querySelector(".app-check");
    if (check) check.checked = selected;
  });
  renderAppToolbar();
  renderHero();
}

function setAppSelected(app, selected) {
  if (selected) state.selectedApps.add(app);
  else state.selectedApps.delete(app);
  renderSelectionState();
}

function renderApps() {
  const grid = $("appGrid");
  const empty = $("homeEmpty");
  if (!grid || !empty) return;
  const busy = state.scanning || state.patching;
  grid.classList.toggle("is-loading", busy && Boolean(state.scan));
  grid.setAttribute("aria-busy", busy ? "true" : "false");
  grid.innerHTML = "";
  empty.hidden = true;

  if (!state.scan) {
    if (!state.engineFound) return;
    for (let index = 0; index < 4; index += 1) {
      const card = document.createElement("article");
      card.className = "app-card skeleton-card";
      card.style.setProperty("--i", String(index));
      const select = makeNode("span", "app-select");
      select.appendChild(makeNode("span", "app-check-ui skeleton-block"));
      const badge = makeNode("div", "app-badge skeleton-block");
      const copy = document.createElement("div");
      copy.className = "app-copy";
      const lineA = document.createElement("div");
      lineA.className = "skeleton-line w60";
      const lineB = document.createElement("div");
      lineB.className = "skeleton-line w40";
      copy.append(lineA, lineB);
      card.append(select, badge, copy);
      grid.appendChild(card);
    }
    return;
  }

  const groups = appGroups(state.scan);
  if (groups.length === 0) {
    empty.hidden = false;
    if (state.scanning) {
      empty.replaceChildren(makeLoading("Checking installed Adobe apps…"));
    } else {
      empty.textContent = "No Adobe apps were found.";
    }
    return;
  }

  groups.forEach((group, index) => {
    const card = document.createElement("article");
    card.className = "app-card";
    card.style.setProperty("--i", String(index));
    card.dataset.tone = group.needed > 0 ? "warn" : group.patched > 0 ? "ok" : "neutral";
    const selectable = group.needed > 0 && !state.scanning && !state.patching;
    const selected = state.selectedApps.has(group.app);
    card.dataset.selectable = selectable ? "true" : "false";
    card.dataset.selected = selected ? "true" : "false";
    card.dataset.app = group.app;
    card.title = selectable
      ? selected
        ? `Click to remove ${group.app} from the selection`
        : `Click to include ${group.app} when patching`
      : "";

    const select = document.createElement("label");
    select.className = "app-select";
    select.title = selectable
      ? `Select ${group.app} for patching`
      : "Nothing to patch for this app";
    const check = document.createElement("input");
    check.type = "checkbox";
    check.className = "app-check";
    check.dataset.app = group.app;
    check.checked = selected;
    check.disabled = !selectable;
    check.setAttribute("aria-label", `Select ${group.app} for patching`);
    const checkUi = document.createElement("span");
    checkUi.className = "app-check-ui";
    checkUi.setAttribute("aria-hidden", "true");
    checkUi.innerHTML =
      '<svg viewBox="0 0 16 16" aria-hidden="true"><path d="M3.2 8.4l3 3 6.6-6.8"></path></svg>';
    select.append(check, checkUi);

    const badge = document.createElement("div");
    badge.className = "app-badge";
    const icon = appIcon(group.app);
    badge.textContent = icon.label;
    badge.style.setProperty("--app-bg", icon.background);
    badge.style.setProperty("--app-fg", icon.foreground);

    const copy = document.createElement("div");
    copy.className = "app-copy";
    const name = document.createElement("div");
    name.className = "app-name";
    name.textContent = group.app;
    const detail = document.createElement("div");
    detail.className = "app-detail";
    if (group.needed > 0) {
      detail.textContent = `${group.needed} file${group.needed === 1 ? "" : "s"} need patching`;
    } else if (group.patched > 0) {
      detail.textContent = `${group.patched} file${group.patched === 1 ? "" : "s"} checked`;
    } else {
      detail.textContent = "No patch needed";
    }
    const bar = document.createElement("div");
    bar.className = "app-bar";
    const fill = document.createElement("span");
    fill.style.width = `${group.total > 0 ? (group.patched / group.total) * 100 : 0}%`;
    bar.appendChild(fill);
    copy.append(name, detail, bar);

    const chip = document.createElement("span");
    if (group.needed > 0) {
      chip.className = "chip warn";
      chip.textContent = "Needs patch";
    } else if (group.patched > 0) {
      chip.className = "chip ok";
      chip.textContent = "Up to date";
    } else {
      chip.className = "chip neutral";
      chip.textContent = "No patch needed";
    }

    const meta = document.createElement("div");
    meta.className = "app-meta";
    meta.append(chip);

    card.append(select, badge, copy, meta);
    grid.appendChild(card);
  });
}

function renderScanMeta() {
  const meta = $("scanMeta");
  if (!meta) return;
  if (state.scanning) {
    meta.replaceChildren(makeLoading(state.scan ? "Refreshing…" : "Checking…", "meta-loading"));
  } else if (state.patching) {
    meta.replaceChildren(makeLoading("Patching…", "meta-loading"));
  } else if (state.scanError && !state.scan) {
    meta.textContent = "Check failed";
  } else {
    meta.textContent = `Last checked ${relativeTime(state.scanAt)}`;
  }
}

function fillSelect(select, entries, selected) {
  select.innerHTML = "";
  for (const [value, label] of entries) {
    const option = document.createElement("option");
    option.value = value;
    option.textContent = label;
    select.appendChild(option);
  }
  if (entries.some(([value]) => value === selected)) {
    select.value = selected;
  } else if (entries.length > 0) {
    select.value = entries[0][0];
  }
}

function renderInstallForm() {
  const appSelect = $("appSelect");
  const versionSelect = $("versionSelect");
  const langSelect = $("langSelect");
  const startButton = $("installStartBtn");
  const error = $("installError");
  const retry = $("manifestRetryBtn");
  const loading = $("manifestLoading");
  const form = $("installFormCard");
  if (form) form.setAttribute("aria-busy", state.manifestLoading ? "true" : "false");
  if (loading) loading.hidden = !state.manifestLoading;

  if (state.manifestLoading) {
    fillSelect(appSelect, [["", "Loading apps…"]], "");
    appSelect.disabled = true;
    versionSelect.disabled = true;
    versionSelect.innerHTML = "";
    startButton.disabled = true;
    error.hidden = true;
    retry.hidden = true;
  } else if (state.manifestError) {
    fillSelect(appSelect, [["", "Could not load apps"]], "");
    appSelect.disabled = true;
    versionSelect.disabled = true;
    versionSelect.innerHTML = "";
    startButton.disabled = true;
    error.hidden = false;
    error.textContent = state.manifestError;
    retry.hidden = false;
  } else if (state.manifest) {
    fillSelect(
      appSelect,
      state.manifest.map((app) => [app.sap, app.name]),
      state.selectedSap
    );
    appSelect.disabled = false;
    const app = selectedApp();
    const versions = app && Array.isArray(app.versions) ? app.versions : [];
    fillSelect(versionSelect, versions.map((version) => [version, version]), state.selectedVersion);
    versionSelect.disabled = versions.length === 0;
    startButton.disabled = !(app && state.selectedVersion && state.selectedLang);
    error.hidden = true;
    retry.hidden = true;
  } else {
    fillSelect(appSelect, [["", "Open Install to load apps"]], "");
    appSelect.disabled = true;
    versionSelect.disabled = true;
    startButton.disabled = true;
    error.hidden = true;
    retry.hidden = true;
  }

  fillSelect(langSelect, LANGUAGES, state.selectedLang);
  if (state.install.error && !state.install.running && !state.install.starting) {
    error.hidden = false;
    error.textContent = state.install.error;
  }
  if (state.install.running || state.install.starting || (state.install.status && state.install.status.done)) {
    appSelect.disabled = true;
    versionSelect.disabled = true;
    langSelect.disabled = true;
    startButton.disabled = true;
  } else {
    langSelect.disabled = false;
  }
}

function renderInstallWizard(stage) {
  const rail = $("installWizardRail");
  if (!rail) return;
  const items = [...rail.querySelectorAll("li")];
  const doneCount = stage === "done" ? 3 : stage === "install" ? 1 : stage === "failed" ? 1 : 0;
  items.forEach((item, index) => {
    item.classList.toggle("done", index < doneCount);
    item.classList.toggle("active", stage !== "failed" && stage !== "done" && index === doneCount);
    item.classList.toggle("failed", stage === "failed" && index === 1);
  });
}

function renderInstallProgress() {
  const status = state.install.status;
  const showProgress =
    state.install.running ||
    state.install.starting ||
    Boolean(status && status.done);
  const form = $("installFormCard");
  const card = $("installProgressCard");
  form.hidden = showProgress;
  card.hidden = !showProgress;
  if (!showProgress) {
    renderInstallWizard("choose");
    return;
  }

  const done = Boolean(status && status.done);
  const ok = Boolean(status && status.ok);
  renderInstallWizard(done ? (ok ? "done" : "failed") : "install");
  card.dataset.state = done ? (ok ? "success" : "error") : "active";
  card.setAttribute("aria-busy", done ? "false" : "true");
  const eyebrow = $("installProgressEyebrow");
  const title = $("installProgressTitle");
  const spinner = $("installSpinner");
  const statusIcon = $("installStatusIcon");
  const statusGlyph = $("installStatusGlyph");
  const message = $("installMessage");
  const detail = $("installDetail");
  const homeButton = $("installHomeBtn");
  const againButton = $("installAgainBtn");
  const retryButton = $("installRetryBtn");
  const classicButton = $("installClassicBtn");

  if (done) {
    eyebrow.textContent = ok ? "Setup complete" : "Setup stopped";
    title.textContent = ok ? "Done" : "Not finished";
  } else {
    eyebrow.textContent = "Setup";
    title.textContent = `Installing ${`${state.install.appName || "Adobe app"} ${state.install.version || ""}`.trim()}`;
  }
  spinner.hidden = done;
  statusGlyph.hidden = !done;
  statusGlyph.textContent = ok ? "✓" : "!";
  statusGlyph.className = `status-glyph ${ok ? "success" : "error"}`;
  statusIcon.dataset.state = done ? (ok ? "success" : "error") : "running";
  message.textContent = (status && status.message) || (state.install.starting ? "Starting…" : "Preparing…");
  detail.textContent =
    (status && status.detail) || (state.install.starting ? "Waiting for the engine to start…" : "");
  homeButton.hidden = !done;
  homeButton.className = ok ? "primary" : "ghost";
  againButton.hidden = !(done && ok);
  retryButton.hidden = !(done && !ok);
  classicButton.hidden = !(done && !ok);

  const steps = $("installSteps");
  steps.innerHTML = "";
  const phase = status && typeof status.phase === "string" ? status.phase : "PREPARE";
  let activeIndex = PHASE_INDEX[phase];
  if (activeIndex === undefined) activeIndex = -1;
  if (activeIndex >= 0 && !done) {
    state.install.maxPhase = Math.max(state.install.maxPhase, activeIndex);
  }
  for (let index = 0; index < STEP_NAMES.length; index += 1) {
    const step = document.createElement("li");
    step.className = "step";
    let marker = "";
    if (done && ok) {
      marker = "done";
    } else if (done && !ok) {
      if (index < state.install.maxPhase) marker = "done";
      else if (index === state.install.maxPhase) marker = "failed";
    } else if (index < activeIndex) {
      marker = "done";
    } else if (index === activeIndex) {
      marker = "active";
    }
    if (marker) step.classList.add(marker);
    step.textContent = STEP_NAMES[index];
    steps.appendChild(step);
  }

  const progress = $("installProgressFill");
  const meter = $("installProgressMeter");
  meter.classList.toggle("is-active", !done);
  const percent = done
    ? 100
    : activeIndex >= 0
      ? Math.min(96, Math.round(((activeIndex + 0.5) / STEP_NAMES.length) * 100))
      : 4;
  progress.style.width = `${percent}%`;
  meter.setAttribute("aria-valuenow", String(percent));
}

function renderInstall() {
  renderInstallForm();
  renderInstallProgress();
}

function renderOptions() {
  const screen = $("screen-options");
  if (screen) {
    screen.setAttribute(
      "aria-busy",
      state.optionsLoading || state.optionsSaving ? "true" : "false"
    );
  }
  const switches = document.querySelectorAll("input[data-option]");
  const optionsReady = state.optionsLoaded && state.options;
  switches.forEach((input) => {
    const key = input.dataset.option;
    input.checked = Boolean(optionsReady && state.options[key]);
    input.disabled = !optionsReady || state.optionsLoading || state.optionsSaving;
  });
  const status = $("optionsStatus");
  if (!status) return;
  status.classList.toggle("is-busy", state.optionsLoading || state.optionsSaving);
  status.classList.remove("saved", "error");
  if (state.optionsLoading) {
    status.replaceChildren(makeLoading("Loading settings…"));
  } else if (state.optionsError) {
    status.classList.add("error");
    status.textContent = `Could not update settings: ${state.optionsError}`;
  } else if (state.optionsSaving) {
    status.replaceChildren(makeLoading("Saving changes…"));
  } else if (optionsReady) {
    status.classList.add("saved");
    status.textContent = "All changes saved.";
  } else {
    status.replaceChildren(makeLoading("Loading settings…"));
  }
}

function renderLogs() {
  if (!state.logsLoaded && !state.logsLoading && !state.logsError) return;
  const view = $("logView");
  const meta = $("logMeta");
  if (!view || !meta) return;
  const card = $("logCard");
  if (card) card.setAttribute("aria-busy", state.logsLoading ? "true" : "false");
  const refresh = $("logRefreshBtn");
  if (refresh) {
    setButtonLoading(refresh, state.logsLoading, state.logsLoaded ? "Refreshing…" : "Loading…");
    if (!state.logsLoading) refresh.disabled = false;
  }
  if (state.logsLoading) {
    meta.replaceChildren(
      makeLoading(state.logsLoaded ? "Refreshing log…" : "Loading log…", "log-loading")
    );
  } else if (state.logsError) {
    meta.textContent = "Could not load log";
  } else {
    meta.textContent = `Updated ${new Date().toLocaleTimeString()}`;
  }
  view.classList.toggle("is-loading", state.logsLoading);
  if (state.logsLoading && !state.logs.trim()) {
    view.textContent = "Loading activity…";
  } else if (state.logsError) {
    view.textContent = state.logsError;
  } else if (state.logs && state.logs.trim()) {
    view.textContent = state.logs;
  } else {
    view.textContent = "No activity yet.\nRun Check again or use Patch selected / Patch all on Home.";
  }
  if (!state.logsLoading) {
    view.scrollTop = view.scrollHeight;
  }
}

function makeAdvancedWrapper() {
  const section = makeNode("section", "fix-advanced");
  section.id = "popupAdvanced";
  section.appendChild(makeNode("h3", "fix-advanced-title", "Advanced"));
  return section;
}

function makeAdvancedBlock(title, note = "") {
  const block = makeNode("section", "fix-advanced-block");
  block.appendChild(makeNode("h4", "", title));
  if (note) block.appendChild(makeNode("p", "fix-advanced-note", note));
  return block;
}

function makeToggleList(id, entries, locked, options = {}) {
  const list = makeNode("div", "adv-list");
  list.id = id;
  if (options.maxSelect) {
    list.dataset.selectGroup = "true";
    list.dataset.maxSelect = String(options.maxSelect);
  }
  entries.forEach((entry) => {
    const row = makeNode("label", "adv-toggle-row");
    const label = makeNode("span", "adv-toggle-label", entry.label);
    label.title = entry.title || entry.value || entry.label;
    const input = document.createElement("input");
    input.type = "checkbox";
    input.className = "switch";
    input.value = entry.value;
    input.checked = Boolean(entry.checked);
    input.disabled = locked;
    row.append(label, input);
    list.appendChild(row);
  });
  return list;
}

function appendAppPicker(advanced, options) {
  const catalogReady = Boolean(options.catalogReady);
  const block = makeAdvancedBlock(options.title, options.note);
  if (options.loading && !catalogReady) {
    block.appendChild(makeLoading("Loading app list…"));
  } else {
    if (options.error) {
      block.appendChild(
        makeNode("p", "fix-status-error", `App list unavailable: ${options.error}`)
      );
      if (!catalogReady) {
        advanced.appendChild(block);
        return;
      }
    }
    const apps = Array.isArray(options.apps) ? options.apps : [];
    if (apps.length === 0) {
      block.appendChild(makeNode("p", "fix-advanced-empty", options.emptyText));
    } else {
      block.appendChild(
        makeToggleList(
          options.id,
          apps.map((app) => ({ label: app, value: app, checked: false })),
          options.locked
        )
      );
      const actions = makeNode("div", "adv-actions");
      actions.appendChild(
        makePopupActionButton(options.action, options.actionLabel, false, {
          list: options.id,
        })
      );
      block.appendChild(actions);
    }
  }
  advanced.appendChild(block);
}

function renderHostsAdvanced(status, locked) {
  const hosts = status.hosts || {};
  const advanced = makeAdvancedWrapper();

  const scheduleBlock = makeAdvancedBlock(
    "Schedule updates",
    "Refresh the hosts blocklist automatically from the hosts list URL."
  );
  const schedule = hosts.schedule || "none";
  const scheduleText =
    schedule === "basic"
      ? "Installed · daily at 00:00"
      : schedule === "advanced"
        ? "Installed · every 3 hours"
        : "No schedule installed";
  const scheduleStatus = makeNode("div", "adv-status");
  scheduleStatus.append(
    makeNode("span", "adv-status-label", "Current schedule"),
    makeNode("strong", "", scheduleText)
  );
  scheduleBlock.appendChild(scheduleStatus);
  const scheduleActions = makeNode("div", "adv-actions");
  scheduleActions.append(
    makePopupActionButton("hosts-schedule-setup", "Set up daily", false, {
      arg: "basic",
      popupLabel: "Set up daily hosts schedule",
    }),
    makePopupActionButton("hosts-schedule-setup", "Set up every 3 hours", false, {
      arg: "advanced",
      popupLabel: "Set up 3-hour hosts schedule",
    }),
    makePopupActionButton("hosts-schedule-run", "Run now", false, {
      alwaysDisabled: schedule === "none",
      popupLabel: "Run scheduled hosts update",
    }),
    makePopupActionButton("hosts-schedule-remove", "Remove schedule", false, {
      alwaysDisabled: schedule === "none",
      popupLabel: "Remove hosts schedule",
    })
  );
  scheduleBlock.appendChild(scheduleActions);
  advanced.appendChild(scheduleBlock);

  const urlBlock = makeAdvancedBlock(
    "Hosts list URL",
    "The URL Update hosts downloads the blocklist from."
  );
  const urlRow = makeNode("div", "adv-input-row");
  const urlInput = document.createElement("input");
  urlInput.type = "url";
  urlInput.id = "hostsUrlInput";
  urlInput.className = "adv-input";
  urlInput.value = hosts.listUrl || "";
  urlInput.placeholder = "https://…";
  urlInput.spellcheck = false;
  urlInput.disabled = locked;
  urlRow.append(
    urlInput,
    makePopupActionButton("hosts-set-url", "Save URL", false, {
      input: "hostsUrlInput",
      popupLabel: "Save hosts list URL",
    })
  );
  urlBlock.appendChild(urlRow);
  advanced.appendChild(urlBlock);
  return advanced;
}

function renderWintrustAdvanced(status, catalog, locked, catalogLocked) {
  const wintrust = status.wintrust || {};
  const advanced = makeAdvancedWrapper();

  const pathBlock = makeAdvancedBlock(
    "Trust path",
    "Apps in this folder are scanned for WinTrust."
  );
  const pathRow = makeNode("div", "adv-path-row");
  pathRow.appendChild(makeNode("code", "adv-path", wintrust.path || "Not set"));
  const pathButton = makeNode("button", "secondary", "Change path…");
  pathButton.type = "button";
  pathButton.dataset.pickFolder = "wintrust";
  pathButton.dataset.pickStart = wintrust.path || "";
  pathButton.disabled = locked;
  pathRow.appendChild(pathButton);
  pathBlock.appendChild(pathRow);
  advanced.appendChild(pathBlock);

  const devBlock = makeAdvancedBlock(
    "Registry override keys",
    "The four WinTrust registry values that GenP manages."
  );
  const dev = wintrust.dev || {};
  const devChips = makeNode("div", "adv-chip-row");
  [
    ["IFEO", dev.ifeo],
    ["SideBySide", dev.sxs],
    ["Wintrust 64", dev.wt64],
    ["Wintrust 32", dev.wt32],
  ].forEach(([label, on]) => {
    devChips.appendChild(makeNode("span", `chip ${on ? "ok" : "neutral"}`, `${label} ${on ? "on" : "off"}`));
  });
  devBlock.appendChild(devChips);
  const devActions = makeNode("div", "adv-actions");
  devActions.append(
    makePopupActionButton("wintrust-reg-on", "Enable registry keys"),
    makePopupActionButton("wintrust-reg-off", "Restore registry keys")
  );
  devBlock.appendChild(devActions);
  advanced.appendChild(devBlock);

  const catalogData = catalog && catalog.wintrust ? catalog.wintrust : null;
  appendAppPicker(advanced, {
    title: "Trust selected apps",
    note: "Pick apps to trust. The WinTrust registry keys are enabled automatically.",
    id: "wintrustUntrustedList",
    apps: catalogData ? catalogData.untrustedApps : [],
    action: "wintrust-trust-selected",
    actionLabel: "Trust selected",
    emptyText: "No untrusted apps found in this path.",
    locked: catalogLocked,
    loading: state.popupCatalogLoading,
    error: state.popupCatalogError,
    catalogReady: Boolean(catalogData),
  });
  appendAppPicker(advanced, {
    title: "Untrust selected apps",
    note: "Pick trusted apps to remove from WinTrust.",
    id: "wintrustTrustedList",
    apps: catalogData ? catalogData.trustedApps : [],
    action: "wintrust-untrust-selected",
    actionLabel: "Untrust selected",
    emptyText: "No trusted apps found in this path.",
    locked: catalogLocked,
    loading: state.popupCatalogLoading,
    error: state.popupCatalogError,
    catalogReady: Boolean(catalogData),
  });
  return advanced;
}

function renderProxyAdvanced(status, catalog, locked, catalogLocked) {
  const proxy = status.proxy || {};
  const advanced = makeAdvancedWrapper();

  const targetBlock = makeAdvancedBlock(
    "Targeting",
    "Send all Adobe traffic through the proxy, or only the apps you pick (maximum 4)."
  );
  const mode = String(proxy.mode || "Global").toLowerCase() === "target" ? "Target" : "Global";
  const modeGroup = makeNode("div", "mode-switcher");
  modeGroup.setAttribute("role", "group");
  modeGroup.setAttribute("aria-label", "Proxy targeting mode");
  [
    ["Global", "Global"],
    ["Target", "Targeted"],
  ].forEach(([value, label]) => {
    const button = makeNode("button", "mode-option", label);
    button.type = "button";
    button.dataset.proxyMode = value;
    button.setAttribute("aria-pressed", value === mode ? "true" : "false");
    button.disabled = locked;
    modeGroup.appendChild(button);
  });
  targetBlock.appendChild(modeGroup);

  const catalogData = catalog && catalog.proxy ? catalog.proxy : null;
  const availableApps = catalogData && Array.isArray(catalogData.availableApps)
    ? catalogData.availableApps
    : [];
  const selectedNames = new Set(
    mode === "Target"
      ? String(proxy.apps || "")
          .split(",")
          .map((name) => name.trim().toLowerCase())
          .filter(Boolean)
      : []
  );
  if (state.popupCatalogLoading && !catalogData) {
    targetBlock.appendChild(makeLoading("Loading app list…"));
  } else {
    let canShowList = true;
    if (state.popupCatalogError) {
      targetBlock.appendChild(
        makeNode("p", "fix-status-error", `App list unavailable: ${state.popupCatalogError}`)
      );
      if (!catalogData) canShowList = false;
    }
    if (!canShowList) {
      // Keep the error readable instead of also showing an "empty" list message.
    } else if (availableApps.length === 0) {
      targetBlock.appendChild(makeNode("p", "fix-advanced-empty", "No Adobe apps found for targeting."));
    } else {
      const list = makeToggleList(
        "proxyAppList",
        availableApps.map((app) => ({
          label: app,
          value: app,
          checked: selectedNames.has(app.trim().toLowerCase()),
        })),
        catalogLocked || mode !== "Target",
        { maxSelect: 4 }
      );
      list.classList.toggle("is-inactive", mode !== "Target");
      targetBlock.appendChild(list);
      const actions = makeNode("div", "adv-actions");
      actions.appendChild(
        makePopupActionButton("proxy-set-targeting", "Save targeting", false, {
          popupLabel: "Save proxy targeting",
        })
      );
      targetBlock.appendChild(actions);
      targetBlock.appendChild(
        makeNode("p", "fix-advanced-note", "Restart the proxy after changing targeting.")
      );
    }
  }
  advanced.appendChild(targetBlock);

  const logBlock = makeAdvancedBlock("Proxy log", "Recent output from the local mitmdump process.");
  const logActions = makeNode("div", "adv-actions");
  const logButton = makeNode("button", "secondary");
  logButton.type = "button";
  logButton.dataset.proxyLog = "1";
  if (state.proxyLogLoading) {
    logButton.classList.add("is-loading");
    logButton.disabled = true;
    logButton.append(makeSpinner(), makeNode("span", "", "Loading…"));
  } else {
    logButton.textContent = state.proxyLog ? "Refresh log" : "Show log";
    logButton.disabled = locked;
  }
  logActions.appendChild(logButton);
  logBlock.appendChild(logActions);
  if (state.proxyLogError) {
    logBlock.appendChild(
      makeNode("p", "fix-status-error", `Proxy log unavailable: ${state.proxyLogError}`)
    );
  }
  const logView = makeNode("pre", "adv-log");
  if (state.proxyLogLoading) logView.textContent = "Loading log…";
  else if (state.proxyLog && state.proxyLog.text) logView.textContent = state.proxyLog.text;
  else logView.textContent = "No proxy log yet. Start the proxy, then show the log.";
  logBlock.appendChild(logView);
  advanced.appendChild(logBlock);
  return advanced;
}

function renderFirewallAdvanced(catalog, catalogLocked) {
  const advanced = makeAdvancedWrapper();
  const catalogData = catalog && catalog.firewall ? catalog.firewall : null;
  appendAppPicker(advanced, {
    title: "Apps to block",
    note: "Pick the Adobe apps that should get outbound block rules.",
    id: "firewallAppList",
    apps: catalogData ? catalogData.apps : [],
    action: "firewall-create",
    actionLabel: "Add rules for selected",
    emptyText: "No Adobe apps found.",
    locked: catalogLocked,
    loading: state.popupCatalogLoading,
    error: state.popupCatalogError,
    catalogReady: Boolean(catalogData),
  });
  return advanced;
}

function renderPopupAdvanced(key, status, catalog, locked, catalogLocked) {
  if (key === "hosts") return renderHostsAdvanced(status, locked);
  if (key === "wintrust") return renderWintrustAdvanced(status, catalog, locked, catalogLocked);
  if (key === "proxy") return renderProxyAdvanced(status, catalog, locked, catalogLocked);
  if (key === "firewall") return renderFirewallAdvanced(catalog, catalogLocked);
  return null;
}

function popupActionArgs(actionId, button) {
  if (actionId === "proxy-set-targeting") {
    const modeButton = document.querySelector(
      "#popupDetail [data-proxy-mode][aria-pressed='true']"
    );
    const mode = modeButton ? modeButton.dataset.proxyMode : "Global";
    const apps = [...document.querySelectorAll("#proxyAppList input:checked")].map(
      (input) => input.value
    );
    return [mode, mode === "Target" ? apps.join(", ") : ""];
  }
  if (button.dataset.popupList) {
    const list = document.getElementById(button.dataset.popupList);
    if (!list) return [];
    return [...list.querySelectorAll("input:checked")].map((input) => input.value);
  }
  if (button.dataset.popupInput) {
    const input = document.getElementById(button.dataset.popupInput);
    return [input ? input.value.trim() : ""];
  }
  if (button.dataset.popupArg !== undefined) return [button.dataset.popupArg];
  return [];
}

function popupNeedsCatalog(key) {
  return key === "wintrust" || key === "proxy" || key === "firewall";
}

function popupActionsFor(key, status) {
  if (!status) return [];
  if (key === "hosts") {
    const hosts = status.hosts || {};
    const actions = [{ id: "hosts-update", label: "Update hosts file", primary: true }];
    actions.push({ id: "hosts-edit", label: "Edit hosts file" });
    if (hosts.active) actions.push({ id: "hosts-clean", label: "Remove blocklist" });
    if (hosts.backup) actions.push({ id: "hosts-restore", label: "Restore backup" });
    return actions;
  }
  if (key === "wintrust") {
    const wintrust = status.wintrust || {};
    return [
      wintrust.enabled
        ? { id: "wintrust-off", label: "Disable WinTrust", primary: true }
        : { id: "wintrust-on", label: "Enable WinTrust", primary: true },
    ];
  }
  if (key === "proxy") {
    const proxy = status.proxy || {};
    if (!proxy.installed) return [{ id: "proxy-setup", label: "Set up proxy", primary: true }];
    const actions = [];
    if (proxy.running || proxy.windowsProxy) {
      actions.push({ id: "proxy-stop", label: "Stop proxy", primary: true });
    } else {
      actions.push({ id: "proxy-start", label: "Start proxy", primary: true });
    }
    actions.push({ id: "proxy-remove", label: "Remove proxy" });
    return actions;
  }
  if (key === "firewall") {
    const firewall = status.firewall || {};
    const actions = [{ id: "firewall-create", label: "Add rules for all apps", primary: true }];
    if (firewall.rules > 0) {
      actions.push({ id: "firewall-enable", label: "Enable all rules" });
      actions.push({ id: "firewall-disable", label: "Disable all rules" });
      actions.push({ id: "firewall-remove", label: "Remove all rules" });
    }
    actions.push({ id: "firewall-open", label: "Open Windows Firewall" });
    return actions;
  }
  if (key === "ags") {
    const ags = status.ags || {};
    if (ags.dummy) return [{ id: "ags-restore", label: "Restore AGS files", primary: true }];
    if (ags.present) {
      return [
        { id: "ags-remove", label: "Remove AGS", primary: true },
        { id: "ags-dummy", label: "Use dummy AGS" },
      ];
    }
    return [];
  }
  return [];
}

function popupStatusChips(key, status) {
  if (!status) return [];
  const chips = [];
  const add = (label, tone = "neutral") => chips.push({ label, tone });
  if (key === "hosts") {
    const hosts = status.hosts || {};
    add(hosts.active ? `${hosts.entries} blocked entries in hosts` : "No blocklist in hosts", hosts.active ? "ok" : "neutral");
    if (hosts.backup) add("Hosts backup available");
    if (hosts.schedule && hosts.schedule !== "none") add("Hosts schedule active", "ok");
  } else if (key === "wintrust") {
    const wintrust = status.wintrust || {};
    add(wintrust.enabled ? "WinTrust override enabled" : "WinTrust override off", wintrust.enabled ? "ok" : "neutral");
    add(`${wintrust.trusted || 0} apps trusted`);
    add(`${wintrust.untrusted || 0} apps untrusted`, wintrust.untrusted > 0 ? "warn" : "neutral");
  } else if (key === "proxy") {
    const proxy = status.proxy || {};
    add(proxy.installed ? "mitmproxy installed" : "mitmproxy not installed", proxy.installed ? "ok" : "neutral");
    if (proxy.installed) {
      add(proxy.running ? "Proxy running" : "Proxy stopped", proxy.running ? "ok" : "neutral");
      add(proxy.windowsProxy ? "Windows proxy on" : "Windows proxy off");
      add(proxy.certTrusted ? "Certificate trusted" : "Certificate not trusted", proxy.certTrusted ? "ok" : "neutral");
      add(`Targeting: ${String(proxy.mode || "Global").toLowerCase() === "target" ? "targeted" : "global"}`);
    }
  } else if (key === "firewall") {
    const firewall = status.firewall || {};
    if (firewall.rules < 0) {
      add("Firewall rules unavailable", "warn");
    } else {
      add(`${firewall.rules} Adobe block rules`, firewall.rules > 0 ? "ok" : "neutral");
      if (firewall.rules > 0) {
        add(`${firewall.enabled} enabled`, firewall.enabled === firewall.rules ? "ok" : "neutral");
      }
    }
  } else if (key === "ags") {
    const ags = status.ags || {};
    if (!ags.present) {
      add("Adobe Genuine Service not found");
    } else {
      add(`${ags.services} services`);
      add(`${ags.files} files`);
      if (ags.dummy) add("Dummy mode active", "ok");
    }
  }
  return chips;
}

async function loadPopupStatus() {
  const toolKey = state.popupTool;
  if (!toolKey) return;
  const requestId = ++state.popupStatusRequest;
  state.popupStatusLoading = true;
  state.popupStatusError = null;
  renderPopupDetail();
  try {
    const result = await invoke("popup_action", { action: "status" });
    if (requestId !== state.popupStatusRequest) return;
    if (!result || result.ok === false) {
      throw new Error((result && result.message) || "Status unavailable.");
    }
    if (!result.status) throw new Error("The engine did not return a status.");
    state.popupStatus = result.status;
  } catch (error) {
    if (requestId !== state.popupStatusRequest) return;
    state.popupStatusError = String(error);
  } finally {
    if (requestId !== state.popupStatusRequest) return;
    state.popupStatusLoading = false;
    renderPopupDetail();
  }
}

async function loadPopupCatalog() {
  const toolKey = state.popupTool;
  if (!toolKey) return;
  const requestId = ++state.popupCatalogRequest;
  state.popupCatalogLoading = true;
  state.popupCatalogError = null;
  renderPopupDetail();
  try {
    const result = await invoke("popup_action", { action: "catalog" });
    if (requestId !== state.popupCatalogRequest) return;
    if (!result || result.ok === false) {
      throw new Error((result && result.message) || "App list unavailable.");
    }
    if (!result.catalog) throw new Error("The engine did not return the app lists.");
    state.popupCatalog = result.catalog;
  } catch (error) {
    if (requestId !== state.popupCatalogRequest) return;
    state.popupCatalogError = String(error);
  } finally {
    if (requestId !== state.popupCatalogRequest) return;
    state.popupCatalogLoading = false;
    renderPopupDetail();
  }
}

async function loadProxyLog() {
  if (state.proxyLogLoading || state.popupBusy) return;
  state.proxyLogLoading = true;
  state.proxyLogError = null;
  renderPopupDetail();
  try {
    const result = await invoke("read_proxy_log");
    state.proxyLog = {
      text: result && typeof result.text === "string" ? result.text : "",
      path: result && typeof result.path === "string" ? result.path : "",
    };
  } catch (error) {
    state.proxyLogError = String(error);
  } finally {
    state.proxyLogLoading = false;
    renderPopupDetail();
  }
}

function setProxyModeUI(mode) {
  document.querySelectorAll("#popupDetail [data-proxy-mode]").forEach((button) => {
    button.setAttribute("aria-pressed", button.dataset.proxyMode === mode ? "true" : "false");
  });
  const list = $("proxyAppList");
  if (!list) return;
  const locked = state.popupBusy || state.popupStatusLoading || state.popupCatalogLoading;
  list.classList.toggle("is-inactive", mode !== "Target");
  list.querySelectorAll("input").forEach((input) => {
    input.disabled = locked || mode !== "Target";
  });
}

async function chooseWinTrustPath(startPath = "") {
  if (state.popupBusy || state.popupStatusLoading || state.popupCatalogLoading) return;
  try {
    const folder = await invoke("pick_folder", {
      title: "Select the Adobe installation folder for WinTrust",
      start: startPath || null,
    });
    if (!folder) return;
    await runPopupAction(
      "wintrust-set-path",
      "Change WinTrust path",
      [folder],
      "Set WinTrust path"
    );
  } catch (error) {
    toast(`Could not open the folder picker: ${error}`, true);
  }
}

async function runPopupAction(actionId, label, args = [], busyLabel = "") {
  const toolKey = state.popupTool;
  if (!toolKey) return;
  if (
    state.popupBusy ||
    state.popupStatusLoading ||
    (popupNeedsCatalog(toolKey) && state.popupCatalogLoading)
  ) {
    return;
  }
  const actionLabel = busyLabel || label || actionId;
  state.popupBusy = true;
  state.popupBusyTool = toolKey;
  state.popupBusyAction = actionId;
  state.popupBusyLabel = actionLabel;
  state.popupResult = null;
  renderPopupDetail();
  let resultRecord = null;
  try {
    const payload = { action: actionId };
    if (args && args.length > 0) payload.args = args;
    const result = await invoke("popup_action", payload);
    resultRecord = {
      tool: toolKey,
      ok: !(result && result.ok === false),
      message: (result && result.message) || "Action finished.",
      detail: (result && result.detail) || "",
    };
  } catch (error) {
    resultRecord = { tool: toolKey, ok: false, message: String(error), detail: "" };
  }
  state.popupResult = resultRecord;
  state.popupBusy = false;
  state.popupBusyTool = null;
  state.popupBusyAction = "";
  state.popupBusyLabel = "";
  const refreshes = [loadPopupStatus()];
  const activeTool = state.popupTool;
  if (activeTool && popupNeedsCatalog(activeTool)) refreshes.push(loadPopupCatalog());
  await Promise.all(refreshes);
  if (state.popupTool !== toolKey && resultRecord) {
    toast(resultRecord.message, !resultRecord.ok);
  }
}

let popupRenderSignature = "";
let popupViewTransition = null;

function popupRenderFingerprint() {
  return JSON.stringify({
    tool: state.popupTool,
    statusLoading: state.popupStatusLoading,
    statusError: state.popupStatusError,
    status: state.popupStatus,
    busy: state.popupBusy,
    busyAction: state.popupBusyAction,
    busyTool: state.popupBusyTool,
    busyLabel: state.popupBusyLabel,
    result: state.popupResult,
    catalogLoading: state.popupCatalogLoading,
    catalogError: state.popupCatalogError,
    catalog: state.popupCatalog,
    proxyLogLoading: state.proxyLogLoading,
    proxyLogError: state.proxyLogError,
    proxyLog: state.proxyLog,
  });
}

function renderPopupDetail() {
  if (!state.popupTool) return;
  const nextSignature = popupRenderFingerprint();
  const canAnimate =
    !prefersReducedMotion() &&
    typeof document.startViewTransition === "function" &&
    popupRenderSignature !== "" &&
    popupRenderSignature !== nextSignature;
  popupRenderSignature = nextSignature;
  if (!canAnimate) {
    renderPopupDetailNow();
    return;
  }
  if (popupViewTransition) {
    try {
      popupViewTransition.skipTransition();
    } catch (error) {}
  }
  try {
    const transition = document.startViewTransition(() => renderPopupDetailNow());
    popupViewTransition = transition;
    transition.ready.catch(() => {});
    transition.finished
      .catch(() => {})
      .finally(() => {
        if (popupViewTransition === transition) popupViewTransition = null;
      });
  } catch (error) {
    popupViewTransition = null;
    renderPopupDetailNow();
  }
}

function applyPopupActionBusy() {
  const busy = state.popupBusy || state.popupStatusLoading;
  const locked =
    busy || (popupNeedsCatalog(state.popupTool) && state.popupCatalogLoading);
  document.querySelectorAll("#popupDetail [data-popup-action]").forEach((button) => {
    if (button.dataset.alwaysDisabled === "true") {
      button.disabled = true;
      return;
    }
    button.disabled = locked;
    if (state.popupBusy && state.popupBusyAction === button.dataset.popupAction) {
      button.classList.add("is-loading");
      button.setAttribute("aria-busy", "true");
      const label = makeNode("span", "", "Applying…");
      button.replaceChildren(makeSpinner(), label);
    }
  });
  const actionsNode = $("popupDetailActions");
  if (actionsNode) actionsNode.setAttribute("aria-busy", locked ? "true" : "false");
}

function renderPopupDetailNow() {
  if (!state.popupTool) return;
  const key = state.popupTool;
  const tool = POPUP_TOOLS[key];
  if (!tool) return;
  $("popupDetailTitle").textContent = tool.title;
  $("popupDetailLead").textContent = tool.lead;

  const body = $("popupDetailBody");
  body.innerHTML = "";
  const heading = document.createElement("h3");
  heading.textContent = "What it does";
  const list = document.createElement("ul");
  list.className = "popup-points";
  for (const point of tool.points) {
    const item = document.createElement("li");
    item.textContent = point;
    list.appendChild(item);
  }
  const note = document.createElement("p");
  note.className = "popup-note";
  note.textContent = tool.note;
  body.append(heading, list, note);

  const busy = state.popupBusy || state.popupStatusLoading;
  const locked =
    busy || (popupNeedsCatalog(key) && state.popupCatalogLoading);
  if (state.popupStatus) {
    const advanced = renderPopupAdvanced(
      key,
      state.popupStatus,
      state.popupCatalog,
      locked,
      locked
    );
    if (advanced) body.appendChild(advanced);
  }
  const fixPanel = $("popupFixPanel");
  if (fixPanel) fixPanel.setAttribute("aria-busy", busy ? "true" : "false");

  const statusNode = $("popupDetailStatus");
  statusNode.innerHTML = "";
  statusNode.setAttribute("aria-busy", state.popupStatusLoading ? "true" : "false");
  if (state.popupStatusLoading && !state.popupStatus) {
    const loading = document.createElement("div");
    loading.className = "fix-loading";
    loading.appendChild(makeLoading("Checking current state…"));
    const skeleton = document.createElement("div");
    skeleton.className = "fix-skeleton";
    skeleton.setAttribute("aria-hidden", "true");
    for (let index = 0; index < 3; index += 1) {
      const chip = document.createElement("span");
      chip.className = "skeleton-chip";
      skeleton.appendChild(chip);
    }
    loading.appendChild(skeleton);
    statusNode.appendChild(loading);
  }
  if (state.popupStatus) {
    for (const chip of popupStatusChips(key, state.popupStatus)) {
      const element = document.createElement("span");
      element.className = `chip ${chip.tone}`;
      element.textContent = chip.label;
      statusNode.appendChild(element);
    }
    if (state.popupStatusLoading) {
      statusNode.appendChild(makeLoading("Refreshing state…", "fix-refreshing"));
    }
  }
  if (state.popupStatusError) {
    const error = document.createElement("span");
    error.className = "fix-status-error";
    error.textContent = `Status unavailable: ${state.popupStatusError}`;
    statusNode.appendChild(error);
  }

  const resultNode = $("popupDetailResult");
  resultNode.hidden = true;
  resultNode.className = "fix-result";
  resultNode.innerHTML = "";
  if (state.popupBusy && state.popupBusyTool === key) {
    resultNode.hidden = false;
    resultNode.classList.add("loading");
    const row = document.createElement("div");
    row.className = "fix-result-loading";
    row.appendChild(makeSpinner());
    const copy = document.createElement("div");
    const title = document.createElement("strong");
    title.textContent = "Applying fix…";
    const detail = document.createElement("small");
    detail.textContent =
      state.popupBusyLabel === "Edit hosts file in Notepad"
        ? "Running: Edit hosts file in Notepad — save your changes and close Notepad to continue."
        : `Running: ${state.popupBusyLabel || "fix"} — this can take a moment.`;
    copy.append(title, detail);
    row.appendChild(copy);
    const progress = document.createElement("div");
    progress.className = "fix-progress";
    progress.setAttribute("aria-hidden", "true");
    resultNode.append(row, progress);
  } else if (state.popupResult && state.popupResult.tool === key) {
    resultNode.hidden = false;
    resultNode.classList.add(state.popupResult.ok ? "ok" : "error");
    const message = document.createElement("p");
    message.textContent = state.popupResult.message;
    resultNode.appendChild(message);
    if (state.popupResult.detail) {
      const details = document.createElement("details");
      details.className = "fix-detail";
      const summary = document.createElement("summary");
      summary.textContent = "Engine details";
      const pre = document.createElement("pre");
      pre.textContent = state.popupResult.detail;
      details.append(summary, pre);
      resultNode.appendChild(details);
    }
  }

  const actionsNode = $("popupDetailActions");
  actionsNode.innerHTML = "";
  const actions = popupActionsFor(key, state.popupStatus);
  if (actions.length === 0) {
    if (!state.popupStatusLoading && state.popupStatus) {
      const empty = document.createElement("span");
      empty.className = "fix-empty";
      empty.textContent =
        key === "ags" ? "Adobe Genuine Service was not found on this PC." : "Nothing to do here.";
      actionsNode.appendChild(empty);
    } else if (state.popupStatusLoading && !state.popupStatus) {
      const waiting = document.createElement("span");
      waiting.className = "fix-empty";
      waiting.textContent = "Fix actions will appear when the current state is known.";
      actionsNode.appendChild(waiting);
    }
  } else {
    for (const action of actions) {
      actionsNode.appendChild(makePopupActionButton(action.id, action.label, Boolean(action.primary)));
    }
  }
  applyPopupActionBusy();
  const refreshButton = $("popupRefreshBtn");
  setButtonLoading(
    refreshButton,
    state.popupStatusLoading,
    state.popupStatus ? "Refreshing…" : "Loading…"
  );
  if (!state.popupStatusLoading) refreshButton.disabled = state.popupBusy;
  $("popupDetailOpenBtn").textContent = tool.action;
}

function openPopupTool(key) {
  const tool = POPUP_TOOLS[key];
  if (!tool) return;
  state.popupTool = key;
  state.popupStatus = null;
  state.popupStatusError = null;
  state.popupCatalog = null;
  state.popupCatalogError = null;
  state.popupCatalogLoading = false;
  state.popupCatalogRequest += 1;
  state.popupResult = null;
  state.proxyLog = null;
  state.proxyLogLoading = false;
  state.proxyLogError = null;
  state.popupStatusLoading = false;
  state.popupStatusRequest += 1;
  popupRenderSignature = "";
  $("popupOverview").hidden = true;
  $("popupDetail").hidden = false;
  renderPopupDetail();
  document.querySelector(".main").scrollTop = 0;
  loadPopupStatus();
  if (popupNeedsCatalog(key)) loadPopupCatalog();
}

function closePopupTool() {
  state.popupTool = null;
  state.popupStatusRequest += 1;
  state.popupCatalogRequest += 1;
  state.popupStatusLoading = false;
  state.popupCatalogLoading = false;
  popupRenderSignature = "";
  if (popupViewTransition) {
    try {
      popupViewTransition.skipTransition();
    } catch (error) {}
    popupViewTransition = null;
  }
  $("popupOverview").hidden = false;
  $("popupDetail").hidden = true;
}

function render() {
  renderBrand();
  renderHero();
  renderStats();
  renderApps();
  renderAppToolbar();
  renderScanMeta();
  renderInstall();
  renderOptions();
  if (state.screen === "log") renderLogs();
}

/* ------------------------------------------------------------------ */
/* Wiring                                                              */
/* ------------------------------------------------------------------ */

function bindEvents() {
  document.querySelectorAll(".nav-item").forEach((button) => {
    button.addEventListener("click", () => setScreen(button.dataset.screen));
  });
  $("homeCheckBtn").addEventListener("click", () => startScan(false));
  $("heroActions").addEventListener("click", (event) => {
    const button = event.target.closest("button[data-action]");
    if (!button) return;
    if (button.dataset.action === "patch-selected") startPatch("selected");
    else if (button.dataset.action === "patch-all" || button.dataset.action === "patch") startPatch("all");
    else if (button.dataset.action === "install") setScreen("install");
    else if (button.dataset.action === "check") startScan(false);
  });
  $("appGrid").addEventListener("click", (event) => {
    const target = event.target;
    if (!(target instanceof Element)) return;
    if (target.closest(".app-select")) return;
    const card = target.closest(".app-card[data-selectable='true']");
    if (!card) return;
    setAppSelected(card.dataset.app, !state.selectedApps.has(card.dataset.app));
  });
  $("appGrid").addEventListener("change", (event) => {
    const target = event.target;
    if (!(target instanceof HTMLInputElement) || !target.classList.contains("app-check")) return;
    setAppSelected(target.dataset.app, target.checked);
  });
  $("selectAllBtn").addEventListener("click", () => {
    const groups = patchableGroups(state.scan);
    const allSelected = groups.length > 0 && groups.every((group) => state.selectedApps.has(group.app));
    if (allSelected) state.selectedApps.clear();
    else for (const group of groups) state.selectedApps.add(group.app);
    renderSelectionState();
  });
  $("appSelect").addEventListener("change", () => {
    state.selectedSap = $("appSelect").value;
    state.selectedVersion = null;
    const app = selectedApp();
    state.selectedVersion = app && app.versions && app.versions[0] ? app.versions[0] : null;
    render();
  });
  $("versionSelect").addEventListener("change", () => {
    state.selectedVersion = $("versionSelect").value;
  });
  $("langSelect").addEventListener("change", () => {
    state.selectedLang = $("langSelect").value;
  });
  $("installStartBtn").addEventListener("click", startInstall);
  $("installHomeBtn").addEventListener("click", () => setScreen("home"));
  $("installAgainBtn").addEventListener("click", () => {
    resetInstallState();
    render();
  });
  $("manifestRetryBtn").addEventListener("click", () => {
    state.manifestError = null;
    state.manifest = null;
    loadManifest();
  });
  document.querySelectorAll("input[data-option]").forEach((input) => {
    input.addEventListener("change", () => {
      if (!state.options) return;
      state.options[input.dataset.option] = input.checked;
      saveOptions(input.dataset.option);
    });
  });
  document.querySelectorAll("[data-theme-choice]").forEach((button) => {
    button.addEventListener("click", () => applyTheme(button.dataset.themeChoice, true));
  });
  document.querySelectorAll("[data-popup-tool]").forEach((button) => {
    button.addEventListener("click", () => openPopupTool(button.dataset.popupTool));
  });
  $("popupBackBtn").addEventListener("click", closePopupTool);
  $("popupDetail").addEventListener("click", (event) => {
    const target = event.target;
    if (!(target instanceof Element)) return;
    const logButton = target.closest("[data-proxy-log]");
    if (logButton) {
      if (!logButton.disabled) loadProxyLog();
      return;
    }
    const folderButton = target.closest("[data-pick-folder]");
    if (folderButton) {
      if (!folderButton.disabled) chooseWinTrustPath(folderButton.dataset.pickStart || "");
      return;
    }
    const modeButton = target.closest("[data-proxy-mode]");
    if (modeButton) {
      if (!modeButton.disabled) setProxyModeUI(modeButton.dataset.proxyMode);
      return;
    }
    const button = target.closest("[data-popup-action]");
    if (!button || button.disabled) return;
    const actionId = button.dataset.popupAction;
    const args = popupActionArgs(actionId, button);
    if (button.dataset.popupList && args.length === 0) {
      toast("Select at least one app first.", true);
      return;
    }
    if (actionId === "proxy-set-targeting" && args[0] === "Target" && !args[1]) {
      toast("Select between 1 and 4 apps for targeted proxy mode.", true);
      return;
    }
    const busyLabel = actionId === "hosts-edit" ? "Edit hosts file in Notepad" : "";
    runPopupAction(actionId, button.dataset.popupLabel || actionId, args, busyLabel);
  });
  $("popupDetail").addEventListener("change", (event) => {
    const input = event.target;
    if (!(input instanceof HTMLInputElement)) return;
    const group = input.closest("[data-select-group]");
    if (!group) return;
    const max = Number(group.dataset.maxSelect || 0);
    if (max > 0 && group.querySelectorAll("input:checked").length > max) {
      input.checked = false;
      toast(`Choose at most ${max} apps.`, true);
    }
  });
  $("popupRefreshBtn").addEventListener("click", () => {
    loadPopupStatus();
    if (popupNeedsCatalog(state.popupTool)) loadPopupCatalog();
  });
  $("popupDetailOpenBtn").addEventListener("click", () => {
    if (state.popupTool) openClassic(POPUP_TOOLS[state.popupTool].classicTab);
  });
  $("optionsClassicBtn").addEventListener("click", () => openClassic("options"));
  $("classicBtn").addEventListener("click", () => openClassic(null));
  $("logRefreshBtn").addEventListener("click", () => loadLogs());
  $("logClassicBtn").addEventListener("click", () => openClassic("log"));
  $("installRetryBtn").addEventListener("click", () => startInstall());
  $("installClassicBtn").addEventListener("click", () => openClassic("downloads"));
  $("helpCheckUpdateBtn").addEventListener("click", () => checkForUpdates(true));
  $("updateDismissBtn").addEventListener("click", () => {
    state.update.dismissed = true;
    renderUpdateState();
  });
  $("updateOpenBtn").addEventListener("click", async () => {
    if (!state.update.url) return;
    try {
      await invoke("open_external", { url: state.update.url });
    } catch (error) {
      toast(`Could not open the update page: ${error}`, true);
    }
  });
  document.querySelectorAll("[data-external-url]").forEach((button) => {
    button.addEventListener("click", async () => {
      try {
        await invoke("open_external", { url: button.dataset.externalUrl });
      } catch (error) {
        toast(`Could not open the link: ${error}`, true);
      }
    });
  });
}

async function boot() {
  applyTheme(state.theme, false);
  if (systemDark) {
    const onSystemThemeChange = () => {
      if (state.theme === "system") applyTheme("system", false);
    };
    if (systemDark.addEventListener) systemDark.addEventListener("change", onSystemThemeChange);
    else if (systemDark.addListener) systemDark.addListener(onSystemThemeChange);
  }
  bindEvents();
  render();
  try {
    const data = await invoke("bootstrap");
    state.boot = data;
    state.engineFound = Boolean(data.engine_found);
    if (data.cached_scan) {
      state.scan = data.cached_scan;
      state.scanAt = data.scan_mtime || null;
      pruneSelectedApps();
    }
    if (data.system_language) state.selectedLang = data.system_language;
    syncSelection();
    render();
    renderUpdateState();
    if (state.engineFound) {
      startScan(Boolean(state.scan));
    }
    if (state.engineFound && data.check_for_updates) {
      setTimeout(() => checkForUpdates(false), 700);
    }
    if (requestedScreen && SCREENS.includes(requestedScreen)) {
      setScreen(requestedScreen);
    }
    if (requestedAutoInstall) {
      setTimeout(() => startInstall(), 1600);
    }
  } catch (error) {
    state.engineFound = false;
    state.scanError = String(error);
    render();
  }
}

boot();
