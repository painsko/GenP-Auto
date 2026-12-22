// Guard the 2026-12-20 UI polish pass: one calm summary strip on Home,
// state-tinted numbers, a quiet Topaz model list and host counts on Plugins.
// Node only, no dependencies.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import en from "../ui/web/js/i18n/en.js";
import zhCN from "../ui/web/js/i18n/zh-CN.js";

const read = (rel) => readFileSync(new URL(`../${rel}`, import.meta.url), "utf8");
const css = read("ui/web/styles.css");
const home = read("ui/web/js/screens/home.js");
const topaz = read("ui/web/js/screens/topaz.js");
const plugins = read("ui/web/js/screens/plugins.js");
const html = read("ui/web/index.html");

function mediaBlocks(source, needle) {
  const blocks = [];
  let index = source.indexOf(needle);
  while (index !== -1) {
    const open = source.indexOf("{", index);
    assert.notEqual(open, -1, `Unclosed media query at ${index}`);
    let depth = 0;
    let end = -1;
    for (let i = open; i < source.length; i += 1) {
      if (source[i] === "{") depth += 1;
      else if (source[i] === "}") {
        depth -= 1;
        if (depth === 0) {
          end = i;
          break;
        }
      }
    }
    assert.notEqual(end, -1, `Unclosed media block at ${index}`);
    blocks.push(source.slice(open + 1, end));
    index = source.indexOf(needle, end + 1);
  }
  return blocks;
}

// Home: one bordered summary strip, four cells on wide windows and 2 x 2 below 980 px.
const statsRules = [...css.matchAll(/\.stats\s*\{([^}]*)\}/g)].map((match) => match[1]);
const statsRule = statsRules.find((rule) => /grid-template-columns:\s*repeat\(4, minmax\(0, 1fr\)\)/.test(rule));
assert.ok(statsRule, ".stats base rule missing the four-column strip");
assert.match(statsRule, /border:\s*1px solid var\(--line\)/);
const compactBlocks = mediaBlocks(css, "@media (max-width: 980px)");
const statBlock = compactBlocks.find((block) => block.includes(".stat:nth-child(odd)"));
assert.ok(statBlock, "the 980 px block must keep the summary strip in two columns");
assert.match(statBlock, /\.stats\s*\{\s*grid-template-columns:\s*repeat\(2, minmax\(0, 1fr\)\);/);
assert.match(statBlock, /\.stat:nth-child\(odd\)\s*\{\s*border-left:\s*0;/);
assert.match(statBlock, /\.stat:nth-child\(n \+ 3\)\s*\{\s*border-top:\s*1px solid var\(--line\);/);
assert.ok(!/\.stats,\s*\n\s*\.tool-grid,\s*\n\s*\.help-grid/.test(css), "the old one-column stats stack must stay gone");

// State is shown with a number tone, not by colouring or replacing the whole row.
assert.match(home, /stat\.dataset\.tone = tone/);
assert.match(home, /setTone\(patchedNode, counts\.patched > 0 \? "ok" : ""\)/);
assert.match(home, /setTone\(openNode, counts\.needed > 0 \? "warn" : ""\)/);
assert.match(css, /\.stat\[data-tone="ok"\] strong\s*\{\s*color:\s*var\(--success-ink\);/);
assert.match(css, /\.stat\[data-tone="warn"\] strong\s*\{\s*color:\s*var\(--warn-ink\);/);

// Hover lift is limited to cards that actually react to a click/selection.
assert.match(css, /\.app-card\[data-selectable="false"\]:hover\s*\{[^}]*transform:\s*none;/);

// Disabled secondary buttons read as disabled; loading buttons keep their own state.
assert.match(css, /\.secondary:disabled:not\(\.is-loading\)\s*\{/);

// Captions (nav groups, wizard steps, hints) must stay AA-readable on light surfaces.
const lightFaint = css.match(/--faint:\s*#([0-9a-fA-F]{6});/);
assert.ok(lightFaint, "light --faint token missing");
const channel = (value) => {
  const c = value / 255;
  return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
};
const luminance = (hex) => {
  const [r, g, b] = [0, 2, 4].map((i) => channel(parseInt(hex.slice(i, i + 2), 16)));
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
const contrast = (a, b) => {
  const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
};
for (const surface of ["f9f9f9", "eaf0f8", "ffffff"]) {
  assert.ok(
    contrast(lightFaint[1], surface) >= 4.5,
    `light --faint falls below 4.5:1 on #${surface}`,
  );
}

// Topaz: model actions are secondary, finished models are a status pill.
assert.ok(!topaz.includes('el("button", "primary small", label)'), "Topaz model rows must not use primary buttons");
assert.match(topaz, /el\("button", "secondary small", label\)/);
assert.match(topaz, /el\("span", "topaz-chip is-installed", label\)/);
assert.match(css, /\.topaz-download-row \+ \.topaz-download-row\s*\{/);
assert.match(html, /id="topazModelMeta"/);
assert.match(topaz, /t\("topaz\.metaProducts"/);
assert.match(topaz, /t\("topaz\.metaModels"/);
assert.ok(!topaz.includes("data.message"), "Topaz meta must be localized, not the raw engine message");
assert.ok(!plugins.includes("data.message"), "Plugins meta must be localized, not the raw engine message");

// Plugins: host tabs show a per-host count and expose it to assistive tech.
assert.match(plugins, /el\("span", "plugin-host-count", String\(count\)\)/);
assert.match(plugins, /chip\.setAttribute\("aria-controls", "pluginsGrid"\)/);
assert.match(plugins, /parts\.push\(t\("plugins\.hostSuitesCount", \{ count \}\)\)/);
assert.match(plugins, /t\("plugins\.metaSuites"/);
assert.match(css, /\.plugin-host-count\s*\{/);
assert.match(html, /id="pluginsGrid" role="tabpanel"/);

// Status pills carry installed + patch state in one chip. The old separate
// patch line is gone; its full sentence stays reachable as the chip title.
for (const source of [topaz, plugins]) {
  assert.ok(!source.includes("topaz-patchline"), "the redundant status line must stay removed");
  assert.ok(!source.includes("topaz-dot"), "the old status dot must stay removed");
  assert.match(source, /statusChip\.title = summary\.detail \|\| summary\.label/);
  assert.match(source, /`topaz-chip (?:plugin-status-chip )?is-\$\{summary\.tone\}`/);
}
assert.ok(!css.includes(".topaz-patchline"), "old patch line CSS must stay removed");
assert.ok(!css.includes(".topaz-dot"), "old status dot CSS must stay removed");
assert.match(css, /\.topaz-chip\.is-installed,\s*\n\.topaz-chip\.is-ok\s*\{/);
assert.match(css, /\.topaz-chip\.is-warn\s*\{/);
assert.match(css, /\.topaz-chip\.is-info\s*\{/);
assert.match(topaz, /t\("topaz\.state\.installedPatched"\)/);
assert.match(topaz, /t\("topaz\.state\.notPatched"\)/);
assert.match(topaz, /t\("topaz\.state\.modified"\)/);
assert.match(topaz, /t\("topaz\.state\.noPatch"\)/);
assert.match(topaz, /t\("topaz\.patchPackVersion"/);
assert.ok(!topaz.includes('el("p", "meta", version)'), "installed-only version meta replaces the old duplicate");
assert.match(plugins, /t\("plugins\.state\.installedPatched"\)/);
assert.match(plugins, /t\("plugins\.state\.notPatched"\)/);
assert.match(plugins, /t\("plugins\.state\.modified"\)/);
assert.match(plugins, /t\("plugins\.state\.untracked"\)/);
assert.match(plugins, /t\("plugins\.state\.noPatch"\)/);
assert.match(plugins, /t\("plugins\.version", \{ version \}\)/);
// The longer state pills need the single-column card grid at the 920 px minimum.
assert.ok(
  mediaBlocks(css, "@media (max-width: 980px)").some((block) =>
    /\.topaz-grid\s*\{\s*grid-template-columns:\s*minmax\(0, 1fr\);/.test(block),
  ),
  "Topaz and Plugins cards must stack at 980 px",
);
assert.ok(
  !mediaBlocks(css, "@media (max-width: 700px)").some((block) => block.includes(".topaz-grid")),
  "the old 700 px card breakpoint must stay gone",
);

for (const key of [
  "topaz.metaProducts",
  "topaz.metaModels",
  "topaz.state.installedPatched",
  "topaz.state.notPatched",
  "topaz.state.modified",
  "topaz.state.noPatch",
  "topaz.patchPackVersion",
  "plugins.hostSuitesCount",
  "plugins.metaSuites",
  "plugins.version",
  "plugins.state.installedPatched",
  "plugins.state.notPatched",
  "plugins.state.modified",
  "plugins.state.untracked",
  "plugins.state.noPatch",
]) {
  assert.ok(Object.prototype.hasOwnProperty.call(en, key), `en is missing ${key}`);
  assert.ok(Object.prototype.hasOwnProperty.call(zhCN, key), `zh-CN is missing ${key}`);
}

console.log("RESULT: PASS");
