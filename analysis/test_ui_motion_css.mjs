// Guard the loading-spinner motion regression. On Windows with
// "Animation effects" disabled, Chromium reports prefers-reduced-motion: reduce.
// The global reduced-motion rule must stop infinite animations instead of
// shortening them to 1 ms and leaving them looping 1000 times per second.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const css = readFileSync(new URL("../ui/web/styles.css", import.meta.url), "utf8");

function mediaBlocks(source, needle) {
  const blocks = [];
  let index = source.indexOf(needle);
  while (index !== -1) {
    const open = source.indexOf("{", index);
    assert.notEqual(open, -1, `Unclosed media query at ${index}`);
    let depth = 0;
    let end = -1;
    for (let i = open; i < source.length; i += 1) {
      if (source[i] === "{") depth += 1;
      else if (source[i] === "}") {
        depth -= 1;
        if (depth === 0) {
          end = i;
          break;
        }
      }
    }
    assert.notEqual(end, -1, `Unclosed media block at ${index}`);
    blocks.push(source.slice(open + 1, end));
    index = source.indexOf(needle, end + 1);
  }
  return blocks;
}

// 700 ms is the intended normal speed; only reduced-motion environments differ.
const spinnerRule = css.match(/\.spinner\s*\{([^}]*)\}/);
assert.ok(spinnerRule, ".spinner rule must exist");
assert.match(
  spinnerRule[1],
  /animation:\s*spin\s+700ms\s+linear\s+infinite\s*;/,
  "the normal loading spinner must stay at 700 ms per rotation",
);

const reducedBlocks = mediaBlocks(css, "@media (prefers-reduced-motion: reduce)");
assert.ok(reducedBlocks.length > 0, "reduced-motion support is required");
for (const block of reducedBlocks) {
  assert.match(
    block,
    /animation-duration:\s*1ms\s*!important\s*;/,
    "reduced motion should collapse animation duration",
  );
  assert.match(
    block,
    /animation-iteration-count:\s*1\s*!important\s*;/,
    "reduced motion must stop infinite animations instead of running them at 1 ms",
  );
}

console.log("RESULT: PASS");
