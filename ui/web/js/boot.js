/* GenP-Auto UI - navigation, render orchestration and start-up. */

import { SCREENS, systemDark, state, requestedScreen, requestedAutoInstall, pruneSelectedApps, syncSelection, DEFAULT_INSTALL_DIR } from "./state.js";
import { applyTheme, renderBrand } from "./ui.js";
import { bindEvents } from "./events.js";
import { renderHelp } from "./screens/help.js";
import { renderSupport } from "./screens/support.js";
import { closePopupTool, renderPopupDetailNow } from "./screens/popups.js";
import { invoke } from "./api.js";
import { loadLogs, renderLogs } from "./screens/logs.js";
import { loadOptions, renderOptions } from "./screens/options.js";
import { renderHero, renderPatchResult, renderStats, renderAppToolbar, renderApps, renderScanMeta, startScan } from "./screens/home.js";
import { renderInstall, loadManifest, startInstall } from "./screens/install.js";
import { renderTopaz, loadTopazStatus } from "./screens/topaz.js";
import { renderPlugins, loadPluginsStatus } from "./screens/plugins.js";
import { renderUpdateState, checkForUpdates } from "./update.js";
import { applyDocumentLanguage, applyTranslations, normalizeLanguage, resolveUiLanguage, setLanguage, UI_LANGUAGE_KEY } from "./i18n/index.js";


function readStoredUiLanguage() {
  try {
    return localStorage.getItem(UI_LANGUAGE_KEY);
  } catch (error) {
    return null;
  }
}

export function initialUiLanguage() {
  try {
    const query = normalizeLanguage(new URLSearchParams(window.location.search).get("lang"));
    if (query) return query;
  } catch (error) {}
  return resolveUiLanguage(readStoredUiLanguage(), navigator.language || "");
}

export function applyUiLanguage(language) {
  const next = resolveUiLanguage(language, "");
  setLanguage(next);
  state.uiLanguage = next;
  try {
    localStorage.setItem(UI_LANGUAGE_KEY, next);
  } catch (error) {}
  applyDocumentLanguage();
  applyTranslations(document);
  // A busy button holds a translated busy label and a saved idle label. The
  // static pass above refreshed the visible text; refresh the saved idle
  // label too so finishing the action restores the new language.
  document.querySelectorAll("button[data-idle-label]").forEach((button) => {
    button.dataset.idleLabel = button.textContent.trim();
  });
  render();
  renderUpdateState();
  if (state.popupTool) renderPopupDetailNow();
  return next;
}


/* ------------------------------------------------------------------ */
/* Actions                                                             */
/* ------------------------------------------------------------------ */

/* Windows-only screens (pop-up fixes: hosts, WinTrust, proxy, firewall, AGS). */
const MAC_HIDDEN_SCREENS = ["popups"];

export function hiddenScreens() {
  return state.platform === "macos" ? MAC_HIDDEN_SCREENS : [];
}

export function setScreen(name) {
  if (hiddenScreens().includes(name)) name = "home";
  state.screen = name;
  if (name === "popups") closePopupTool();
  document.querySelectorAll(".screen").forEach((element) => {
    element.classList.toggle("active", element.id === `screen-${name}`);
  });
  document.querySelectorAll(".nav-item").forEach((element) => {
    element.classList.toggle("active", element.dataset.screen === name);
  });
  const main = document.querySelector(".main");
  if (main) main.scrollTop = 0;
  if (name === "install" && !state.manifest && !state.manifestLoading && !state.manifestError) {
    loadManifest();
  }
  if (name === "topaz" && !state.topaz.loaded && !state.topaz.loading && !state.topaz.error) {
    loadTopazStatus();
  }
  if (name === "plugins" && !state.plugins.loaded && !state.plugins.loading && !state.plugins.error) {
    loadPluginsStatus();
  }
  if (name === "options" && !state.optionsLoaded && !state.optionsLoading) {
    loadOptions();
  }
  if (name === "log") {
    loadLogs();
  }
  render();
}

export function render() {
  renderBrand();
  renderHelp();
  renderSupport();
  renderHero();
  renderPatchResult();
  renderStats();
  renderApps();
  renderAppToolbar();
  renderScanMeta();
  renderInstall();
  renderTopaz();
  renderPlugins();
  renderOptions();
  if (state.screen === "log") renderLogs();
}

export async function boot() {
  const language = initialUiLanguage();
  setLanguage(language);
  state.uiLanguage = language;
  applyDocumentLanguage();
  applyTranslations(document);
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
    state.platform = typeof data.platform === "string" ? data.platform : "";
    document.documentElement.dataset.platform = state.platform;
    state.engineFound = Boolean(data.engine_found);
    if (typeof data.install_dir === "string" && data.install_dir.trim()) {
      state.installDir = data.install_dir.trim();
    } else if (!state.installDir) {
      state.installDir = DEFAULT_INSTALL_DIR;
    }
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
    if (requestedScreen && SCREENS.includes(requestedScreen) && !hiddenScreens().includes(requestedScreen)) {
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
