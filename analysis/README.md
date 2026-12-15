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

Only the source snapshots and the embedded config are tracked:

| File | Size | Notes |
|---|---:|---|
| `script.au3` | 568,428 | Full recovered script, 12,003 lines, 381 `Func` definitions |
| `GenP-core.au3` | 418,377 | GenP code only (from `AutoItSetOption("GUICloseOnESC", 0)` onward, 8,612 lines); UDF library code stripped |
| `config.ini` | 32,634 | Embedded config; SHA-256 `623AAF03...A482A` matches the hotfix release asset |

The extracted embedded resources (`main.exe`, `mitmdump.exe`,
`ccx-start-10.8.1.zip`, `upx.exe`, `wintrust.dll`, helper scripts) are no
longer tracked here. The canonical copies used for builds live in
`work/GenP-v4.2.2-UI/resources/` and as `upx.exe`/`wintrust.dll` next to the
engine source. Running `extract_genp.py` recreates them locally under the
git-ignored `analysis/autoit/` folder.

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
