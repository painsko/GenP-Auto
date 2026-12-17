/* GenP-Auto UI - translation runtime. English and Simplified Chinese. */

import en from "./en.js";
import zhCN from "./zh-CN.js";

export const UI_LANGUAGE_KEY = "genp-auto-ui-language";
export const UI_LANGUAGES = [
  { id: "en", label: "English" },
  { id: "zh-CN", label: "简体中文" },
];
export const DEFAULT_LANGUAGE = "en";

const dictionaries = { en, "zh-CN": zhCN };
let currentLanguage = DEFAULT_LANGUAGE;

const has = (object, key) => Object.prototype.hasOwnProperty.call(object, key);

export function normalizeLanguage(tag) {
  const value = String(tag || "").trim().replace(/_/g, "-").toLowerCase();
  if (!value) return "";
  if (value === "en" || value.startsWith("en-")) return "en";
  if (value === "zh" || value.startsWith("zh-")) return "zh-CN";
  return "";
}

export function resolveUiLanguage(stored, systemTag) {
  if (has(dictionaries, stored)) return stored;
  const normalized = normalizeLanguage(systemTag);
  if (normalized && has(dictionaries, normalized)) return normalized;
  return DEFAULT_LANGUAGE;
}

export function getLanguage() {
  return currentLanguage;
}

export function setLanguage(language) {
  if (has(dictionaries, language)) currentLanguage = language;
  return currentLanguage;
}

export function hasTranslation(key) {
  return has(en, key);
}

function interpolate(template, vars) {
  return String(template).replace(/\{(\w+)\}/g, (match, name) =>
    vars && has(vars, name) ? String(vars[name]) : match
  );
}

export function t(key, vars = {}) {
  if (!has(en, key)) return String(key);
  let entry = dictionaries[currentLanguage] && has(dictionaries[currentLanguage], key)
    ? dictionaries[currentLanguage][key]
    : en[key];
  if (entry !== null && typeof entry === "object") {
    let category = "other";
    try {
      category = new Intl.PluralRules(currentLanguage).select(Number(vars.count));
    } catch (error) {}
    entry = has(entry, category) ? entry[category] : entry.other;
  }
  if (entry === undefined || entry === null) return String(key);
  return interpolate(entry, vars);
}

const ATTRIBUTE_KEYS = [
  ["data-i18n-aria-label", "aria-label"],
  ["data-i18n-title", "title"],
  ["data-i18n-placeholder", "placeholder"],
  ["data-i18n-alt", "alt"],
];

/* Replace a rich element's text with its template while moving the existing
   slot children (em, strong, code) into the named {slot} positions. This
   keeps the markup in the template and lets a translation change word order
   without ever injecting HTML. */
function applyRichTranslation(element) {
  const template = t(element.dataset.i18nRich);
  const slots = new Map();
  element.querySelectorAll("[data-i18n-slot]").forEach((slot) => {
    slots.set(slot.dataset.i18nSlot, slot);
  });
  const fragment = document.createDocumentFragment();
  for (const part of template.split(/(\{[A-Za-z0-9_]+\})/g)) {
    const match = /^\{([A-Za-z0-9_]+)\}$/.exec(part);
    if (match && slots.has(match[1])) {
      fragment.appendChild(slots.get(match[1]));
      slots.delete(match[1]);
    } else if (part) {
      fragment.appendChild(document.createTextNode(part));
    }
  }
  element.replaceChildren(fragment);
}

export function applyTranslations(root = document) {
  if (!root || typeof root.querySelectorAll !== "function") return;
  root.querySelectorAll("[data-i18n]").forEach((element) => {
    element.textContent = t(element.dataset.i18n);
  });
  for (const [dataKey, attribute] of ATTRIBUTE_KEYS) {
    root.querySelectorAll(`[${dataKey}]`).forEach((element) => {
      element.setAttribute(attribute, t(element.getAttribute(dataKey)));
    });
  }
  root.querySelectorAll("[data-i18n-rich]").forEach(applyRichTranslation);
}

export function applyDocumentLanguage() {
  if (typeof document !== "undefined" && document.documentElement) {
    document.documentElement.lang = currentLanguage;
  }
}
