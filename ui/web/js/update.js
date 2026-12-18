/* GenP-Auto UI - version comparison and update check. */

import { $, toast, setButtonLoading } from "./ui.js";
import { invoke } from "./api.js";
import { state } from "./state.js";
import { t } from "./i18n/index.js";


export function currentVersion() {
  return (state.boot && state.boot.config_version) || "4.2.2.11";
}

export function versionParts(value) {
  return String(value || "")
    .trim()
    .replace(/^v/i, "")
    .replace(/[-+].*$/, "")
    .split(".")
    .filter(Boolean)
    .map((part) => {
      const number = Number.parseInt(part, 10);
      return Number.isFinite(number) ? number : 0;
    });
}

export function isNewerVersion(candidate, current) {
  const candidateParts = versionParts(candidate);
  const currentParts = versionParts(current);
  if (candidateParts.length === 0 || currentParts.length === 0) return false;
  const length = Math.max(candidateParts.length, currentParts.length);
  for (let index = 0; index < length; index += 1) {
    const next = candidateParts[index] || 0;
    const old = currentParts[index] || 0;
    if (next > old) return true;
    if (next < old) return false;
  }
  return false;
}

export function renderUpdateState() {
  const banner = $("updateBanner");
  const text = $("updateBannerText");
  if (banner) {
    const show = Boolean(state.update.available && state.update.tag && !state.update.dismissed);
    banner.hidden = !show;
    if (show && text) {
      text.textContent = t("update.available", { tag: state.update.tag, version: currentVersion() });
    }
  }
  const button = $("helpCheckUpdateBtn");
  if (button) {
    setButtonLoading(button, state.update.loading, t("common.checking"));
    if (!state.update.loading) button.disabled = false;
  }
}

export async function checkForUpdates(manual = false) {
  if (state.update.loading) return;
  state.update.loading = true;
  state.update.error = "";
  renderUpdateState();
  try {
    const result = await invoke("check_update");
    const available = Boolean(
      result && result.tag && result.url && isNewerVersion(result.tag, currentVersion()),
    );
    state.update.checked = true;
    state.update.available = available;
    state.update.tag = available ? result.tag : "";
    state.update.url = available ? result.url : "";
    if (available) state.update.dismissed = false;
    if (manual) {
      toast(available
        ? t("update.availableToast", { tag: result.tag })
        : t("update.latest", { version: currentVersion() }));
    }
  } catch (error) {
    const message = error && error.message ? error.message : String(error);
    state.update.checked = true;
    state.update.available = false;
    state.update.error = message;
    if (manual) toast(t("update.checkFailed", { error: message }), true);
  } finally {
    state.update.loading = false;
    renderUpdateState();
  }
}
