// Issue #11: install location wiring through the Tauri UI and demo backend.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

globalThis.window = {
  matchMedia: () => ({ matches: false, addEventListener() {} }),
  location: { search: "" },
};
globalThis.document = { documentElement: { classList: { add() {} } } };
globalThis.localStorage = {
  getItem() {
    return null;
  },
  setItem() {},
};

const html = readFileSync(new URL("../ui/web/index.html", import.meta.url), "utf8");
assert.ok(html.includes('for="installDirInput"'), "the install location needs a label");
assert.ok(html.includes('id="installDirInput"'), "the install location input is missing");
assert.ok(html.includes('id="installDirBrowseBtn"'), "the install location browse button is missing");
assert.ok(html.includes('data-i18n="install.labelInstallLocation"'));

const installJs = readFileSync(
  new URL("../ui/web/js/screens/install.js", import.meta.url),
  "utf8",
);
assert.match(installJs, /state\.installDir/, "the install screen must keep the chosen folder");
assert.match(installJs, /installDir,/, "start_install must receive the installDir argument");
assert.match(installJs, /export async function chooseInstallDir/);
assert.match(installJs, /invoke\("pick_folder"/);

const eventsJs = readFileSync(new URL("../ui/web/js/events.js", import.meta.url), "utf8");
assert.ok(eventsJs.includes('$("installDirInput")'), "the install location input is not wired");
assert.ok(eventsJs.includes('$("installDirBrowseBtn")'), "the browse button is not wired");
assert.ok(eventsJs.includes("chooseInstallDir"));

const bootJs = readFileSync(new URL("../ui/web/js/boot.js", import.meta.url), "utf8");
assert.ok(bootJs.includes("data.install_dir"), "bootstrap must restore the saved install folder");

const rustInstall = readFileSync(
  new URL("../ui/src-tauri/src/commands/install.rs", import.meta.url),
  "utf8",
);
assert.ok(rustInstall.includes("install_dir: Option<String>"));
assert.ok(rustInstall.includes("set_ini_options"));
assert.ok(rustInstall.includes('"InstallDir"'));
assert.ok(rustInstall.includes("command.arg(dir)"));

const { demoInvoke, demoOptions } = await import("../ui/web/js/demo.js");
const initial = await demoInvoke("bootstrap");
assert.equal(initial.install_dir, "C:\\Program Files\\Adobe");
await demoInvoke("start_install", {
  sap: "AEFT",
  version: "27.0.1",
  lang: "en_US",
  installDir: "D:\\Adobe",
});
assert.equal(demoOptions.InstallDir, "D:\\Adobe");
assert.equal((await demoInvoke("bootstrap")).install_dir, "D:\\Adobe");
assert.equal(
  await demoInvoke("pick_folder", { title: "Select the Adobe installation folder" }),
  "D:\\Adobe",
);
assert.equal(
  await demoInvoke("pick_folder", { title: "Select the Adobe installation folder for WinTrust" }),
  "C:\\Program Files\\Adobe",
);

console.log("RESULT: PASS");
