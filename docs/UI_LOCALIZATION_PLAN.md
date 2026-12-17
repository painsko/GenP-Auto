# Main UI localization plan (zh-CN first)

Status: implemented 2026-12-17 on `feat/ui-i18n`, merged to `main`, and
accepted for a later release by the maintainer on 2026-12-17. `v4.2.2.10`
stays the published release; no version or date is set yet. See UI.md and
VERIFICATION.md section 25 for the result.

Scope of this round: translate the Tauri main UI (`ui/web`) to Simplified
Chinese and let the user choose the display language inside the app. The
installer, the AutoIt engine, the classic AutoIt window, and the documentation
are not part of this round. The design leaves a clean hook for an installer
language option later (section 9).

## 1. Goal

The Tauri window is fully usable in Simplified Chinese (zh-CN). English stays
the default for every other language and its text is unchanged. A user can
switch the display language at any time under Options and the choice survives
a restart.

Acceptance in one sentence: with `zh-CN` selected, every string authored by the
Tauri frontend is Chinese, except brand names, paths, URLs, version numbers,
option identifiers, and engine output; with `en` selected, the UI is text-for-
text identical to today.

## 2. Scope

In this round:

- The frontend in `ui/web`: `index.html`, the 14 modules in `ui/web/js`, and
  `styles.css`.
- A display-language setting, its persistence, and a selector on the Options
  screen.
- Chinese fonts and layout review for both themes at the default window size
  and at the minimum size.
- Automated checks for dictionary completeness and placeholders; verification
  notes.

Not in this round:

- Messages, log lines, and status text produced by the AutoIt engine. The UI
  receives them through `message` fields and the log files and shows them as
  they are. They stay English for now. See section 4.7.
- The classic AutoIt window (`Open full window`).
- The installer wizard, its licence and credits pages, and its language dialog.
- `README.md`, `AGB`, `CREDITS`, release notes.
- Traditional Chinese (`zh-TW`) and any other new language. The same dictionary
  layout makes it a later data-only addition.

## 3. Current state

Facts gathered on 2026-12-17; counts are grep heuristics, not the final key
count.

| Area | Location | Rough size |
|---|---|---|
| Static markup | `ui/web/index.html` | 170 text nodes plus 13 `aria-label` / `title` / `placeholder` / `alt` strings; `<html lang="en">` |
| Home | `ui/web/js/screens/home.js` | 54 multi-word literals, 36 direct text writes; hero states, stats, app cards, toasts, relative time |
| Pop-up fixes | `ui/web/js/screens/popups.js` | 107 multi-word literals, 25 direct text writes; the largest screen |
| Topaz | `ui/web/js/screens/topaz.js` | 30 multi-word literals, 20 direct text writes; product status, action buttons, model notes |
| Install | `ui/web/js/screens/install.js` | 9 multi-word literals, 15 direct text writes; manifest and wizard states |
| Shared display data | `ui/web/js/state.js` | 47 literals in `POPUP_TOOLS` (5 tools with title, lead, 3 points, note, action), `STEP_NAMES`, selection helpers |
| Log / Options / Help / Update | `logs.js`, `options.js`, `help.js`, `update.js` | small, but every loading, empty, error, and saved state is text |
| Shared helpers | `ui/web/js/ui.js`, `boot.js`, `events.js` | button loading labels, toast calls, generic strings |

`ui/web/js/demo.js` has about 90 more literals, but they are demo fixture data
(app names, paths, fake logs). They are not UI copy and are not translated.

What does not exist yet:

- No i18n module, no `t()`, no dictionaries, no `data-i18n` attributes, no
  language entry in `state`.
- Theme is the existing precedent for a local preference: `genp-auto-theme` in
  `localStorage` plus the native `set_theme` command. Language only needs the
  local part.
- `state.selectedLang` is the Adobe application language for the Install
  screen (`LANGUAGES`, including `zh_CN` and `zh_TW`). It is sent to the engine
  and must not be confused with the UI language. The current Install label
  "Language" needs a clearer name (section 4.5).
- `bootstrap.system_language` comes from `GetUserDefaultLocaleName` but is only
  used for `selectedLang` today.
- `--font` is `"Segoe UI Variable Text", "Segoe UI Variable", "Segoe UI",
  system-ui, -apple-system, sans-serif`; there is no explicit CJK font. The log
  view uses `Cascadia Mono`, `Consolas`, `Courier New`, monospace.
- `ui/src-tauri/tauri.conf.json` serves `../web` directly as `frontendDist`;
  there is no bundler and no npm dependency. Anything loaded by the page must
  be plain HTML, CSS, or ES modules.
- Frontend text is authored in many places: static HTML, `render*` functions,
  event handlers, helper functions, `title` attributes, toasts, and the display
  fields of `POPUP_TOOLS`.
- Engine output shown verbatim in the UI: `scan.message`, `patch.message`,
  install progress messages and phases, Topaz action messages, and the whole
  Log screen. Rust host errors such as "GenP-Auto engine not found." arrive as
  rejected promises and are shown through the same error paths.
- The installer has no app-language setting. Its `[Languages]` are `de` and
  `en`; the language dialog only picks the wizard language and the licence and
  credits files. `tools/InnoSetup7/Languages/ChineseSimplified.isl` is already
  available for the later installer step.

## 4. Design

### 4.1 One codebase, one EXE

Do not fork a Chinese build. Both languages live in the same frontend, and the
language is data chosen at runtime. No new dependency, no build step, no version
bump.

Language identifiers: `en` and `zh-CN` (BCP 47 style, hyphen). Normalize input
by replacing `_` with `-`. Any `zh-*` maps to `zh-CN` for now; every other
value maps to `en`. Keep these identifiers separate from the Adobe codes
(`en_US`, `zh_CN`, `ALL`) used by `state.selectedLang`.

### 4.2 Modules and dictionary format

Proposed files:

```text
ui/web/js/i18n/index.js     t(), setLanguage(), getLanguage(), applyTranslations(), normalizeLanguage()
ui/web/js/i18n/en.js        English dictionary, source of truth for the original text
ui/web/js/i18n/zh-CN.js     Simplified Chinese dictionary
```

Dictionaries are plain ES modules with dotted keys. No `fetch`, no JSON
import, no loader:

```js
// ui/web/js/i18n/en.js
export default {
  "nav.home": "Home",
  "common.working": "Working...",
  "home.appCount": { one: "{count} app", other: "{count} apps" },
  "update.available": "GenP-Auto {tag} is available. You are on v{version}.",
};
```

`t(key, vars)` looks up the current dictionary, falls back to `en` for a
missing key, and finally returns the key itself so a gap is visible but never
throws. Values are always assigned through `textContent` (or `replaceChildren`),
never through `innerHTML`.

- Interpolation: `{name}` is replaced from `vars`. Placeholder names must match
  between `en` and `zh-CN`.
- Plurals: an entry may be `{ one, other }`; `Intl.PluralRules(locale)` selects
  the form. Chinese only needs `other`. This covers existing helpers such as
  `countLabel(count, one, many)` and the `file(s)` concatenations.
- Counts and dates are formatted at render time with the active locale, not
  baked into stored strings.

### 4.3 Static HTML

- `data-i18n="key"` on the element whose `textContent` is the translation.
- `data-i18n-aria-label`, `data-i18n-title`, `data-i18n-placeholder`,
  `data-i18n-alt` for attributes that carry text.
- Only put `data-i18n` on an element that contains nothing but its text. Many
  markup elements mix an icon `<span>` or a spinner with a label; those get an
  extra `<span data-i18n="...">label</span>` so replacing the text cannot
  remove the icon. This is the main static-markup trap.
- A few paragraphs contain inline `<em>` or `<strong>` (for example the Install
  help sentence). Do not inject HTML from a dictionary. Use named slots: the
  dictionary value contains `{action}` style tokens, and a small helper builds
  a `DocumentFragment` from the text, moving the existing child element into
  each slot. This keeps word order free for the translator and keeps the markup
  in the template.
- `applyTranslations(document)` runs once at startup and again on every
  language switch. Dynamic markup produced by `render()` call sites uses `t()`
  directly, so a later `render()` cannot undo the static pass.

### 4.4 Dynamic JavaScript

Replace English literals in `render*` functions, event handlers, helpers, toasts
and attribute assignments with `t("key", vars)` calls. String concatenation
around a translated part becomes one template entry.

The following data structures need a small refactor:

- `STEP_NAMES` becomes display keys for the existing phase codes. The phase
  codes, `PHASE_INDEX` and `STEP_NAMES` index order stay unchanged because the
  counting logic depends on them; only the visible label goes through `t()`.
- `POPUP_TOOLS`: the fields `title`, `lead`, `points`, `note`, `action` are
  display text. Move them to dictionary entries (for example
  `popups.hosts.lead`) and keep `classicTab` and the tool keys untouched. All
  readers of those fields in `popups.js` switch to `t()`.
- `countLabel` and similar helpers become plural-aware `t()` calls.
- `relativeTime()` and the `toLocaleTimeString()` calls take the active UI
  locale instead of the ambient default.
- Default labels such as the `"Working..."` default in `setButtonLoading()`
  become keys at the point of use.

Do not translate internal values: file status values (`Patched`,
`Unpatched`, `Unknown`, `Unverified`, `Modified`, `Skipped`, `Not required`,
`Unsupported`), phase keys, option keys, Topaz ids, engine paths, URLs, version
numbers, Adobe and Topaz product names, `Good1`, `NGL`, `UXP`, `WinTrust`,
`hosts`, file names. Where a screen shows a label derived from a status or
phase code, that label goes into the dictionary and the code branch stays as it
is. Status counting and selection tests must keep passing unchanged.

Rule about state: store data or codes, never already-formatted translated
sentences. Anything rendered later is formatted with the current language at
render time, so switching language does not leave stale text behind. Short-lived
error strings copied from exceptions are data from the engine or Rust and stay
as they are.

### 4.5 Language selection and persistence

- `state.uiLanguage`, with `uiLanguage` kept separate from `selectedLang`.
- Initial resolution, in this order: valid stored value from `localStorage`
  key `genp-auto-ui-language`; otherwise the Windows UI language via
  `navigator.language` (`zh-*` becomes `zh-CN`, everything else `en`); otherwise
  `en`. Read it synchronously at the top of `boot()` before the first render so
  there is no English flash. `localStorage` access is wrapped in `try/catch`
  like the theme code. Unknown stored values are ignored.
- The Adobe application language default from `bootstrap.system_language` stays
  exactly as it is. It is not the UI language default.
- New control in the Options screen, Appearance group: `Display language` /
  `显示语言`, a `<select id="uiLanguageSelect">` with the options in their own
  language: `English`, `简体中文`. Native labels stay readable no matter which
  language is active.
- On change: set `state.uiLanguage`, persist, set `document.documentElement.lang`,
  run `applyTranslations(document)`, then `render()`. All screens are rebuilt by
  the existing `render()`; no reload and no restart.
- The Install screen label "Language" (`#langSelect`, the Adobe app language)
  becomes "Adobe app language", so the two language controls cannot be confused.
- Persistence is local to the WebView profile, like the theme. No Rust command,
  no `config.ini` key and no engine change is needed for this round.
- Later installer hook: the installer would write a default the app reads during
  `bootstrap`; resolution gains it as a fallback below the stored user choice.
  This round only leaves that spot in `resolveUiLanguage()`.

### 4.6 HTML lang, fonts, layout

- `<html lang>` follows the active language (`en` or `zh-CN`). Screen readers
  and `:lang(...)` CSS rely on it. The document title stays the brand
  `GenP-Auto`.
- Add CJK faces to `--font` after the Segoe entries, before `sans-serif`:
  `"Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans SC"`. Latin text keeps
  Segoe, missing Han glyphs fall back to YaHei on Windows. Add the same
  fallbacks to the monospace log font. Do not bundle a CJK font: size and
  licence.
- Review `letter-spacing`, `text-transform`, line height, `white-space: nowrap`
  spots, the theme switcher and buttons at 1080 x 760 and at the 920 x 640
  minimum, in light and dark. Chinese needs less width in most places but some
  nowrap pills and the sidebar can still be tight. Use `:lang(zh-CN)` overrides
  only where the visual review shows a problem; do not pre-emptively change
  English styling.
- CSS `content` strings are icon glyphs only, nothing to translate.
- All new files and edits are UTF-8 without BOM. Some console output on this
  machine displays the existing UTF-8 characters as mojibake; that is a display
  artifact, not file content to "fix".

### 4.7 What stays English in this round

- Engine log lines, the Log screen content, and every `message` / `phase` field
  produced by the engine (`scan.message`, `patch.message`, install progress,
  Topaz action messages). These appear in toasts, the hero, and the log.
- Error strings returned by Rust, for example "GenP-Auto engine not found."
- The classic AutoIt window, installer, README, AGB, CREDITS.
- Demo fixture data in `demo.js`.

So a Chinese session will show a Chinese frame and English engine output in
toasts and logs. That is the documented limit of this round and should be
stated in the handoff. Translating engine output is a separate task because it
needs stable message ids from the engine, not a frontend mapping of English
sentences (section 9).

## 5. Inventory and translation workflow

1. Freeze English first: copy every original string into `en.js` verbatim,
   including punctuation. Convert the markup and the render code to keys while
   the visible language stays `en`. `en` remains the regression baseline.
2. Go screen by screen: shell and navigation, Home, Install, Topaz, Options,
   Pop-up fixes, Log, Help, update banner. For each screen cover every state:
   loading, empty, error, success, busy button labels, confirmation dialogs,
   toasts, tooltips, `title` and `aria-label` attributes.
3. Key naming: `<area>.<meaning>`, for example `nav.home`, `home.hero.checking`,
   `install.wizard.stepInstall`, `options.saved`, `popups.hosts.note`,
   `errors.scanFailed`, `common.working`. Keys never contain an English
   sentence. Prefer a little repetition over sharing a key between two places
   that may need different grammar.
4. Write `zh-CN.js` with the same keys. Short context comments in the Chinese
   file for ambiguous keys (for example `Install` as a screen title versus a
   verb, `Patch` as a noun or verb) are welcome.
5. A review pass reads each screen in Chinese and checks terminology against
   the glossary. Machine translation alone is not a review.

Confirmed glossary (2026-12-17):

| English | zh-CN |
|---|---|
| Home | 主页 |
| Install | 安装 |
| Options | 选项 |
| Pop-up fixes | 弹窗修复 |
| Log | 日志 |
| Help | 帮助 |
| Patch (verb) | 修补 |
| Patched / Unpatched | 已修补 / 未修补 |
| Scan | 扫描 |
| Check again | 重新检查 |
| Select all | 全选 |
| Theme | 主题 |
| Light / Dark / System | 浅色 / 深色 / 跟随系统 |
| Display language | 显示语言 |
| Adobe app language | Adobe 应用语言 |
| Version | 版本 |
| App | 应用 |
| Backup / Restore | 备份 / 恢复 |
| Update available | 有可用更新 |
| Working... / Loading... | 正在处理... / 正在加载... |

Keep brand and product names as they are. Keep paths, URLs, versions, and
identifiers untouched inside sentences. Use standard Simplified Chinese
technical UI tone, full-width Chinese punctuation, and consistent spacing
around Latin terms.

## 6. Implementation steps and estimates

| Step | Work | Estimate | Done when |
|---|---|---|---|
| 0 | Confirm the decisions and the glossary (section 11) | done 2026-12-17 | Terms and default behaviour agreed |
| 1 | i18n module, dictionaries skeleton, `state.uiLanguage`, `applyTranslations`, `data-i18n`, `html lang`; first `en` entries; pure-function tests and parity test; register in fast checks | 0.75 day | App still English, tests green |
| 2 | Options selector, in-app switch without reload, persistence, initial resolution, rename the Adobe language label | 0.5 day | Switching a first string pair works and survives restart |
| 3 | Static shell markup and translation: navigation, captions, headings, static labels, aria labels, attributes | 0.75 day | Shell is Chinese, English unchanged |
| 4 | Dynamic screens in order Home, Install, Topaz, Options, Pop-up fixes, Log, Help, update banner; move `STEP_NAMES` and `POPUP_TOOLS` display fields to keys; plurals and dates | 1.5 to 2 days | No frontend-authored English left in `zh-CN`; both languages screenshot-clean |
| 5 | Font stack, `:lang(zh-CN)` layout corrections, full Chinese review pass | 0.5 day | Layout checklist passes, glossary applied consistently |
| 6 | Verify, record results, update docs | 0.5 day | Checks and build pass; verification and handoff updated |

Steps 1 to 6 total about 4 to 5 person-days including translation. Not
included: native proofreading, installer work, engine translation. The bulk is
step 4, with the Pop-up fixes screen alone accounting for roughly a quarter of
the JS strings.

## 7. Verification

Automated:

- New `analysis/test_ui_i18n.mjs` (Node, like the existing UI model tests):
  same key set in `en` and `zh-CN`, no empty values, identical placeholder
  names per key, plural objects well formed; `normalizeLanguage`,
  interpolation, plural selection and missing-key fallback. Register it with
  `Invoke-NodeTest` in `analysis/run_fast_checks.ps1`.
- Static reference check: collect `data-i18n*` keys from `index.html` and
  literal `t("...")` keys from the JS modules, fail on a key missing from
  `en.js`, and print unused keys. Keep the scan to literal first arguments so
  it is deterministic.
- Existing checks: `node --check` for every UI module, the UI model tests, and
  the fast suite. Rebuild the Tauri host once with `analysis/build_ui.ps1` to
  confirm the new modules are picked up from `frontendDist`. No version bump
  and no release artifact; release work still needs explicit approval.
- Optional: run the opt-in click-through when an interactive desktop is
  available it needs the built test EXE. Demo-mode screenshots in both
  languages for the review.

Manual matrix:

1. English Windows, no stored value: English UI identical to today.
2. Chinese Windows, no stored value: `zh-CN` on first launch. Other system
   languages: `en`. A stored choice always wins; an invalid stored value is
   ignored.
3. Switch language in Options: all screens, the open screen, toasts, dialogs,
   and `document.documentElement.lang` change immediately; the choice survives
   a restart; the theme is unaffected.
4. Every screen in `zh-CN`, light and dark, 1080 x 760 and 920 x 640: no
   clipped buttons, no overflow, no lost icon or spinner, no untranslated
   frontend text.
5. Accessibility: translated `aria-label`, `title`, `placeholder`; the reading
   language changes with `<html lang>`.
6. Adobe language install path unchanged: `#langSelect` still lists and sends
   the Adobe codes; the engine still receives the same option keys and phase
   codes; scan counts, selection, and patch result logic unchanged.
7. A scan or patch run in Chinese: frontend labels are Chinese, engine log and
   engine `message` text are English (expected and recorded).
8. All automated checks pass; results recorded with commands and output
   summary in `docs/VERIFICATION.md`.

## 8. Risks and pitfalls

- Hard-coded English assembled by concatenation is easy to miss. The per-screen
  string inventory and the static key check are the guard; a leftover English
  fragment is a review finding.
- `data-i18n` with `textContent` on an element that also holds an icon, spinner
  or `<strong>` child destroys that child. Wrap the text in its own span, or
  use named slots for inline markup.
- Storing formatted sentences in state makes them stale after a language
  switch. Store codes and numbers, format on render.
- `state.js` touches `window`, `document`, and `localStorage` at load, and the
  Node tests stub only a minimum. Keep `i18n/index.js` free of DOM access at
  import time so the tests can import it; access `document` only inside
  `applyTranslations`.
- Two different "language" things exist: Adobe application language
  (`state.selectedLang`, codes with underscore) and UI language
  (`state.uiLanguage`, `en` / `zh-CN`). Keep the state fields, values, and UI
  labels apart.
- Do not translate protocol values. Status and phase strings drive counting
  and branching; only their visible labels belong in the dictionary.
- The theme already shows the persistence pattern; language is local-only in
  this round. Do not add a `config.ini` key: the file is duplicated in the repo
  and the installer merges the old `[Options]` block over the new file during
  updates.
- The English dictionary must keep the exact original strings including
  punctuation so the English UI and existing test expectations do not drift.
- Editors and PowerShell may show existing UTF-8 text as mojibake; do not
  "repair" file encodings, write new files as UTF-8 without BOM.
- Reduced-motion, loading spinners, `aria-live` regions: a language switch
  re-renders many live regions at once. That is acceptable, but check that the
  spinner and transition code still behave during a switch.

## 9. Later phases (not this round)

Installer selection:

- Add a Chinese entry to `[Languages]` using the bundled
  `tools/InnoSetup7/Languages/ChineseSimplified.isl`, add Chinese licence and
  credits files, extend the `ExpandConstant('{language}')` branch for the
  credits page, add `[CustomMessages]` entries, and add an app-language choice
  separate from the installer wizard language. The separate choice is the
  confirmed decision; the installer wizard language is not tied to the app
  language.
- Store the installer default in a separate small file or a Rust-side default,
  not in `[Options]`: `MergeUserSettings` copies the old `[Options]` block over
  the new `config.ini` at `ssPostInstall` and would overwrite the installer
  choice on updates. The app reads the default only when the user has no stored
  choice. The exact place is a decision for that phase.

Engine output translation:

- Prefer stable message ids from the engine over mapping English sentences in
  the frontend. The UI would send the language (or store it in the engine
  config) and the engine would return ids plus parameters. This is a separate
  task that touches AutoIt and the JSON result contract.
- Same for log lines and the classic AutoIt window. The classic window also has
  its own control texts and dialogs.

Other: `zh-TW` is another dictionary using the same infrastructure; README,
AGB, and CREDITS translations are documentation work; a native proofreader is
recommended before calling the translation final.

## 10. Proposed file change map

| File | Change |
|---|---|
| `ui/web/js/i18n/index.js`, `en.js`, `zh-CN.js` | New: runtime, dictionaries |
| `ui/web/index.html` | `data-i18n` markup, language select in Options, disambiguated Adobe language label |
| `ui/web/js/boot.js` | Initial language resolution, `html lang`, apply translations, re-render on switch |
| `ui/web/js/state.js` | `uiLanguage`, display fields of `POPUP_TOOLS` become keys, locale-aware date helpers |
| `ui/web/js/ui.js`, `events.js` | Shared `t()`, language change event, button loading labels |
| `ui/web/js/screens/home.js`, `install.js`, `topaz.js`, `options.js`, `popups.js`, `logs.js`, `help.js` | Replace literals with `t()`; add the display-language select and handler |
| `ui/web/js/update.js` | Update banner and check-update messages through `t()` |
| `ui/web/styles.css` | CJK font stack, optional `:lang(zh-CN)` corrections |
| `analysis/test_ui_i18n.mjs`, `analysis/run_fast_checks.ps1` | New test and its registration |
| `docs/UI.md`, `docs/VERIFICATION.md`, `HANDOFF.md` | Document the i18n rules, actual results, and state |

Not touched: `ui/src-tauri` (Rust), `work/GenP-v4.2.2-UI` (AutoIt), the
installer, `config.ini`, version fields, release artifacts.

## 11. Decisions (confirmed 2026-12-17 by the maintainer)

1. Default language follows the Windows UI language. With no stored choice a
   Chinese Windows starts in `zh-CN`; every other UI language starts in `en`.
   A stored choice always wins.
2. Simplified Chinese (`zh-CN`) only in this round. Traditional Chinese
   (`zh-TW`) can later be added as another dictionary using the same
   infrastructure.
3. Engine and Rust output stays English in this round. Translating it is a
   separate later task (section 9).
4. The glossary in section 5 is confirmed as listed, including "patch" = 修补
   and "Pop-up fixes" = 弹窗修复.
5. The installer follow-up gets a separate app-language choice, not tied to
   the installer wizard language.

All open decisions are resolved. The plan was implemented on `feat/ui-i18n`
on 2026-12-17; the verification record is in section 25 of VERIFICATION.md.
