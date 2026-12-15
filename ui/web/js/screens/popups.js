/* GenP-Auto UI - Pop-up fixes screen (Hosts, WinTrust, Proxy, Firewall, AGS). */

import { $, toast, makeSpinner, makeLoading, setButtonLoading, makeNode, makePopupActionButton } from "../ui.js";
import { invoke } from "../api.js";
import { prefersReducedMotion, POPUP_TOOLS, state } from "../state.js";


export function makeAdvancedWrapper() {
  const section = makeNode("section", "fix-advanced");
  section.id = "popupAdvanced";
  section.appendChild(makeNode("h3", "fix-advanced-title", "Advanced"));
  return section;
}

export function makeAdvancedBlock(title, note = "") {
  const block = makeNode("section", "fix-advanced-block");
  block.appendChild(makeNode("h4", "", title));
  if (note) block.appendChild(makeNode("p", "fix-advanced-note", note));
  return block;
}

export function makeToggleList(id, entries, locked, options = {}) {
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

export function appendAppPicker(advanced, options) {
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

export function renderHostsAdvanced(status, locked) {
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

export function renderWintrustAdvanced(status, catalog, locked, catalogLocked) {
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

export function renderProxyAdvanced(status, catalog, locked, catalogLocked) {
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

export function renderFirewallAdvanced(catalog, catalogLocked) {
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

export function renderPopupAdvanced(key, status, catalog, locked, catalogLocked) {
  if (key === "hosts") return renderHostsAdvanced(status, locked);
  if (key === "wintrust") return renderWintrustAdvanced(status, catalog, locked, catalogLocked);
  if (key === "proxy") return renderProxyAdvanced(status, catalog, locked, catalogLocked);
  if (key === "firewall") return renderFirewallAdvanced(catalog, catalogLocked);
  return null;
}

export function popupActionArgs(actionId, button) {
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

export function popupNeedsCatalog(key) {
  return key === "wintrust" || key === "proxy" || key === "firewall";
}

export function popupActionsFor(key, status) {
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

export function popupStatusChips(key, status) {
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

export async function loadPopupStatus() {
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

export async function loadPopupCatalog() {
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

export async function loadProxyLog() {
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

export function setProxyModeUI(mode) {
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

export async function chooseWinTrustPath(startPath = "") {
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

export async function runPopupAction(actionId, label, args = [], busyLabel = "") {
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

export let popupRenderSignature = "";
export let popupViewTransition = null;

export function popupRenderFingerprint() {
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

export function renderPopupDetail() {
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

export function applyPopupActionBusy() {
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

export function renderPopupDetailNow() {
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

export function openPopupTool(key) {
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

export function closePopupTool() {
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
