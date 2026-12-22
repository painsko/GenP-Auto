/* GenP-Auto UI - Home screen (hero, stats, app cards, scan/patch actions). */

import { $, toast, makeLoading, setButtonLoading, makeNode, animateNumber, clearNumber } from "../ui.js";
import { RING_CIRCUMFERENCE, state, scanCounts, appGroups, relativeTime, appIcon, patchableGroups, selectedPatchGroups, pruneSelectedApps, rawAppNamesForSelection, mergeScanWithPatch } from "../state.js";
import { invoke } from "../api.js";
import { loadLogs } from "./logs.js";
import { render } from "../boot.js";
import { t } from "../i18n/index.js";

function countLabel(count) {
  return t("common.fileCount", { count });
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
    if (!silent) toast(t("home.toast.checkFailed", { error }), true);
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
    toast(t("home.toast.selectAtLeastOne"), true);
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
      if (apps.length === 0) throw new Error(t("home.toast.noPatchableFiles"));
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
      if (!scan.ok) toast(scan.message || t("home.toast.someFilesNeedPatch"), true);
    }
  } catch (error) {
    state.scanError = String(error);
    toast(t("home.toast.patchFailed", { error }), true);
    patchResult = {
      target,
      ok: false,
      message: "",
      error: String(error),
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
      title: t("home.hero.engineMissingTitle"),
      detail: t("home.hero.engineMissingDetail"),
      actions: [],
    };
  } else if (state.patching) {
    view = {
      state: "active",
      icon: '<span class="spinner"></span>',
      title: t("common.patching"),
      detail:
        state.patchTarget === "selected"
          ? t("home.hero.patchingSelectedDetail")
          : t("home.hero.patchingDetail"),
      actions: [],
    };
  } else if (state.scanning) {
    view = {
      state: "loading",
      icon: '<span class="spinner"></span>',
      title: t("home.hero.scanningTitle"),
      detail: state.scan
        ? t("home.hero.refreshingDetail")
        : t("home.hero.scanningDetail"),
      actions: [],
    };
  } else if (!state.scan) {
    view = {
      state: "error",
      icon: "!",
      title: t("home.hero.checkFailedTitle"),
      detail: state.scanError || t("home.hero.tryAgainDetail"),
      actions: [heroAction(t("home.hero.action.tryAgain"), "check", true)],
    };
  } else {
    const counts = scanCounts(state.scan);
    const groups = appGroups(state.scan);
    const selected = selectedPatchGroups();
    const patchActions = () =>
      selected.length > 0
        ? [
            heroAction(t("home.hero.action.patchSelected", { count: selected.length }), "patch-selected", true),
            heroAction(t("home.hero.action.patchAll"), "patch-all", false),
          ]
        : [heroAction(t("home.hero.action.patchAll"), "patch-all", true)];
    const progress = counts.patched + counts.needed + counts.unknown + counts.unsupported;
    if (counts.total === 0) {
      view = {
        state: "warning",
        icon: "!",
        title: t("home.hero.noAppsTitle"),
        detail: t("home.hero.noAppsDetail"),
        actions: [heroAction(t("home.hero.action.installApp"), "install", true)],
      };
    } else if (counts.needed > 0) {
      const needing = groups.filter((group) => group.needed > 0);
      view = {
        state: "warning",
        icon: "!",
        title: t("home.hero.needsPatchTitle", { count: counts.needed }),
        detail: t("home.hero.needsPatchDetail", {
          names: needing.map((group) => group.app).join(", "),
        }),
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
        title: t("home.hero.notVerifiedYetTitle", { count: counts.unknown }),
        detail: t("home.hero.notVerifiedYetDetail", {
          names: pending.map((group) => group.app).join(", "),
        }),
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
        title: t("home.hero.unsupportedTitle", { count: counts.unsupported }),
        detail: t("home.hero.unsupportedDetail", {
          names: unsupported.map((group) => group.app).join(", "),
        }),
        actions: [heroAction(t("home.hero.action.checkAgain"), "check", false)],
      };
    } else {
      const unbacked = groups.filter(
        (group) => group.patched === 0 && group.needed === 0 && group.unknown === 0 && group.notVerified > 0,
      );
      if (unbacked.length > 0) {
        const names = unbacked.map((group) => group.app).join(", ");
        const problem =
          unbacked.length === 1
            ? t("home.hero.unbackedDetailSingle")
            : t("home.hero.unbackedDetailMany", { names });
        view = {
          state: "info",
          icon: "?",
          title:
            unbacked.length === 1
              ? t("home.hero.unbackedTitleSingle", { app: unbacked[0].app })
              : t("home.hero.unbackedTitleMany", { count: unbacked.length }),
          detail: problem,
          actions: [heroAction(t("home.hero.action.checkAgain"), "check", false)],
        };
      } else if (counts.patched > 0) {
        const extra =
          counts.notVerified > 0
            ? t("home.hero.patchedDetailExtra", { files: countLabel(counts.notVerified) })
            : "";
        view = {
          state: "success",
          icon: "✓",
          title: t("home.hero.noPendingTitle"),
          detail: t("home.hero.patchedDetail", {
            patched: countLabel(counts.patched),
            extra,
            time: relativeTime(state.scanAt),
          }),
          actions: [heroAction(t("home.hero.action.checkAgain"), "check", false)],
        };
        showRing = true;
        ringRatio = progress > 0 ? counts.patched / progress : 1;
        ringLabel = `${counts.patched}/${progress}`;
      } else if (counts.leftUnchanged > 0) {
        view = {
          state: "success",
          icon: "✓",
          title: t("home.hero.noPatchNeededTitle"),
          detail: t("home.hero.noPatchNeededDetail"),
          actions: [heroAction(t("home.hero.action.checkAgain"), "check", false)],
        };
      } else {
        view = {
          state: "success",
          icon: "✓",
          title: t("home.hero.allSetTitle"),
          detail: t("home.hero.lastCheckedDetail", { time: relativeTime(state.scanAt) }),
          actions: [heroAction(t("home.hero.action.checkAgain"), "check", false)],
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
    setButtonLoading(checkButton, state.scanning, t("common.checking"));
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
        ? t("home.patchResult.noVerifiedApplied")
        : result.target === "selected"
          ? t("home.patchResult.selectedFinished")
          : t("home.patchResult.runFinished");
  }
  const message = $("patchResultMessage");
  if (message) {
    message.textContent =
      result.message ||
      (result.error
        ? t("home.toast.patchFailed", { error: result.error })
        : result.ok
          ? t("home.patchResult.defaultMessageOk")
          : t("home.patchResult.defaultMessageWarn"));
  }
  const meta = $("patchResultMeta");
  if (meta) {
    if (!counts || counts.total === 0) {
      meta.textContent = "";
    } else {
      const parts = [];
      if (counts.patched > 0) parts.push(t("home.patchResult.partPatched", { count: counts.patched }));
      if (counts.needed > 0) {
        parts.push(t("home.patchResult.partNeedPatching", { count: counts.needed }));
      }
      if (counts.unknown > 0) {
        parts.push(t("home.patchResult.partNotVerifiedYet", { count: counts.unknown }));
      }
      const unresolved = counts.notVerified - counts.unknown;
      if (unresolved > 0) {
        parts.push(t("home.patchResult.partNoVerifiedPatch", { count: unresolved }));
      }
      let text = parts.length > 0
        ? t("home.patchResult.parts", { parts: parts.join(t("home.patchResult.separator")) })
        : t("home.patchResult.noFilesChanged");
      if (counts.needed > 0 || counts.unknown > 0 || counts.notVerified > 0) {
        text += t("home.patchResult.openLogHint");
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
  const setTone = (node, tone) => {
    const stat = node.closest(".stat");
    if (!stat) return;
    if (tone) stat.dataset.tone = tone;
    else delete stat.dataset.tone;
  };
  if (!state.scan) {
    clearNumber(appNode);
    clearNumber(patchedNode);
    clearNumber(openNode);
    clearNumber(unverifiedNode);
    setTone(appNode, "");
    setTone(patchedNode, "");
    setTone(openNode, "");
    setTone(unverifiedNode, "");
    return;
  }
  const counts = scanCounts(state.scan);
  animateNumber(appNode, appGroups(state.scan).length);
  animateNumber(patchedNode, counts.patched);
  animateNumber(openNode, counts.needed);
  animateNumber(unverifiedNode, counts.notVerified);
  setTone(patchedNode, counts.patched > 0 ? "ok" : "");
  setTone(openNode, counts.needed > 0 ? "warn" : "");
  setTone(unverifiedNode, "");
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
    selectAll.textContent = allSelected ? t("home.toolbar.clearSelection") : t("home.toolbar.selectAll");
    selectAll.setAttribute("aria-pressed", allSelected ? "true" : "false");
  }
  if (count) {
    count.textContent = t("home.toolbar.selectedCount", {
      selected: selected.length,
      total: groups.length,
    });
  }
}

export function renderSelectionState() {
  document.querySelectorAll("#appGrid .app-card[data-app]").forEach((card) => {
    const selected = state.selectedApps.has(card.dataset.app);
    card.dataset.selected = selected ? "true" : "false";
    if (card.dataset.selectable === "true") {
      card.title = selected
        ? t("home.card.titleRemove", { app: card.dataset.app })
        : t("home.card.titleInclude", { app: card.dataset.app });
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
      empty.replaceChildren(makeLoading(t("home.loadingApps")));
    } else {
      empty.textContent = t("home.noAppsFound");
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
        ? t("home.card.titleRemove", { app: group.app })
        : t("home.card.titleInclude", { app: group.app })
      : "";

    const select = document.createElement("label");
    select.className = "app-select";
    select.title = selectable
      ? t("home.card.selectAria", { app: group.app })
      : t("home.nothingToCheckTitle");
    const check = document.createElement("input");
    check.type = "checkbox";
    check.className = "app-check";
    check.dataset.app = group.app;
    check.checked = selected;
    check.disabled = !selectable;
    check.setAttribute("aria-label", t("home.card.selectAria", { app: group.app }));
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
      detail.textContent = t("home.hero.needsPatchTitle", { count: group.needed });
    } else if (group.unknown > 0) {
      detail.textContent = t("home.hero.notVerifiedYetTitle", { count: group.unknown });
    } else if (group.unsupported > 0) {
      detail.textContent = t("home.card.needsNewerProfile", { count: group.unsupported });
    } else if (group.patched > 0) {
      detail.textContent = t("home.card.patched", { count: group.patched });
      const leftover = group.unverified + group.skipped;
      if (leftover > 0) detail.textContent += t("home.card.leftUnchanged", { count: leftover });
    } else if (group.notVerified > 0) {
      detail.textContent = t("home.card.noVerifiedPatch", { count: group.notVerified });
    } else {
      detail.textContent = t("home.card.noPatchNeeded");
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
      chip.textContent = t("home.chip.needsPatch");
    } else if (group.unknown > 0) {
      chip.className = "chip neutral";
      chip.textContent = t("home.chip.notVerified");
    } else if (group.unsupported > 0) {
      chip.className = "chip warn";
      chip.textContent = t("home.chip.unsupported");
    } else if (group.patched > 0) {
      chip.className = "chip ok";
      chip.textContent =
        group.unverified + group.skipped > 0
          ? t("home.chip.noActionNeeded")
          : t("home.chip.upToDate");
    } else if (group.notVerified > 0) {
      chip.className = "chip neutral";
      chip.textContent = t("home.chip.notVerified");
    } else {
      chip.className = "chip neutral";
      chip.textContent = t("home.chip.noPatchNeeded");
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
    meta.replaceChildren(
      makeLoading(state.scan ? t("common.refreshing") : t("common.checking"), "meta-loading")
    );
  } else if (state.patching) {
    meta.replaceChildren(makeLoading(t("common.patching"), "meta-loading"));
  } else if (state.scanError && !state.scan) {
    meta.textContent = t("home.scan.failed");
  } else {
    meta.textContent = t("home.scan.lastChecked", { time: relativeTime(state.scanAt) });
  }
}
