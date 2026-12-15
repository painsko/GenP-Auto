/* GenP-Auto UI - invoke wrapper (Tauri IPC or demo backend). */

import { demoInvoke } from "./demo.js";
import { tauriCore, tauriInternals, DEMO } from "./state.js";


export function invoke(cmd, args) {
  if (DEMO) return demoInvoke(cmd, args);
  if (tauriCore && typeof tauriCore.invoke === "function") return tauriCore.invoke(cmd, args);
  return tauriInternals.invoke(cmd, args);
}
