# HANDOFF

Last updated: 2026-12-17 by DSH agent (deepseek-flash) | Branch: main | Version: 4.2.2.10

## Current goal

Keep v4.2.2.10 as the published stable release while validating the unreleased issue #6 fix on main. No new version, tag, or release is authorized.

## Status

🟡 v4.2.2.10 is published with installer, portable ZIP, and release notes. Main is past tag `v4.2.2.10` and contains the unreleased issue #6 fix, CI hardening, and release checksum tooling. Reporter evidence for issue #6 and several live release checks remain open. GitHub-side restrictions and Immutable Releases are enabled for future releases; v4.2.2.10 predates Immutable Releases and was not republished. Main also contains the unreleased zh-CN localization of the Tauri UI (`feat/ui-i18n`, 2026-12-17). Maintainer decision 2026-12-17: it will be included in a later release; v4.2.2.10 stays unchanged and no version or date is set. `main` was pushed to `origin/main` on 2026-12-17 after the plan, localization and release-note commits; no tag or GitHub release was created. The static GPA landing page is live at https://painsko.github.io/GenP-Auto/ via GitHub Pages (source `main` / `/docs`, enabled 2026-12-17). Its two secondary screenshot figures were removed at operator request on 2026-12-17; the theme preview and all other sections remain.

## Next up

1. Resolve GitHub issue #6: the root-cause fix is on main in `065b58d`, with local evidence in [docs/VERIFICATION.md](docs/VERIFICATION.md) section 23. Await the reporter's evidence or confirm the fixed behavior on the reported files, then decide with the maintainer whether to close it.
2. Run the remaining Topaz checks on the built v4.2.2.10 release: Topaz page click-through, the app's own model download in a normal desktop session, process/export with Starlight mini, and the MediaCore plugin copy on a machine that has it. Record exact results in `docs/VERIFICATION.md`.
3. Run a fresh multi-GB Adobe download -> install -> migrate -> patch E2E on v4.2.2.10 plus a live elevated UI click-through and an interactive installer/uninstall pass. The last full Adobe E2E was in the v4.2.2.3 cycle.

## In progress

- [ ] Issue #6 reporter follow-up | Fix committed as `065b58d`; source tests recorded in `docs/VERIFICATION.md` section 23; no release yet | engine and UXP diagnostic files listed in the archived handoff.
- [ ] Topaz live-release validation | Page and model install have partial live evidence; export and remaining controls are untested | see Next up item 2.

## Backlog

- [ ] Fresh Adobe E2E, live elevated UI click-through, and interactive installer/uninstall for the current release (priority: high).
- [ ] Manual-installer fallback in a real elevated Adobe install (high).
- [ ] Live Creative Cloud 6.11.1.1.9 install/launch; binary profiles exist but Adobe sign-in blocks the install test. The 4.9.0.515 fallback is binary-verified only (medium).
- [ ] Code signing and SmartScreen assessment; real low-disk failure branch; a second Adobe app tested end to end (medium).
- [ ] Topaz Photo AI and Gigapixel AI support; MediaCore plugin copy coverage (low until data and patch packs exist).
- [ ] Third-party plugin download store: design only. Decide first plugins, package host, copy-only versus installer recipes, and catalogue visibility (low).
- [ ] Installer-set asset remains on the v4.2.2.1 release; move it only if the old release is removed (low).
- [ ] Tauri UI localization follow-ups | The zh-CN main UI is done; the installer app-language choice (separate from the wizard language) and engine/Rust output translation are separate later tasks from [docs/UI_LOCALIZATION_PLAN.md](docs/UI_LOCALIZATION_PLAN.md) section 9 | not started.

## Done (recent)

- [x] Published the static landing page on `main` (`ee5b62e`) and enabled GitHub Pages at https://painsko.github.io/GenP-Auto/ from `main` / `/docs`; workflow run `50137667527` and live Chrome checks passed. Evidence: `docs/VERIFICATION.md` section 26. No tag, release or version change.
- [x] Removed the two secondary screenshot figures ("Setup complete." and "Install or update an app.") from the landing page at operator request, with their unused CSS and image files; the theme Light/Dark preview and all other sections remain. Evidence: `docs/VERIFICATION.md` section 26. No version, tag or release change.
- [x] Built the static GPA landing page at [docs/index.html](docs/index.html) with self-hosted fonts, the selected Pressmark icon, vetted app screenshots, OG image, accessible real-content interactions and current v4.2.2.10 links. Evidence: `docs/VERIFICATION.md` section 26. No version, tag or release artifact changed.
- [x] Localized the Tauri main UI to Simplified Chinese with an in-app display-language selector and an `en` / `zh-CN` dictionary runtime (`feat/ui-i18n`, merged to main 2026-12-17). Engine/log/Rust output, the classic window and the installer stay English. Evidence: `docs/VERIFICATION.md` section 25. No version or release change.
- [x] Published v4.2.2.10 installer and portable ZIP with release notes and checksums (2026-12-16).
- [x] Merged the issue #6 CC override-gate fix and clearer UXP diagnostics on main; not part of the published v4.2.2.10 packages (2026-12-16, `065b58d`).
- [x] Hardened the verification workflow, added release checksum tooling, and recorded its verification evidence on main (`6e1646b`, `bfaae02`, `fd0d497`).
- [x] Applied GitHub-side protections: fork workflows require approval for all external contributors, Actions are pinned and restricted, `main` and release tags have active rulesets with solo-admin bypass, and Immutable Releases is enabled for future releases. Existing releases were not changed. Evidence: `docs/VERIFICATION.md` section 24.
- [x] Added the skill-driven documentation pass: concise README, AGENTS.md, CLAUDE.md, architecture map, and slim living handoff (2026-12-16).

## Blockers / open questions

- Issue #6 needs reporter evidence after the fix. Do not claim the published v4.2.2.10 artifacts contain it.
- Any new release needs explicit operator approval. Tags and artifacts from immutable releases cannot be changed. Existing v4.2.2.10 was not republished and remains mutable.
- CC 6.11.1.1.9 live installation is blocked at Adobe's sign-in. Code signing is unavailable; SmartScreen behavior is unassessed.

## Decisions

- 2026-12-17: Publish the static landing page via GitHub Pages from `main` / `/docs` at https://painsko.github.io/GenP-Auto/; no new version, tag or GitHub release. | Reason: operator asked to publish the website on Git.
- 2026-12-17: The zh-CN Tauri main UI localization will be included in a later release. v4.2.2.10 remains the published release and no version bump, tag, or release date is set. | Reason: maintainer decision 2026-12-17.
- 2026-12-16: v4.2.2.10 remains the published release and fixes after its tag stay unreleased until explicit approval. | Reason: published packages were already built and recorded; release gates are intentional.
- 2026-12-16: README is the concise project entry, AGENTS.md is the operating guide, ARCHITECTURE.md maps components, HANDOFF.md is the short live state, and docs/handoff-log.md archives the previous detailed handoff. | Reason: fresh agents need current truth without reading 848 lines first.

## Gotchas found

- `config.ini` must be UTF-8 without BOM and identical in `work/GenP-v4.2.2-UI/` and `GenP-Auto/`. Version fields must stay in sync.
- AutoIt `FileOpen` under `%TEMP%` can fail; keep test temp under `work/`. Hidden `-ui-*` engine calls must not show a window or splash; the classic window uses `-nosplash`. Release UI keeps the admin manifest.
- Use `GENP_ENGINE` and `GENP_UI_CACHE_DIR` in UI tests; use `GENP_UI_NO_ADMIN=1` only for test manifests. `-Strict` turns skipped fixture checks into failures.
- Release inputs in `GenP-Auto/` and root artifacts are not scratch space. Many local work dirs are untracked; do not run `git clean`.
- GitHub Actions is limited to SHA-pinned `actions/checkout`, `actions/setup-python`, and `actions/upload-artifact`. Add another allowed action in repository settings only when needed. The solo-maintainer bypass on `main` is the repository admin role, so direct pushes keep working.
- UI strings live in `ui/web/js/i18n/en.js` and `zh-CN.js`; add both keys and run `analysis/test_ui_i18n.mjs` (registered in fast checks). `data-i18n` belongs on a text-only leaf; put icons or slots in sibling nodes. Engine messages, logs and Rust errors stay English by decision. The `?lang=` query override is for demo previews. A fresh worktree misses ignored `tools/` and `work/GenP-clitest/`; link them from the main checkout to run the AutoIt fast checks.

## Session log

### 2026-12-17 | Landing page published to GitHub Pages

- Did: Committed the landing page and its local verification records as `ee5b62e` (`docs: add GitHub Pages landing page`) and pushed `main` to `origin/main`. Enabled GitHub Pages from `main` / `/docs`; the public site is https://painsko.github.io/GenP-Auto/. Updated the handoff, docs index and verification record for the live state. No tag, GitHub release, version or artifact was created.
- Changed files: `HANDOFF.md`, `docs/README.md`, `docs/VERIFICATION.md` in this record update; the push also contained `docs/index.html`, `docs/.nojekyll`, `docs/assets/**` and the earlier local `docs/README.md`, `docs/VERIFICATION.md` and `HANDOFF.md` edits. The unrelated pre-existing `Topaz/patches/README.md` modification was not staged.
- Verified: `Fast verification` run `50137667527` on `ee5b62e` completed with conclusion `success`. Live HTTP 200 and byte-identical `docs/index.html` (SHA-256 `3B95545E8959DA3060C8E58E4B183BE7A2F23C461B2B8B2CBA759D10B62F9133`); all referenced assets returned 200; the two removed screenshot URLs returned 404. `node work\gpa-landing-20261217\qa\verify-live.cjs` passed 28/28 checks in Chrome 159 at 1440 and 390 px, including loaded images and fonts, no overflow or console errors, and a working theme switch.
- Left off: No social-card preview was fetched from a third-party crawler and no second browser or physical phone was tested. v4.2.2.10 remains the published release.

### 2026-12-17 | Landing page: remove secondary screenshots

- Did: At operator request, removed the two secondary screenshot figures ("Setup complete." and "Install or update an app.") and their captions from the Inside section of the prepared landing page. Deleted the matching unused CSS rules and the two now-unused image files `docs/assets/shots/setup-complete.png` and `docs/assets/shots/install-heading.png`. The theme Light/Dark preview, hero handoff slip and all other sections remain. Archived copies of the removed crops stay in ignored `work/archive/website-rev2-20261216/`.
- Changed files: `docs/index.html`, `docs/assets/styles.css`, `docs/VERIFICATION.md`, `HANDOFF.md`; deleted `docs/assets/shots/setup-complete.png` and `docs/assets/shots/install-heading.png`; new ignored QA script `work/gpa-landing-20261217/qa/verify-removal.cjs`, updated `work/gpa-landing-20261217/qa/static_check.py`, and reports under `work/gpa-landing-20261217/removal-check/`.
- Verified: `node work\gpa-landing-20261217\qa\verify-removal.cjs` 100/100 checks across six viewport widths (Chrome 159, served at `/GenP-Auto/`): no errors, failed requests or overflow; images load; removed markup and copy absent; theme switch and FAQ still work; visual check at 1440, 768 and 390 px. Adapted static check PASS (0 errors, 0 warnings); `node --check docs/assets/main.js` PASS, doc links PASS (33 files), default fast checks PASS (17 passed, 0 failed, 0 skipped, 28.3s). `-IncludeUiTest` was not run.
- Left off: Not committed or pushed. GitHub Pages is still not enabled. No version, tag, release or artifact changed.

### 2026-12-17 | Static GitHub Pages landing page

- Did: Built the GPA English landing page under `docs/` for a GitHub Pages `main` / `/docs` deploy. Used the selected Pressmark icon (landing page only; the app keeps its existing icon), the dashboard and appearance palette (`#005FB8`, `#F6823B`, `#1F1F1F`), vetted real crops, self-hosted Instrument Sans and Fraunces, an original handoff-slip hero, a five-stop run rail, a real Light/Dark screenshot switch, honest release and licence notes, and v4.2.2.10 download links. Moved the prior untracked site attempt to ignored `work/archive/website-rev2-20261216/`; no existing docs, source, version or release files changed.
- Changed files: `docs/index.html`, `docs/.nojekyll`, `docs/assets/**`, `docs/README.md`, `docs/VERIFICATION.md`, `HANDOFF.md`. Local design/QA evidence is under `work/gpa-landing-20261217/` (ignored).
- Verified: static copy/HTML/CSS/JS check 0 errors; `node --check` PASS; Playwright + Chrome 159 at 1440, 1920, 768, 390 and 360 plus a 19-width sweep with no page overflow; local-subpath `/GenP-Auto/`, direct `file://`, theme click/keyboard, FAQ, skip link, focus rings, no-JS and reduced-motion scenarios pass; axe-core 0 violations; all 9 unique external URLs return 200. Independent design evaluator: PASS. Full results are in `docs/VERIFICATION.md` section 26.
- Left off: Not committed or pushed. GitHub Pages is not enabled (API returned 404); live URL, social-card fetching and a second browser were not tested.

### 2026-12-17 | Localization pushed to origin/main

- Did: Pushed `main` (plan, localization, verification and release-note commits) to `origin/main` on explicit operator approval. No tag, GitHub release, version bump or asset was published; v4.2.2.10 stays the latest release.
- Changed files: `HANDOFF.md`.
- Verified: `git ls-remote origin refs/heads/main` matched local `HEAD` at push time (`8cdbc32`); the push was accepted through the repository admin bypass.
- Left off: CI result for the pushed head was not awaited in this session; the new UI localization remains unreleased.

### 2026-12-17 | Localization release note

- Did: Recorded the maintainer decision that the zh-CN Tauri main UI localization will be included in a later release. v4.2.2.10 stays untouched; no version bump, tag, or date was set.
- Changed files: `HANDOFF.md`, `docs/VERIFICATION.md`, `docs/UI_LOCALIZATION_PLAN.md`.
- Verified: `python analysis\check_doc_links.py` and `git diff --check` PASS.
- Left off: Implementation is done and merged; follow-ups (installer app-language choice and engine/Rust output translation) are still open.

### 2026-12-17 | Tauri UI localization (zh-CN)

- Did: Committed the plan on `main` (`f1ecdd7`), created worktree `work/wt-ui-i18n` on `feat/ui-i18n`, added the i18n runtime and 491-key `en` / `zh-CN` dictionaries, localized all screens and static HTML, added the Options display-language select with localStorage and Windows-language default, `?lang=` preview override, CJK font fallbacks, the new `analysis/test_ui_i18n.mjs` check, UI/plan/verification docs. Merged `feat/ui-i18n` back to `main`.
- Changed files: `ui/web/index.html`, `ui/web/styles.css`, `ui/web/js/**` (including new `ui/web/js/i18n/*`), `analysis/test_ui_i18n.mjs`, `analysis/run_fast_checks.ps1`, `docs/UI.md`, `docs/UI_LOCALIZATION_PLAN.md`, `docs/VERIFICATION.md`, `HANDOFF.md`. No engine, Rust, installer, config, version or release input changed.
- Verified: `node analysis\test_ui_i18n.mjs` PASS; `node --check` for all UI JS PASS; fast checks in the worktree PASS (10 passed, 0 failed, 7 skipped, 5.5s) after linking the main checkout's ignored tools, and after merge on `main` the same command PASS (17 passed, 0 failed, 0 skipped, 20.7s; opt-in UI click-through not run); Tauri release build to scratch `work/i18n-build` succeeded (9,591,296 bytes, final SHA-256 `8A8124D1C5935A2DE7F6B196DB42313581945170389DEF83FC4555B52E8DABE4`); headless Chrome demo smoke passed all screens, pop-up panels and live language switches with 0 console errors and no horizontal overflow at 1080 x 760 or 920 x 640 in dark and light themes.
- Left off: No live Tauri click-through or native-speaker review; engine/Rust/log text and installer language stay English, installer app-language choice and engine translation are follow-up tasks. No version, tag, push, release or binary in `GenP-Auto/` changed.

### 2026-12-17 | Localization plan decisions

- Did: Recorded the maintainer's answers in the plan. Default follows the Windows UI language, zh-CN only, engine/Rust output stays English this round, glossary confirmed, installer later gets a separate app-language choice. Plan marked final. No application code changed.
- Changed files: `docs/UI_LOCALIZATION_PLAN.md`, `HANDOFF.md`.
- Verified: `python analysis\check_doc_links.py` and `git diff --check` PASS.
- Left off: Plan is final; implementation not started, no version, tag, release, or binary changed.

### 2026-12-17 | DSH agent (deepseek-flash)

- Did: Wrote the detailed plan for translating the Tauri main UI to Simplified Chinese, with scope, design, per-screen work, estimates, tests, risks, and later installer/engine phases. No application code changed.
- Changed files: `docs/UI_LOCALIZATION_PLAN.md` (new), `docs/README.md`, `HANDOFF.md`.
- Verified: `python analysis\check_doc_links.py` and `git diff --check` PASS.
- Left off: Plan awaits maintainer decisions on default language, glossary, and scope; no implementation started, no version, tag, release, or binary changed.

### 2026-12-16 | DSH agent (deepseek-flash)

- Did: Installed `repo-readme`, `agent-docs`, `projekt-docs`, `repo-handoff`, and `github-issue-fix` in the global DSH user skill directory `C:\Users\pinom\.dsh\skills`. Quoted the malformed YAML description in the installed `github-issue-fix/SKILL.md` so DSH can load it. Reworked repository docs with the four documentation skills and encoded the issue-fix workflow in AGENTS.md. No issue was selected or changed.
- Changed files: `README.md`, `AGENTS.md`, `CLAUDE.md`, `docs/ARCHITECTURE.md`, `docs/README.md`, `docs/handoff-log.md`, `HANDOFF.md`.
- Verified: `analysis\run_fast_checks.ps1` PASS (16 passed, 0 failed, 0 skipped, 17.9 s). `node --check` PASS for all 15 UI JavaScript modules. `check_doc_links.py` PASS (32 files, no missing links). Links in the new contributor docs and `git diff --check` also passed. `-IncludeUiTest` was not run because it needs an interactive desktop.
- Left off: Docs-only changes; no tag, push, release, binary, or `GenP-Auto/README.md` change.

### 2026-12-16 | GitHub Actions security hardening

- Did: Pinned the three Actions to verified SHAs, disabled persisted checkout credentials, stopped PR artifact publication, restricted Actions and fork approvals in GitHub, added solo-maintainer rulesets, enabled Immutable Releases, and added the local SHA-256 release manifest helper.
- Changed: `.github/workflows/verify.yml`, `.github/dependabot.yml`, `analysis/release_checksums.py`, `.gitignore`, `docs/BUILD.md`, `docs/VERIFICATION.md`, and this handoff. Pushed commits `6e1646b` and `bfaae02` to `main`. No release, tag, version, or existing asset changed.
- Verified: manual hardened run 49920041891 passed after all restrictions; main push run 49919509095 passed; the required check is `Fast checks` from app id 15368; GitHub settings and both rulesets were read back. Synthetic checksum tests and the read-only comparison with v4.2.2.10 asset digests passed.
- Left off: No real external PR or new immutable release was exercised. Account-level 2FA/passkeys remain outside this audit.
