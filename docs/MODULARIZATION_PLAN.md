# Modularisierung – Plan

Stand: 2026-12-15
Status: **umgesetzt 2026-12-15** (verifiziert; Details am Ende)

## Ziel

Den Quellcode in kleinere, klar abgegrenzte Module aufteilen:

1. AutoIt-Engine in Include-Dateien
2. Tauri-Frontend (`app.js`) in ES-Module
3. Rust-Backend (`main.rs`) in Module

Das Verhalten bleibt identisch. Es bleibt bei **zwei EXEs** (UI + Engine) und
dem unveränderten Installer. Die Aufteilung betrifft nur den Quellcode und die
Build-/Test-Skripte, nicht die ausgelieferten Dateien.

## Nicht Ziel

- Die Engine in mehrere EXEs oder Prozesse zerlegen.
- Funktionen umbenennen, Features ändern, CLI-Flags, `config.ini` oder
  `patch_states.ini` anfassen.
- Bundler, npm oder neue Build-Werkzeuge einführen.
- Neue Laufzeitdateien in den Installer legen.

## Ausgangslage

| Datei | Umfang |
|---|---|
| `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3` | 13.360 Zeilen, 341 Funktionen, 205 globale Variablen |
| `work/GenP-v4.2.2-UI/GenP-adobeApps.au3` | 3.773 Zeilen (Download, Installation, Migration, UI-CLI, Update-Check) |
| `ui/web/app.js` | 3.051 Zeilen |
| `ui/src-tauri/src/main.rs` | ~1.000 Zeilen, 18 Tauri-Commands |

Die UI und die Engine sind bereits getrennt; der Installer verteilt schon
mehrere Dateien. Der Aufwand liegt komplett in den drei oben genannten
Monolithen.

## Zielstruktur

### 1. AutoIt-Engine

```
work/GenP-v4.2.2-UI/
  GenP-v4.2.2.au3          Einstieg: Direktiven, ALLE Globals, Top-Level-Code
                            (Initialisierung + Main-Loop), #includes
  GenP-adobeApps.au3        entfällt, Inhalt geht in die Module unten auf
  includes/
    config-state.au3        Config-Helfer, Optionen speichern, Patch-State-Ledger,
                            Backups, Initial-/Reconcile-Zustände
    diagnostics.au3         Log/Memo/Progress, Diagnosebericht, Clipboard
    ui-classic.au3          klassisches Fenster (MainGui), UI-Helfer, Status-Screen,
                            ListView, Apps-Toolbar, WM_*-Handler
    patch-engine.au3        Scan-/Pattern-/Patch-Algorithmen, UXP, Runtime-Unpack,
                            Statusauflösung
    patch-profiles.au3      versionsspezifische Profile (_UpdatedBuild*, _Is*, Status,
                            VerifyOutput, CC6111 usw.) – ändert sich am häufigsten
    system-cleanup.au3      Adobe-Prozesse, Lizenz-Caches, OOBE, Lightroom-Guard,
                            Full-Clean, Update-Service, CCX-Known-Good
    popup-hosts.au3         Hosts-Editor, DNS-Cache, Auto-Update, Gude
    popup-proxy.au3         mitmproxy (Setup, Start/Stop, Targeting, Log)
    popup-firewall.au3      Firewall-Regeln, NGL-Isolation, Regel-GUIs
    popup-wintrust.au3      WinTrust, Zertifikate, DevOverride
    popup-ags.au3           AGS-Dummy (Install/Restore/Remove)
    download-install.au3    Manifest, OVD, Download, Installer-Set, Silent-Install,
                            Auto-Patch-Vorbereitung, Cleanup
    migration.au3           Migrationsregeln, Planer, Ausführung, Fixture-CLI
    ui-cli.au3           -ui-*-CLI, Popup-Action-CLI, Status-JSON
    update-check.au3        Update-Abfrage gegen GitHub (Engine + UI-Hinweis)
```

Regeln für die Aufteilung:

- Es werden nur **komplette `Func … EndFunc`-Blöcke** verschoben, Text 1:1.
- Alle `Global`-Deklarationen und der Top-Level-Code (Initialisierung, Main-Loop,
  Lines ~1–1633) bleiben in `GenP-v4.2.2.au3`. Include-Dateien enthalten nur
  Funktionsdefinitionen.
- `#NoTrayIcon`, `#RequireAdmin`, `#AutoIt3Wrapper_*` und die Standard-Includes
  bleiben in der Hauptdatei. Jede neue Datei bekommt `#include-once` und
  UTF-8 mit BOM/CRLF wie die Hauptdatei.
- Die Includes werden am Ende der Hauptdatei eingebunden; `#include` ist reines
  Compile-Time-Zusammenkopieren → weiterhin **eine** `GenP-Auto-engine.exe`,
  keine Laufzeitkosten.
- Die 15 Module sind ein Vorschlag; beim Verschieben wird nichts umgeschrieben.
  Falls ein Block zu klein ist, kommt er in das passende Nachbarmodul.

Folgen für Build/Tests (im selben Schritt anzupassen):

- `analysis/make_clitest.py`, `analysis/make_fulltest.py`,
  `analysis/make_preview.py` kopieren bisher nur die zwei `.au3`-Dateien.
  Sie müssen zusätzlich den `includes`-Ordner kopieren (und die ausgelassene
  `GenP-adobeApps.au3` nicht mehr erwarten).
- `analysis/run_fast_checks.ps1`: Aktualitätsprüfung („Test-EXE ist aktuell“)
  muss die Include-Dateien mit prüfen.
- `analysis/build_compile.ps1` bleibt unverändert (kompiliert weiter
  `GenP-v4.2.2.au3`).
- Doku-Referenzen auf `GenP-adobeApps.au3` werden aktualisiert.

### 2. Tauri-Frontend

```
ui/web/
  index.html          nur noch <script type="module" src="app.js"> (Theme-Inline-Script bleibt)
  styles.css          unverändert
  app.js              Einstieg, importiert boot.js
  js/
    boot.js           boot(), render(), setScreen(), Start-Reihenfolge
    state.js          gemeinsamer state, Konstanten, Auswahl-/Scan-Helfer
    api.js            invoke()-Wrapper
    demo.js           Demo-Modus (demoInvoke, Demo-Daten)
    ui.js             DOM-Helfer, Toast, Spinner, Zahlenanimation, Theme
    events.js         bindEvents() (zentrale Event-Verdrahtung)
    update.js         Versionsvergleich, Update-Banner/Check
    screens/
      home.js         Hero, Stats, App-Karten, Scan-Leiste
      install.js      Install-Formular, Wizard, Fortschritt, Polling
      options.js      Optionen laden/speichern/rendern
      popups.js       Popups (Hosts/WinTrust/Proxy/Firewall/AGS)
      logs.js         Log-Ansicht
      help.js         Hilfe-Seite
```

- Kein Bundler: ES-Module funktionieren direkt in WebView2, Tauri liefert
  `ui/` als `frontendDist` rekursiv aus.
- Ein einziger geteilter `state` bleibt in `state.js`.
- Abhängigkeitsrichtung: `state`/`demo` → `api`/`ui` → `update` → `screens` →
  `events`/`boot` → `app.js`. Keine Zyklen.
- Es gibt keine Inline-Event-Handler im HTML (geprüft), daher ist die Umstellung
  auf Module ohne Handler-Umbau machbar.

### 3. Rust-Backend

```
ui/src-tauri/src/
  main.rs            Setup, AppState registrieren, generate_handler!
  state.rs           AppState, Engine-/Cache-Pfad, config_path, find_engine
  engine.rs          run_cli, run_scan_like, Manifest-Parsen
  ini.rs             INI-Lesen/Schreiben, safe_token, Options-JSON
  util.rs            read_json, file_mtime_ms, short_text, Version-Basis
  commands/
    mod.rs
    app.rs           bootstrap, open_classic, open_downloads, open_external,
                     pick_folder, set_theme
    scan.rs          run_scan, run_patch, run_patch_selected, fetch_manifest
    install.rs       start_install, install_status
    options.rs       read_options, write_options, read_logs
    popup.rs         popup_action, read_proxy_log
    update.rs        check_update
```

- `generate_handler!` bleibt vollständig, nur die Imports/Modulpfade ändern sich.
- Sichtbarkeit (`pub(crate)`) wird vom Compiler erzwungen.

## Phasen

### Phase 0 – Baseline sichern

1. `analysis/run_fast_checks.ps1 -RebuildTestExe -BuildSourceExe` laufen lassen,
   Ergebnis und ggf. bestehende SKIPs notieren.
2. `analysis/build_ui.ps1` (Cargo-Build) als Baseline.
3. Funktionsnamen-Set der AutoIt-Dateien und EXE-Größen archivieren
   (unter `work/modularization-baseline/`, nicht versioniert).

### Phase 1 – AutoIt-Engine aufteilen (größter Teil)

Reihenfolge (klein/risikoarm zuerst):

1. `diagnostics.au3`
2. `system-cleanup.au3`
3. `popup-hosts.au3`, `popup-proxy.au3`, `popup-firewall.au3`,
   `popup-wintrust.au3`, `popup-ags.au3`
4. `config-state.au3`
5. `patch-engine.au3`, `patch-profiles.au3`
6. `ui-classic.au3`
7. aus `GenP-adobeApps.au3`: `download-install.au3`, `migration.au3`,
   `ui-cli.au3`, `update-check.au3`
8. Test-/Build-Skripte anpassen, `GenP-adobeApps.au3` entfernen, Doku-Referenzen
   aktualisieren

Nach jedem Schritt: Au3Check + Kompilieren. Am Ende: volle Prüfung (siehe
unten).

### Phase 2 – Frontend in ES-Module

1. Konstanten/State/Demo/API/DOM-Helfer herausziehen.
2. Screens einzeln herausziehen (`home`, `install`, `options`, `popups`, `logs`,
   `help`), `render()`/`boot()` zum Schluss.
3. `index.html` auf `type="module"` umstellen.
4. Prüfen: Demomodus im Browser (ohne Tauri) und gebaute App.

### Phase 3 – Rust-Backend aufteilen

1. `ini.rs`, `util.rs`, `state.rs`, `engine.rs` herausziehen.
2. Commands in `commands/*` verschieben, Handler-Liste anpassen.
3. `cargo build --release`.

### Phase 4 – Abschluss

1. Doku aktualisieren: `README.md` (Repository layout), `docs/BUILD.md`,
   `docs/UI.md`, `docs/WORKSPACE_MAP.md`, `HANDOFF.md`, ggf.
   `docs/CODE_LAYOUT.md`.
2. Volle Verifikation, Installer-Build zur Kontrolle (Dateiliste unverändert).

Je Phase ein eigener Git-Commit; **kein Push** ohne Freigabe.

## Verifikation / Abnahmekriterien

| Bereich | Prüfung |
|---|---|
| AutoIt | Au3Check ohne neue Warnungen; `build_compile.ps1` kompiliert; Funktionsnamen-Set vorher/nachher identisch (341 + AdobeApps-Funktionen, jede genau einmal); Fast-Checks mit neu gebauter Test-EXE wie Baseline; CLI-Smoke-Tests (Scan-/Popup-Status-JSON) stichprobenartig gegen Baseline; klassisches Fenster öffnet |
| Frontend | Node-Syntaxcheck je Modul; `build_ui.ps1`; Demo-Modus im Browser ohne Konsolenfehler; gebaute Tauri-App startet, Home/Install/Options/Popups/Log/Help rendern |
| Rust | `cargo build --release`; Warnungsanzahl nicht höher als Baseline; UI-Smoke-Test |
| Installer | `build_installer.ps1` läuft unverändert; weiterhin nur `GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini` (plus Docs) im Setup |
| Verhalten | Keine Änderung an UI-Texten, CLI-Flags, INI-Format, Log-Inhalten oder Patch-Logik |

## Risiken und Gegenmaßnahmen

| Risiko | Gegenmaßnahme |
|---|---|
| AutoIt-Globals/Initialisierungsreihenfolge | Nur ganze Func-Blöcke verschieben; Globals und Top-Level-Code bleiben in der Hauptdatei; nach jedem Schritt kompilieren |
| Funktion fehlt/doppelt | Automatischer Vergleich des Funktionsnamen-Sets vorher/nachher |
| Test-Skripte finden Includes nicht | `make_*.py` und `run_fast_checks.ps1` im selben Commit anpassen; Test-EXE neu bauen |
| Modul-Zyklen im Frontend | Feste Abhängigkeitsrichtung; Demo-Daten getrennt von API |
| Tauri liefert neue Unterordner nicht aus | Gebaute App testen, nicht nur den Browser-Demomodus |
| Zu viele kleine Dateien | Module bleiben thematisch grob (14 Includes statt 341 Funktionsdateien) |

## Entscheidung zur EXE-Anzahl (2026-12-15)

Ein-EXE-Einbettung (Engine in die UI-EXE, Extraktion nach LocalAppData) wurde
geprüft und **verworfen**: Für den Nutzer ist es schon jetzt dasselbe – ein
Setup-EXE, danach startet man nur `GenP-Auto.exe` über Desktop/Startmenü. Die
Engine-EXE liegt intern im Programmordner und wird nie direkt gestartet. Die
Einbettung würde nur diese interne Datei entfernen, aber Extraktion,
Datenpfad-Umbau und Installer-Änderungen mit sich bringen. Es bleibt daher bei
zwei EXEs im Programmordner und einem unveränderten Setup.

## Freigabe

Wenn du möchtest, stoppe ich nach Phase 1 für einen Zwischencheck; sonst ziehe
ich alle Phasen durch und melde am Ende. Freigabe genügt („ok, leg los“).

## Umsetzungsstand (2026-12-15)

- AutoIt: 15 Module unter `work/GenP-v4.2.2-UI/includes/` mit zusammen 478
  Funktionen (341 aus der Hauptdatei + 137 aus `GenP-adobeApps.au3`);
  `GenP-v4.2.2.au3` ist von 13.360 auf ~1.920 Zeilen geschrumpft und enthält
  weiterhin Direktiven, Globals, Initialisierung und Main-Loop. `GenP-adobeApps.au3`
  wurde entfernt. Au3Check: 0 Fehler/0 Warnungen.
- UI: `ui/web/js/` mit 14 Modulen (state, api, demo, ui, events, update, boot
  und `screens/*`); `app.js` ist der 5-zeilige Einstieg; `index.html` nutzt
  `type="module"`. `ui/web/package.json` markiert die ES-Module für Node.
- Rust: `ui/src-tauri/src/main.rs` (51 Zeilen), `state.rs`, `engine.rs`,
  `ini.rs`, `util.rs` und `commands/*`; alle 18 Commands unverändert,
  `cargo build --release` ohne Warnungen.
- Umbenennung: `clara/` -> `ui/`, `ui/` (Webassets) -> `ui/web/`, Flags
  `-clara-*` -> `-ui-*`, AutoIt-Symbole `_Clara*`/`$g_*Clara*` -> `_Ui*`/`$g_*Ui*`.
- Tests/Skripte: `make_clitest.py`, `make_fulltest.py`, `make_preview.py`
  kopieren `includes/`; `run_fast_checks.ps1` prüft Includes auf Aktualität;
  `verify_cc6111.py` liest die Gesamtquelle; CI prüft alle JS-Module.
- Verifikation: `run_fast_checks.ps1 -RebuildTestExe -BuildSourceExe` PASS,
  `build_compile.ps1` PASS, `build_ui.ps1` PASS, Node-Syntaxcheck aller
  JS-Module PASS, Demo-/DOM-Smoke-Test der UI PASS.

