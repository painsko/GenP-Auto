/* GenP-Auto UI - Home screen (hero, stats, app cards, scan/patch actions). */

import { $, toast, makeLoading, setButtonLoading, makeNode, animateNumber, clearNumber } from "../ui.js";
import { RING_CIRCUMFERENCE, state, scanCounts, appGroups, relativeTime, appIcon, patchableGroups, selectedPatchGroups, pruneSelectedApps, rawAppNamesForSelection, mergeScanWithPatch } from "../state.js";
import { invoke } from "../api.js";
import { loadLogs } from "./logs.js";
import { render } from "../boot.js";


export async function startScan(silent = false) {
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

export async function startPatch(target = "all") {
  if (state.scanning || state.patching) return;
  const selected = target === "selected" ? selectedPatchGroups() : [];
  if (target === "selected" && selected.length === 0) {
    toast("Select at least one app to patch.", true);
    return;
  }
  state.patching = true;
  state.patchTarget = target;
  state.patchResult = null;
  state.scanError = null;
  render();
  let patchResult = null;
  try {
    if (target === "selected") {
      const apps = rawAppNamesForSelection(new Set(selected.map((group) => group.app)));
      if (apps.length === 0) throw new Error("No patchable files were found for the selected apps.");
      const patch = await invoke("run_patch_selected", { apps });
      state.scan = mergeScanWithPatch(state.scan, patch);
      state.scanAt = Date.now();
      pruneSelectedApps();
      patchResult = {
        target,
        ok: Boolean(patch.ok),
        message: patch.message || "",
        counts: scanCounts(patch),
      };
      if (patch.message) toast(patch.message, !patch.ok);
    } else {
      const scan = await invoke("run_patch");
      state.scan = scan;
      state.scanAt = Date.now();
      pruneSelectedApps();
      patchResult = {
        target,
        ok: Boolean(scan.ok),
        message: scan.message || "",
        counts: scanCounts(scan),
      };
      if (!scan.ok) toast(scan.message || "Some files still need patching.", true);
    }
  } catch (error) {
    state.scanError = String(error);
    toast(`Patch failed: ${error}`, true);
    patchResult = {
      target,
      ok: false,
      message: `Patch failed: ${String(error)}`,
      counts: state.scan ? scanCounts(state.scan) : null,
    };
  } finally {
    state.patching = false;
    state.patchTarget = null;
    if (patchResult) {
      patchResult.at = Date.now();
      state.patchResult = patchResult;
    }
    render();
    if (state.screen === "log") loadLogs();
  }
}

export function heroAction(label, action, primary = false) {
  return { label, action, primary };
}

export function renderHero() {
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
  } else if (state.scanning) {
    view = {
      state: "loading",
      icon: '<span class="spinner"></span>',
      title: "Checking your Adobe apps…",
      detail: state.scan
        ? "Refreshing installed apps and patch status."
        : "Looking for installed Adobe apps and their patch status.",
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

  const previousState = hero.dataset.state;
  hero.dataset.state = view.state;
  if (previousState && previousState !== view.state) {
    hero.classList.remove("hero-swap");
    void hero.offsetWidth;
    hero.classList.add("hero-swap");
  }
  hero.setAttribute("aria-busy", state.scanning || state.patching ? "true" : "false");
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
  const checkButton = $("homeCheckBtn");
  if (checkButton) {
    setButtonLoading(checkButton, state.scanning, "Checking…");
    if (!state.scanning) checkButton.disabled = state.patching;
  }
}

export function renderPatchResult() {
  const card = $("patchResult");
  if (!card) return;
  const result = state.patchResult;
  if (!result) {
    card.hidden = true;
    return;
  }
  card.hidden = false;
  card.dataset.state = result.ok ? "success" : "warning";
  const icon = $("patchResultIcon");
  if (icon) icon.textContent = result.ok ? "✓" : "!";
  const title = $("patchResultTitle");
  if (title) {
    title.textContent =
      result.target === "selected" ? "Selected patch finished" : "Patch run finished";
  }
  const message = $("patchResultMessage");
  if (message) {
    message.textContent =
      result.message ||
      (result.ok ? "The patch run finished." : "The patch run finished with files still needing a patch.");
  }
  const meta = $("patchResultMeta");
  if (meta) {
    const counts = result.counts;
    if (!counts || counts.total === 0) {
      meta.textContent = "";
    } else if (counts.needed > 0) {
      const verb = counts.needed === 1 ? "file still needs" : "files still need";
      meta.textContent = `${counts.needed} ${verb} patching. Open the full log to see each file and why it was skipped.`;
    } else {
      const verb = counts.total === 1 ? "file is" : "files are";
      meta.textContent = `All ${counts.total} checked ${verb} patched.`;
    }
  }
}

export function renderStats() {
  const stats = $("stats");
  if (stats) stats.setAttribute("aria-busy", state.scanning || state.patching ? "true" : "false");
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

export function renderAppToolbar() {
  const toolbar = $("appToolbar");
  if (!toolbar) return;
  const groups = state.scan ? patchableGroups(state.scan) : [];
  toolbar.hidden = groups.length === 0;
  if (groups.length === 0) return;
  const selected = groups.filter((group) => state.selectedApps.has(group.app));
  const selectAll = $("selectAllBtn");
  const count = $("selectionCount");
  if (selectAll) {
    selectAll.disabled = state.scanning || state.patching;
    const allSelected = selected.length === groups.length;
    selectAll.textContent = allSelected ? "Clear selection" : "Select all";
    selectAll.setAttribute("aria-pressed", allSelected ? "true" : "false");
  }
  if (count) count.textContent = `${selected.length} of ${groups.length} selected`;
}

export function renderSelectionState() {
  document.querySelectorAll("#appGrid .app-card[data-app]").forEach((card) => {
    const selected = state.selectedApps.has(card.dataset.app);
    card.dataset.selected = selected ? "true" : "false";
    if (card.dataset.selectable === "true") {
      card.title = selected
        ? `Click to remove ${card.dataset.app} from the selection`
        : `Click to include ${card.dataset.app} when patching`;
    }
    const check = card.querySelector(".app-check");
    if (check) check.checked = selected;
  });
  renderAppToolbar();
  renderHero();
}

export function setAppSelected(app, selected) {
  if (selected) state.selectedApps.add(app);
  else state.selectedApps.delete(app);
  renderSelectionState();
}

export function renderApps() {
  const grid = $("appGrid");
  const empty = $("homeEmpty");
  if (!grid || !empty) return;
  const busy = state.scanning || state.patching;
  grid.classList.toggle("is-loading", busy && Boolean(state.scan));
  grid.setAttribute("aria-busy", busy ? "true" : "false");
  grid.innerHTML = "";
  empty.hidden = true;

  if (!state.scan) {
    if (!state.engineFound) return;
    for (let index = 0; index < 4; index += 1) {
      const card = document.createElement("article");
      card.className = "app-card skeleton-card";
      card.style.setProperty("--i", String(index));
      const select = makeNode("span", "app-select");
      select.appendChild(makeNode("span", "app-check-ui skeleton-block"));
      const badge = makeNode("div", "app-badge skeleton-block");
      const copy = document.createElement("div");
      copy.className = "app-copy";
      const lineA = document.createElement("div");
      lineA.className = "skeleton-line w60";
      const lineB = document.createElement("div");
      lineB.className = "skeleton-line w40";
      copy.append(lineA, lineB);
      card.append(select, badge, copy);
      grid.appendChild(card);
    }
    return;
  }

  const groups = appGroups(state.scan);
  if (groups.length === 0) {
    empty.hidden = false;
    if (state.scanning) {
      empty.replaceChildren(makeLoading("Checking installed Adobe apps…"));
    } else {
      empty.textContent = "No Adobe apps were found.";
    }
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
    card.dataset.app = group.app;
    card.title = selectable
      ? selected
        ? `Click to remove ${group.app} from the selection`
        : `Click to include ${group.app} when patching`
      : "";

    const select = document.createElement("label");
    select.className = "app-select";
    select.title = selectable
      ? `Select ${group.app} for patching`
      : "Nothing to patch for this app";
    const check = document.createElement("input");
    check.type = "checkbox";
    check.className = "app-check";
    check.dataset.app = group.app;
    check.checked = selected;
    check.disabled = !selectable;
    check.setAttribute("aria-label", `Select ${group.app} for patching`);
    const checkUi = document.createElement("span");
    checkUi.className = "app-check-ui";
    checkUi.setAttribute("aria-hidden", "true");
    checkUi.innerHTML =
      '<svg viewBox="0 0 16 16" aria-hidden="true"><path d="M3.2 8.4l3 3 6.6-6.8"></path></svg>';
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

    const meta = document.createElement("div");
    meta.className = "app-meta";
    meta.append(chip);

    card.append(select, badge, copy, meta);
    grid.appendChild(card);
  });
}

export function renderScanMeta() {
  const meta = $("scanMeta");
  if (!meta) return;
  if (state.scanning) {
    meta.replaceChildren(makeLoading(state.scan ? "Refreshing…" : "Checking…", "meta-loading"));
  } else if (state.patching) {
    meta.replaceChildren(makeLoading("Patching…", "meta-loading"));
  } else if (state.scanError && !state.scan) {
    meta.textContent = "Check failed";
  } else {
    meta.textContent = `Last checked ${relativeTime(state.scanAt)}`;
  }
}
