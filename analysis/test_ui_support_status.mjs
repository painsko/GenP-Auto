// Node-only checks for the in-app Adobe app/build support page.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import path from "node:path";

import {
  SUPPORT_CHECKED,
  SUPPORT_ISSUE_URL,
  SUPPORT_ROWS,
} from "../ui/web/js/support-data.js";

const root = fileURLToPath(new URL("../", import.meta.url));
const web = path.join(root, "ui", "web");
const read = (relative) => readFileSync(path.join(root, relative), "utf8");

const statuses = { Current: "current", Limited: "limited", "Older only": "older", No: "none" };

function parseSupportRows(tableLines, rowStart, source) {
  const rows = [];
  for (let index = rowStart + 2; index < tableLines.length; index += 1) {
    const line = tableLines[index].trim();
    if (!line.startsWith("|")) break;
    const cells = line.split("|").slice(1, -1).map((cell) => cell.trim());
    assert.equal(cells.length, 3, `${source} support table row must have 3 cells: ${line}`);
    assert.ok(cells[1] in statuses, `unexpected support status in ${source}: ${cells[1]}`);
    rows.push({ app: cells[0], status: statuses[cells[1]], version: cells[2] });
  }
  return rows;
}

const markdown = read("docs/ADOBE_APP_BUILD_SUPPORT.md");
const lines = markdown.split(/\r?\n/);
assert.match(markdown, new RegExp(`^Status: ${SUPPORT_CHECKED}, GenP-Auto v4\\.2\\.2\\.15 beta$`, "m"));

const tableStart = lines.findIndex((line) => line.trim() === "| App | Patch | Version |");
assert.notEqual(tableStart, -1, "support markdown table header not found");
assert.ok(lines[tableStart + 1].trim() === "|---|---|---|", "support markdown table separator changed");
const markdownRows = parseSupportRows(lines, tableStart, "markdown");

assert.ok(markdownRows.length >= 25, "expected the full Adobe app support list");
assert.deepEqual(SUPPORT_ROWS, markdownRows, "in-app support rows must match the support markdown");
assert.equal(new Set(SUPPORT_ROWS.map((row) => row.app)).size, SUPPORT_ROWS.length, "app names must be unique");
assert.equal(SUPPORT_ROWS.filter((row) => row.status === "current").length, 12);
assert.equal(SUPPORT_ROWS.filter((row) => row.status === "limited").length, 1);
assert.equal(SUPPORT_ROWS.filter((row) => row.status === "older").length, 1);
assert.equal(SUPPORT_ROWS.filter((row) => row.status === "none").length, 16);
assert.deepEqual(
  SUPPORT_ROWS.find((row) => row.app === "Lightroom"),
  { app: "Lightroom", status: "limited", version: "10.0.1.0" },
  "cloud Lightroom must stay marked Limited (issue #14)",
);

const readme = read("README.md");
const readmeLines = readme.split(/\r?\n/);
const readmeHeading = readmeLines.findIndex((line) => line.trim() === "## Supported Adobe app versions");
assert.notEqual(readmeHeading, -1, "README supported Adobe app versions section not found");
const readmeTableStart = readmeLines.findIndex(
  (line, index) => index > readmeHeading && line.trim() === "| App | Patch | Version |",
);
assert.notEqual(readmeTableStart, -1, "README supported-versions table header not found");
assert.equal(readmeLines[readmeTableStart + 1].trim(), "|---|---|---|", "README support table separator changed");
const readmeRows = parseSupportRows(readmeLines, readmeTableStart, "README");
const supportedRows = SUPPORT_ROWS.filter((row) => row.status !== "none");
assert.deepEqual(readmeRows, supportedRows, "README supported-version rows must match the supported support-doc rows");
assert.ok(
  readme.includes("[docs/ADOBE_APP_BUILD_SUPPORT.md](docs/ADOBE_APP_BUILD_SUPPORT.md)"),
  "README must link the full support list",
);

const issue = new URL(SUPPORT_ISSUE_URL);
assert.equal(issue.origin + issue.pathname, "https://github.com/painsko/GenP-Auto/issues/new");
assert.equal(issue.searchParams.get("title"), "[App support] Problem");
const body = issue.searchParams.get("body") || "";
for (const field of ["App and build:", "GenP-Auto version:", "What happened:", "Status or log from Home / Log:"]) {
  assert.ok(body.includes(field), `prefilled issue body is missing: ${field}`);
}

const html = readFileSync(path.join(web, "index.html"), "utf8").replace(/\r\n/g, "\n");
assert.match(html, /<button class="nav-item" data-screen="support">/);
assert.match(html, /<section class="screen" id="screen-support"/);
assert.match(html, /id="supportTableBody"/);
assert.match(html, /id="helpOpenSupportBtn"/);

const issueUrls = [...html.matchAll(/data-external-url="([^"]+)"/g)]
  .map((match) => match[1].replace(/&amp;/g, "&"))
  .filter((url) => url.includes("/issues/new?"));
assert.equal(issueUrls.length, 2, "expected issue actions on Help and App support");
for (const url of issueUrls) assert.equal(url, SUPPORT_ISSUE_URL);

const supportStart = html.indexOf('<section class="screen" id="screen-support"');
const supportBlock = html.slice(supportStart, html.indexOf('id="screen-help"', supportStart));
const issuePosition = supportBlock.indexOf('class="primary support-issue-action"');
const statusPosition = supportBlock.indexOf('id="support-status-title"');
assert.ok(issuePosition > 0 && issuePosition < statusPosition, "issue action must be above the support table");

const helpStart = html.indexOf('id="screen-help"');
const quickStart = html.indexOf('class="card help-card help-quick"', helpStart);
const helpCallout = html.indexOf('class="card help-card help-support-callout"', helpStart);
assert.ok(helpCallout > helpStart && helpCallout < quickStart, "Help support callout must precede quick start");

const stateSource = read("ui/web/js/state.js");
assert.match(stateSource, /export const SCREENS = \[[^\]]*"support"/);
const bootSource = read("ui/web/js/boot.js");
assert.match(bootSource, /from "\.\/screens\/support\.js"/);
assert.match(bootSource, /renderSupport\(\);/);
const eventsSource = read("ui/web/js/events.js");
assert.match(eventsSource, /\$\("helpOpenSupportBtn"\)/);

console.log(`PASS: ${SUPPORT_ROWS.length} app rows match docs/ADOBE_APP_BUILD_SUPPORT.md`);
console.log("PASS: README supported Adobe app versions table matches the support docs");
console.log(`PASS: issue URL is prefilled and present at the top of Help and App support`);
console.log("RESULT: PASS");
