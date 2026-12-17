# HANDOFF

Last updated: 2026-12-17 by DSH agent (deepseek-flash) | Branch: main | Version: 4.2.2.10

## Current goal

Keep v4.2.2.10 as the published stable release while validating the unreleased issue #6 fix on main. No new version, tag, or release is authorized.

## Status

🟡 v4.2.2.10 is published with installer, portable ZIP, and release notes. Main is six commits past tag `v4.2.2.10` and contains the unreleased issue #6 fix, CI hardening, and release checksum tooling. Reporter evidence for issue #6 and several live release checks remain open. GitHub-side restrictions and Immutable Releases are enabled for future releases; v4.2.2.10 predates Immutable Releases and was not republished.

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
- [ ] Tauri main UI localization (zh-CN first) | Final plan in [docs/UI_LOCALIZATION_PLAN.md](docs/UI_LOCALIZATION_PLAN.md); decisions confirmed 2026-12-17; scope is the frontend only, installer and engine output are later phases | implementation not started.

## Done (recent)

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

- 2026-12-16: v4.2.2.10 remains the published release and fixes after its tag stay unreleased until explicit approval. | Reason: published packages were already built and recorded; release gates are intentional.
- 2026-12-16: README is the concise project entry, AGENTS.md is the operating guide, ARCHITECTURE.md maps components, HANDOFF.md is the short live state, and docs/handoff-log.md archives the previous detailed handoff. | Reason: fresh agents need current truth without reading 848 lines first.

## Gotchas found

- `config.ini` must be UTF-8 without BOM and identical in `work/GenP-v4.2.2-UI/` and `GenP-Auto/`. Version fields must stay in sync.
- AutoIt `FileOpen` under `%TEMP%` can fail; keep test temp under `work/`. Hidden `-ui-*` engine calls must not show a window or splash; the classic window uses `-nosplash`. Release UI keeps the admin manifest.
- Use `GENP_ENGINE` and `GENP_UI_CACHE_DIR` in UI tests; use `GENP_UI_NO_ADMIN=1` only for test manifests. `-Strict` turns skipped fixture checks into failures.
- Release inputs in `GenP-Auto/` and root artifacts are not scratch space. Many local work dirs are untracked; do not run `git clean`.
- GitHub Actions is limited to SHA-pinned `actions/checkout`, `actions/setup-python`, and `actions/upload-artifact`. Add another allowed action in repository settings only when needed. The solo-maintainer bypass on `main` is the repository admin role, so direct pushes keep working.

## Session log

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
