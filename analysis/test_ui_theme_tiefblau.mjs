// Guard the Tiefblau production theme (round 2, variant G): both light and
// dark use the blue-grey canvas and the dark tinted navigation pane. The
// sidebar tokens must keep AA-readable text at both ends of their gradients.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const css = readFileSync(new URL("../ui/web/styles.css", import.meta.url), "utf8");

function blockAfter(source, needle) {
  const start = source.indexOf(needle);
  assert.notEqual(start, -1, `missing ${needle}`);
  const open = source.indexOf("{", start);
  assert.notEqual(open, -1, `missing opening brace after ${needle}`);
  let depth = 0;
  for (let i = open; i < source.length; i += 1) {
    if (source[i] === "{") depth += 1;
    else if (source[i] === "}") {
      depth -= 1;
      if (depth === 0) return source.slice(open + 1, i);
    }
  }
  assert.fail(`unclosed block after ${needle}`);
}

function token(block, name) {
  const match = block.match(new RegExp(`--${name}\\s*:\\s*([^;]+);`));
  assert.ok(match, `missing --${name}`);
  return match[1].replace(/\s+/g, " ").trim();
}

function rule(cssSource, selector) {
  const escaped = selector.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const pattern = new RegExp(`(?:^|\\n)${escaped}\\s*\\{([^}]*)\\}`, "g");
  const bodies = [...cssSource.matchAll(pattern)].map((match) => match[1]);
  assert.ok(bodies.length > 0, `missing CSS rule for ${selector}`);
  return bodies.join("\n");
}

const light = blockAfter(css, ":root {");
const dark = blockAfter(css, '[data-theme="dark"] {');

const themes = [
  {
    name: "light",
    block: light,
    body: ["rgba(10, 80, 160, 0.2)", "#dde8f3", "#e8eef5", "#f2f3f3"],
    sidebar: ["rgba(22, 41, 64, 0.97)", "rgba(16, 31, 50, 0.97)"],
    sidebarLine: "transparent",
    bar: "7cc8ff",
    surfaces: ["162940", "101f32"],
    colors: {
      ink: "eef4fa",
      "brand-ink": "f4f8fc",
      muted: "9bb0c5",
      "nav-ink": "dfe9f3",
      accent: "7cc8ff",
      caption: "8ea3b8",
      "classic-ink": "9bb0c5",
      "classic-hover-ink": "f4f8fc",
    },
  },
  {
    name: "dark",
    block: dark,
    body: ["rgba(76, 194, 255, 0.08)", "#141a22", "#171a1e", "#191817"],
    sidebar: ["rgba(10, 15, 22, 0.96)", "rgba(9, 13, 18, 0.96)"],
    sidebarLine: "rgba(255, 255, 255, 0.06)",
    bar: "4cc2ff",
    surfaces: ["0a0f16", "090d12"],
    colors: {
      ink: "f2f2f2",
      "brand-ink": "f2f2f2",
      muted: "b8b8b8",
      "nav-ink": "f2f2f2",
      accent: "7cc8ff",
      caption: "8f8f8f",
      "classic-ink": "93a7b8",
      "classic-hover-ink": "f2f2f2",
    },
  },
];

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

for (const theme of themes) {
  const bodyGradient = token(theme.block, "body-gradient");
  const sidebarGradient = token(theme.block, "sidebar-bg");
  for (const part of theme.body) {
    assert.ok(bodyGradient.includes(part), `${theme.name} body gradient must include ${part}`);
  }
  for (const part of theme.sidebar) {
    assert.ok(sidebarGradient.includes(part), `${theme.name} sidebar gradient must include ${part}`);
  }
  assert.equal(token(theme.block, "sidebar-line"), theme.sidebarLine);
  assert.equal(token(theme.block, "sidebar-bar").toLowerCase(), `#${theme.bar}`);
  assert.equal(token(theme.block, "sidebar-hover"), theme.name === "light" ? "rgba(255, 255, 255, 0.08)" : "rgba(255, 255, 255, 0.06)");
  assert.equal(token(theme.block, "sidebar-active"), theme.name === "light" ? "rgba(255, 255, 255, 0.13)" : "rgba(255, 255, 255, 0.09)");
  assert.equal(token(theme.block, "sidebar-separator"), theme.name === "light" ? "rgba(255, 255, 255, 0.09)" : "rgba(255, 255, 255, 0.08)");
  for (const [name, hex] of Object.entries(theme.colors)) {
    assert.equal(token(theme.block, `sidebar-${name}`).toLowerCase(), `#${hex}`, `${theme.name} --sidebar-${name}`);
    for (const surface of theme.surfaces) {
      assert.ok(
        contrast(hex, surface) >= 4.5,
        `${theme.name} --sidebar-${name} falls below 4.5:1 on #${surface}`,
      );
    }
  }
}

// The sidebar rules must consume the sidebar tokens rather than the content
// ink tokens, which are tuned for the light/dark content background.
assert.match(rule(css, ".sidebar"), /color:\s*var\(--sidebar-ink\);/);
assert.match(rule(css, ".sidebar"), /background:\s*var\(--sidebar-bg\);/);
assert.match(rule(css, ".brand-copy strong"), /color:\s*var\(--sidebar-brand-ink\);/);
assert.match(rule(css, ".brand-copy span"), /color:\s*var\(--sidebar-muted\);/);
assert.match(rule(css, ".nav-item"), /color:\s*var\(--sidebar-nav-ink\);/);
assert.match(rule(css, ".nav-item:hover"), /background:\s*var\(--sidebar-hover\);/);
assert.match(rule(css, ".nav-item.active"), /background:\s*var\(--sidebar-active\);/);
assert.match(rule(css, ".nav-caption"), /color:\s*var\(--sidebar-caption\);/);
assert.match(rule(css, ".nav-separator"), /background:\s*var\(--sidebar-separator\);/);
assert.match(rule(css, ".nav-item::before"), /background:\s*var\(--sidebar-bar\);/);
assert.match(rule(css, ".nav-item.active .nav-icon"), /color:\s*var\(--sidebar-accent\);/);
assert.match(rule(css, ".classic-button"), /color:\s*var\(--sidebar-classic-ink\);/);
const classicHover = rule(css, ".classic-button:hover");
assert.match(classicHover, /background:\s*var\(--sidebar-hover\);/);
assert.match(classicHover, /color:\s*var\(--sidebar-classic-hover-ink\);/);
assert.match(css, /\nbody\s*\{\s*\n\s*background:\s*var\(--body-gradient\);/);

// The old light sidebar tokens must not linger and mix with the tinted pane.
assert.ok(!css.includes("var(--nav-hover)"), "old --nav-hover token must stay removed");
assert.ok(!css.includes("var(--nav-active)"), "old --nav-active token must stay removed");
assert.ok(!css.includes("var(--separator)"), "old --separator token must stay removed");
assert.ok(!css.includes("rgba(255, 255, 255, 0.56)"), "old light translucent sidebar must stay gone");

console.log("RESULT: PASS");
