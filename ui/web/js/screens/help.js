/* GenP-Auto UI - Help screen (version line). */

import { $ } from "../ui.js";
import { state } from "../state.js";

export function renderHelp() {
  if (!state.boot) return;
  const helpVersion = $("helpVersion");
  if (helpVersion) {
    helpVersion.textContent = state.boot.config_version ? `GenP-Auto v${state.boot.config_version} · ` : "GenP-Auto · ";
  }
}
