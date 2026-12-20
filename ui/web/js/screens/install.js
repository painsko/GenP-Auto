/* GenP-Auto UI - Install screen (manifest, form, wizard, progress, polling). */

import { $, toast } from "../ui.js";
import { LANGUAGES, STEP_NAMES, PHASE_INDEX, state, selectedApp, syncSelection } from "../state.js";
import { invoke } from "../api.js";
import { render } from "../boot.js";
import { startScan } from "./home.js";
import { t } from "../i18n/index.js";


export async function loadManifest() {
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

export function stopPolling() {
  if (state.install.pollTimer) {
    clearInterval(state.install.pollTimer);
    state.install.pollTimer = null;
  }
}

export async function pollInstall() {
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
          toast(status.message || t("install.toast.notFinished"), true);
        }
        return;
      }
      render();
    }
  } catch (error) {
    state.install.error = String(error);
  }
}

export function startPolling() {
  stopPolling();
  state.install.pollTimer = setInterval(pollInstall, 600);
  pollInstall();
}

export async function startInstall() {
  if (state.install.running || state.install.starting) return;
  const app = selectedApp();
  if (!app || !state.selectedVersion || !state.selectedLang) return;
  const installDir = String(state.installDir || "").trim();
  if (!installDir) {
    state.install.error = t("install.locationRequired");
    render();
    return;
  }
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
      installDir,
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
    toast(t("install.toast.startFailed", { error }), true);
  }
}

export async function chooseInstallDir() {
  try {
    const folder = await invoke("pick_folder", {
      title: t("install.pickLocationTitle"),
      start: state.installDir || "",
    });
    if (folder) {
      state.installDir = String(folder);
      state.install.error = null;
      render();
    }
  } catch (error) {
    toast(t("popups.folderPickerFailed", { error }), true);
  }
}

export function resetInstallState() {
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

export function fillSelect(select, entries, selected) {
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

export function renderInstallForm() {
  const appSelect = $("appSelect");
  const versionSelect = $("versionSelect");
  const langSelect = $("langSelect");
  const startButton = $("installStartBtn");
  const error = $("installError");
  const retry = $("manifestRetryBtn");
  const loading = $("manifestLoading");
  const form = $("installFormCard");
  const installDirInput = $("installDirInput");
  const installDirBrowse = $("installDirBrowseBtn");
  if (installDirInput) installDirInput.value = state.installDir || "";
  if (form) form.setAttribute("aria-busy", state.manifestLoading ? "true" : "false");
  if (loading) loading.hidden = !state.manifestLoading;

  if (state.manifestLoading) {
    fillSelect(appSelect, [["", t("install.loadingApps")]], "");
    appSelect.disabled = true;
    versionSelect.disabled = true;
    versionSelect.innerHTML = "";
    startButton.disabled = true;
    error.hidden = true;
    retry.hidden = true;
  } else if (state.manifestError) {
    fillSelect(appSelect, [["", t("install.couldNotLoadApps")]], "");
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
    fillSelect(appSelect, [["", t("install.openInstallToLoad")]], "");
    appSelect.disabled = true;
    versionSelect.disabled = true;
    startButton.disabled = true;
    error.hidden = true;
    retry.hidden = true;
  }

  fillSelect(
    langSelect,
    LANGUAGES.map(([code, labelKey]) => [code, t(labelKey)]),
    state.selectedLang
  );
  if (state.install.error && !state.install.running && !state.install.starting) {
    error.hidden = false;
    error.textContent = state.install.error;
  }
  if (state.install.running || state.install.starting || (state.install.status && state.install.status.done)) {
    appSelect.disabled = true;
    versionSelect.disabled = true;
    langSelect.disabled = true;
    if (installDirInput) installDirInput.disabled = true;
    if (installDirBrowse) installDirBrowse.disabled = true;
    startButton.disabled = true;
  } else {
    langSelect.disabled = false;
    if (installDirInput) installDirInput.disabled = false;
    if (installDirBrowse) installDirBrowse.disabled = false;
  }
}

export function renderInstallWizard(stage) {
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

export function renderInstallProgress() {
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
    eyebrow.textContent = ok ? t("install.setupComplete") : t("install.setupStopped");
    title.textContent = ok ? t("install.done") : t("install.notFinished");
  } else {
    eyebrow.textContent = t("install.setup");
    const subject = `${state.install.appName || t("install.adobeApp")} ${state.install.version || ""}`.trim();
    title.textContent = t("install.installing", { app: subject });
  }
  spinner.hidden = done;
  statusGlyph.hidden = !done;
  statusGlyph.textContent = ok ? "✓" : "!";
  statusGlyph.className = `status-glyph ${ok ? "success" : "error"}`;
  statusIcon.dataset.state = done ? (ok ? "success" : "error") : "running";
  message.textContent =
    (status && status.message) ||
    (state.install.starting ? t("install.starting") : t("install.preparing"));
  detail.textContent =
    (status && status.detail) || (state.install.starting ? t("install.waitingForEngine") : "");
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
    step.textContent = t(STEP_NAMES[index]);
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

export function renderInstall() {
  renderInstallForm();
  renderInstallProgress();
}
