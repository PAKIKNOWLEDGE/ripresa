# Upstream provenance

Evidence for what this repository is built from. Hashes are SHA-256 of the
release artifacts, not of the repacks produced by `tools/`.

Brand: Ripresa — the GitHub repository was renamed from gucci-mania; baseline tag and commits are unchanged.

## Release artifacts (baseline)

| Artifact | Size | SHA-256 |
|---|---|---|
| `0.3-alpha3` release `build.zip` | 123,687,525 | `ad7088aceea72d4b17445b728163b1f78caaa4777fdde7cb167914b9fe850e5b` |
| `build/game.love` | 16,933,779 | `ca0dc2038051b9e27c5735465bd7db2722b94a0edfbacee0f03725f916cba2be` |
| `build/userdata/pkg/osuUI.zip` | 30,671,355 | `ac266a1d9548ffdaba1e765ff488033786d6a6ca5d858bf7dbb3f0a44275f8bc` |

`engine/` is `game.love` extracted (1335 files; the zip lists 1520 entries
including directories). `packages/osu_ui/` is `osuUI.zip` extracted (480 files;
the zip carries 512 entries including directories, under the `osu_ui-main/`
prefix). The vendored tree drops that prefix; `PackageLoader:lookupRootDir` accepts `pkg.json` at the mount root or one
directory below, so `osu_ui/pkg.json` inside the repacked zip resolves.

## Repositories

| Repo | Ref | Commit |
|---|---|---|
| `Nimue-lua/gucci-mania` (product, launcher, updater, build script) | tag `0.3-alpha3` | `d8b4473de974049fb59124df0756352c8ef1d729` — "Update updater" |
| `Nimue-lua/soundsphere` (engine) | declared in `engine/version.lua` | `4f5d3e92228fc14b8206921178e84607de2c0011` — "Basic difftable sync, server migrations", Tue Jun 24 21:54:45 2025 +0500 |
| `semyon422/rizu` | upstream of soundsphere | `Nimue-lua/soundsphere` is a GitHub fork of it (verified via API: `isFork: true`) |
| `Nimue-lua/MinaCalc-soundsphere` | vendored into `packages/optional/MinaCalc` | `5603f7f` — "Use jit.os instead of love.system.getOS()" |
| `Nimue-lua/PlayerProfile-soundsphere` | vendored into `packages/optional/PlayerProfile` | `e9b1f72` — "calculate accuracy in getModeStats" |
| `Nimue-lua/ManipFactorEtterna-soundsphere` | vendored into `packages/optional/ManipFactor` | `92beae8` — "forgor the the" |
| `Nimue-lua/osu_ui` | UI package, MIT, © 2024 Thetan | release `osuUI.zip` contents |

Plugin sources are vendored without their `.git` directories; the commits above
are the recorded origins.

## Why the public tag cannot rebuild the release

The release `game.love` is not reproducible from the public tag:

| File | Release | Public tag `d8b4473` |
|---|---|---|
| `main.lua` (game entry) | 4888 bytes | `love/main.lua`, 2090 bytes |

`build/conf.lua` also mounts `game.love` as a file data blob and re-enters
`love.init()`, i.e. the shipped runner is a patched LÖVE overlay
(`legacy/love/`), not a plain `love .` run. Compounding this, `engine/` contains
files absent from the public tree (`sea/`, `preload/`, `love_run.lua`,
`compute_app.lua`, `test_resty.lua`, `native/`, `3rd-deps/`).

Consequence: `engine/` is authoritative. Do not "rebuild" it from
`Nimue-lua/soundsphere` master, and do not merge engine upstream blindly —
diff against the `engine` remote first, then cherry-pick.

## Not in this repository

`reference/` (raw release archives and extracted trees), the research clones of
`soundsphere`, `gucci-mania`, `osu_ui`, and `plugins/` live outside the repo and
are evidence only. `dist/` is gitignored.
