/* GenP-Auto UI - Home screen (hero, stats, app cards, scan/patch actions). */

import { $, toast, makeLoading, setButtonLoading, makeNode, animateNumber, clearNumber } from "../ui.js";
import { RING_CIRCUMFERENCE, state, scanCounts, appGroups, relativeTime, appIcon, patchableGroups, selectedPatchGroups, pruneSelectedApps, rawAppNamesForSelection, mergeScanWithPatch } from "../state.js";
import { invoke } from "../api.js";
import { loadLogs } from "./logs.js";
import { render } from "../boot.js";

function countLabel(count, one, many) {
  return `${count} ${count === 1 ? one : many}`;
}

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
        changed: Number(patch.changed) || 0,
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
        changed: Number(scan.changed) || 0,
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
      changed: 0,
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
          ? "Applying verified patches to the apps you selected."
          : "Checking unverified files and applying verified patches.",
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
    const groups = appGroups(state.scan);
    const selected = selectedPatchGroups();
    const patchActions = () =>
      selected.length > 0
        ? [
            heroAction(`Patch selected (${selected.length})`, "patch-selected", true),
            heroAction("Patch all", "patch-all", false),
          ]
        : [heroAction("Patch all", "patch-all", true)];
    const progress = counts.patched + counts.needed + counts.unknown + counts.unsupported;
    if (counts.total === 0) {
      view = {
        state: "warning",
        icon: "!",
        title: "No Adobe apps found",
        detail: "Install an app to get started.",
        actions: [heroAction("Install an app", "install", true)],
      };
    } else if (counts.needed > 0) {
      const needing = groups.filter((group) => group.needed > 0);
      view = {
        state: "warning",
        icon: "!",
        title: counts.needed === 1 ? "1 file needs patching" : `${counts.needed} files need patching`,
        detail: `${needing.map((group) => group.app).join(", ")} — not patched yet.`,
        actions: patchActions(),
      };
      showRing = true;
      ringRatio = progress > 0 ? counts.patched / progress : 0;
      ringLabel = `${counts.patched}/${progress}`;
    } else if (counts.unknown > 0) {
      const pending = groups.filter((group) => group.unknown > 0);
      view = {
        state: "info",
        icon: "?",
        title: counts.unknown === 1 ? "1 file is not verified yet" : `${counts.unknown} files are not verified yet`,
        detail: `${pending.map((group) => group.app).join(", ")} — Patch all checks them; files without a verified patch stay unchanged.`,
        actions: patchActions(),
      };
      showRing = true;
      ringRatio = progress > 0 ? counts.patched / progress : 0;
      ringLabel = `${counts.patched}/${progress}`;
    } else if (counts.unsupported > 0) {
      const unsupported = groups.filter((group) => group.unsupported > 0);
      view = {
        state: "warning",
        icon: "!",
        title:
          counts.unsupported === 1
            ? "1 file needs a newer compatibility profile"
            : `${counts.unsupported} files need a newer compatibility profile`,
        detail: `${unsupported.map((group) => group.app).join(", ")} — no verified patch is available for this build.`,
        actions: [heroAction("Check again", "check", false)],
      };
    } else {
      const unbacked = groups.filter(
        (group) => group.patched === 0 && group.needed === 0 && group.unknown === 0 && group.notVerified > 0,
      );
      if (unbacked.length > 0) {
        const names = unbacked.map((group) => group.app).join(", ");
        const problem =
          unbacked.length === 1
            ? "No verified patch matches this build. Files were left unchanged."
            : `${names} — no verified patch matches this build. Files were left unchanged.`;
        view = {
          state: "info",
          icon: "?",
          title: unbacked.length === 1 ? `${unbacked[0].app} has no verified patch` : `${unbacked.length} apps have no verified patch`,
          detail: problem,
          actions: [heroAction("Check again", "check", false)],
        };
      } else if (counts.patched > 0) {
        const extra =
          counts.notVerified > 0
            ? ` ${countLabel(counts.notVerified, "file", "files")} not verified for this build were left unchanged.`
            : "";
        view = {
          state: "success",
          icon: "✓",
          title: "No verified patches pending",
          detail: `${countLabel(counts.patched, "file", "files")} patched.${extra} Last checked ${relativeTime(state.scanAt)}.`,
          actions: [heroAction("Check again", "check", false)],
        };
        showRing = true;
        ringRatio = progress > 0 ? counts.patched / progress : 1;
        ringLabel = `${counts.patched}/${progress}`;
      } else if (counts.leftUnchanged > 0) {
        view = {
          state: "success",
          icon: "✓",
          title: "No verified patch needed",
          detail: "These files do not need an additional patch for this build.",
          actions: [heroAction("Check again", "check", false)],
        };
      } else {
        view = {
          state: "success",
          icon: "✓",
          title: "All set — nothing left to patch",
          detail: `Last checked ${relativeTime(state.scanAt)}.`,
          actions: [heroAction("Check again", "check", false)],
        };
      }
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
  const counts = result.counts;
  const changed = Number(result.changed) || 0;
  let tone = result.ok ? "success" : "warning";
  if (counts) {
    if (counts.needed + counts.unknown > 0) tone = "warning";
    else if (changed > 0) tone = "success";
    else if (counts.notVerified > 0) tone = "info";
    else if (!result.ok) tone = "warning";
    else tone = "success";
  }
  card.dataset.state = tone;
  const icon = $("patchResultIcon");
  if (icon) icon.textContent = tone === "warning" ? "!" : tone === "info" ? "i" : "✓";
  const title = $("patchResultTitle");
  if (title) {
    const openFiles = counts ? counts.needed + counts.unknown : 0;
    title.textContent =
      counts && changed === 0 && openFiles === 0 && counts.notVerified > 0
        ? "No verified patch was applied"
        : result.target === "selected"
          ? "Selected patch finished"
          : "Patch run finished";
  }
  const message = $("patchResultMessage");
  if (message) {
    message.textContent =
      result.message ||
      (result.ok ? "The patch run finished." : "The patch run finished with files still needing a patch.");
  }
  const meta = $("patchResultMeta");
  if (meta) {
    if (!counts || counts.total === 0) {
      meta.textContent = "";
    } else {
      const parts = [];
      if (counts.patched > 0) parts.push(countLabel(counts.patched, "file", "files") + " patched");
      if (counts.needed > 0) {
        parts.push(counts.needed === 1 ? "1 file still needs patching" : `${counts.needed} files still need patching`);
      }
      if (counts.unknown > 0) {
        parts.push(counts.unknown === 1 ? "1 file is not verified yet" : `${counts.unknown} files are not verified yet`);
      }
      const unresolved = counts.notVerified - counts.unknown;
      if (unresolved > 0) {
        parts.push(
          unresolved === 1
            ? "1 file has no verified patch for this build"
            : `${unresolved} files have no verified patch for this build`,
        );
      }
      let text = parts.length > 0 ? `${parts.join(" · ")}.` : "No files were changed.";
      if (counts.needed > 0 || counts.unknown > 0 || counts.notVerified > 0) {
        text += " Open the full log to see each file and why it was left unchanged.";
      }
      meta.textContent = text;
    }
  }
}

export function renderStats() {
  const stats = $("stats");
  if (stats) stats.setAttribute("aria-busy", state.scanning || state.patching ? "true" : "false");
  const appNode = $("statApps");
  const patchedNode = $("statPatched");
  const openNode = $("statOpen");
  const unverifiedNode = $("statUnverified");
  if (!appNode || !patchedNode || !openNode || !unverifiedNode) return;
  if (!state.scan) {
    clearNumber(appNode);
    clearNumber(patchedNode);
    clearNumber(openNode);
    clearNumber(unverifiedNode);
    return;
  }
  const counts = scanCounts(state.scan);
  animateNumber(appNode, appGroups(state.scan).length);
  animateNumber(patchedNode, counts.patched);
  animateNumber(openNode, counts.needed);
  animateNumber(unverifiedNode, counts.notVerified);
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
    card.dataset.tone =
      group.needed > 0 || group.unsupported > 0
        ? "warn"
        : group.unknown > 0
          ? "neutral"
          : group.patched > 0
            ? "ok"
            : "neutral";
    const selectable = group.actionable > 0 && !state.scanning && !state.patching;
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
      : "Nothing to check for this app";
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
      detail.textContent = group.needed === 1 ? "1 file needs patching" : `${group.needed} files need patching`;
    } else if (group.unknown > 0) {
      detail.textContent =
        group.unknown === 1 ? "1 file is not verified yet" : `${group.unknown} files are not verified yet`;
    } else if (group.unsupported > 0) {
      detail.textContent =
        group.unsupported === 1
          ? "1 file needs a newer profile"
          : `${group.unsupported} files need a newer profile`;
    } else if (group.patched > 0) {
      detail.textContent = `${group.patched} patched`;
      const leftover = group.unverified + group.skipped;
      if (leftover > 0) detail.textContent += ` · ${leftover} left unchanged`;
    } else if (group.notVerified > 0) {
      detail.textContent =
        group.notVerified === 1
          ? "1 file has no verified patch for this build"
          : `${group.notVerified} files have no verified patch for this build`;
    } else {
      detail.textContent = "No patch needed";
    }
    const bar = document.createElement("div");
    bar.className = "app-bar";
    const fill = document.createElement("span");
    const progressTotal = group.patched + group.needed + group.unknown + group.unsupported;
    fill.style.width = `${progressTotal > 0 ? (group.patched / progressTotal) * 100 : 0}%`;
    bar.appendChild(fill);
    copy.append(name, detail, bar);

    const chip = document.createElement("span");
    if (group.needed > 0) {
      chip.className = "chip warn";
      chip.textContent = "Needs patch";
    } else if (group.unknown > 0) {
      chip.className = "chip neutral";
      chip.textContent = "Not verified";
    } else if (group.unsupported > 0) {
      chip.className = "chip warn";
      chip.textContent = "Unsupported build";
    } else if (group.patched > 0) {
      chip.className = "chip ok";
      chip.textContent = group.unverified + group.skipped > 0 ? "No action needed" : "Up to date";
    } else if (group.notVerified > 0) {
      chip.className = "chip neutral";
      chip.textContent = "Not verified";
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
