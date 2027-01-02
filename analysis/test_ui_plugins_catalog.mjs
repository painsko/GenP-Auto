// Catalogue/UI drift checks for the Plugins tab (Maxon / Red Giant).
// Verifies the catalogue model, host compatibility, demo parity and the
// Plugins demo flow. Node only, no dependencies.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

import en from "../ui/web/js/i18n/en.js";
import zhCN from "../ui/web/js/i18n/zh-CN.js";
import { hasTranslation } from "../ui/web/js/i18n/index.js";

const root = fileURLToPath(new URL("../", import.meta.url));
const catalogText = readFileSync(path.join(root, "Plugins", "catalog.ini"), "utf8");

function parseIni(text) {
  const sections = {};
  let current = null;
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (!line || line.startsWith(";")) continue;
    if (line.startsWith("[") && line.endsWith("]")) {
      current = line.slice(1, -1).trim();
      sections[current] = {};
      continue;
    }
    assert.ok(current, `key outside a section: ${line}`);
    const index = line.indexOf("=");
    assert.ok(index > 0, `invalid catalogue line: ${line}`);
    sections[current][line.slice(0, index).trim()] = line.slice(index + 1).trim();
  }
  return sections;
}

const sections = parseIni(catalogText);
assert.equal(sections.Info?.Schema, "1", "catalogue schema must be 1");

const hostIds = Object.keys(sections)
  .filter((name) => name.startsWith("Host."))
  .map((name) => name.slice(5))
  .sort((a, b) => Number(sections[`Host.${a}`].Order) - Number(sections[`Host.${b}`].Order));
assert.deepEqual(hostIds, ["after-effects", "premiere-pro", "davinci-resolve", "cinema4d"]);
for (const id of hostIds) {
  const host = sections[`Host.${id}`];
  assert.ok(host.Name && host.Name.trim(), `host ${id} needs a Name`);
  assert.match(host.Process || "", /\.exe$/i, `host ${id} needs a process name`);
}

const suiteIds = Object.keys(sections)
  .filter((name) => name.startsWith("Suite."))
  .map((name) => name.slice(6));
const plannedSuiteIds = new Set([
  "animation-composer-4",
  "crates-godrays",
  "deep-glow-2",
  "flow-1-5-2",
  "glitchify",
  "laforge-suite",
  "pixel-sorter-3",
  "revision",
  "twitch",
  "videocopilot-fx-console",
  "videocopilot-optical-flares",
]);
assert.deepEqual(suiteIds.sort(), [
  "animation-composer-4",
  "cinema4d-2027",
  "continuum-2027",
  "crates-godrays",
  "deep-glow-2",
  "flow-1-5-2",
  "glitchify",
  "laforge-suite",
  "maxon-app-2027",
  "pixel-sorter-3",
  "redgiant-2027",
  "revision",
  "sapphire-2027",
  "twitch",
  "videocopilot-fx-console",
  "videocopilot-optical-flares",
]);

const suiteHosts = {};
for (const id of suiteIds) {
  const suite = sections[`Suite.${id}`];
  assert.ok(suite.Name, `${id}: Name missing`);
  assert.ok(suite.Vendor, `${id}: Vendor missing`);
  const hosts = (suite.Hosts || "").split("|").filter(Boolean);
  assert.ok(hosts.length > 0, `${id}: needs at least one host`);
  for (const hostId of hosts) assert.ok(hostIds.includes(hostId), `${id}: unknown host ${hostId}`);
  suiteHosts[id] = hosts;
  if (plannedSuiteIds.has(id)) {
    assert.equal(suite.Status, "planned", `${id}: planned status missing`);
    assert.ok(suite.Note, `${id}: planned suite needs a Note`);
    for (const field of ["Version", "Sha256", "Url", "Size", "SilentArgs", "PatchProfile", "File"]) {
      assert.equal(suite[field], undefined, `${id}: planned suite must not set ${field}`);
    }
    continue;
  }
  assert.equal(suite.Status, undefined, `${id}: active suite must not be planned`);
  assert.ok(suite.Version, `${id}: Version missing`);
  assert.match(suite.Sha256, /^[0-9a-f]{64}$/, `${id}: Sha256 must be 64 lowercase hex`);
  assert.match(suite.Url, /^https:\/\//, `${id}: Url must be https`);
  assert.ok(Number(suite.Size) > 0, `${id}: Size must be positive`);
  assert.ok(suite.SilentArgs, `${id}: silent args missing`);
  assert.match(
    suite.SilentArgs,
    suite.Vendor === "Maxon" ? /--mode unattended/ : /\/VERYSILENT/,
    `${id}: wrong silent args`,
  );
  assert.ok(sections[`PatchProfile.${suite.PatchProfile}`], `${id}: unknown patch profile`);
}
assert.equal(
  sections["Suite.redgiant-2027"].Includes,
  "Universe, Red Giant VFX, Trapcode, Magic Bullet, Maxon Studio",
);

assert.deepEqual(suiteHosts["maxon-app-2027"], hostIds, "Maxon App is required for all four hosts");
assert.deepEqual(suiteHosts["redgiant-2027"], hostIds, "Red Giant 2027.1.0 supports all four hosts");
assert.deepEqual(suiteHosts["cinema4d-2027"], ["cinema4d"]);
assert.deepEqual(suiteHosts["sapphire-2027"], ["after-effects", "premiere-pro"]);
assert.deepEqual(suiteHosts["continuum-2027"], ["after-effects", "premiere-pro"]);
assert.equal(sections["Suite.maxon-app-2027"].Required, "1", "Maxon App is the required suite");
assert.equal(sections["Suite.maxon-app-2027"].DetectName, "Maxon App");
for (const id of ["redgiant-2027", "cinema4d-2027", "sapphire-2027", "continuum-2027"]) {
  assert.equal(sections[`Suite.${id}`].Required, undefined, `${id} is not marked required`);
}
assert.match(sections["Suite.maxon-app-2027"].SilentArgs, /--do_not_execute_maxonapp 1/);
assert.equal(sections["Suite.continuum-2027"].Archive, "zip");
assert.equal(sections["Suite.continuum-2027"].InnerInstaller, "BCC20_AE_WinESD.exe");
assert.equal(sections["Suite.sapphire-2027"].PatchProfile, "sapphire-2027");
assert.equal(sections["Suite.continuum-2027"].PatchProfile, "continuum-2027");
const sapphireOp = sections["PatchOp.sapphire_2027_license"];
assert.equal(sapphireOp.Type, "byte_patch");
assert.equal(sapphireOp.Offsets, "0x210BEDC");
assert.equal(sapphireOp.Find, "0FB6F3EB0231F6");
assert.equal(sapphireOp.Replace, "BE010000009090");
assert.equal(sapphireOp.OriginalSha256, "63c81cf6ad4992f6a888476082429ddb49d70df74226235c23064211b37fc6a3");
assert.equal(sapphireOp.PatchedSha256, "ff95f89a41d5e1e3677e0de9d3750013f9d5dcc11a80e2c120292b6086cf9ea2");
const continuumOp = sections["PatchOp.continuum_2027_license"];
assert.equal(continuumOp.Type, "byte_patch");
assert.equal(continuumOp.Offsets, "0x32CD80");
assert.equal(continuumOp.Find, "48895C242055");
assert.equal(continuumOp.Replace, "B801000000C3");
assert.equal(continuumOp.OriginalSha256, "903cc05411b2e3b1207ec412e74397efa83be99fac5d64cfda41f9001541b05f");
assert.equal(continuumOp.PatchedSha256, "719cb8822a39103a1c34ec601ec7110986eadd71f2ecab2ecb5c3d34e5b82c72");

const allowedTypes = new Set([
  "maxonapp_strings",
  "service_call",
  "prefs_tail_uint32",
  "pattern_files",
  "pattern_tree",
  "hosts_block",
  "byte_patch",
]);

for (const [name, profile] of Object.entries(sections)) {
  if (!name.startsWith("PatchProfile.")) continue;
  const steps = (profile.Steps || "").split("|").filter(Boolean);
  assert.ok(steps.length > 0, `${name}: no steps`);
  for (const step of steps) {
    const op = sections[`PatchOp.${step}`];
    assert.ok(op, `${name}: missing PatchOp.${step}`);
    assert.ok(allowedTypes.has(op.Type), `${name}: unknown operation type ${op.Type}`);
    if (op.Type === "maxonapp_strings") {
      assert.ok(op.Path && op.OriginalSha256 && op.PatchedSha256 && op.Offsets && op.Find && op.Replace);
      assert.match(op.Offsets, /^0x[0-9a-f]+(\|0x[0-9a-f]+)*$/);
      assert.equal(op.Find.length, op.Replace.length);
    } else if (op.Type === "byte_patch") {
      assert.ok(op.Path && op.OriginalSha256 && op.PatchedSha256 && op.Offsets && op.Find && op.Replace);
      assert.match(op.Offsets, /^0x[0-9A-Fa-f]+$/);
      assert.match(op.Find, /^[0-9A-Fa-f]+$/);
      assert.equal(op.Find.length, op.Replace.length);
    } else if (op.Type === "service_call") {
      assert.ok(op.Path && op.ServiceName && op.OriginalSha256 && op.PatchedSha256);
      assert.ok(op.PatternPrefix && op.PatternPostfix && op.CallBytes && op.StringFind && op.StringReplace);
    } else if (op.Type === "prefs_tail_uint32") {
      assert.ok(op.Glob && op.Value && op.BackupSuffix);
    } else if (op.Type === "pattern_files") {
      assert.equal(op.Paths.split("|").length, op.OriginalSha256.split("|").length);
      assert.equal(op.Paths.split("|").length, op.PatchedSha256.split("|").length);
      assert.ok(op.Paths.split("|").length === 6, "six OFX targets expected");
    } else if (op.Type === "pattern_tree") {
      assert.equal(op.OriginalSha256.split("|").length, op.PatchedSha256.split("|").length);
      assert.ok(op.Roots && op.Roots.includes("*"));
      assert.match(op.Exclude || "", /Topaz/);
      assert.match(op.Exclude || "", /rlm1611/);
      assert.equal(op.OriginalSha256.split("|").length, 12);
    } else if (op.Type === "hosts_block") {
      assert.ok(op.HostsPath && op.Marker);
      const domains = op.Domains.split("|");
      assert.ok(domains.includes("et.maxon.net"));
      assert.ok(domains.includes("et-test.maxon.net"));
    }
  }
}

/* The UI must not keep its own host label list. Labels come from the demo
   data, which mirrors the catalogue, or from the engine JSON. */
const pluginsSource = readFileSync(path.join(root, "ui/web/js/screens/plugins.js"), "utf8");
for (const label of ["After Effects", "Premiere Pro", "DaVinci Resolve", "Cinema 4D"]) {
  assert.ok(!pluginsSource.includes(label), `plugins.js must not hardcode host label ${label}`);
}

const html = readFileSync(path.join(root, "ui/web/index.html"), "utf8");
assert.ok(html.includes('data-screen="plugins"'), "nav button for Plugins is missing");
assert.ok(html.includes('id="screen-plugins"'), "Plugins screen markup is missing");
assert.ok(html.includes('data-i18n="nav.plugins"'), "nav.plugins translation attribute missing");

/* Translation keys used by the Plugins module must exist in both dictionaries. */
for (const key of Object.keys(en)) {
  if (!key.startsWith("plugins.")) continue;
  assert.ok(hasTranslation(key), `missing Plugins translation: ${key}`);
  assert.ok(Object.prototype.hasOwnProperty.call(zhCN, key), `zh-CN is missing ${key}`);
}
assert.ok(hasTranslation("nav.plugins"));
assert.ok(Object.prototype.hasOwnProperty.call(zhCN, "nav.plugins"));
const usedKeys = [...pluginsSource.matchAll(/["'](plugins\.[A-Za-z0-9_.]+)["']/g)].map((match) => match[1]);
assert.ok(usedKeys.length > 30, "expected Plugins translation keys in plugins.js");
for (const key of usedKeys) assert.ok(hasTranslation(key), `plugins.js uses missing key: ${key}`);

/* Demo backend mirrors the catalogue host and suite data. */
globalThis.window = {
  matchMedia: () => ({ matches: false, addEventListener() {} }),
  location: { search: "" },
};
globalThis.document = { documentElement: { classList: { add() {} } } };
globalThis.localStorage = { getItem() { return null; }, setItem() {} };
const { demoInvoke, demoPlugins } = await import("../ui/web/js/demo.js");

assert.deepEqual(demoPlugins.hosts.map((host) => host.id), hostIds);
for (const host of demoPlugins.hosts) {
  assert.equal(host.name, sections[`Host.${host.id}`].Name, `demo host name drift: ${host.id}`);
}
assert.deepEqual(demoPlugins.suites.map((suite) => suite.id).sort(), [...suiteIds].sort());
for (const suite of demoPlugins.suites) {
  const catalogSuite = sections[`Suite.${suite.id}`];
  const planned = plannedSuiteIds.has(suite.id);
  assert.equal(suite.name, catalogSuite.Name);
  assert.equal(suite.version, catalogSuite.Version || "");
  assert.equal(suite.patch_profile, catalogSuite.PatchProfile || "");
  assert.deepEqual([...suite.hosts].sort(), [...catalogSuite.Hosts.split("|")].sort());
  assert.equal(Boolean(suite.required), catalogSuite.Required === "1", `required flag drift: ${suite.id}`);
  assert.equal(Boolean(suite.planned), planned, `planned flag drift: ${suite.id}`);
  assert.equal(suite.note, catalogSuite.Note || "");
  assert.equal(suite.includes, catalogSuite.Includes || "");
  assert.equal(suite.vendor, catalogSuite.Vendor);
  if (planned) {
    assert.equal(suite.patch.state, "Planned");
    assert.equal(suite.installer.sha256, "");
    assert.equal(suite.installer.size, 0);
  } else {
    assert.equal(suite.installer.sha256, catalogSuite.Sha256);
    assert.equal(suite.installer.size, Number(catalogSuite.Size));
  }
}

const status = await demoInvoke("plugins_status");
assert.equal(status.schema, 1);
assert.equal(status.catalog_found, true);
assert.equal(status.hosts.length, 4);
assert.equal(status.suites.length, 16);
assert.equal(status.suites.filter((suite) => suite.planned).length, 11);
for (const id of plannedSuiteIds) {
  const suite = status.suites.find((item) => item.id === id);
  assert.ok(suite, `planned suite missing from status: ${id}`);
  assert.equal(suite.planned, true);
  assert.equal(suite.installed, false);
  assert.equal(suite.patch_profile, "");
}
const requiredSuite = status.suites.find((suite) => suite.required);
assert.ok(requiredSuite, "Maxon App must be marked required");
assert.equal(requiredSuite.id, "maxon-app-2027");
assert.equal(requiredSuite.installed, false);
assert.equal(requiredSuite.downloaded, false);
assert.equal(requiredSuite.patch.state, "Not installed");
for (const suite of status.suites) {
  if (suite.id !== "maxon-app-2027") assert.equal(Boolean(suite.required), false);
}

assert.equal(await demoInvoke("start_plugins_action", { action: "patch", id: "maxon" }), true);
await new Promise((resolve) => setTimeout(resolve, 1200));
const patched = await demoInvoke("plugins_action_status");
assert.equal(patched.done, true);
assert.equal(patched.ok, true);
assert.equal(patched.action, "patch");
assert.ok(patched.status.suites.filter((suite) => suite.installed).every((suite) => suite.patch.state === "Patched"));

assert.equal(await demoInvoke("start_plugins_action", { action: "restore", id: "maxon" }), true);
await new Promise((resolve) => setTimeout(resolve, 1200));
const restored = await demoInvoke("plugins_action_status");
assert.equal(restored.done, true);
assert.equal(restored.ok, true);
assert.ok(restored.status.suites.filter((suite) => suite.installed).every((suite) => suite.patch.state === "Not patched"));

// One Install action: download + install + patch in a single run.
const beforeInstall = restored.status.suites.find((suite) => suite.id === "maxon-app-2027");
assert.equal(beforeInstall.installed, false);
assert.equal(beforeInstall.downloaded, false);
assert.equal(await demoInvoke("start_plugins_action", { action: "install", id: "laforge-suite" }), true);
await new Promise((resolve) => setTimeout(resolve, 1200));
const plannedRefused = await demoInvoke("plugins_action_status");
assert.equal(plannedRefused.done, true);
assert.equal(plannedRefused.ok, false);
assert.match(plannedRefused.message, /planned/);

assert.equal(await demoInvoke("start_plugins_action", { action: "install", id: "maxon-app-2027" }), true);
await new Promise((resolve) => setTimeout(resolve, 1200));
const installed = await demoInvoke("plugins_action_status");
assert.equal(installed.done, true);
assert.equal(installed.ok, true);
assert.equal(installed.action, "install");
assert.equal(installed.id, "maxon-app-2027");
const maxonApp = installed.status.suites.find((suite) => suite.id === "maxon-app-2027");
assert.equal(maxonApp.installed, true, "Install downloads and installs in one action");
assert.equal(maxonApp.downloaded, true);
assert.equal(maxonApp.patch.state, "Patched", "Install applies the patch automatically");
assert.ok(installed.status.suites.filter((suite) => suite.installed).every((suite) => suite.patch.state === "Patched"));

assert.equal(await demoInvoke("start_plugins_action", { action: "restore", id: "maxon" }), true);
await new Promise((resolve) => setTimeout(resolve, 1200));
const restored2 = await demoInvoke("plugins_action_status");
assert.equal(restored2.ok, true);
assert.ok(restored2.status.suites.filter((suite) => suite.installed).every((suite) => suite.patch.state === "Not patched"));

// An already installed suite is patched in place by the same Install action.
assert.equal(await demoInvoke("start_plugins_action", { action: "install", id: "redgiant-2027" }), true);
await new Promise((resolve) => setTimeout(resolve, 1200));
const inPlace = await demoInvoke("plugins_action_status");
assert.equal(inPlace.done, true);
assert.equal(inPlace.ok, true);
assert.match(inPlace.message, /Already installed/);
assert.ok(inPlace.status.suites.filter((suite) => suite.installed).every((suite) => suite.patch.state === "Patched"));

console.log("RESULT: PASS");
