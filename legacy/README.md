# legacy/ — upstream launcher & build toolchain (frozen)

These files come from `Nimue-lua/gucci-mania` @ `d8b4473` and are kept for
history and attribution only. **They are not part of the build.**

| Path | What it was |
|---|---|
| `main.lua` | Linux-only packaging script (`-ds`, `-dps`, `-dpd`, `-love`, `-stable`) |
| `src/` | Support modules for that script: Branch, FileMeta, Packages, Soundsphere, files |
| `class.lua`, `env.lua`, `json.lua` | Runtime deps of the packaging script |
| `love/` | Patched LÖVE overlay used to produce release `game.love` |
| `updates/` | `stable` branch file manifest consumed by the updater |
| `launcher/` | C# launcher (`gucci_launcher.sln`) |

Why frozen: the upstream tag tree cannot reproduce release `0.3-alpha3`.
The release `game.love` was built from a patched LÖVE tree plus a local
`main.lua` overlay (4888 bytes) that never reached the public tag
(`love/main.lua` is 2090 bytes). The exact release source now lives in
`engine/`; see `../docs/UPSTREAM.md` for hashes and the reproduction gap.

Do not edit these files and do not wire them into the build.
