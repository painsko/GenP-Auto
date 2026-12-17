/* GenP-Auto UI - DOM helpers, theme, toast and loading state. */

import { DEMO, THEME_KEY, THEME_CHOICES, systemDark, state } from "./state.js";
import { invoke } from "./api.js";
import { t } from "./i18n/index.js";


export const $ = (id) => document.getElementById(id);

export function resolveTheme(preference) {
  if (preference === "dark") return "dark";
  if (preference === "light") return "light";
  return systemDark && systemDark.matches ? "dark" : "light";
}

export function applyTheme(preference, persist = false) {
  const pref = THEME_CHOICES.includes(preference) ? preference : "system";
  const resolved = resolveTheme(pref);
  state.theme = pref;
  const root = document.documentElement;
  root.dataset.theme = resolved;
  root.dataset.themePreference = pref;
  root.style.colorScheme = resolved;
  if (persist) {
    try {
      localStorage.setItem(THEME_KEY, pref);
    } catch (error) {}
  }
  document.querySelectorAll("[data-theme-choice]").forEach((button) => {
    button.setAttribute("aria-pressed", button.dataset.themeChoice === pref ? "true" : "false");
  });
  if (!DEMO) {
    invoke("set_theme", { theme: pref }).catch(() => {});
  }
}

export function toast(message, isError = false) {
  const element = $("toast");
  const text = $("toastText");
  if (text) text.textContent = message;
  else element.textContent = message;
  element.classList.toggle("error", isError);
  element.classList.add("show");
  clearTimeout(toast.timer);
  toast.timer = setTimeout(() => element.classList.remove("show"), 4200);
}

export function makeSpinner() {
  const spinner = document.createElement("span");
  spinner.className = "spinner";
  spinner.setAttribute("aria-hidden", "true");
  return spinner;
}

export function makeLoading(label, className = "") {
  const wrapper = document.createElement("span");
  wrapper.className = `loading-inline${className ? ` ${className}` : ""}`;
  wrapper.setAttribute("role", "status");
  const text = document.createElement("span");
  text.textContent = label;
  wrapper.append(makeSpinner(), text);
  return wrapper;
}

export function setButtonLoading(button, loading, busyLabel = t("common.working")) {
  if (!button) return;
  if (loading) {
    if (!button.dataset.idleLabel) {
      button.dataset.idleLabel = button.textContent.trim();
    }
    button.disabled = true;
    button.classList.add("is-loading");
    button.setAttribute("aria-busy", "true");
    if (button.dataset.busyLabel === busyLabel && button.querySelector(".spinner")) return;
    button.dataset.busyLabel = busyLabel;
    const text = document.createElement("span");
    text.textContent = busyLabel;
    button.replaceChildren(makeSpinner(), text);
    return;
  }
  button.classList.remove("is-loading");
  button.removeAttribute("aria-busy");
  delete button.dataset.busyLabel;
  if (button.dataset.idleLabel && button.textContent.trim() !== button.dataset.idleLabel) {
    button.textContent = button.dataset.idleLabel;
  }
}

export function makeNode(tag, className = "", text = null) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (text !== null) element.textContent = text;
  return element;
}

export function makePopupActionButton(action, label, primary = false, options = {}) {
  const button = makeNode("button", primary ? "primary" : "secondary");
  button.type = "button";
  button.dataset.popupAction = action;
  button.dataset.popupLabel = options.popupLabel || label;
  if (options.arg !== undefined) button.dataset.popupArg = options.arg;
  if (options.list) button.dataset.popupList = options.list;
  if (options.input) button.dataset.popupInput = options.input;
  if (options.alwaysDisabled) button.dataset.alwaysDisabled = "true";
  if (options.title) button.title = options.title;
  button.appendChild(makeNode("span", "", label));
  return button;
}

export function animateNumber(element, target) {
  if (!element) return;
  const next = String(target);
  if (element.dataset.value === next) return;
  const from = Number(element.dataset.value || 0);
  element.dataset.value = next;
  const start = performance.now();
  const duration = 420;
  function tick(now) {
    const progress = Math.max(0, Math.min(1, (now - start) / duration));
    const eased = 1 - Math.pow(1 - progress, 3);
    element.textContent = String(Math.round(from + (target - from) * eased));
    if (progress < 1) requestAnimationFrame(tick);
  }
  requestAnimationFrame(tick);
}

export function clearNumber(element) {
  if (!element) return;
  element.dataset.value = "";
  element.textContent = "–";
}

export async function openClassic(tab = null) {
  try {
    await invoke("open_classic", { tab });
    toast(tab ? t("classic.openedTab") : t("classic.opened"));
  } catch (error) {
    toast(String(error), true);
  }
}

/* ------------------------------------------------------------------ */
/* Rendering                                                           */
/* ------------------------------------------------------------------ */

export function renderBrand() {
  const brandVersion = $("brandVersion");
  if (!brandVersion) return;
  if (!state.boot) {
    brandVersion.replaceChildren(makeLoading(t("common.loading")));
    return;
  }
  const version = state.boot.config_version ? `v${state.boot.config_version}` : "GenP-Auto";
  brandVersion.textContent = version;
}
