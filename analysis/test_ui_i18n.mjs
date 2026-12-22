// Node-only checks for the Tauri UI translation runtime (en and zh-CN).
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
import path from "node:path";

import en from "../ui/web/js/i18n/en.js";
import zhCN from "../ui/web/js/i18n/zh-CN.js";
import {
  UI_LANGUAGES,
  getLanguage,
  hasTranslation,
  normalizeLanguage,
  resolveUiLanguage,
  setLanguage,
  t,
} from "../ui/web/js/i18n/index.js";

const webDir = fileURLToPath(new URL("../ui/web/", import.meta.url));

/* Dictionary shape and parity. */
const enKeys = Object.keys(en).sort();
const zhKeys = Object.keys(zhCN).sort();
assert.deepEqual(zhKeys, enKeys, "zh-CN and en must define the same keys");

function forms(value) {
  return typeof value === "string" ? [value] : Object.values(value);
}

function placeholders(value) {
  const names = new Set();
  for (const text of forms(value)) {
    for (const match of String(text).matchAll(/\{(\w+)\}/g)) names.add(match[1]);
  }
  return [...names].sort();
}

for (const key of enKeys) {
  const enValue = en[key];
  const zhValue = zhCN[key];
  assert.ok(typeof enValue === "string" || (enValue && typeof enValue === "object"));
  assert.ok(typeof zhValue === "string" || (zhValue && typeof zhValue === "object"));
  for (const text of [...forms(enValue), ...forms(zhValue)]) {
    assert.equal(typeof text, "string", `${key}: forms must be strings`);
    assert.ok(text.trim().length > 0, `${key}: empty translation`);
  }
  assert.deepEqual(
    placeholders(zhValue),
    placeholders(enValue),
    `${key}: placeholder names differ between en and zh-CN`
  );
  if (typeof enValue === "object") {
    assert.ok("one" in enValue && "other" in enValue, `${key}: English plural needs one and other`);
  }
}

/* Static references from markup and modules. */
const html = readFileSync(path.join(webDir, "index.html"), "utf8");
const attrPattern = /\bdata-i18n(?:-aria-label|-title|-placeholder|-alt|-rich)?="([^"]+)"/g;
let htmlKeys = 0;
for (const match of html.matchAll(attrPattern)) {
  htmlKeys += 1;
  assert.ok(hasTranslation(match[1]), `index.html references missing key: ${match[1]}`);
}
assert.ok(htmlKeys > 100, "expected translated markup in index.html");

function jsFiles(dir) {
  const files = [];
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) files.push(...jsFiles(full));
    else if (entry.name.endsWith(".js")) files.push(full);
  }
  return files;
}

const keyPattern = /["']((?:common|nav|classic|update|adobeLang|home|install|topaz|plugins|options|popups|help|logs|time)\.[A-Za-z0-9_.-]+)["']/g;
const sourceKeys = new Set();
for (const file of jsFiles(path.join(webDir, "js"))) {
  if (file.includes(`${path.sep}i18n${path.sep}`)) continue;
  if (file.endsWith(`${path.sep}demo.js`)) continue;
  const source = readFileSync(file, "utf8");
  for (const match of source.matchAll(keyPattern)) sourceKeys.add(match[1]);
}
for (const key of sourceKeys) {
  assert.ok(hasTranslation(key), `UI JavaScript references missing key: ${key}`);
}

/* Language resolution, interpolation and plural forms. */
assert.equal(normalizeLanguage("zh_CN"), "zh-CN");
assert.equal(normalizeLanguage("zh-Hant-TW"), "zh-CN");
assert.equal(normalizeLanguage("en-GB"), "en");
assert.equal(normalizeLanguage("de-DE"), "");
assert.equal(normalizeLanguage(""), "");
assert.equal(resolveUiLanguage("zh-CN", "en-US"), "zh-CN");
assert.equal(resolveUiLanguage("en", "zh-CN"), "en");
assert.equal(resolveUiLanguage(null, "zh-Hans-CN"), "zh-CN");
assert.equal(resolveUiLanguage("not-a-language", "zh-CN"), "zh-CN");
assert.equal(resolveUiLanguage("not-a-language", "de-DE"), "en");
assert.equal(resolveUiLanguage("not-a-language", ""), "en");
for (const language of UI_LANGUAGES) {
  assert.equal(resolveUiLanguage(language.id, ""), language.id);
}

setLanguage("en");
assert.equal(getLanguage(), "en");
assert.equal(t("common.loading"), "Loading…");
assert.equal(t("home.hero.action.patchSelected", { count: 3 }), "Patch selected (3)");
assert.equal(t("home.hero.needsPatchTitle", { count: 1 }), "1 file needs patching");
assert.equal(t("home.hero.needsPatchTitle", { count: 2 }), "2 files need patching");
assert.equal(t("home.hero.needsPatchTitle", { count: 0 }), "0 files need patching");
assert.equal(t("common.fileCount", { count: 1 }), "1 file");
assert.equal(t("common.fileCount", { count: 4 }), "4 files");
assert.equal(t("update.available", { tag: "v9.9", version: "1.2.3" }),
  "GenP-Auto v9.9 is available. You are on v1.2.3.");
assert.equal(t("missing.key"), "missing.key");

setLanguage("zh-CN");
assert.equal(getLanguage(), "zh-CN");
assert.equal(t("common.loading"), "加载中…");
assert.equal(t("home.hero.action.patchSelected", { count: 3 }), "修补所选（3）");
assert.equal(t("home.hero.needsPatchTitle", { count: 1 }), "1 个文件需要修补");
assert.equal(t("home.hero.needsPatchTitle", { count: 2 }), "2 个文件需要修补");
assert.equal(t("common.fileCount", { count: 1 }), "1 个文件");
assert.equal(t("update.available", { tag: "v9.9", version: "1.2.3" }),
  "GenP-Auto v9.9 现已发布。你当前使用的是 v1.2.3。");
assert.equal(t("missing.key"), "missing.key");
setLanguage("en");

/* Dynamic key families: Adobe language labels, step labels and pop-up tools. */
globalThis.window = {
  matchMedia: () => ({ matches: false, addEventListener() {} }),
  location: { search: "" },
};
globalThis.document = { documentElement: { classList: { add() {} } } };
globalThis.localStorage = { getItem() { return null; }, setItem() {} };

const { LANGUAGES, STEP_NAMES, POPUP_TOOLS } = await import("../ui/web/js/state.js");
for (const [code, labelKey] of LANGUAGES) {
  assert.ok(hasTranslation(labelKey), `missing Adobe language label for ${code}: ${labelKey}`);
  assert.equal(labelKey, `adobeLang.${code}`);
}
assert.equal(STEP_NAMES.length, 5);
for (const key of STEP_NAMES) {
  assert.ok(hasTranslation(key), `missing step label: ${key}`);
}
for (const [toolKey, tool] of Object.entries(POPUP_TOOLS)) {
  for (const field of [tool.title, tool.lead, ...tool.points, tool.note, tool.action]) {
    assert.ok(hasTranslation(field), `missing pop-up tool text for ${toolKey}: ${field}`);
  }
}

process.stdout.write("RESULT: PASS\n");
