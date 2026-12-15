/* Clara UI for GenP-Auto. Plain JS, no bundler required. */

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

const state = {
  boot: null,
  engineFound: true,
  scan: null,
  scanAt: null,
  scanning: false,
  patching: false,
  scanError: null,
  screen: "home",
  manifest: null,
  manifestLoading: false,
  manifestError: null,
  selectedSap: null,
  selectedVersion: null,
  selectedLang: null,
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
if (["home", "install", "more"].includes(requestedScreen)) {
  state.screen = requestedScreen;
}
const requestedAutoInstall =
  DEMO && new URLSearchParams(window.location.search).get("autostart") === "1";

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

let demoPatched = false;
let demoInstall = null;

const DEMO_APP_NAMES = {
  AEFT: "After Effects",
  PHSP: "Photoshop",
  PPRO: "Premiere Pro",
  AME: "Media Encoder",
  ILST: "Illustrator",
  IDSN: "InDesign",
  AUDT: "Audition",
};

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function demoScan(patched) {
  const files = DEMO_BASE_FILES.map(([app, file, status]) => ({
    app,
    path: `C:\\Program Files\\Adobe\\${app}\\Support Files\\${file}`,
    status: patched ? "Patched" : status,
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
      engine_path: "demo-mode",
      cache_dir: "demo-cache",
      cached_scan: null,
      scan_mtime: null,
      system_language: "de_DE",
    };
  }
  if (cmd === "run_scan") {
    await sleep(1400);
    return demoScan(demoPatched);
  }
  if (cmd === "run_patch") {
    await sleep(1700);
    demoPatched = true;
    const result = demoScan(true);
    result.ok = true;
    result.message = "Done. 5 file(s) patched; all found files are up to date.";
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
    };
    return true;
  }
  if (cmd === "install_status") {
    if (!demoInstall) return null;
    const t = (Date.now() - demoInstall.started) / 1000;
    const appName = DEMO_APP_NAMES[demoInstall.sap] || "Adobe app";
    const label = `${appName} ${demoInstall.version}`;
    if (t < 1.1) {
      return { done: false, ok: false, phase: "PREPARE", message: "Preparing installation…", detail: "Starting the GenP engine…" };
    }
    if (t < 2.4) {
      return { done: false, ok: false, phase: "DOWNLOAD", message: `Downloading ${label}…`, detail: "Downloading Adobe packages..." };
    }
    if (t < 3.4) {
      return { done: false, ok: false, phase: "INSTALLER DATA", message: "Completing the installer…", detail: "Fetching Adobe application data and the installer set." };
    }
    if (t < 5.0) {
      return { done: false, ok: false, phase: "INSTALL", message: `Installing ${label}…`, detail: "Adobe's installer is running silently." };
    }
    if (t < 6.0) {
      return { done: false, ok: false, phase: "MIGRATE", message: "Keeping your plugins and presets…", detail: "Migrating supported third-party files." };
    }
    if (t < 7.2) {
      return { done: false, ok: false, phase: "PATCH", message: "Patching Adobe files…", detail: "Applying verified patches." };
    }
    demoPatched = true;
    return {
      done: true,
      ok: true,
      phase: "DONE",
      message: `Done. ${label} is installed and patched.`,
      detail: "Everything is ready.",
    };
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
  element.textContent = message;
  element.classList.toggle("error", isError);
  element.classList.add("show");
  clearTimeout(toast.timer);
  toast.timer = setTimeout(() => element.classList.remove("show"), 4200);
}

/* ------------------------------------------------------------------ */
/* Actions                                                             */
/* ------------------------------------------------------------------ */

function setScreen(name) {
  state.screen = name;
  document.querySelectorAll(".screen").forEach((element) => {
    element.classList.toggle("active", element.id === `screen-${name}`);
  });
  document.querySelectorAll(".nav-item").forEach((element) => {
    element.classList.toggle("active", element.dataset.screen === name);
  });
  if (name === "install" && !state.manifest && !state.manifestLoading && !state.manifestError) {
    loadManifest();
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
  } catch (error) {
    if (!silent || !state.scan) state.scanError = String(error);
    if (!silent) toast(`Check failed: ${error}`, true);
  } finally {
    state.scanning = false;
    render();
  }
}

async function startPatch() {
  if (state.scanning || state.patching) return;
  state.patching = true;
  state.scanError = null;
  render();
  try {
    const scan = await invoke("run_patch");
    state.scan = scan;
    state.scanAt = Date.now();
    if (!scan.ok) toast(scan.message || "Some files still need patching.", true);
  } catch (error) {
    state.scanError = String(error);
    toast(`Patch failed: ${error}`, true);
  } finally {
    state.patching = false;
    render();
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

/* ------------------------------------------------------------------ */
/* Rendering                                                           */
/* ------------------------------------------------------------------ */

function renderEngine() {
  const status = $("engineStatus");
  const text = $("engineStatusText");
  status.classList.toggle("ready", state.engineFound);
  status.classList.toggle("missing", !state.engineFound);
  text.textContent = state.engineFound ? "Engine ready" : "Engine missing";

  if (!state.boot) {
    $("engineInfo").textContent = "Starting…";
    $("cacheInfo").textContent = "";
    return;
  }
  $("engineInfo").textContent = state.engineFound
    ? `Engine: ${state.boot.engine_path}`
    : "Engine not found. Put GenP-Auto.exe next to the app, in src-tauri/engine, or set GENP_ENGINE.";
  $("cacheInfo").textContent = `Cache: ${state.boot.cache_dir}`;
}

function heroAction(label, action, primary = false) {
  return { label, action, primary };
}

function renderHero() {
  const hero = $("hero");
  const icon = $("heroIcon");
  const title = $("heroTitle");
  const detail = $("heroDetail");
  const actions = $("heroActions");
  let view;

  if (!state.engineFound) {
    view = {
      state: "error",
      icon: "×",
      title: "Engine not found",
      detail: "Put GenP-Auto.exe next to Clara or set the GENP_ENGINE environment variable.",
      actions: [],
    };
  } else if (state.patching) {
    view = {
      state: "active",
      icon: '<span class="spinner"></span>',
      title: "Patching…",
      detail: "Applying patches to every unpatched Adobe file.",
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
      const names = needing.map((group) => group.app).join(", ");
      view = {
        state: "warning",
        icon: "!",
        title: `${counts.needed} file${counts.needed === 1 ? "" : "s"} need patching`,
        detail: `${names} — not patched yet.`,
        actions: [heroAction("Patch now", "patch", true)],
      };
    } else {
      view = {
        state: "success",
        icon: "✓",
        title: "All set — everything is patched",
        detail: `Last checked ${relativeTime(state.scanAt)}.`,
        actions: [heroAction("Check again", "check", false)],
      };
    }
  }

  hero.dataset.state = view.state;
  icon.innerHTML = view.icon;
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

function renderApps() {
  const grid = $("appGrid");
  const empty = $("homeEmpty");
  grid.innerHTML = "";

  if (!state.scan) {
    empty.hidden = !state.engineFound;
    if (state.engineFound) {
      empty.hidden = false;
      empty.innerHTML = '<span class="spinner" aria-hidden="true"></span>';
      empty.appendChild(document.createTextNode(" Checking installed Adobe apps…"));
    }
    return;
  }

  const groups = appGroups(state.scan);
  const scanning = state.scanning;
  empty.hidden = groups.length > 0 || scanning;
  if (groups.length === 0) {
    empty.textContent = scanning ? "Checking installed Adobe apps…" : "No Adobe apps were found.";
    return;
  }

  for (const group of groups) {
    const card = document.createElement("article");
    card.className = "app-card";

    const badge = document.createElement("div");
    badge.className = "app-badge";
    badge.textContent = appBadge(group.app);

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
    copy.append(name, detail);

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

    card.append(badge, copy, chip);
    grid.appendChild(card);
  }
}

function renderScanMeta() {
  const meta = $("scanMeta");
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
  if (!showProgress) return;

  const done = Boolean(status && status.done);
  const ok = Boolean(status && status.ok);
  const title = $("installProgressTitle");
  const spinner = $("installSpinner");
  const message = $("installMessage");
  const detail = $("installDetail");
  const homeButton = $("installHomeBtn");
  const againButton = $("installAgainBtn");

  if (done) {
    title.textContent = ok ? "Done" : "Not finished";
  } else {
    title.textContent = `Installing ${`${state.install.appName || "Adobe app"} ${state.install.version || ""}`.trim()}`;
  }
  spinner.hidden = done;
  message.textContent = (status && status.message) || (state.install.starting ? "Starting…" : "Preparing…");
  detail.textContent = (status && status.detail) || "";
  homeButton.hidden = !done;
  againButton.hidden = !done;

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
}

function renderInstall() {
  renderInstallForm();
  renderInstallProgress();
}

function render() {
  renderEngine();
  renderHero();
  renderApps();
  renderScanMeta();
  renderInstall();
}

/* ------------------------------------------------------------------ */
/* Wiring                                                              */
/* ------------------------------------------------------------------ */

function bindEvents() {
  document.querySelectorAll(".nav-item").forEach((button) => {
    button.addEventListener("click", () => setScreen(button.dataset.screen));
  });
  $("homeCheckBtn").addEventListener("click", () => startScan(false));
  $("moreCheckBtn").addEventListener("click", () => {
    setScreen("home");
    startScan(false);
  });
  $("heroActions").addEventListener("click", (event) => {
    const button = event.target.closest("button[data-action]");
    if (!button) return;
    if (button.dataset.action === "patch") startPatch();
    else if (button.dataset.action === "install") setScreen("install");
    else if (button.dataset.action === "check") startScan(false);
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
  $("moreClassicBtn").addEventListener("click", async () => {
    try {
      await invoke("open_classic");
      toast("Classic GenP-Auto window opened.");
    } catch (error) {
      toast(String(error), true);
    }
  });
  $("moreDownloadsBtn").addEventListener("click", async () => {
    try {
      await invoke("open_downloads");
    } catch (error) {
      toast(String(error), true);
    }
  });
}

async function boot() {
  bindEvents();
  render();
  try {
    const data = await invoke("bootstrap");
    state.boot = data;
    state.engineFound = Boolean(data.engine_found);
    if (data.cached_scan) {
      state.scan = data.cached_scan;
      state.scanAt = data.scan_mtime || null;
    }
    if (data.system_language) state.selectedLang = data.system_language;
    syncSelection();
    render();
    if (state.engineFound) {
      startScan(Boolean(state.scan));
    }
    if (requestedScreen && ["home", "install", "more"].includes(requestedScreen)) {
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
