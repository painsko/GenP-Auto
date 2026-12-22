# GenP-Auto Reddit launch post draft for r/Piracy

Status: draft, not posted. Prepared 2026-12-21.

## Post settings

- Subreddit: r/Piracy
- Mode: LAUNCH. No existing GenP-Auto post by Pyno was found there.
- Positioning: lead with Pyno's clarification that the old GenP flow does not
  work on current Adobe builds, and present GenP-Auto as the maintained
  replacement that covers the whole workflow instead of only patching.
- Roadmap: mention that plugins are coming soon and invite wishes or requests
  in the comments.
- Post type: text post with the screenshot below uploaded as the image.
- Flair: Discussion is the likely fit, but the live flair selector was not
  checked.
- Mod approval: r/Piracy Rule 2 requires express moderator permission for
  self-promotion. The installed `reddit-tool-post` skill records approval for
  one maintained post, but it does not name the subreddit. Confirm that the
  approval covers r/Piracy before posting.
- Screenshot: attach `docs/reddit/GenP-Auto-install-flow-v4.2.2.15.png`
  (1440 x 810 PNG). It was captured from the released v4.2.2.15 UI in demo
  mode, showing After Effects 27.0.1 at the Patch step after Download,
  Installer data, Install and Migrate completed. The screenshot contains demo
  data, not a live install.

## Screenshot

![GenP-Auto v4.2.2.15 install flow](reddit/GenP-Auto-install-flow-v4.2.2.15.png)

## Titles

Recommended:

```text
GenP stopped working for me, so I built GenP-Auto to handle the whole Adobe setup
```

Alternatives:

```text
GenP broke for me, so I built GenP-Auto to automate the whole Adobe flow on Windows
```

```text
GenP-Auto: a maintained GenP replacement for installing and patching Adobe apps
```

## Body

```markdown
I'm Pyno. I built GenP-Auto because the old GenP flow does not work on current Adobe builds, and even on older ones it leaves download, install and migration to you. GenP-Auto is my maintained replacement, not just a new skin. Original GenP by Uncia is the credited starting point.

**What makes it different from GenP**

- Does the whole job: pick app, version, language, and install folder; it downloads, installs, migrates plugins and presets, then patches the result.
- Exact-build profiles cover the listed releases. Files without a verified match stay untouched and are explained in the log.
- Tauri UI with live progress, manual installer fallback, per-file results, `.bak` backups, and a classic advanced window.
- Includes Topaz Video 1.8.0 and Topaz Photo 1.8.2, plus direct model downloads for Topaz Video.

**Good to know**

- Free to download. The source is public on GitHub.
- Windows 10/11 x64 with WebView2; start as administrator. Covered builds include After Effects 27.0.1.10, Photoshop 28.0.1.8, Premiere Pro 27.0.1.7, Acrobat 26.3.22210.0, and more, all listed in the app.
- v4.2.2.15 beta lacks a fresh multi-GB download-to-patch run; unsigned EXEs may trigger SmartScreen. Stable v4.2.2.14 is the fallback. Keep `.bak` files until the app works.
- Only change software you are allowed to modify.

**Coming next**

Plugins are coming soon too. Feature requests and wishes for the next version are welcome in the comments.

**Download:** https://github.com/painsko/GenP-Auto/releases

---

**Current version:** v4.2.2.15 beta (2026-12-20)

**Changelog**

- v4.2.2.15 beta (2026-12-20): first release here
```

## Optional first comment

```markdown
Quick technical note: the engine is AutoIt and the UI is Tauri 2. The bigger difference is that patches are gated by exact build profiles: if a file has no verified match, it stays untouched and the log tells you why. The installer and EXEs are unsigned, so SmartScreen warnings are expected.
```

## Sources checked

- `README.md`, `docs/RELEASE_NOTES_v4.2.2.15.md`, and `HANDOFF.md` in the
  repository.
- GitHub Releases API on 2026-12-21: v4.2.2.15 is a prerelease published
  2026-12-20; v4.2.2.14 is the stable fallback.
- PullPush Reddit archive: no r/Piracy submissions by `painsko`, and a
  `GenP-Auto` search returned no matching launch post.
- r/Piracy Rule 2 via the subreddit rules search result: self-promotion
  requires express moderator permission.
- Operator feedback in this session: the old GenP flow does not work on current
  Adobe builds; the post should lead with that problem and position GenP-Auto
  as the broader maintained replacement. Plugins are coming soon, and readers
  should be invited to share wishes and requests.
- Screenshot captured on 2026-12-21 from `git archive v4.2.2.15 ui/web`
  served locally to headless Chrome. The released plain JavaScript demo backend
  supplied the state and the UI reported no console or page errors. The image
  is the unmodified 1440 x 810 screenshot; its SHA-256 is
  `9D9A72C603E2494F080DF848D48B32E42F5C4BA9AF18046E96CC6E0044BAF4F0`.
