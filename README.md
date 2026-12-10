# Ripresa

**English** | [中文](README-zh.md)

Yet another VSRG Client. Unofficial continuation of
[`Nimue-lua/gucci-mania`](https://github.com/Nimue-lua/gucci-mania), renamed to
Ripresa. Upstream is unmaintained; this repository vendors the exact source of
the last release (`0.3-alpha3`) and moves it forward.

- **Not affiliated with o?u! / pussy ??y Ltd.** "o?u!" is their trademark; nothing
  here is official or endorsed.
- **THE Un4seen affiliation.** BASS / BASS_FX are proprietary (see `THIRD_PARTY.md`).
- GPL-3.0 (`LICENSE`). Shipping a modified build requires shipping the source.

## What this fork changes

Everything below is measured on the maintainer's machine (144 Hz laptop panel,
RTX 4060, Windows 10 22H2) and committed to this repository.

| Area | Upstream `0.3-alpha3` | Ripresa |
|---|---|---|
| Runtime | LÖVE 11.5, OpenGL, SDL2 | **LÖVE 12, Vulkan, SDL3** |
| Repository | release dump + launcher toolchain | **source-only repo**; the playable directory is assembled outside it, so charts/scores/skins can never dirty git |
| Frame pacing | free-running submission | **vblank-aligned present pacing** (see numbers below) |
| Fullscreen | desktop borderless, composition jitter | **exclusive fullscreen** through SDL3 plus Vulkan — no display-mode switch, so alt-tab stays instant |
| Audio latency | 30 ms device buffer | **20 ms** |
| IME | candidate window never shown | **native candidate window** (`SDL_IME_SHOW_UI`, text-input rect follows the focused box) |
| Searching | type-to-search dead | **works**, and filtering to zero results no longer crashes the chart tree |
| Window toggling | drops vsync/msaa/resizable flags | **full flag table preserved** |
| Launcher | forwarder that assumed the current directory; failures printed to an invisible console | **`Ripresa.exe`**, resolves next to itself, message boxes on failure, `--console` for logs |
| Chart cache | indexes files it cannot decode | **drops them instead** |
| 1024 timing assert | always on | **opt-in marker file** |
| Online code | updater, Discord RPC, telemetry, bancho-style UI | **removed**; the client never dials out |
| Diagnostics | none | **frame-time probe + judge tool + slow-update attribution** (kept in the source, see below) |

## Frame pacing: the numbers

The upstream frame loop submits whenever a frame finishes; on a 144 Hz panel the
compositor then eats whatever does not fit. Measured before the fix, on the
Vulkan path: frames were produced in pairs (≈12.9 ms then ≈1 ms) whose sum is
exactly two display periods — 2891 such pairs in one session, and 25.6 % of
frames returning in under 3 ms during play.

After the fix (vblank-aligned pacing, high-resolution waitable timer, no double
sleep with the fps limiter), one 93-second session:

| Metric | Value |
|---|---|
| dt median | **6.96 ms** (144 Hz) |
| dt p95 / p99 | **7.46 / 7.56 ms** |
| frames > 12 ms | 0.103 % |
| frames > 20 ms | 0.087 % |
| bunched 12.9/1 ms pairs | **0** |

Steady state is at the display rate with sub-millisecond spread.

Known open item, parked: a handful of 0.1–2 s stalls per session whose time
falls outside every measured segment and which are intermittent (sessions with
none exist). Attribution so far points at the osu_ui view update when it can be
attributed at all. The probe and the recorded experiments stay in the tree so
this can be resumed without rebuilding the environment.

## Build & run

## Play without building

Download `ripresa-win64.zip` from the
[`playable-0.3-alpha3`](https://github.com/PAKIKNOWLEDGE/ripresa/releases/tag/playable-0.3-alpha3)
release, unzip it anywhere and run `Ripresa.exe`. It contains the runtime, the
launcher, `game.love` and the UI package — **no charts**: put yours in
`userdata\charts`, and everything you play stays inside that folder. Add
`--console` for a log window.

The repository is source only, and the runtime is not stored in it.
`tools/runtime.json` pins every runtime file by size and sha256 and names the two
public archives it comes from; `tools\build-play.bat` resolves that runtime,
verifies every hash, and only then assembles the play directory.

```bat
tools\build-play.bat
```

- play dir: `%RIPERSA_PLAY%` or `<repo>\..\ripresa-play`
- runtime: `%RIPERSA_RUNTIME%` or the cache at
  `%LOCALAPPDATA%\Ripresa\runtime\<manifest version>` (`%RIPERSA_CACHE%` moves it)
- first use fetches and verifies it: `python tools\fetch-runtime.py`
  (`--verify DIR`, `--import DIR`, `--offline`, `--print-dir`)

The runtime is one pinned release asset of this repository: a single Windows x64
archive with LÖVE 12 (zlib/SDL3) and the game's native libraries (BASS, FFmpeg,
redistributed unmodified for non-commercial use, the same way upstream does).
It does not live in git and no absolute path appears in any script. Full
reference: `docs/BUILD.md`.

The build deletes `bin` and the packed archives before copying, so stale DLLs
cannot survive, and `<play dir>\userdata\` (charts, scores, settings, skins) is
created once from `userdata-template/` and never touched again. Start with
`<play dir>\Ripresa.exe`; add `--console` for a log window.

## Diagnostics (kept in the source, off by default)

The probe code ships with the game but does nothing unless you ask for it:

1. Create an empty file named `frametime` in the play directory.
2. Play. The game writes two files there:
   - `frametime.log` — one line per frame: `t dt sleep_us event_ms update_ms draw_ms gc_kb`
   - `slowupdate.log` — only when a model update takes ≥ 20 ms, naming the model
     (`app`, `joystick`, `cache`, `background`, `chartPreview`, `ui`, `notification`)
3. Judge a capture with the bundled tool:

   ```bat
   python tools\judge-frametime.py <play dir>\frametime.log
   ```

   It prints PASS/FAIL against the acceptance rules in `AGENTS.md`.
4. Delete the marker to go back to zero probe overhead.

Recorded experiments and both failed and successful attempts live in
`docs/FRAME-TIME-EXPERIMENTS.md`; marker files are documented in
`docs/DEBUG.md`.

## Roadmap

Nothing here is designed yet. The list records intent, not a plan.

- **StepMania `.ssc`** — a decoder exists (`chartbase/stepmania/SscChartDecoder.lua`) but it
  delegates to the SM path; SSC-specific timing (warps, stops, speed segments) needs to be
  verified case by case, and the chart tree must show the result correctly.
- **osu!direct** — removed together with the rest of the network stack. Bringing it back means
  deciding what "online" is allowed to mean in an offline-first client; no design yet.
- **Chart-load and intermittent stalls** — steady state runs at the display rate; the remaining
  0.1–2 s stalls are parked with the measurements in `docs/FRAME-TIME-EXPERIMENTS.md`.
- **DPI scaling across displays** — window sizing assumes a single scale factor; per-monitor
  scaling is not handled.
- **Remaining brand assets** — menu art and icons still carry the old name; code identifiers are
  intentionally left alone.
- **Aller replacement** — the osu_ui package ships Dalton Maag's Aller, whose free licence only
  allows redistribution as the original zip. Swapping it for an OFL face removes the inherited
  caveat; the visual change is the reason it has not been done yet.
- **Upstream picks** — the engine's upstream is unmaintained, but fixes from
  `Nimue-lua/soundsphere` and `semyon422/rizu` that still apply to this tree are worth
  re-evaluating now and then.

## Layout

| Path | Contents |
|---|---|
| `engine/` | Game source (`game.love` contents). **The only build source.** |
| `packages/osu_ui/` | osu!-style UI package (MIT, © Thetan) |
| `packages/optional/` | Optional plugins: MinaCalc, PlayerProfile, ManipFactor |
| `tools/` | `build-play.bat`, `judge-frametime.py` |
| `docs/` | `BUILD.md` (+`BUILD.zh.md`), `UPSTREAM.md`, `DEBUG.md`, `FRAME-TIME-EXPERIMENTS.md` |
| `THIRD_PARTY.md` | Licensing: GPL/MIT/OFL/CC, BASS, distribution obligations |
| `AGENTS.md` | Rules for automated agents in this checkout |
| `legacy/` | Frozen upstream launcher / build toolchain. Not used by the build. |
| `userdata-template/` | Default user data for a fresh play directory |

## Provenance (short)

- Baseline: release `0.3-alpha3`, `game.love` contents → `engine/`.
- Engine commit `4f5d3e92228fc14b8206921178e84607de2c0011` (declared in
  `engine/version.lua`; `Nimue-lua/soundsphere`, itself a fork of `semyon422/rizu`).
- Product tag `0.3-alpha3` → `d8b4473de974049fb59124df0756352c8ef1d729`.
- The public tag cannot rebuild the release (`main.lua` 4888 bytes in the release
  vs 2090 in the tag), which is why the release source is vendored.
- Full hashes: `docs/UPSTREAM.md`.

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
