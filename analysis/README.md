# GenP-v4.2.1.exe – Decompilation Notes

## Identity

| Field | Value |
|---|---|
| File | `GenP-v4.2.1.exe` |
| Size | 71,641,168 bytes |
| SHA-256 | `0B7F8D926CEF640AEA5C0D28EB89D5F64C334EBB1C19B70ABC4D1E74B04E7C4C` |
| Architecture | PE32+ (x64), native AutoIt runtime |
| Compiler/packer | AutoIt 3, script encoding EA06 |
| Verification | SHA-256 matches the official `TheMythologist/GenP` **v4.2.1-hotfix** release asset |

The `.exe` is not a native C/C++ application. It is an AutoIt 3 script compiled
with the AutoIt runtime, with the script and embedded FileInstall payloads
compressed/encrypted inside the PE (the 70 MB RCDATA resource). Therefore the
useful "decompilation" is recovery of the original AutoIt source, not x64
pseudo-C.

## Method

`pip install autoit-ripper`, then `python analysis/extract_genp.py`
(AutoIt-Ripper EA06 extractor). The extracted script contains the AutoIt UDF
libraries that were inlined at compile time plus the GenP application code.

## Output (`analysis/autoit/`)

| File | Size | Notes |
|---|---:|---|
| `script.au3` | 568,428 | Full recovered script, 12,003 lines, 381 `Func` definitions |
| `GenP-core.au3` | 418,377 | GenP code only (from `AutoItSetOption("GUICloseOnESC", 0)` onward, 8,612 lines); UDF library code stripped |
| `config.ini` | 32,634 | Embedded config; SHA-256 `623AAF03…A482A` matches the hotfix release asset |
| `main.exe` | 18,401,223 | Embedded `resources\mitmproxy\main.exe` |
| `mitmdump.exe` | 27,514,794 | Embedded `resources\mitmproxy\mitmdump.exe` |
| `mitmproxy_genuine_fullguard.py` | 13,759 | Embedded MITM proxy add-on |
| `ccx-start-10.8.1.zip` | 23,414,588 | Embedded CCX start package |
| `upx.exe` | 599,040 | UPX used to unpack `RuntimeInstaller.dll` |
| `wintrust.dll` | 382,712 | Embedded DLL used by the Wintrust/DevOverride logic |
| `UpdateHostsFile.ps1` | 9,298 | Embedded hosts-file helper |
| `RemoveGudeLogs.ps1` | 2,849 | Embedded cleanup helper |

## Notes

- The local `config.ini` in the working directory was modified relative to the
  embedded/release one (its SHA-256 differs); the extracted `autoit/config.ini`
  is the untouched up-to-date GenP 4.2.1-hotfix config.
- `script.au3` is the full recovered script as produced by AutoIt-Ripper. It is
  not upstream repository formatting: identifiers are upper-cased and UDF code
  is inlined, but the GenP functions, logic, config parsing, patch definitions
  and strings are present.
- Ghidra/native disassembly was not needed and was not used; the PE entry point
  is only the AutoIt runtime stub.
