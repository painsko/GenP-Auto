// Node-only checks for the Home status aggregation added for issue #4 and
// extended for issue #5.
// The state module is DOM-facing, so provide the few globals it reads at load.
import assert from "node:assert/strict";

globalThis.window = {
  matchMedia: () => ({ matches: false, addEventListener() {} }),
  location: { search: "" },
};
globalThis.document = { documentElement: { classList: { add() {} } } };
globalThis.localStorage = { getItem() { return null; }, setItem() {} };

const {
  scanCounts,
  appGroups,
  patchableGroups,
  mergeScanWithPatch,
  NEEDS_PATCH,
  NEEDS_CHECK,
  NEEDS_ATTEMPT,
} = await import("../ui/web/js/state.js");

function fileFactory() {
  let counter = 0;
  return (app, status) => ({
    app,
    status,
    path: `C:\\Program Files\\Adobe\\${app}\\file-${counter++}.dll`,
  });
}

function add(files, make, app, status, count) {
  for (let i = 0; i < count; i += 1) files.push(make(app, status));
}

const make = fileFactory();

// Same file distribution as the reporter's Home in issue #4.
// 40 files: 10 patched, 0 still patchable, 30 left unchanged.
const issueFiles = [];
add(issueFiles, make, "Acrobat", "Unverified", 6);
add(issueFiles, make, "After Effects 2027", "Patched", 4);
add(issueFiles, make, "After Effects 2027", "Skipped", 5);
add(issueFiles, make, "Creative Cloud", "Patched", 3);
add(issueFiles, make, "Creative Cloud", "Unverified", 6);
add(issueFiles, make, "Media Encoder 2027", "Patched", 1);
add(issueFiles, make, "Photoshop 2027", "Patched", 1);
add(issueFiles, make, "Photoshop 2027", "Skipped", 9);
add(issueFiles, make, "Premiere Pro 2027", "Patched", 1);
add(issueFiles, make, "Premiere Pro 2027", "Skipped", 4);

const counts = scanCounts({ files: issueFiles });
assert.deepEqual(counts, {
  total: 40,
  patched: 10,
  needed: 0,
  unknown: 0,
  unverified: 12,
  skipped: 18,
  notRequired: 0,
  unsupported: 0,
  other: 0,
  notVerified: 30,
  leftUnchanged: 30,
});

const groups = appGroups({ files: issueFiles });
const acrobat = groups.find((group) => group.app === "Acrobat");
assert.equal(acrobat.patched, 0);
assert.equal(acrobat.unverified, 6);
assert.equal(acrobat.notVerified, 6);
assert.equal(acrobat.actionable, 0);
const afterEffects = groups.find((group) => group.app === "After Effects 2027");
assert.equal(afterEffects.patched, 4);
assert.equal(afterEffects.skipped, 5);
assert.equal(afterEffects.notVerified, 5);
assert.deepEqual(patchableGroups({ files: issueFiles }), []);

// A not-yet-checked file is actionable for Patch all, and a no-match result
// becomes Unverified instead of staying pending.
const unknownFiles = [...issueFiles];
const unknownFile = make("Photoshop 2027", "Unknown");
unknownFiles.push(unknownFile);
const withUnknown = scanCounts({ files: unknownFiles });
assert.equal(withUnknown.unknown, 1);
assert.equal(withUnknown.needed, 0);
assert.equal(withUnknown.notVerified, 31);
assert.deepEqual(patchableGroups({ files: unknownFiles }).map((group) => group.app), ["Photoshop 2027"]);

const merged = mergeScanWithPatch(
  { files: unknownFiles, message: "" },
  {
    files: [{ path: unknownFile.path, app: "Photoshop 2027", status: "Unverified" }],
    message: "No files were changed; 31 file(s) have no verified patch for this build.",
  },
);
const mergedCounts = scanCounts(merged);
assert.equal(mergedCounts.unknown, 0);
assert.equal(mergedCounts.needed, 0);
assert.equal(mergedCounts.unverified, 13);
assert.equal(mergedCounts.notVerified, 31);
assert.equal(merged.ok, true);

// The engine tries Unpatched and Modified, and additionally Unknown, but no
// longer counts Skipped/Unverified/Unsupported as patch work.
assert.deepEqual([...NEEDS_PATCH], ["Unpatched", "Modified"]);
assert.deepEqual([...NEEDS_CHECK], ["Unknown"]);
assert.deepEqual([...NEEDS_ATTEMPT], ["Unpatched", "Modified", "Unknown"]);
for (const status of ["Skipped", "Unverified", "Unsupported", "Not required"]) {
  assert.equal(scanCounts({ files: [make("Acrobat", status)] }).needed, 0, status);
  assert.equal(patchableGroups({ files: [make("Acrobat", status)] }).length, 0, status);
}

// Issue #5 file distribution: 10 patched, 11 pending (7 Modified + 4
// Unpatched) and 19 not verified. After a no-match run seven Modified and
// three inapplicable UXP files become Unverified; one real failure stays
// pending, so the Home counts must settle at 1 pending / 29 not verified.
const issue5 = [];
function addRefs(list, app, status, count) {
  const created = [];
  for (let i = 0; i < count; i += 1) {
    const file = make(app, status);
    list.push(file);
    created.push(file);
  }
  return created;
}

const modified5 = [
  ...addRefs(issue5, "Acrobat", "Modified", 6),
  ...addRefs(issue5, "Creative Cloud", "Modified", 1),
];
addRefs(issue5, "After Effects 2027", "Patched", 4);
const aeUxp5 = addRefs(issue5, "After Effects 2027", "Unpatched", 2);
addRefs(issue5, "After Effects 2027", "Skipped", 3);
addRefs(issue5, "Creative Cloud", "Patched", 3);
const ccFailed5 = addRefs(issue5, "Creative Cloud", "Unpatched", 1);
addRefs(issue5, "Creative Cloud", "Unverified", 4);
addRefs(issue5, "Media Encoder 2027", "Patched", 1);
addRefs(issue5, "Photoshop 2027", "Patched", 1);
const psUxp5 = addRefs(issue5, "Photoshop 2027", "Unpatched", 1);
addRefs(issue5, "Photoshop 2027", "Skipped", 8);
addRefs(issue5, "Premiere Pro 2027", "Patched", 1);
addRefs(issue5, "Premiere Pro 2027", "Skipped", 4);

const issue5Counts = scanCounts({ files: issue5 });
assert.deepEqual(issue5Counts, {
  total: 40,
  patched: 10,
  needed: 11,
  unknown: 0,
  unverified: 4,
  skipped: 15,
  notRequired: 0,
  unsupported: 0,
  other: 0,
  notVerified: 19,
  leftUnchanged: 19,
});
const issue5Groups = appGroups({ files: issue5 });
assert.equal(issue5Groups.find((group) => group.app === "Acrobat").needed, 6);
assert.equal(issue5Groups.find((group) => group.app === "After Effects 2027").needed, 2);
assert.equal(issue5Groups.find((group) => group.app === "Creative Cloud").needed, 2);
assert.equal(issue5Groups.find((group) => group.app === "Photoshop 2027").needed, 1);
assert.deepEqual(patchableGroups({ files: issue5 }).map((group) => group.app), [
  "Acrobat",
  "After Effects 2027",
  "Creative Cloud",
  "Photoshop 2027",
]);

const noMatchUpdates = [...modified5, ...aeUxp5, ...psUxp5].map((file) => ({
  ...file,
  status: "Unverified",
}));
const merged5 = mergeScanWithPatch(
  { files: issue5, message: "" },
  {
    files: noMatchUpdates,
    message: "Patch finished; no files were changed and 1 file(s) still need patching.",
  },
);
const issue5After = scanCounts(merged5);
assert.equal(issue5After.patched, 10);
assert.equal(issue5After.needed, 1);
assert.equal(issue5After.unverified, 14);
assert.equal(issue5After.notVerified, 29);
assert.equal(issue5After.total, 40);
assert.equal(merged5.ok, false);
assert.equal(merged5.files.find((file) => file.path === ccFailed5[0].path).status, "Unpatched");
assert.equal(appGroups(merged5).find((group) => group.app === "Creative Cloud").needed, 1);

console.log("RESULT: PASS");
