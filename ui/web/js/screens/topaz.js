/* GenP-Auto UI - Topaz screen: product detection, custom patch pack, local installer. */

import { $, toast } from "../ui.js";
import { state } from "../state.js";
import { invoke } from "../api.js";
import { render } from "../boot.js";

const ACTION_TITLES = {
  patch: "Applying the custom patch",
  restore: "Restoring the original files",
  install: "Installing the Topaz app",
  "download-install": "Downloading and installing the Topaz app",
  "download-model": "Installing a Topaz model",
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

function initials(name) {
  const words = String(name || "Topaz").replace(/\b(19|20)\d{2}\b/g, "").trim().split(/\s+/).filter(Boolean);
  if (words.length === 0) return "Tz";
  if (words.length === 1) return words[0].slice(0, 2);
  return (words[0][0] + words[1][0]).toUpperCase();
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
  if (!product.installed) return { text: "Install the app to check the patch", tone: "muted" };
  if (patch.state === "Patched") {
    const pack = patch.applied_pack_version ? ` · pack ${patch.applied_pack_version}` : "";
    return { text: `Custom patch applied${pack}`, tone: "ok" };
  }
  if (patch.state === "Modified") {
    return { text: "Patched files changed — apply the patch again", tone: "warn" };
  }
  if (patch.pack_available) {
    return {
      text: `Not patched — patch pack for ${patch.pack_version || product.version || "this version"} available`,
      tone: "info",
    };
  }
  return { text: `No patch pack for ${product.version || "this version"}`, tone: "muted" };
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
  const mark = el("span", "topaz-mark", initials(product.name));
  mark.setAttribute("aria-hidden", "true");
  const copy = el("div", "topaz-card-copy");
  copy.append(el("h4", "", product.name));
  const version = product.installed
    ? `Version ${product.version || "unknown"}`
    : "Not installed";
  copy.append(el("p", "meta", version));
  head.append(mark, copy, el("span", product.installed ? "topaz-chip is-installed" : "topaz-chip", product.installed ? "Installed" : "Not installed"));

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
    const packLine = el("p", "meta topaz-pack", `Patch pack: ${patch.pack_name}`);
    card.append(packLine);
  }

  const busy = actionBusy();
  const actions = el("div", "topaz-card-actions");
  const canPatch = product.installed && patch.pack_available && !samePackApplied(patch) && !busy;
  const canRestore = product.installed && (patch.state === "Patched" || patch.state === "Modified") && !busy;
  const patchTitle = !product.installed
    ? "Install the app first."
    : !patch.pack_available
      ? "No patch pack matches this installed version."
      : samePackApplied(patch)
        ? "This patch pack is already applied."
        : "";
  actions.append(
    makeTopazButton("patch", product, "Apply patch", "primary small", !canPatch, patchTitle),
    makeTopazButton(
      "restore",
      product,
      "Restore original",
      "secondary small",
      !canRestore,
      canRestore ? "" : "No custom patch is applied.",
    ),
    makeTopazButton(
      "install",
      product,
      product.installed ? "Install / update…" : "Install from file…",
      "secondary small",
      busy,
      "Choose a Topaz .msi installer.",
    ),
  );
  card.append(actions);

  return card;
}

function renderDownloadArea() {
  const note = $("topazDownloadNote");
  const list = $("topazDownloadList");
  if (!note || !list) return;
  const data = topazData();
  list.replaceChildren();
  if (state.topaz.error) {
    note.textContent = `Could not check Topaz installer sources: ${state.topaz.error}`;
    return;
  }
  if (!data && state.topaz.loading) {
    note.textContent = "Loading Topaz installer sources…";
    return;
  }
  const downloads = [];
  for (const product of topazProducts()) {
    if (Array.isArray(product.downloads)) {
      for (const download of product.downloads) downloads.push({ product, download });
    }
  }
  if (downloads.length > 0) {
    note.textContent =
      "Downloads are verified against the pinned SHA-256, then installed silently. Close Topaz before starting a download.";
    const busy = actionBusy();
    for (const { product, download } of downloads) {
      const row = el("div", "topaz-download-row");
      const info = el("div", "topaz-download-copy");
      info.append(el("strong", "", `${product.name} ${download.version || ""}`.trim()));
      const meta = [formatSize(download.size), download.file].filter(Boolean).join(" · ");
      info.append(el("span", "meta", meta));
      const button = el("button", "primary small", "Download & install");
      button.type = "button";
      button.dataset.topazDownload = download.version || "";
      button.dataset.product = product.id;
      button.disabled = busy;
      row.append(info, button);
      list.append(row);
    }
    return;
  }
  note.textContent =
    "Topaz download sources are not configured yet. Use Install from file on a product card to install a local Topaz .msi.";
}

function renderModelArea() {
  const note = $("topazModelNote");
  const list = $("topazModelList");
  if (!note || !list) return;
  list.replaceChildren();
  const data = topazData();
  if (state.topaz.error) {
    note.textContent = `Could not check Topaz model sources: ${state.topaz.error}`;
    return;
  }
  if (!data && state.topaz.loading) {
    note.textContent = "Loading Topaz model sources…";
    return;
  }
  const rows = [];
  for (const product of topazProducts()) {
    if (!Array.isArray(product.models)) continue;
    for (const model of product.models) rows.push({ product, model });
  }
  if (rows.length === 0) {
    note.textContent = "No Topaz model sources are configured for this installation.";
    return;
  }
  note.textContent =
    "Neuroserver model packages are downloaded directly, checked against the pinned server ETag and size, extracted into the Topaz model store, and registered for local export. Close Topaz first. On RTX cards with more than 20 GB VRAM use the RTX Starlight mini package.";
  const busy = actionBusy();
  for (const { product, model } of rows) {
    const row = el("div", "topaz-download-row");
    const info = el("div", "topaz-download-copy");
    info.append(el("strong", "", model.name));
    let stateText = "Not installed";
    if (!product.installed) stateText = "Install Topaz first";
    else if (model.installed && model.app_ready) stateText = "Installed";
    else if (model.installed) stateText = "Files present — register";
    else if (model.status === "Incomplete") stateText = `Incomplete (${model.present}/${model.expected} files)`;
    const meta = [formatSize(model.size), stateText].filter(Boolean).join(" · ");
    info.append(el("span", "meta", meta));
    const ready = Boolean(model.installed && model.app_ready);
    const needsRegister = Boolean(model.installed && !model.app_ready);
    const label = ready ? "Installed" : needsRegister ? "Register" : "Download";
    const button = el("button", "primary small", label);
    button.type = "button";
    button.dataset.topazModel = model.id;
    button.dataset.product = product.id;
    button.disabled = busy || !product.installed || ready;
    if (!product.installed) button.title = "Install Topaz first.";
    else if (ready) button.title = "This model is installed and registered in Topaz.";
    else if (needsRegister) button.title = "Model files are present; restore the Topaz registration settings.";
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
  const baseTitle = ACTION_TITLES[action.action] || "Topaz";
  const productName = action.productName ? ` — ${action.productName}` : "";
  const title = $("topazActionTitle");
  const message = $("topazActionMessage");
  const detail = $("topazActionDetail");
  const spinner = $("topazActionSpinner");
  const glyph = $("topazActionGlyph");
  title.textContent = `${baseTitle}${productName}`;
  message.textContent =
    action.error ||
    (status && status.message) ||
    (action.starting ? "Starting…" : "Working…");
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
  renderDownloadArea();
  renderModelArea();
  const meta = $("topazMeta");
  const grid = $("topazGrid");
  const empty = $("topazEmpty");
  if (!meta || !grid || !empty) return;
  const data = topazData();
  const products = topazProducts();
  if (state.topaz.loading && !data) meta.textContent = "Checking…";
  else if (state.topaz.error) meta.textContent = "Check failed";
  else if (data && data.message) meta.textContent = data.message;
  else meta.textContent = "";
  grid.replaceChildren();
  if (products.length === 0) {
    empty.hidden = false;
    empty.textContent = state.topaz.error
      ? `Topaz check failed: ${state.topaz.error}`
      : state.topaz.loading
        ? "Checking Topaz products…"
        : (data && data.message) || "No Topaz products were found.";
    return;
  }
  empty.hidden = true;
  for (const product of products) grid.append(buildProductCard(product));
}

export async function loadTopazStatus() {
  if (state.topaz.loading) return;
  state.topaz.loading = true;
  state.topaz.error = null;
  render();
  try {
    const result = await invoke("topaz_status");
    state.topaz.data = result && typeof result === "object" ? result : null;
    state.topaz.loaded = true;
  } catch (error) {
    state.topaz.error = String(error);
  } finally {
    state.topaz.loading = false;
    render();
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
        toast(status.message || (status.ok ? "Done." : "The Topaz action did not finish."), status.ok === false);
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
    toast(`Topaz action could not start: ${error}`, true);
  }
}

export async function chooseTopazInstaller(productId) {
  if (actionBusy()) return;
  const product = topazProduct(productId);
  try {
    const installer = await invoke("pick_installer", {
      title: `Choose the ${product ? product.name : "Topaz"} installer`,
    });
    if (installer) startTopazAction("install", productId, installer);
  } catch (error) {
    toast(`Could not choose the installer: ${error}`, true);
  }
}
