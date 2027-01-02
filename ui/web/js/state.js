/* GenP-Auto UI - shared state, constants and selection/scan helpers. */

import { getLanguage, t } from "./i18n/index.js";

export const tauriCore = window.__TAURI__ && window.__TAURI__.core;
export const tauriInternals = window.__TAURI_INTERNALS__;
export const DEMO = !(
  (tauriCore && typeof tauriCore.invoke === "function") ||
  (tauriInternals && typeof tauriInternals.invoke === "function")
);

export const LANGUAGES = [
  ["en_US", "adobeLang.en_US"],
  ["en_GB", "adobeLang.en_GB"],
  ["de_DE", "adobeLang.de_DE"],
  ["fr_FR", "adobeLang.fr_FR"],
  ["es_ES", "adobeLang.es_ES"],
  ["it_IT", "adobeLang.it_IT"],
  ["nl_NL", "adobeLang.nl_NL"],
  ["pl_PL", "adobeLang.pl_PL"],
  ["pt_BR", "adobeLang.pt_BR"],
  ["ja_JP", "adobeLang.ja_JP"],
  ["ko_KR", "adobeLang.ko_KR"],
  ["zh_CN", "adobeLang.zh_CN"],
  ["zh_TW", "adobeLang.zh_TW"],
  ["ru_RU", "adobeLang.ru_RU"],
  ["sv_SE", "adobeLang.sv_SE"],
  ["tr_TR", "adobeLang.tr_TR"],
  ["ALL", "adobeLang.ALL"],
];

// Confirmed states that the patch engine can work on, and states that still
// need a verification attempt. Patch all attempts both groups.
export const NEEDS_PATCH = new Set(["Unpatched", "Modified"]);
export const NEEDS_CHECK = new Set(["Unknown"]);
export const NEEDS_ATTEMPT = new Set([...NEEDS_PATCH, ...NEEDS_CHECK]);
// Display keys, one per progress step. The phase codes and their order are
// protocol values and must stay unchanged.
export const STEP_NAMES = [
  "install.step.download",
  "install.step.installerData",
  "install.step.install",
  "install.step.migrate",
  "install.step.patch",
];
export const PHASE_INDEX = {
  PREPARE: 0,
  DOWNLOAD: 0,
  "INSTALLER DATA": 1,
  INSTALL: 2,
  MIGRATE: 3,
  PATCH: 4,
  DONE: 5,
};
export const SCAN_OPTION_KEYS = new Set(["FindACC", "OnlyDefaultFolders", "ShowBetaApps"]);
export const OPTION_KEYS = [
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
export const RING_CIRCUMFERENCE = 2 * Math.PI * 21;
export const SCREENS = ["home", "install", "topaz", "plugins", "options", "popups", "help", "support", "log"];
export const DEFAULT_INSTALL_DIR = "C:\\Program Files\\Adobe";
export const THEME_KEY = "genp-auto-theme";
export const THEME_CHOICES = ["system", "light", "dark"];
export const systemDark = window.matchMedia ? window.matchMedia("(prefers-color-scheme: dark)") : null;
export const reducedMotionQuery = window.matchMedia
  ? window.matchMedia("(prefers-reduced-motion: reduce)")
  : null;
if (typeof document.startViewTransition === "function") {
  document.documentElement.classList.add("has-view-transitions");
}

export function prefersReducedMotion() {
  return Boolean(reducedMotionQuery && reducedMotionQuery.matches);
}

export const POPUP_TOOLS = {
  hosts: {
    title: "popups.hosts.title",
    lead: "popups.hosts.lead",
    points: ["popups.hosts.point1", "popups.hosts.point2", "popups.hosts.point3"],
    note: "popups.hosts.note",
    action: "popups.hosts.action",
    classicTab: "hosts",
  },
  wintrust: {
    title: "popups.wintrust.title",
    lead: "popups.wintrust.lead",
    points: ["popups.wintrust.point1", "popups.wintrust.point2", "popups.wintrust.point3"],
    note: "popups.wintrust.note",
    action: "popups.wintrust.action",
    classicTab: "wintrust",
  },
  proxy: {
    title: "popups.proxy.title",
    lead: "popups.proxy.lead",
    points: ["popups.proxy.point1", "popups.proxy.point2", "popups.proxy.point3"],
    note: "popups.proxy.note",
    action: "popups.proxy.action",
    classicTab: "proxy",
  },
  firewall: {
    title: "popups.firewall.title",
    lead: "popups.firewall.lead",
    points: ["popups.firewall.point1", "popups.firewall.point2", "popups.firewall.point3"],
    note: "popups.firewall.note",
    action: "popups.firewall.action",
    classicTab: "firewall",
  },
  ags: {
    title: "popups.ags.title",
    lead: "popups.ags.lead",
    points: ["popups.ags.point1", "popups.ags.point2", "popups.ags.point3"],
    note: "popups.ags.note",
    action: "popups.ags.action",
    classicTab: "ags",
  },
};

export const state = {
  boot: null,
  platform: "",
  engineFound: true,
  scan: null,
  scanAt: null,
  scanning: false,
  patching: false,
  patchTarget: null,
  patchResult: null,
  selectedApps: new Set(),
  scanError: null,
  screen: "home",
  theme: initialThemePreference(),
  uiLanguage: "en",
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
  installDir: DEFAULT_INSTALL_DIR,
  options: null,
  optionsLoaded: false,
  optionsLoading: false,
  optionsSaving: false,
  optionsError: null,
  scanFolder: null,
  scanFolderBusy: false,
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
  topaz: {
    loading: false,
    loaded: false,
    error: null,
    data: null,
    action: {
      running: false,
      starting: false,
      status: null,
      error: null,
      pollTimer: null,
      action: "",
      product: "",
      productName: "",
      model: "",
    },
  },
  plugins: {
    loading: false,
    loaded: false,
    error: null,
    data: null,
    host: null,
    action: {
      running: false,
      starting: false,
      status: null,
      error: null,
      pollTimer: null,
      action: "",
      suiteId: "",
      suiteName: "",
      id: "",
    },
  },
};
export const requestedScreen = new URLSearchParams(window.location.search).get("screen");
if (SCREENS.includes(requestedScreen)) {
  state.screen = requestedScreen;
}
export const requestedAutoInstall =
  DEMO && new URLSearchParams(window.location.search).get("autostart") === "1";

export function initialThemePreference() {
  const query = new URLSearchParams(window.location.search).get("theme");
  if (THEME_CHOICES.includes(query)) return query;
  try {
    const stored = localStorage.getItem(THEME_KEY);
    if (THEME_CHOICES.includes(stored)) return stored;
  } catch (error) {}
  return "system";
}

/* ------------------------------------------------------------------ */
/* State helpers                                                       */
/* ------------------------------------------------------------------ */

export function scanCounts(scan) {
  const counts = {
    total: 0,
    patched: 0,
    needed: 0,
    unknown: 0,
    unverified: 0,
    skipped: 0,
    notRequired: 0,
    unsupported: 0,
    other: 0,
    notVerified: 0,
    leftUnchanged: 0,
  };
  if (!scan || !Array.isArray(scan.files)) return counts;
  for (const file of scan.files) {
    counts.total += 1;
    const status = file.status;
    if (status === "Patched") counts.patched += 1;
    else if (NEEDS_PATCH.has(status)) counts.needed += 1;
    else if (NEEDS_CHECK.has(status)) counts.unknown += 1;
    else if (status === "Unverified") counts.unverified += 1;
    else if (status === "Skipped") counts.skipped += 1;
    else if (status === "Not required") counts.notRequired += 1;
    else if (status === "Unsupported") counts.unsupported += 1;
    else counts.other += 1;
  }
  counts.notVerified = counts.unknown + counts.unverified + counts.skipped + counts.unsupported;
  counts.leftUnchanged = counts.notVerified + counts.notRequired + counts.other;
  return counts;
}

export function friendlyGroupName(name) {
  const aliases = {
    "Desktop Common": "Creative Cloud",
    "Creative Cloud Experience": "Creative Cloud",
    "Adobe Desktop Common": "Creative Cloud",
  };
  return aliases[name] || name;
}

export function appGroups(scan) {
  const groups = new Map();
  if (!scan || !Array.isArray(scan.files)) return [];
  for (const file of scan.files) {
    const app = friendlyGroupName(file.app || "Adobe");
    let group = groups.get(app);
    if (!group) {
      group = {
        app,
        total: 0,
        patched: 0,
        needed: 0,
        unknown: 0,
        unverified: 0,
        skipped: 0,
        notRequired: 0,
        unsupported: 0,
        other: 0,
        actionable: 0,
        notVerified: 0,
      };
      groups.set(app, group);
    }
    group.total += 1;
    const status = file.status;
    if (status === "Patched") group.patched += 1;
    else if (NEEDS_PATCH.has(status)) group.needed += 1;
    else if (NEEDS_CHECK.has(status)) group.unknown += 1;
    else if (status === "Unverified") group.unverified += 1;
    else if (status === "Skipped") group.skipped += 1;
    else if (status === "Not required") group.notRequired += 1;
    else if (status === "Unsupported") group.unsupported += 1;
    else group.other += 1;
  }
  for (const group of groups.values()) {
    group.actionable = group.needed + group.unknown;
    group.notVerified = group.unknown + group.unverified + group.skipped + group.unsupported;
  }
  return [...groups.values()].sort((a, b) => a.app.localeCompare(b.app));
}

export function relativeTime(timestamp) {
  if (!timestamp) return t("home.scan.notChecked");
  const seconds = Math.max(0, Math.round((Date.now() - timestamp) / 1000));
  if (seconds < 10) return t("time.justNow");
  if (seconds < 60) return t("time.secondsAgo", { seconds });
  const minutes = Math.round(seconds / 60);
  if (minutes < 60) return t("time.minutesAgo", { minutes });
  return new Date(timestamp).toLocaleTimeString(getLanguage(), { hour: "2-digit", minute: "2-digit" });
}

export function appBadge(name) {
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

export const APP_ICON_RULES = [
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

export function appIcon(name) {
  const rule = APP_ICON_RULES.find((entry) => entry.pattern.test(name));
  if (rule) return rule;
  return { label: appBadge(name), background: "#283244", foreground: "#9FC7FF" };
}

export function patchableGroups(scan) {
  return appGroups(scan).filter((group) => group.actionable > 0);
}

export function selectedPatchGroups() {
  if (!state.scan) return [];
  return patchableGroups(state.scan).filter((group) => state.selectedApps.has(group.app));
}

export function pruneSelectedApps() {
  const valid = new Set(patchableGroups(state.scan).map((group) => group.app));
  for (const app of [...state.selectedApps]) {
    if (!valid.has(app)) state.selectedApps.delete(app);
  }
}

export function rawAppNamesForSelection(selection) {
  const raw = new Set();
  if (!state.scan || !Array.isArray(state.scan.files)) return [];
  for (const file of state.scan.files) {
    const app = file.app || "Adobe";
    if (selection.has(friendlyGroupName(app))) raw.add(app);
  }
  return [...raw];
}

export function mergeScanWithPatch(base, patch) {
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
    ok: counts.needed + counts.unknown === 0,
    message: patch.message || base.message,
  };
}

export function selectedApp() {
  if (!state.manifest) return null;
  return state.manifest.find((app) => app.sap === state.selectedSap) || null;
}

export function syncSelection() {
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
