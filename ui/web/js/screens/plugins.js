/* GenP-Auto UI - Plugins screen: Maxon / Red Giant suites by host. */

import { $, setButtonLoading, toast } from "../ui.js";
import { state } from "../state.js";
import { invoke } from "../api.js";
import { render } from "../boot.js";
import { t } from "../i18n/index.js";

const ACTION_TITLES = {
  download: "plugins.actionTitle.download",
  install: "plugins.actionTitle.install",
  patch: "plugins.actionTitle.patch",
  restore: "plugins.actionTitle.restore",
};

function el(tag, className = "", text = null) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (text !== null) element.textContent = text;
  return element;
}

function pluginData() {
  return state.plugins.data && typeof state.plugins.data === "object" ? state.plugins.data : null;
}

function pluginHosts() {
  const data = pluginData();
  return data && Array.isArray(data.hosts) ? data.hosts : [];
}

function pluginSuites() {
  const data = pluginData();
  return data && Array.isArray(data.suites) ? data.suites : [];
}

function pluginHost(hostId) {
  return pluginHosts().find((host) => host.id === hostId) || null;
}

function pluginSuite(suiteId) {
  return pluginSuites().find((suite) => suite.id === suiteId) || null;
}

function selectedHostId() {
  const hosts = pluginHosts();
  if (hosts.length === 0) return null;
  if (state.plugins.host && hosts.some((host) => host.id === state.plugins.host)) {
    return state.plugins.host;
  }
  return hosts[0].id;
}

function actionBusy() {
  return Boolean(state.plugins.action.running || state.plugins.action.starting);
}

function formatSize(bytes) {
  const value = Number(bytes);
  if (!Number.isFinite(value) || value <= 0) return "";
  if (value >= 1024 * 1024 * 1024) return `${(value / (1024 * 1024 * 1024)).toFixed(2)} GB`;
  if (value >= 1024 * 1024) return `${(value / (1024 * 1024)).toFixed(1)} MB`;
  if (value >= 1024) return `${Math.round(value / 1024)} KB`;
  return `${value} B`;
}

function hostNames(ids) {
  return (Array.isArray(ids) ? ids : [])
    .map((id) => pluginHost(id))
    .filter(Boolean)
    .map((host) => host.name);
}

function patchSummary(suite) {
  const patch = suite.patch || {};
  if (suite.planned) {
    return {
      label: t("plugins.state.planned"),
      tone: "info",
      detail: suite.note || t("plugins.planned.detail"),
    };
  }
  if (!suite.installed) {
    return { label: t("plugins.notInstalled"), tone: "neutral", detail: t("plugins.patch.installFirst") };
  }
  if (patch.state === "Patched") {
    return { label: t("plugins.state.installedPatched"), tone: "ok", detail: t("plugins.patch.applied") };
  }
  if (patch.state === "Modified") {
    return { label: t("plugins.state.modified"), tone: "warn", detail: t("plugins.patch.modified") };
  }
  if (patch.state === "Untracked" || patch.state === "Untracked version") {
    return { label: t("plugins.state.untracked"), tone: "warn", detail: t("plugins.patch.untracked") };
  }
  if (!suite.patch_profile) {
    return { label: t("plugins.state.noPatch"), tone: "warn", detail: t("plugins.patch.noProfile") };
  }
  return { label: t("plugins.state.notPatched"), tone: "info", detail: t("plugins.patch.notPatched") };
}

function suiteRunningHost(suite) {
  const ids = Array.isArray(suite.hosts) ? suite.hosts : [];
  for (const id of ids) {
    const host = pluginHost(id);
    if (host && host.running) return host.name;
  }
  return null;
}

function makePluginButton(action, suite, id, label, className, disabled, title) {
  const button = el("button", className, label);
  button.type = "button";
  button.dataset.pluginsAction = action;
  button.dataset.suite = suite.id;
  button.dataset.pluginId = id;
  button.disabled = disabled;
  if (title) button.title = title;
  return button;
}

function buildSuiteCard(suite) {
  const planned = Boolean(suite.planned);
  const card = el("article", `topaz-card plugin-card${planned ? " is-planned" : ""}`);
  card.dataset.suite = suite.id;
  if (planned) card.dataset.planned = "true";
  const hostId = selectedHostId();
  const missingRequirement = planned || suite.required
    ? null
    : pluginSuites().find(
        (other) => !other.planned && other.required && (other.hosts || []).includes(hostId) && !other.installed,
      ) || null;

  const head = el("div", "topaz-card-head");
  const mark = el("span", "topaz-mark plugin-mark", suite.name.slice(0, 2).toUpperCase());
  mark.setAttribute("aria-hidden", "true");
  const copy = el("div", "topaz-card-copy");
  copy.append(el("h4", "", suite.name));
  if (suite.installed) {
    const version = suite.installed_version || suite.version;
    if (version) copy.append(el("p", "meta", t("plugins.version", { version })));
  }
  const vendorLine = [suite.vendor, suite.version ? t("plugins.catalogueVersion", { version: suite.version }) : ""]
    .filter(Boolean)
    .join(" · ");
  if (vendorLine) copy.append(el("p", "meta", vendorLine));
  const patch = suite.patch || {};
  const summary = patchSummary(suite);
  const chips = el("div", "plugin-card-chips");
  if (suite.required) chips.append(el("span", "topaz-chip plugin-required-chip", t("plugins.required")));
  const statusChip = el("span", `topaz-chip plugin-status-chip is-${summary.tone}`, summary.label);
  statusChip.title = summary.detail || summary.label;
  chips.append(statusChip);
  head.append(mark, copy, chips);
  card.append(head);

  if (suite.required) card.append(el("p", "meta plugin-required-line", t("plugins.requiredNote")));
  if (missingRequirement) {
    card.append(
      el("p", "meta plugin-required-line", t("plugins.requiresSuite", { name: missingRequirement.name })),
    );
  }
  if (planned && suite.note) {
    card.append(el("p", "meta plugin-planned-line", t("plugins.plannedNote", { note: suite.note })));
  }
  if (suite.includes) card.append(el("p", "meta plugin-includes-line", t("plugins.includes", { items: suite.includes })));

  const hostsLine = hostNames(suite.hosts);
  if (hostsLine.length > 0) card.append(el("p", "meta", t("plugins.hostList", { hosts: hostsLine.join(", ") })));

  if (suite.installed && suite.install_path) {
    const pathLine = el("p", "meta topaz-path", suite.install_path);
    pathLine.title = suite.install_path;
    card.append(pathLine);
  }

  const installer = suite.installer || {};
  const size = formatSize(installer.size);
  if (size) {
    card.append(
      el(
        "p",
        "meta",
        suite.downloaded
          ? t("plugins.downloadedMeta", { size })
          : t("plugins.notDownloadedMeta", { size }),
      ),
    );
  }

  const busy = actionBusy();
  const runningHost = suiteRunningHost(suite);
  const profile = suite.patch_profile || "";
  const patched = patch.state === "Patched";
  const isMac = state.platform === "macos";
  const macNeedsPackage = isMac && !suite.installed;
  const actions = el("div", "topaz-card-actions");

  // One combined Install action: download (if needed), install, then patch
  // automatically. An already installed suite is patched in place. On macOS
  // there is no installer download: uninstalled suites wait for the official
  // package and installed suites only apply the plugin patch.
  let installTitle = suite.installed
    ? t("plugins.action.installInPlaceTitle")
    : t("plugins.action.installTitle");
  if (planned) installTitle = t("plugins.action.plannedTitle");
  else if (macNeedsPackage) installTitle = t("plugins.action.installMacPackageFirstTitle");
  else if (!profile) installTitle = t("plugins.action.noProfileTitle");
  else if (patched) installTitle = t("plugins.action.patchedTitle");
  else if (runningHost) installTitle = t("plugins.action.runningHostTitle", { host: runningHost });
  else if (missingRequirement) installTitle = t("plugins.requiresSuite", { name: missingRequirement.name });
  else if (isMac) installTitle = t("plugins.action.applyPatchMacTitle");
  const installLabel = planned
    ? t("plugins.action.planned")
    : isMac && suite.installed
      ? t("plugins.action.applyPatch")
      : t("plugins.action.install");
  actions.append(
    makePluginButton(
      "install",
      suite,
      suite.id,
      installLabel,
      "primary small",
      busy || planned || macNeedsPackage || !profile || patched || Boolean(runningHost) || Boolean(missingRequirement),
      installTitle,
    ),
  );

  const canRestore = patch.state === "Patched" || patch.state === "Modified";
  actions.append(
    makePluginButton(
      "restore",
      suite,
      profile,
      t("plugins.action.restoreOriginal"),
      "secondary small",
      busy || planned || !profile || !canRestore,
      planned ? t("plugins.action.plannedTitle") : canRestore ? "" : t("plugins.action.noPatchAppliedTitle"),
    ),
  );
  card.append(actions);
  return card;
}

function renderHostChips() {
  const container = $("pluginsHosts");
  if (!container) return;
  const hosts = pluginHosts();
  const active = selectedHostId();
  container.replaceChildren();
  container.hidden = hosts.length === 0;
  const suites = pluginSuites();
  for (const host of hosts) {
    const isActive = host.id === active;
    const chip = el("button", `plugin-host-chip${isActive ? " is-active" : ""}`);
    chip.type = "button";
    chip.dataset.pluginHost = host.id;
    chip.setAttribute("role", "tab");
    chip.setAttribute("aria-selected", isActive ? "true" : "false");
    chip.setAttribute("aria-controls", "pluginsGrid");
    const count = suites.filter((suite) =>
      (Array.isArray(suite.hosts) ? suite.hosts : []).includes(host.id),
    ).length;
    if (count > 0 || host.running) {
      const parts = [host.name];
      if (count > 0) parts.push(t("plugins.hostSuitesCount", { count }));
      if (host.running) parts.push(t("plugins.hostRunningTag"));
      chip.setAttribute("aria-label", parts.join(", "));
    }
    chip.append(document.createTextNode(host.name));
    if (count > 0) {
      const countTag = el("span", "plugin-host-count", String(count));
      countTag.setAttribute("aria-hidden", "true");
      chip.append(countTag);
    }
    if (host.running) {
      const dot = el("span", "plugin-host-dot");
      dot.title = t("plugins.hostRunningTag");
      chip.append(dot);
      chip.append(el("span", "plugin-host-running", t("plugins.hostRunningTag")));
    }
    container.append(chip);
  }
}

function renderHostNote() {
  const note = $("pluginsHostNote");
  if (!note) return;
  const data = pluginData();
  const running = [];
  for (const host of pluginHosts()) {
    if (host.running && !running.includes(host.name)) running.push(host.name);
  }
  if (running.length === 0) {
    note.hidden = true;
    note.textContent = "";
    return;
  }
  note.hidden = false;
  note.textContent =
    state.platform === "macos"
      ? t("plugins.runningHostsNoteMac", { names: running.join(", ") })
      : t("plugins.runningHostsNote", { names: running.join(", ") });
}

function renderActionCard() {
  const card = $("pluginsAction");
  if (!card) return;
  const action = state.plugins.action;
  const status = action.status;
  const done = Boolean(status && status.done);
  const show = Boolean(action.starting || action.running || action.error || (status && status.done));
  card.hidden = !show;
  if (!show) return;
  const actionKey = ACTION_TITLES[action.action] || "plugins.actionTitle.generic";
  const baseTitle =
    state.platform === "macos" && (action.action === "install" || action.action === "patch")
      ? t("plugins.actionTitle.patch")
      : t(actionKey);
  const title = $("pluginsActionTitle");
  const message = $("pluginsActionMessage");
  const detail = $("pluginsActionDetail");
  const spinner = $("pluginsActionSpinner");
  const glyph = $("pluginsActionGlyph");
  title.textContent = action.suiteName
    ? t("plugins.actionTitleWithSuite", { title: baseTitle, suite: action.suiteName })
    : baseTitle;
  message.textContent =
    action.error ||
    (status && status.message) ||
    (action.starting ? t("plugins.starting") : t("plugins.working"));
  detail.textContent = (status && status.detail) || "";
  const failed = Boolean(action.error) || (done && status && status.ok === false);
  const running = !done && !action.error;
  spinner.hidden = !running;
  glyph.hidden = running;
  glyph.textContent = failed ? "!" : "✓";
  glyph.className = `status-glyph ${failed ? "error" : "success"}`;
  card.dataset.state = failed ? "error" : running ? "working" : "success";
  card.setAttribute("aria-busy", running ? "true" : "false");
}

export function renderPlugins() {
  renderActionCard();
  const macNote = $("pluginsMacNote");
  if (macNote) macNote.hidden = state.platform !== "macos";
  const refresh = $("pluginsRefreshBtn");
  if (refresh) {
    setButtonLoading(
      refresh,
      state.plugins.loading,
      state.plugins.loaded ? t("common.refreshing") : t("common.loading"),
    );
    if (!state.plugins.loading) refresh.disabled = false;
  }
  renderHostChips();
  renderHostNote();
  const meta = $("pluginsMeta");
  const grid = $("pluginsGrid");
  const empty = $("pluginsEmpty");
  if (!meta || !grid || !empty) return;
  const data = pluginData();
  const hosts = pluginHosts();
  const active = selectedHostId();
  const suites = pluginSuites().filter((suite) => (Array.isArray(suite.hosts) ? suite.hosts : []).includes(active));
  if (state.plugins.loading) meta.textContent = t("common.checking");
  else if (state.plugins.error) meta.textContent = t("plugins.checkFailed");
  else if (suites.length > 0) {
    const installedCount = suites.filter((suite) => suite.installed).length;
    const plannedCount = suites.filter((suite) => suite.planned).length;
    meta.textContent = plannedCount > 0
      ? t("plugins.metaSuitesPlanned", {
          installed: installedCount,
          supported: suites.length - plannedCount,
          planned: plannedCount,
        })
      : t("plugins.metaSuites", {
          installed: installedCount,
          count: suites.length,
        });
  }
  else meta.textContent = "";
  grid.replaceChildren();
  if (suites.length === 0) {
    empty.hidden = false;
    empty.textContent = state.plugins.error
      ? t("plugins.checkFailedWithError", { error: state.plugins.error })
      : state.plugins.loading
        ? t("plugins.loadingSuites")
        : data && data.catalog_found === false
          ? t("plugins.catalogueMissing")
          : hosts.length === 0
            ? t("plugins.noHosts")
            : t("plugins.noSuites");
    return;
  }
  empty.hidden = true;
  for (const suite of suites) grid.append(buildSuiteCard(suite));
}

let pluginsStatusRequest = 0;

export async function loadPluginsStatus(force = false) {
  if (state.plugins.loading && !force) return;
  const requestId = ++pluginsStatusRequest;
  state.plugins.loading = true;
  state.plugins.error = null;
  render();
  let timeoutId = null;
  try {
    const timeout = new Promise((_, reject) => {
      timeoutId = setTimeout(() => reject(new Error(t("plugins.statusTimeout"))), 30000);
    });
    const result = await Promise.race([invoke("plugins_status"), timeout]);
    if (requestId !== pluginsStatusRequest) return;
    state.plugins.data = result && typeof result === "object" ? result : null;
    state.plugins.loaded = true;
  } catch (error) {
    if (requestId === pluginsStatusRequest) state.plugins.error = String(error);
  } finally {
    if (timeoutId !== null) clearTimeout(timeoutId);
    if (requestId === pluginsStatusRequest) {
      state.plugins.loading = false;
      render();
    }
  }
}

export function selectPluginHost(hostId) {
  if (!pluginHost(hostId)) return;
  state.plugins.host = hostId;
  render();
}

export function stopPluginsPolling() {
  if (state.plugins.action.pollTimer) {
    clearInterval(state.plugins.action.pollTimer);
    state.plugins.action.pollTimer = null;
  }
}

export async function pollPluginsAction() {
  const action = state.plugins.action;
  if (!action.running) {
    stopPluginsPolling();
    return;
  }
  try {
    const status = await invoke("plugins_action_status");
    if (status && typeof status === "object") {
      action.status = status;
      if (status.done) {
        action.running = false;
        action.starting = false;
        stopPluginsPolling();
        if (status.status && typeof status.status === "object") {
          state.plugins.data = status.status;
          state.plugins.loaded = true;
        }
        render();
        toast(status.message || (status.ok ? t("plugins.done") : t("plugins.actionNotFinished")), status.ok === false);
        return;
      }
      if (action.starting) action.starting = false;
      render();
    }
  } catch (error) {
    action.error = String(error);
    render();
  }
}

export function startPluginsPolling() {
  stopPluginsPolling();
  state.plugins.action.pollTimer = setInterval(pollPluginsAction, 600);
  pollPluginsAction();
}

export async function startPluginAction(actionName, suiteId, id) {
  if (actionBusy()) return;
  const suite = pluginSuite(suiteId);
  state.plugins.action = {
    running: true,
    starting: true,
    status: null,
    error: null,
    pollTimer: null,
    action: actionName,
    suiteId,
    suiteName: suite ? suite.name : suiteId,
    id: id || suiteId,
  };
  render();
  try {
    await invoke("start_plugins_action", { action: actionName, id: id || suiteId, installer: null });
    if (!state.plugins.action.running) return;
    state.plugins.action.starting = false;
    startPluginsPolling();
    render();
  } catch (error) {
    state.plugins.action.running = false;
    state.plugins.action.starting = false;
    state.plugins.action.error = String(error);
    render();
    toast(t("plugins.toast.startFailed", { error }), true);
  }
}
