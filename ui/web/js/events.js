/* GenP-Auto UI - central DOM event wiring. */

import { $, applyTheme, toast, openClassic } from "./ui.js";
import { POPUP_TOOLS, state, patchableGroups, selectedApp } from "./state.js";
import { invoke } from "./api.js";
import { loadLogs } from "./screens/logs.js";
import { loadManifest, startInstall, resetInstallState, chooseInstallDir } from "./screens/install.js";
import { loadTopazStatus, startTopazAction, chooseTopazInstaller } from "./screens/topaz.js";
import { loadPluginsStatus, startPluginAction, selectPluginHost } from "./screens/plugins.js";
import { popupActionArgs, popupNeedsCatalog, loadPopupStatus, loadPopupCatalog, loadProxyLog, setProxyModeUI, chooseWinTrustPath, runPopupAction, openPopupTool, closePopupTool } from "./screens/popups.js";
import { renderSelectionState, setAppSelected, startScan, startPatch } from "./screens/home.js";
import { renderUpdateState, checkForUpdates } from "./update.js";
import { saveOptions, chooseScanFolder, resetScanFolder } from "./screens/options.js";
import { applyUiLanguage, setScreen, render } from "./boot.js";
import { t } from "./i18n/index.js";


/* ------------------------------------------------------------------ */
/* Wiring                                                              */
/* ------------------------------------------------------------------ */

export function bindEvents() {
  document.querySelectorAll(".nav-item").forEach((button) => {
    button.addEventListener("click", () => setScreen(button.dataset.screen));
  });
  $("homeCheckBtn").addEventListener("click", () => startScan(false));
  $("patchResultLogBtn").addEventListener("click", () => openClassic("log"));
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
  $("installDirInput").addEventListener("input", (event) => {
    state.installDir = event.target.value;
    if (state.install.error) {
      state.install.error = null;
      render();
    }
  });
  $("installDirBrowseBtn").addEventListener("click", chooseInstallDir);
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
  const topazRefreshBtn = $("topazRefreshBtn");
  if (topazRefreshBtn) topazRefreshBtn.addEventListener("click", () => loadTopazStatus(true));
  const topazGrid = $("topazGrid");
  if (topazGrid) {
    topazGrid.addEventListener("click", (event) => {
      const target = event.target;
      if (!(target instanceof Element)) return;
      const button = target.closest("button[data-topaz-action]");
      if (!button || button.disabled) return;
      const action = button.dataset.topazAction;
      const product = button.dataset.product;
      if (!action || !product) return;
      if (action === "install") chooseTopazInstaller(product);
      else if (action === "download-install") {
        startTopazAction(action, product, null, button.dataset.topazDownload || null);
      } else startTopazAction(action, product);
    });
  }
  const topazModelList = $("topazModelList");
  if (topazModelList) {
    topazModelList.addEventListener("click", (event) => {
      const target = event.target;
      if (!(target instanceof Element)) return;
      const button = target.closest("button[data-topaz-model]");
      if (!button || button.disabled) return;
      const product = button.dataset.product;
      const model = button.dataset.topazModel;
      if (!product || !model) return;
      startTopazAction("download-model", product, null, null, model);
    });
  }
  const pluginsRefreshBtn = $("pluginsRefreshBtn");
  if (pluginsRefreshBtn) pluginsRefreshBtn.addEventListener("click", () => loadPluginsStatus(true));
  const pluginsHosts = $("pluginsHosts");
  if (pluginsHosts) {
    pluginsHosts.addEventListener("click", (event) => {
      const target = event.target;
      if (!(target instanceof Element)) return;
      const chip = target.closest("button[data-plugin-host]");
      if (!chip) return;
      selectPluginHost(chip.dataset.pluginHost);
    });
  }
  const pluginsGrid = $("pluginsGrid");
  if (pluginsGrid) {
    pluginsGrid.addEventListener("click", (event) => {
      const target = event.target;
      if (!(target instanceof Element)) return;
      const button = target.closest("button[data-plugins-action]");
      if (!button || button.disabled) return;
      const action = button.dataset.pluginsAction;
      const suiteId = button.dataset.suite;
      const id = button.dataset.pluginId || suiteId;
      if (!action || !suiteId) return;
      startPluginAction(action, suiteId, id);
    });
  }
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
  const languageSelect = $("uiLanguageSelect");
  if (languageSelect) {
    languageSelect.addEventListener("change", () => applyUiLanguage(languageSelect.value));
  }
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
      toast(t("popups.selectAppFirst"), true);
      return;
    }
    if (actionId === "proxy-set-targeting" && args[0] === "Target" && !args[1]) {
      toast(t("popups.proxyTargetRange"), true);
      return;
    }
    const busyLabel = actionId === "hosts-edit" ? t("popups.editHostsNotepad") : "";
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
      toast(t("popups.maxApps", { max }), true);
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
  const scanFolderPick = $("macScanFolderPick");
  if (scanFolderPick) scanFolderPick.addEventListener("click", () => chooseScanFolder());
  const scanFolderReset = $("macScanFolderReset");
  if (scanFolderReset) scanFolderReset.addEventListener("click", () => resetScanFolder());
  $("classicBtn").addEventListener("click", () => openClassic(null));
  $("logRefreshBtn").addEventListener("click", () => loadLogs());
  $("logClassicBtn").addEventListener("click", () => openClassic("log"));
  $("installRetryBtn").addEventListener("click", () => startInstall());
  $("installClassicBtn").addEventListener("click", () => openClassic("downloads"));
  $("helpCheckUpdateBtn").addEventListener("click", () => checkForUpdates(true));
  $("helpOpenSupportBtn").addEventListener("click", () => setScreen("support"));
  $("updateDismissBtn").addEventListener("click", () => {
    state.update.dismissed = true;
    renderUpdateState();
  });
  $("updateOpenBtn").addEventListener("click", async () => {
    if (!state.update.url) return;
    try {
      await invoke("open_external", { url: state.update.url });
    } catch (error) {
      toast(t("update.openPageFailed", { error }), true);
    }
  });
  document.querySelectorAll("[data-external-url]").forEach((button) => {
    button.addEventListener("click", async () => {
      try {
        await invoke("open_external", { url: button.dataset.externalUrl });
      } catch (error) {
        toast(t("help.openLinkFailed", { error }), true);
      }
    });
  });
}
