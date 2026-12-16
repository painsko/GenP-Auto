/* GenP-Auto UI - version comparison and update check. */

import { $, toast, setButtonLoading } from "./ui.js";
import { invoke } from "./api.js";
import { state } from "./state.js";


export function currentVersion() {
  return (state.boot && state.boot.config_version) || "4.2.2.8.1";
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
      text.textContent = `GenP-Auto ${state.update.tag} is available. You are on v${currentVersion()}.`;
    }
  }
  const button = $("helpCheckUpdateBtn");
  if (button) {
    setButtonLoading(button, state.update.loading, "Checking…");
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
        ? `Update available: ${result.tag}`
        : `You are using the latest version (v${currentVersion()}).`);
    }
  } catch (error) {
    const message = error && error.message ? error.message : String(error);
    state.update.checked = true;
    state.update.available = false;
    state.update.error = message;
    if (manual) toast(`Update check failed: ${message}`, true);
  } finally {
    state.update.loading = false;
    renderUpdateState();
  }
}
