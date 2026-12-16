"""Regression check: the classic Log tab loads the Tauri UI's combined log.

Build the no-admin test EXE first with ``python analysis\\make_clitest.py`` and
``analysis\\build_compile.ps1 -SourceDir work\\GenP-clitest ...``. The test
starts that EXE with ``-tab log -uilog <file>`` and reads the real Log edit
control. It needs a visible desktop session.
"""
from __future__ import annotations

import ctypes
import subprocess
import sys
import time
from ctypes import wintypes
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXE = ROOT / "work" / "GenP-clitest" / "GenP-clitest.exe"
LOG = ROOT / "work" / "issue3-ui-full-log.txt"
MARKER = "SKIPPED: C:\\Program Files\\Adobe\\AfterEffects\\AfterFXLib.dll - test skip reason"
LOG.write_text(
    "===== Scan / patch log =====\n"
    f"{MARKER}\n"
    "RESULT: Patch finished; no files were changed and 3 file(s) still need patching.\n",
    encoding="utf-8",
)

user32 = ctypes.windll.user32
user32.SendMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
user32.SendMessageW.restype = ctypes.c_ssize_t
user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
user32.GetClassNameW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
user32.GetWindowTextW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]

EnumProc = ctypes.WINFUNCTYPE(ctypes.c_bool, wintypes.HWND, wintypes.LPARAM)
WM_GETTEXT = 0x000D
WM_GETTEXTLENGTH = 0x000E


def text(hwnd: int) -> str:
    length = user32.SendMessageW(hwnd, WM_GETTEXTLENGTH, 0, 0)
    buf = ctypes.create_unicode_buffer(length + 2)
    user32.SendMessageW(hwnd, WM_GETTEXT, length + 1, ctypes.addressof(buf))
    return buf.value


def class_name(hwnd: int) -> str:
    buf = ctypes.create_unicode_buffer(128)
    user32.GetClassNameW(hwnd, buf, len(buf))
    return buf.value


def children(hwnd: int) -> list[int]:
    found: list[int] = []

    def callback(h, _):
        found.append(h)
        return True

    user32.EnumChildWindows(hwnd, EnumProc(callback), 0)
    return found


def windows_for_pid(pid: int) -> list[int]:
    found: list[int] = []

    def callback(h, _):
        window_pid = wintypes.DWORD()
        user32.GetWindowThreadProcessId(h, ctypes.byref(window_pid))
        if window_pid.value == pid and user32.IsWindowVisible(h):
            found.append(h)
        return True

    user32.EnumWindows(EnumProc(callback), 0)
    return found


proc = subprocess.Popen([str(EXE), "-tab", "log", "-uilog", str(LOG), "-nosplash"], cwd=str(EXE.parent))
try:
    deadline = time.time() + 20
    window = None
    while time.time() < deadline and proc.poll() is None:
        matches = [h for h in windows_for_pid(proc.pid) if children(h)]
        if matches:
            window = matches[0]
            break
        time.sleep(0.2)
    if window is None:
        raise SystemExit(f"FAIL: no classic window appeared (exit={proc.poll()})")
    found = False
    all_texts = []
    deadline = time.time() + 10
    while time.time() < deadline and not found:
        for child in children(window):
            if class_name(child).lower() != "edit":
                continue
            value = text(child)
            all_texts.append(value)
            if MARKER in value and "Activity Log" in value:
                found = True
                break
        if not found:
            time.sleep(0.2)
    if not found:
        print("Edit texts seen:", [value[:200] for value in all_texts])
        raise SystemExit("FAIL: external log marker not shown in the classic Log tab")
    print("PASS: classic Log tab displayed the supplied full log")
finally:
    subprocess.run(["taskkill", "/F", "/T", "/PID", str(proc.pid)], capture_output=True)
