# gucci!mania — maintained fork

Unofficial continuation of [`Nimue-lua/gucci-mania`](https://github.com/Nimue-lua/gucci-mania).
Upstream is unmaintained. This repository vendors the exact source of the last
release (`0.3-alpha3`) so it can be built and modified again.

- **Not affiliated with osu! / ppy Pty Ltd.** "osu!" is their trademark; nothing
  here is official or endorsed.
- **No Un4seen affiliation.** BASS / BASS_FX are proprietary (see `THIRD_PARTY.md`).
- The project is GPL-3.0 (`LICENSE`). Shipping a modified build requires shipping
  the corresponding source.

## Layout

| Path | Contents |
|---|---|
| `engine/` | Exact release `game.love` source. **The only build source.** |
| `packages/osu_ui/` | osu!-style UI package (MIT, © Thetan) |
| `packages/optional/` | Optional plugins: MinaCalc, PlayerProfile, ManipFactor |
| `tools/` | `repack-game.bat`, `repack-osu-ui.bat` |
| `docs/` | `UPSTREAM.md` (provenance, hashes), `THIRD_PARTY.md` (licensing) |
| `legacy/` | Frozen upstream launcher / build toolchain. Not used by the build. |
| `dist/` | Runtime directory (gitignored, assembled from the release build) |
| `assets/`, `userdata/` | Launcher assets and default user data |

## Build & run

`dist/` is the runtime directory. It is not committed. Recreate it from the
release archive (see `docs/UPSTREAM.md`) so `bin/`, `conf.lua`,
`gucci!mania.exe`, `game-win64.bat` and `userdata/` exist, then:

```bat
tools\repack-game.bat
tools\repack-osu-ui.bat
run.bat
```

`repack-game.bat` zips `engine/` into `dist\game.love`; it deletes the previous
archive first so stale entries cannot survive. `run.bat` calls
`dist\game-win64.bat`, which launches `bin\win64\lovec.exe` in `dist\`;
`dist\conf.lua` mounts `game.love` at the virtual root.

Do **not** copy `legacy/love/` over `engine/`: that overlay produces the
upstream release layout, not the vendored source tree.

## Provenance (short)

- Baseline: release `0.3-alpha3`, `game.love` contents → `engine/`.
- Engine commit: `4f5d3e92228fc14b8206921178e84607de2c0011` (declared in
  `engine/version.lua`, present in `Nimue-lua/soundsphere`; that repo is a fork
  of `semyon422/rizu`).
- Product repo tag `0.3-alpha3` → `d8b4473de974049fb59124df0756352c8ef1d729`.
- The public tag cannot rebuild the release: release `main.lua` is 4888 bytes,
  the tag's `love/main.lua` is 2090 bytes. Hence the vendored release source.

Full hashes and the reproduction gap: `docs/UPSTREAM.md`.

## License summary

| Component | License |
|---|---|
| `engine/` (soundsphere, gucci, aqua, ncdk, chartbase, libchart, resources, skins) | GPL-3.0 |
| `packages/osu_ui/` | MIT |
| `packages/optional/MinaCalc`, `PlayerProfile` | MIT |
| `packages/optional/ManipFactor` | no license file; treat as GPL-3.0-compatible only if upstream permits |
| Fonts | OFL |
| `osu_ui` audio | CC BY 4.0 / CC0 / **CC BY-NC 4.0** |
| BASS, BASS_FX, BASS Opus | proprietary (Un4seen) |

Non-commercial redistribution is what upstream shipped. Commercial distribution
requires replacing BASS and the CC BY-NC audio — see `THIRD_PARTY.md`.
