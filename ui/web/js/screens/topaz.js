/* GenP-Auto UI - Topaz screen: product detection, custom patch pack, local installer. */

import { $, setButtonLoading, toast } from "../ui.js";
import { state } from "../state.js";
import { invoke } from "../api.js";
import { render } from "../boot.js";
import { t } from "../i18n/index.js";

const ACTION_TITLES = {
  patch: "topaz.actionTitle.patch",
  restore: "topaz.actionTitle.restore",
  install: "topaz.actionTitle.install",
  "download-install": "topaz.actionTitle.downloadInstall",
  "download-model": "topaz.actionTitle.downloadModel",
};

function el(tag, className = "", text = null) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (text !== null) element.textContent = text;
  return element;
}

function topazData() {
  return state.topaz.data && typeof state.topaz.data === "object" ? state.topaz.data : null;
}

function topazProducts() {
  const data = topazData();
  return data && Array.isArray(data.products) ? data.products : [];
}

function topazProduct(productId) {
  return topazProducts().find((product) => product.id === productId) || null;
}

function actionBusy() {
  return Boolean(state.topaz.action.running || state.topaz.action.starting);
}

function formatSize(bytes) {
  const value = Number(bytes);
  if (!Number.isFinite(value) || value <= 0) return "";
  if (value >= 1024 * 1024 * 1024) return `${(value / (1024 * 1024 * 1024)).toFixed(2)} GB`;
  if (value >= 1024 * 1024) return `${(value / (1024 * 1024)).toFixed(1)} MB`;
  if (value >= 1024) return `${Math.round(value / 1024)} KB`;
  return `${value} B`;
}

function patchSummary(product) {
  const patch = product.patch || {};
  if (!product.installed) return { text: t("topaz.patch.installToCheck"), tone: "muted" };
  if (patch.state === "Patched") {
    const version = patch.applied_pack_version;
    return {
      text: version ? t("topaz.patch.appliedWithPack", { version }) : t("topaz.patch.applied"),
      tone: "ok",
    };
  }
  if (patch.state === "Modified") {
    return { text: t("topaz.patch.modified"), tone: "warn" };
  }
  if (patch.pack_available) {
    return {
      text: t("topaz.patch.available", {
        version: patch.pack_version || product.version || t("topaz.thisVersion"),
      }),
      tone: "info",
    };
  }
  return {
    text: t("topaz.patch.noPack", { version: product.version || t("topaz.thisVersion") }),
    tone: "muted",
  };
}

function samePackApplied(patch) {
  if (!patch || patch.state !== "Patched" || !patch.pack_available) return false;
  return Boolean(
    patch.applied_pack_version &&
      patch.pack_version &&
      String(patch.applied_pack_version).toLowerCase() === String(patch.pack_version).toLowerCase(),
  );
}

function makeTopazButton(action, product, label, className, disabled, title) {
  const button = el("button", className, label);
  button.type = "button";
  button.dataset.topazAction = action;
  button.dataset.product = product.id;
  button.disabled = disabled;
  if (title) button.title = title;
  return button;
}

function buildProductCard(product) {
  const card = el("article", "topaz-card");
  card.dataset.product = product.id;

  const head = el("div", "topaz-card-head");
  const mark = el("span", "topaz-mark is-gem");
  mark.setAttribute("aria-hidden", "true");
  const copy = el("div", "topaz-card-copy");
  copy.append(el("h4", "", product.name));
  const version = product.installed
    ? t("topaz.version", { version: product.version || t("topaz.unknownVersion") })
    : t("topaz.notInstalled");
  copy.append(el("p", "meta", version));
  head.append(mark, copy, el("span", product.installed ? "topaz-chip is-installed" : "topaz-chip", product.installed ? t("topaz.installed") : t("topaz.notInstalled")));

  const patch = product.patch || {};
  const summary = patchSummary(product);
  const patchLine = el("p", "topaz-patchline");
  patchLine.append(el("span", `topaz-dot is-${summary.tone}`));
  patchLine.append(document.createTextNode(summary.text));

  if (product.installed && product.install_path) {
    const pathLine = el("p", "meta topaz-path", product.install_path);
    pathLine.title = product.install_path;
    card.append(head, patchLine, pathLine);
  } else {
    card.append(head, patchLine);
  }

  if (patch.pack_name) {
    const packLine = el("p", "meta topaz-pack", t("topaz.patchPackLabel", { name: patch.pack_name }));
    card.append(packLine);
  }

  const busy = actionBusy();
  const actions = el("div", "topaz-card-actions");
  const canPatch = product.installed && patch.pack_available && !samePackApplied(patch) && !busy;
  const canRestore = product.installed && (patch.state === "Patched" || patch.state === "Modified") && !busy;
  const patchTitle = !product.installed
    ? t("topaz.action.installFirstTitle")
    : !patch.pack_available
      ? t("topaz.action.noPackMatchesTitle")
      : samePackApplied(patch)
        ? t("topaz.action.packAlreadyApplied")
        : "";

  const downloadButtons = [];
  if (!product.installed && Array.isArray(product.downloads)) {
    for (const download of product.downloads) {
      const button = el("button", "primary small", t("topaz.action.downloadInstall"));
      button.type = "button";
      button.dataset.topazAction = "download-install";
      button.dataset.product = product.id;
      button.dataset.topazDownload = download.version || "";
      button.disabled = busy;
      const meta = [product.name, download.version, formatSize(download.size)].filter(Boolean).join(" ");
      button.title = t("topaz.action.downloadInstallTitle", { meta });
      downloadButtons.push(button);
    }
  }

  actions.append(
    ...downloadButtons,
    makeTopazButton("patch", product, t("topaz.action.applyPatch"), "primary small", !canPatch, patchTitle),
    makeTopazButton(
      "restore",
      product,
      t("topaz.action.restoreOriginal"),
      "secondary small",
      !canRestore,
      canRestore ? "" : t("topaz.action.noPatchApplied"),
    ),
    makeTopazButton(
      "install",
      product,
      product.installed ? t("topaz.action.installUpdate") : t("topaz.action.installFromFile"),
      "secondary small",
      busy,
      t("topaz.action.chooseInstaller"),
    ),
  );
  card.append(actions);

  return card;
}

function renderModelArea() {
  const note = $("topazModelNote");
  const list = $("topazModelList");
  if (!note || !list) return;
  list.replaceChildren();
  const data = topazData();
  if (state.topaz.error) {
    note.textContent = t("topaz.models.checkFailed", { error: state.topaz.error });
    return;
  }
  if (!data && state.topaz.loading) {
    note.textContent = t("topaz.loadingSources");
    return;
  }
  const rows = [];
  for (const product of topazProducts()) {
    if (!Array.isArray(product.models)) continue;
    for (const model of product.models) rows.push({ product, model });
  }
  if (rows.length === 0) {
    note.textContent = t("topaz.models.noneConfigured");
    return;
  }
  note.textContent = t("topaz.models.note");
  const busy = actionBusy();
  for (const { product, model } of rows) {
    const row = el("div", "topaz-download-row");
    const info = el("div", "topaz-download-copy");
    info.append(el("strong", "", model.name));
    let stateText = t("topaz.notInstalled");
    if (!product.installed) stateText = t("topaz.models.installTopazFirst");
    else if (model.installed && model.app_ready) stateText = t("topaz.installed");
    else if (model.installed) stateText = t("topaz.models.filesPresentRegister");
    else if (model.status === "Incomplete") {
      stateText = t("topaz.models.incomplete", { present: model.present, expected: model.expected });
    }
    const meta = [formatSize(model.size), stateText].filter(Boolean).join(" · ");
    info.append(el("span", "meta", meta));
    const ready = Boolean(model.installed && model.app_ready);
    const needsRegister = Boolean(model.installed && !model.app_ready);
    const label = ready
      ? t("topaz.installed")
      : needsRegister
        ? t("topaz.models.register")
        : t("topaz.models.download");
    const button = el("button", "primary small", label);
    button.type = "button";
    button.dataset.topazModel = model.id;
    button.dataset.product = product.id;
    button.disabled = busy || !product.installed || ready;
    if (!product.installed) button.title = t("topaz.models.installFirstTitle");
    else if (ready) button.title = t("topaz.models.installedTitle");
    else if (needsRegister) button.title = t("topaz.models.registerTitle");
    row.append(info, button);
    list.append(row);
  }
}

function renderActionCard() {
  const card = $("topazAction");
  if (!card) return;
  const action = state.topaz.action;
  const status = action.status;
  const done = Boolean(status && status.done);
  const show = Boolean(action.starting || action.running || action.error || (status && status.done));
  card.hidden = !show;
  if (!show) return;
  const baseTitle = t(ACTION_TITLES[action.action] || "topaz.actionTitle.generic");
  const title = $("topazActionTitle");
  const message = $("topazActionMessage");
  const detail = $("topazActionDetail");
  const spinner = $("topazActionSpinner");
  const glyph = $("topazActionGlyph");
  title.textContent = action.productName
    ? t("topaz.actionTitleWithProduct", { title: baseTitle, product: action.productName })
    : baseTitle;
  message.textContent =
    action.error ||
    (status && status.message) ||
    (action.starting ? t("topaz.starting") : t("common.working"));
  detail.textContent = (status && status.detail) || "";
  const failed = Boolean(action.error) || done && status && status.ok === false;
  const running = !done && !action.error;
  spinner.hidden = !running;
  glyph.hidden = running;
  glyph.textContent = failed ? "!" : "✓";
  glyph.className = `status-glyph ${failed ? "error" : "success"}`;
  card.dataset.state = failed ? "error" : running ? "working" : "success";
  card.setAttribute("aria-busy", running ? "true" : "false");
}

export function renderTopaz() {
  renderActionCard();
  renderModelArea();
  const refresh = $("topazRefreshBtn");
  if (refresh) {
    setButtonLoading(
      refresh,
      state.topaz.loading,
      state.topaz.loaded ? t("common.refreshing") : t("common.loading"),
    );
    if (!state.topaz.loading) refresh.disabled = false;
  }
  const meta = $("topazMeta");
  const grid = $("topazGrid");
  const empty = $("topazEmpty");
  if (!meta || !grid || !empty) return;
  const data = topazData();
  const products = topazProducts();
  if (state.topaz.loading) meta.textContent = t("common.checking");
  else if (state.topaz.error) meta.textContent = t("topaz.checkFailed");
  else if (data && data.message) meta.textContent = data.message;
  else meta.textContent = "";
  grid.replaceChildren();
  if (products.length === 0) {
    empty.hidden = false;
    empty.textContent = state.topaz.error
      ? t("topaz.checkFailedWithError", { error: state.topaz.error })
      : state.topaz.loading
        ? t("topaz.checkingProducts")
        : (data && data.message) || t("topaz.noProducts");
    return;
  }
  empty.hidden = true;
  for (const product of products) grid.append(buildProductCard(product));
}

let topazStatusRequest = 0;

export async function loadTopazStatus(force = false) {
  if (state.topaz.loading && !force) return;
  const requestId = ++topazStatusRequest;
  state.topaz.loading = true;
  state.topaz.error = null;
  render();
  let timeoutId = null;
  try {
    const timeout = new Promise((_, reject) => {
      timeoutId = setTimeout(
        () => reject(new Error(t("topaz.statusTimeout"))),
        20000,
      );
    });
    const result = await Promise.race([invoke("topaz_status"), timeout]);
    if (requestId !== topazStatusRequest) return;
    state.topaz.data = result && typeof result === "object" ? result : null;
    state.topaz.loaded = true;
  } catch (error) {
    if (requestId === topazStatusRequest) state.topaz.error = String(error);
  } finally {
    if (timeoutId !== null) clearTimeout(timeoutId);
    if (requestId === topazStatusRequest) {
      state.topaz.loading = false;
      render();
    }
  }
}

export function stopTopazPolling() {
  if (state.topaz.action.pollTimer) {
    clearInterval(state.topaz.action.pollTimer);
    state.topaz.action.pollTimer = null;
  }
}

export async function pollTopazAction() {
  const action = state.topaz.action;
  if (!action.running) {
    stopTopazPolling();
    return;
  }
  try {
    const status = await invoke("topaz_action_status");
    if (status && typeof status === "object") {
      action.status = status;
      if (status.done) {
        action.running = false;
        action.starting = false;
        stopTopazPolling();
        if (status.status && typeof status.status === "object") {
          state.topaz.data = status.status;
          state.topaz.loaded = true;
        }
        render();
        toast(
          status.message || (status.ok ? t("topaz.done") : t("topaz.actionNotFinished")),
          status.ok === false
        );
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

export function startTopazPolling() {
  stopTopazPolling();
  state.topaz.action.pollTimer = setInterval(pollTopazAction, 600);
  pollTopazAction();
}

export async function startTopazAction(action, productId, installer = null, version = null, model = null) {
  if (actionBusy()) return;
  const product = topazProduct(productId);
  let subjectName = product ? product.name : productId;
  if (action === "download-model" && product && Array.isArray(product.models)) {
    const selected = product.models.find((entry) => entry.id === model);
    if (selected) subjectName = selected.name;
  }
  state.topaz.action = {
    running: true,
    starting: true,
    status: null,
    error: null,
    pollTimer: null,
    action,
    product: productId,
    productName: subjectName,
    model,
  };
  render();
  try {
    await invoke("start_topaz_action", {
      action,
      product: productId,
      installer,
      version,
      model,
    });
    if (!state.topaz.action.running) return;
    state.topaz.action.starting = false;
    startTopazPolling();
    render();
  } catch (error) {
    state.topaz.action.running = false;
    state.topaz.action.starting = false;
    state.topaz.action.error = String(error);
    render();
    toast(t("topaz.toast.startFailed", { error }), true);
  }
}

export async function chooseTopazInstaller(productId) {
  if (actionBusy()) return;
  const product = topazProduct(productId);
  try {
    const installer = await invoke("pick_installer", {
      title: t("topaz.chooseInstallerTitle", { product: product ? product.name : "Topaz" }),
    });
    if (installer) startTopazAction("install", productId, installer);
  } catch (error) {
    toast(t("topaz.toast.chooseInstallerFailed", { error }), true);
  }
}
