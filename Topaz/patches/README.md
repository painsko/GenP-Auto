# Topaz patch packs

Put one folder per product and version here:

```text
Topaz\patches\<product-id>\<version or folder name>\
  pack.ini
  payload\...
```

`product-id` is an id from `Topaz\catalog.ini`; the shipped catalogue
currently defines only `video-ai`. Add a matching `[Product.*]` entry before
shipping a pack for another Topaz product. `<version>` must match the version
reported by the Topaz installer; a pack that lists `Version=Any` in its
`[Pack]` section applies to every installed version.

`pack.ini` format and available path tokens are documented in
`Topaz\examples\video-ai\pack.ini`. The engine:

1. detects installed Topaz products from the Windows uninstall registry and
   the `Topaz Labs LLC` install folders;
2. picks the pack whose `Version` matches the installed product;
3. backs up every existing target under `Topaz\backups\<product>\<timestamp>`;
4. copies each `Source` to its expanded `Target` (or applies a fixed byte
   patch) and verifies the SHA-256 after writing;
5. records the applied files in `Topaz\topaz_state.ini`, so **Restore** can
   put the originals back.

Two action types are accepted by the engine:

- `Type=copy` copies `From` (relative to the pack folder) to `To`.
- `Type=bytes` patches an existing target at an exact offset. It requires
  `ExpectSha256` (the complete original file hash), `Mode=offset`, `Offset`,
  `Find` (hex bytes that must be present at that offset) and `Replace` (hex
  bytes of the same length). The engine refuses to touch a file whose hash or
  bytes do not match.

Set `Optional=1` on a `bytes` action to skip it when the target file is absent
(for example a plugin copy that was not installed). A present file with a
different hash is still an error. A pack that needs more than a fixed byte
patch has to ship the already-patched file in `payload\` and point a `copy`
action at the target; the manifest never executes commands.
