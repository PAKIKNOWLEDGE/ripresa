# Building a playable directory

**English** | [中文](BUILD.zh.md)

The repository holds source only. Everything the build needs from outside is
described in `tools/runtime.json` and fetched by `tools/fetch-runtime.py`, so a
checkout on another machine needs no hand-edited paths.

## What the runtime is

A flat Windows x64 directory that ends up as `<play dir>\bin\win64`:

| Source | Files | Why |
|---|---|---|
| `runtime-love12` release asset of this repository (6.4 MB) | `love.exe`, `lovec.exe`, `love.dll`, `lua51.dll`, `SDL3.dll`, `OpenAL32.dll`, MSVC runtime, license files | LÖVE 12 nightly with the Vulkan backend. zlib/SDL3 licensed, so it is published as a pinned asset instead of from a CI artifact that expires. |
| upstream `gucci-mania` release `build.zip` (123.7 MB) | `bass*.dll`, `av*.dll`, `sqlite3.dll`, `libiconv-2.dll`, `minacalc.dll`, `video.dll`, … | The game's proprietary native libraries. Taken from the upstream release rather than redistributed here. |

Both URLs and the sha256 of every extracted file live in `tools/runtime.json`.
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

## Changing the runtime

Bump `version` in `tools/runtime.json`, list the new files with size and sha256
(`python tools/fetch-runtime.py --import <dir>` validates a candidate), refresh
the `sources` entries if the archives change, and publish any new asset under a
new release tag. Builds on every machine then move to the new runtime by hash,
with no edited paths.
