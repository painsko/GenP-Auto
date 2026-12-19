// Node checks for the Topaz model flow in the demo backend.
import assert from "node:assert/strict";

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

const { demoInvoke } = await import("../ui/web/js/demo.js");

const initial = await demoInvoke("topaz_status");
assert.deepEqual(
  initial.products.map((product) => product.id),
  ["video-ai", "photo-ai"],
  "demo should list the supported Topaz Video and Topaz Photo products",
);
const video = initial.products.find((product) => product.id === "video-ai");
assert.ok(video, "demo Topaz Video product missing");
assert.equal(video.models.length, 6, "demo should list the six model packages");
const initialModel = video.models.find((model) => model.id === "slm");
assert.ok(initialModel, "demo Starlight mini model missing");
assert.equal(initialModel.installed, false);
const photo = initial.products.find((product) => product.id === "photo-ai");
assert.ok(photo, "demo Topaz Photo product missing");
assert.equal(photo.installed, false, "demo Topaz Photo should start uninstalled");
assert.equal(photo.downloads.length, 1, "demo should list the pinned Topaz Photo installer");
assert.equal(photo.downloads[0].version, "1.8.2");
assert.equal(photo.patch.pack_version, "1.8.2");
assert.equal(photo.models.length, 0, "Topaz Photo has no configured model packages in the demo");

assert.equal(
  await demoInvoke("start_topaz_action", {
    action: "download-model",
    product: "video-ai",
    model: "slm",
  }),
  true,
);

await new Promise((resolve) => setTimeout(resolve, 1400));

const result = await demoInvoke("topaz_action_status");
assert.equal(result.done, true);
assert.equal(result.ok, true);
assert.equal(result.action, "download-model");
assert.equal(result.product, "video-ai");
assert.equal(result.model, "slm");
assert.match(result.message, /Starlight mini/);

const updated = result.status.products.find((product) => product.id === "video-ai");
const installedModel = updated.models.find((model) => model.id === "slm");
assert.equal(installedModel.installed, true);
assert.equal(installedModel.app_ready, true);
assert.equal(installedModel.present, installedModel.expected);
assert.equal(installedModel.status, "Installed");

assert.equal(
  await demoInvoke("start_topaz_action", { action: "download-install", product: "photo-ai" }),
  true,
);

await new Promise((resolve) => setTimeout(resolve, 1400));

const photoInstall = await demoInvoke("topaz_action_status");
assert.equal(photoInstall.done, true);
assert.equal(photoInstall.ok, true);
assert.equal(photoInstall.product, "photo-ai");
assert.match(photoInstall.message, /Topaz Photo AI 1\.8\.2/);
const installedPhoto = photoInstall.status.products.find((product) => product.id === "photo-ai");
assert.equal(installedPhoto.installed, true);
assert.equal(installedPhoto.version, "1.8.2");
assert.equal(installedPhoto.file_version, "1.8.2.0");
assert.match(installedPhoto.install_path, /Topaz Photo$/);
assert.match(installedPhoto.exe_path, /Topaz Photo\.exe$/);
assert.equal(installedPhoto.patch.pack_available, true);

console.log("RESULT: PASS");
