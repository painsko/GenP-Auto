/* GenP-Auto UI - Options screen. */

import { $, toast, makeLoading } from "../ui.js";
import { SCAN_OPTION_KEYS, state } from "../state.js";
import { invoke } from "../api.js";
import { startScan } from "./home.js";
import { t } from "../i18n/index.js";


export async function loadOptions() {
  if (state.optionsLoading) return;
  state.optionsLoading = true;
  state.optionsError = null;
  renderOptions();
  try {
    const result = await invoke("read_options");
    state.options = result.options || {};
    state.optionsLoaded = true;
  } catch (error) {
    state.optionsError = String(error);
    state.optionsLoaded = false;
  } finally {
    state.optionsLoading = false;
    renderOptions();
  }
}

export async function saveOptions(changedKey) {
  if (!state.options || state.optionsSaving) return;
  state.optionsSaving = true;
  state.optionsError = null;
  renderOptions();
  try {
    const result = await invoke("write_options", { options: state.options });
    if (result && result.options) state.options = result.options;
    if (SCAN_OPTION_KEYS.has(changedKey)) {
      setTimeout(() => startScan(Boolean(state.scan)), 250);
    }
  } catch (error) {
    state.optionsError = String(error);
    toast(t("options.saveFailed", { error }), true);
  } finally {
    state.optionsSaving = false;
    renderOptions();
  }
}

export function renderOptions() {
  const screen = $("screen-options");
  if (screen) {
    screen.setAttribute(
      "aria-busy",
      state.optionsLoading || state.optionsSaving ? "true" : "false"
    );
  }
  const switches = document.querySelectorAll("input[data-option]");
  const optionsReady = state.optionsLoaded && state.options;
  switches.forEach((input) => {
    const key = input.dataset.option;
    input.checked = Boolean(optionsReady && state.options[key]);
    input.disabled = !optionsReady || state.optionsLoading || state.optionsSaving;
  });
  const languageSelect = $("uiLanguageSelect");
  if (languageSelect) languageSelect.value = state.uiLanguage;
  const status = $("optionsStatus");
  if (!status) return;
  status.classList.toggle("is-busy", state.optionsLoading || state.optionsSaving);
  status.classList.remove("saved", "error");
  if (state.optionsLoading) {
    status.replaceChildren(makeLoading(t("options.loading")));
  } else if (state.optionsError) {
    status.classList.add("error");
    status.textContent = t("options.updateFailed", { error: state.optionsError });
  } else if (state.optionsSaving) {
    status.replaceChildren(makeLoading(t("options.saving")));
  } else if (optionsReady) {
    status.classList.add("saved");
    status.textContent = t("options.saved");
  } else {
    status.replaceChildren(makeLoading(t("options.loading")));
  }
}
