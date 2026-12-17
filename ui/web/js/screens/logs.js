/* GenP-Auto UI - Log screen. */

import { $, makeLoading, setButtonLoading } from "../ui.js";
import { invoke } from "../api.js";
import { state } from "../state.js";
import { getLanguage, t } from "../i18n/index.js";


export async function loadLogs() {
  if (state.logsLoading) return;
  state.logsLoading = true;
  state.logsError = null;
  renderLogs();
  try {
    const result = await invoke("read_logs");
    state.logs = result && typeof result.text === "string" ? result.text : "";
    state.logsLoaded = true;
  } catch (error) {
    state.logsError = String(error);
    state.logsLoaded = true;
  } finally {
    state.logsLoading = false;
    renderLogs();
  }
}

export function renderLogs() {
  if (!state.logsLoaded && !state.logsLoading && !state.logsError) return;
  const view = $("logView");
  const meta = $("logMeta");
  if (!view || !meta) return;
  const card = $("logCard");
  if (card) card.setAttribute("aria-busy", state.logsLoading ? "true" : "false");
  const refresh = $("logRefreshBtn");
  if (refresh) {
    setButtonLoading(
      refresh,
      state.logsLoading,
      state.logsLoaded ? t("common.refreshing") : t("common.loading")
    );
    if (!state.logsLoading) refresh.disabled = false;
  }
  if (state.logsLoading) {
    meta.replaceChildren(
      makeLoading(state.logsLoaded ? t("logs.refreshing") : t("logs.loading"), "log-loading")
    );
  } else if (state.logsError) {
    meta.textContent = t("logs.loadFailed");
  } else {
    meta.textContent = t("logs.updated", {
      time: new Date().toLocaleTimeString(getLanguage()),
    });
  }
  view.classList.toggle("is-loading", state.logsLoading);
  if (state.logsLoading && !state.logs.trim()) {
    view.textContent = t("logs.loadingActivity");
  } else if (state.logsError) {
    view.textContent = state.logsError;
  } else if (state.logs && state.logs.trim()) {
    view.textContent = state.logs;
  } else {
    view.textContent = t("logs.empty");
  }
  if (!state.logsLoading) {
    view.scrollTop = view.scrollHeight;
  }
}
