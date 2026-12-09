# Building a playable directory

**English** | [中文](BUILD.zh.md)

The repository holds source only. Everything the build needs from outside is
described in `tools/runtime.json` and fetched by `tools/fetch-runtime.py`, so a
checkout on another machine needs no hand-edited paths.

## What the runtime is

A flat Windows x64 directory that ends up as `<play dir>\bin\win64`:

| Source | Files | Why |
|---|---|---|
| this repository's `runtime-love12` release asset (65.9 MB) | `love.exe`, `lovec.exe`, `love.dll`, `lua51.dll`, `SDL3.dll`, `OpenAL32.dll`, MSVC runtime, `bass*.dll`, `av*.dll`, `sqlite3.dll`, `libiconv-2.dll`, `minacalc.dll`, `video.dll`, … | LÖVE 12 nightly (Vulkan) plus the game's native libraries. The third-party binaries are unmodified and redistributed for non-commercial use, exactly as upstream's release does; BASS's licence forbids reselling or sublicensing itself, not bundling the DLL with a non-commercial end-user product. |

The URL and the sha256 of every extracted file live in `tools/runtime.json`.
Nothing is stored in git, and no absolute path appears in any script.

## Commands

```bat
rem resolve (download once, verify every file), print the cache path
python tools\fetch-runtime.py

rem check an existing directory against the manifest
python tools\fetch-runtime.py --verify C:\path\to\runtime

rem seed the cache from a directory you already have (offline machines)
python tools\fetch-runtime.py --import C:\path\to\runtime

rem never download; only verify what is already cached
python tools\fetch-runtime.py --offline

rem where the cache expects the runtime
python tools\fetch-runtime.py --print-dir
```

The cache lives in `%LOCALAPPDATA%\Ripresa\runtime\<manifest version>`; set
`RIPERSA_CACHE` to relocate it. Downloads are written to
`<cache>\downloads` and are reused when their sha256 matches.

## Build

```bat
tools\build-play.bat [play-dir]
```

Resolution order for the runtime:

1. `%RIPERSA_RUNTIME%` (an explicit, already-verified flat directory)
2. the cache, after `fetch-runtime.py --ensure` has downloaded and verified it

The script refuses to assemble anything if a single file fails its hash, then:

- deletes `<play dir>\bin` and the packed archives (so stale DLLs cannot survive)
- copies the runtime, the launcher (`Ripresa.exe`) and repacks `game.love`
- rebuilds `userdata\pkg\osuUI.zip`
- never touches `<play dir>\userdata` once it exists

Play dir default: `%RIPERSA_PLAY%` or `<repo>\..\ripresa-play`.

## Provenance of the runtime asset

The release `runtime-love12` hosts two archives:

| Asset | Contents | Use |
|---|---|---|
| `ripresa-runtime-win64.zip` (65.9 MB) | LÖVE 12 + the game's native libraries | what `fetch-runtime.py` downloads |
| `love12-win64.zip` (6.4 MB) | the 13 LÖVE 12 files alone | rebuild or bump the runtime without touching the CI artifact again |

The LÖVE 12 binaries come from `love2d/love` commit
`7fb190f7767f4fd555620b261da3357ea7be104b` (Vulkan backend). GitHub Actions
artifacts expire after ~90 days; these two assets do not, and `runtime.json`
pins both by sha256.

## Portable release

```bat
tools\package-release.bat [out-zip]
```

Builds into a clean staging directory (`<repo>\..\ripresa-release`) and packs it
into `<repo>\..\ripresa-win64.zip` (default). The staging directory is deleted
and rebuilt every time, and the script refuses to run if it finds charts inside
it — a release never carries someone's player data. The archive contains the
runtime, `Ripresa.exe`, `game.love`, `userdata\pkg\osuUI.zip` and the userdata
template only.

## Changing the runtime

Bump `version` in `tools/runtime.json`, list the new files with size and sha256
(`python tools/fetch-runtime.py --import <dir>` validates a candidate), refresh
the `sources` entries if the archives change, and publish any new asset under a
new release tag. Builds on every machine then move to the new runtime by hash,
with no edited paths.
