# Topaz patch packs

Put one folder per product and version here:

```text
Topaz\patches\<product-id>\<version or folder name>\
  pack.ini
  payload\...
```

`product-id` is the id from `Topaz\catalog.ini` (`video-ai`, `photo-ai`,
`gigapixel-ai`). `<version>` must match the version reported by the Topaz
installer; a pack that lists `Version=Any` in its `[Pack]` section applies to
every installed version.

`pack.ini` format and available path tokens are documented in
`Topaz\examples\video-ai\pack.ini`. The engine:

1. detects installed Topaz products from the Windows uninstall registry and
   the `Topaz Labs LLC` install folders;
2. picks the pack whose `Version` matches the installed product;
3. backs up every existing target under `Topaz\backups\<product>\<timestamp>`;
4. copies each `Source` to its expanded `Target` and verifies the SHA-256;
5. records the applied files in `Topaz\topaz_state.ini`, so **Restore** can
   put the originals back.

Only file-copy actions are accepted by the engine. A pack that needs binary
patching has to ship the already-patched file in `payload\` and point an action
at the correct target; the manifest itself never executes commands.
