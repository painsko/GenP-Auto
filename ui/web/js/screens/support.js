/* GenP-Auto UI - App support screen. */

import { $ } from "../ui.js";
import { t } from "../i18n/index.js";
import { SUPPORT_CHECKED, SUPPORT_ROWS } from "../support-data.js";

const STATUS_KEYS = Object.freeze({
  current: "help.supportStatusCurrent",
  limited: "help.supportStatusLimited",
  older: "help.supportStatusOlder",
  none: "help.supportStatusNone",
});

export function renderSupport() {
  const body = $("supportTableBody");
  if (!body) return;

  const rows = document.createDocumentFragment();
  for (const row of SUPPORT_ROWS) {
    const tableRow = document.createElement("tr");

    const appCell = document.createElement("th");
    appCell.scope = "row";
    appCell.textContent = row.app;
    tableRow.appendChild(appCell);

    const statusCell = document.createElement("td");
    const badge = document.createElement("span");
    badge.className = `support-badge support-badge--${row.status}`;
    badge.textContent = t(STATUS_KEYS[row.status]);
    statusCell.appendChild(badge);
    tableRow.appendChild(statusCell);

    const versionCell = document.createElement("td");
    versionCell.textContent = row.version;
    tableRow.appendChild(versionCell);

    rows.appendChild(tableRow);
  }
  body.replaceChildren(rows);

  const checked = $("supportChecked");
  if (checked) checked.textContent = t("help.supportChecked", { date: SUPPORT_CHECKED });
}
