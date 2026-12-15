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

const POPUP_TOOLS = {
  hosts: {
    title: "Hosts",
    icon: "icon-hosts",
    lead: "Blocks the Adobe domains that trigger licence and service pop-ups.",
    points: [
      "Merges the current Adobe block list into the Windows hosts file.",
      "Keeps existing entries and creates a backup before it writes.",
      "Useful when an Adobe update resets or extends the block list.",
    ],
    note: "Update rewrites the blocklist, Remove drops it without touching the rest of the hosts file, and Restore copies the original backup back. Manual editing and scheduled updates stay in the full tool.",
    action: "Open full Hosts tool",
    classicTab: "hosts",
  },
  wintrust: {
    title: "WinTrust",
    icon: "icon-wintrust",
    lead: "Trusts redirected DLLs so Adobe stops repeating its security prompt.",
    points: [
      "Toggles the WinTrust registry entry GenP needs for DLL redirection.",
      "Keeps one trust path so you can add or remove it again later.",
      "Reduces repeated prompts after an Adobe update changes the target.",
    ],
    note: "Enable turns the WinTrust override on and trusts all eligible apps; Disable removes the override and the trusted app files. Individual app selection and the trust path stay in the full tool.",
    action: "Open full WinTrust tool",
    classicTab: "wintrust",
  },
  proxy: {
    title: "Proxy",
    icon: "icon-proxy",
    lead: "Neutralises Adobe heartbeat traffic through a local mitmproxy.",
    points: [
      "Routes matching Adobe licence requests through the bundled proxy.",
      "Answers the matching pop-up requests locally instead of online.",
      "Shows the current proxy status and lets you switch it off again.",
    ],
    note: "Setup installs mitmproxy and trusts its certificate; Start and Stop switch the Windows proxy. Targeting and the proxy log stay in the full tool.",
    action: "Open full Proxy tool",
    classicTab: "proxy",
  },
  firewall: {
    title: "Firewall",
    icon: "icon-firewall",
    lead: "Creates outbound Windows Firewall rules for selected Adobe processes.",
    points: [
      "Adds or removes outbound rules for the Adobe executables you pick.",
      "Lets you enable or disable individual rules again.",
      "Removes every GenP-managed rule in one step when you need a clean slate.",
    ],
    note: "Add rules creates outbound block rules for the detected Adobe apps; Remove drops every Adobe-Block rule. Picking individual apps stays in the full tool.",
    action: "Open full Firewall tool",
    classicTab: "firewall",
  },
  ags: {
    title: "Adobe Genuine Service",
    icon: "icon-ags",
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
  popupStatusLoading: false,
  popupStatusError: null,
  popupBusy: false,
  popupBusyTool: null,
  popupBusyAction: "",
  popupBusyLabel: "",
  popupResult: null,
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
  hosts: { active: false, entries: 0, backup: false },
  wintrust: { enabled: false, trusted: 0, untrusted: 3 },
  proxy: { installed: false, running: false, windowsProxy: false, certTrusted: false },
  firewall: { rules: 0, enabled: 0 },
  ags: { services: 2, files: 3, dummy: false, present: true },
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
    const s = demoPopupState;
    if (action === "status") {
      return { done: true, ok: true, action: "status", message: "Status loaded.", detail: "", status: JSON.parse(JSON.stringify(s)) };
    }
    let message = "";
    switch (action) {
      case "hosts-update":
        s.hosts = { active: true, entries: 180, backup: true };
        message = "Hosts blocklist updated (180 entries).";
        break;
      case "hosts-clean":
        s.hosts = { active: false, entries: 0, backup: s.hosts.backup };
        message = "Adobe blocklist removed from the hosts file.";
        break;
      case "hosts-restore":
        s.hosts = { active: false, entries: 0, backup: false };
        message = "Hosts file restored from the backup.";
        break;
      case "wintrust-on":
        s.wintrust = { enabled: true, trusted: 3, untrusted: 0 };
        message = "WinTrust enabled. Trusted apps: 3; not trusted: 0.";
        break;
      case "wintrust-off":
        s.wintrust = { enabled: false, trusted: 0, untrusted: 3 };
        message = "WinTrust disabled and trusted app files removed.";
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
        s.proxy = { installed: false, running: false, windowsProxy: false, certTrusted: false };
        message = "mitmproxy and its certificate were removed.";
        break;
      case "firewall-create":
        s.firewall = { rules: 12, enabled: 12 };
        message = "Adobe block rules are in place (12 rules).";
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
    return { done: true, ok: true, action, message, detail: "" };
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
    brandVersion.textContent = "Loading…";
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
  } else if (state.scanning && !state.scan) {
    view = {
      state: "loading",
      icon: '<span class="spinner"></span>',
      title: "Checking your Adobe apps…",
      detail: "Looking for installed Adobe apps and their patch status.",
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

  hero.dataset.state = view.state;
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
}

function renderStats() {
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
  const selectAll = $("selectAllApps");
  const count = $("selectionCount");
  if (selectAll) {
    selectAll.disabled = state.scanning || state.patching;
    selectAll.checked = selected.length === groups.length;
    selectAll.indeterminate = selected.length > 0 && selected.length < groups.length;
  }
  if (count) count.textContent = `${selected.length} of ${groups.length} selected`;
}

function renderSelectionState() {
  document.querySelectorAll("#appGrid .app-check[data-app]").forEach((input) => {
    const selected = state.selectedApps.has(input.dataset.app);
    input.checked = selected;
    const card = input.closest(".app-card");
    if (card) card.dataset.selected = selected ? "true" : "false";
  });
  renderAppToolbar();
  renderHero();
}

function renderApps() {
  const grid = $("appGrid");
  const empty = $("homeEmpty");
  if (!grid || !empty) return;
  grid.innerHTML = "";
  empty.hidden = true;

  if (!state.scan) {
    if (!state.engineFound) return;
    for (let index = 0; index < 4; index += 1) {
      const card = document.createElement("article");
      card.className = "app-card skeleton-card";
      card.style.setProperty("--i", String(index));
      const badge = document.createElement("div");
      badge.className = "app-badge skeleton-block";
      const copy = document.createElement("div");
      copy.className = "app-copy";
      const lineA = document.createElement("div");
      lineA.className = "skeleton-line w60";
      const lineB = document.createElement("div");
      lineB.className = "skeleton-line w40";
      copy.append(lineA, lineB);
      card.append(badge, copy);
      grid.appendChild(card);
    }
    return;
  }

  const groups = appGroups(state.scan);
  if (groups.length === 0) {
    empty.hidden = false;
    empty.textContent = state.scanning ? "Checking installed Adobe apps…" : "No Adobe apps were found.";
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

    const select = document.createElement("label");
    select.className = "app-select";
    select.title = selectable ? `Include ${group.app} when patching` : "Nothing to patch for this app";
    const check = document.createElement("input");
    check.type = "checkbox";
    check.className = "app-check";
    check.dataset.app = group.app;
    check.checked = selected;
    check.disabled = !selectable;
    check.setAttribute("aria-label", `Patch ${group.app}`);
    const checkUi = document.createElement("span");
    checkUi.className = "app-check-ui";
    checkUi.setAttribute("aria-hidden", "true");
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

    card.append(select, badge, copy, chip);
    grid.appendChild(card);
  });
}

function renderScanMeta() {
  const meta = $("scanMeta");
  if (!meta) return;
  if (state.scanning) {
    meta.textContent = state.scan ? "Checking for changes…" : "Checking…";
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
  detail.textContent = (status && status.detail) || "";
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
  const switches = document.querySelectorAll("input[data-option]");
  const optionsReady = state.optionsLoaded && state.options;
  switches.forEach((input) => {
    const key = input.dataset.option;
    input.checked = Boolean(optionsReady && state.options[key]);
    input.disabled = !optionsReady || state.optionsLoading || state.optionsSaving;
  });
  const status = $("optionsStatus");
  if (!status) return;
  status.classList.remove("saved", "error");
  if (state.optionsLoading) {
    status.textContent = "Loading settings…";
  } else if (state.optionsError) {
    status.classList.add("error");
    status.textContent = `Could not update settings: ${state.optionsError}`;
  } else if (state.optionsSaving) {
    status.textContent = "Saving…";
  } else if (optionsReady) {
    status.classList.add("saved");
    status.textContent = "All changes saved.";
  } else {
    status.textContent = "Loading settings…";
  }
}

function renderLogs() {
  if (!state.logsLoaded && !state.logsLoading && !state.logsError) return;
  const view = $("logView");
  const meta = $("logMeta");
  if (!view || !meta) return;
  if (state.logsLoading) {
    meta.textContent = "Refreshing…";
  } else if (state.logsError) {
    meta.textContent = "Could not load log";
  } else {
    meta.textContent = `Updated ${new Date().toLocaleTimeString()}`;
  }
  if (state.logsError) {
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

function popupActionsFor(key, status) {
  if (!status) return [];
  if (key === "hosts") {
    const hosts = status.hosts || {};
    const actions = [{ id: "hosts-update", label: "Update hosts file", primary: true }];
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
    const actions = [{ id: "firewall-create", label: "Add firewall rules", primary: true }];
    if (firewall.rules > 0) {
      actions.push({ id: "firewall-enable", label: "Enable all rules" });
      actions.push({ id: "firewall-disable", label: "Disable all rules" });
      actions.push({ id: "firewall-remove", label: "Remove all rules" });
    }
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
  if (state.popupStatusLoading) return;
  state.popupStatusLoading = true;
  state.popupStatusError = null;
  renderPopupDetail();
  try {
    const result = await invoke("popup_action", { action: "status" });
    if (!result || result.ok === false) {
      throw new Error((result && result.message) || "Status unavailable.");
    }
    if (!result.status) throw new Error("The engine did not return a status.");
    state.popupStatus = result.status;
  } catch (error) {
    state.popupStatusError = String(error);
  } finally {
    state.popupStatusLoading = false;
    renderPopupDetail();
  }
}

async function runPopupAction(actionId, label) {
  if (state.popupBusy || state.popupStatusLoading) return;
  const toolKey = state.popupTool;
  if (!toolKey) return;
  state.popupBusy = true;
  state.popupBusyTool = toolKey;
  state.popupBusyAction = actionId;
  state.popupBusyLabel = label || actionId;
  state.popupResult = null;
  renderPopupDetail();
  try {
    const result = await invoke("popup_action", { action: actionId });
    state.popupResult = {
      tool: toolKey,
      ok: !(result && result.ok === false),
      message: (result && result.message) || "Action finished.",
      detail: (result && result.detail) || "",
    };
  } catch (error) {
    state.popupResult = { tool: toolKey, ok: false, message: String(error), detail: "" };
  } finally {
    try {
      await loadPopupStatus();
    } finally {
      state.popupBusy = false;
      state.popupBusyTool = null;
      state.popupBusyAction = "";
      state.popupBusyLabel = "";
      renderPopupDetail();
      if (state.popupTool !== toolKey) {
        toast(state.popupResult.message, !state.popupResult.ok);
      }
    }
  }
}

function renderPopupDetail() {
  if (!state.popupTool) return;
  const key = state.popupTool;
  const tool = POPUP_TOOLS[key];
  if (!tool) return;
  const icon = $("popupDetailIcon");
  icon.className = `tool-icon ${tool.icon}`;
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

  const statusNode = $("popupDetailStatus");
  statusNode.innerHTML = "";
  if (state.popupStatusLoading && !state.popupStatus) {
    const loading = document.createElement("span");
    loading.className = "fix-loading";
    loading.textContent = "Reading status…";
    statusNode.appendChild(loading);
  }
  if (state.popupStatus) {
    for (const chip of popupStatusChips(key, state.popupStatus)) {
      const element = document.createElement("span");
      element.className = `chip ${chip.tone}`;
      element.textContent = chip.label;
      statusNode.appendChild(element);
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
    resultNode.textContent = `Applying: ${state.popupBusyLabel || "fix"}…`;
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
    }
  } else {
    for (const action of actions) {
      const button = document.createElement("button");
      button.type = "button";
      button.className = action.primary ? "primary" : "secondary";
      button.dataset.popupAction = action.id;
      button.dataset.popupLabel = action.label;
      button.disabled = state.popupBusy || state.popupStatusLoading;
      button.textContent = action.label;
      actionsNode.appendChild(button);
    }
  }
  $("popupRefreshBtn").disabled = state.popupStatusLoading || state.popupBusy;
  $("popupDetailOpenBtn").textContent = tool.action;
}

function openPopupTool(key) {
  const tool = POPUP_TOOLS[key];
  if (!tool) return;
  state.popupTool = key;
  state.popupResult = null;
  $("popupOverview").hidden = true;
  $("popupDetail").hidden = false;
  renderPopupDetail();
  document.querySelector(".main").scrollTop = 0;
  loadPopupStatus();
}

function closePopupTool() {
  state.popupTool = null;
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
  $("appGrid").addEventListener("change", (event) => {
    const input = event.target.closest(".app-check");
    if (!input) return;
    if (input.checked) state.selectedApps.add(input.dataset.app);
    else state.selectedApps.delete(input.dataset.app);
    renderSelectionState();
  });
  $("appGrid").addEventListener("click", (event) => {
    const target = event.target;
    if (!(target instanceof Element) || target.closest(".app-select")) return;
    const card = target.closest(".app-card");
    const input = card && card.querySelector(".app-check");
    if (input && !input.disabled) input.click();
  });
  $("selectAllApps").addEventListener("change", (event) => {
    const groups = patchableGroups(state.scan);
    if (event.target.checked) {
      for (const group of groups) state.selectedApps.add(group.app);
    } else {
      state.selectedApps.clear();
    }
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
    const button = event.target.closest("[data-popup-action]");
    if (!button) return;
    runPopupAction(button.dataset.popupAction, button.dataset.popupLabel);
  });
  $("popupRefreshBtn").addEventListener("click", () => loadPopupStatus());
  $("popupDetailOpenBtn").addEventListener("click", () => {
    if (state.popupTool) openClassic(POPUP_TOOLS[state.popupTool].classicTab);
  });
  $("optionsClassicBtn").addEventListener("click", () => openClassic("options"));
  $("classicBtn").addEventListener("click", () => openClassic(null));
  $("logRefreshBtn").addEventListener("click", () => loadLogs());
  $("logClassicBtn").addEventListener("click", () => openClassic("log"));
  $("installRetryBtn").addEventListener("click", () => startInstall());
  $("installClassicBtn").addEventListener("click", () => openClassic("downloads"));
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
    if (state.engineFound) {
      startScan(Boolean(state.scan));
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
