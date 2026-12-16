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
  ["video-ai"],
  "demo should list only the supported Topaz Video product",
);
const video = initial.products.find((product) => product.id === "video-ai");
assert.ok(video, "demo Topaz Video product missing");
assert.equal(video.models.length, 6, "demo should list the six model packages");
const initialModel = video.models.find((model) => model.id === "slm");
assert.ok(initialModel, "demo Starlight mini model missing");
assert.equal(initialModel.installed, false);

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

console.log("RESULT: PASS");
