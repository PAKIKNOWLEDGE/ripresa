# Ripresa

Yet another VSRG Client. Unofficial continuation of
[`Nimue-lua/gucci-mania`](https://github.com/Nimue-lua/gucci-mania), renamed to Ripresa.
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
| `tools/` | `build-play.bat` — assembles the playable directory |
| `docs/UPSTREAM.md` | Provenance, release hashes, reproduction gap |
| `docs/DEBUG.md` | Runtime debug marker files and diagnostic invocations |
| `THIRD_PARTY.md` | Licensing: GPL/MIT/OFL/CC, BASS, distribution obligations |
| `AGENTS.md` | Rules for automated agents in this checkout |
| `legacy/` | Frozen upstream launcher / build toolchain and launcher art. Not used by the build. |
| `userdata-template/` | Default user data copied into a fresh play directory |

## Build & run

The repository is **source only**. The playable game is assembled into a
separate directory outside the repo, so runtime data (charts, scores, skins)
can never dirty git:

```bat
tools\build-play.bat
```

Defaults (override with env vars `RIPERSA_PLAY` / `RIPERSA_RUNTIME` or a
positional argument):

- play dir: `<repo>\..\ripresa-play`
- runtime: `<repo>\..\gucci-src\reference\0.3-alpha3\extracted\build` (the
  upstream release build, which provides `bin/` and `conf.lua`; it cannot be
  regenerated from this repository)

The script refreshes the code artifacts (`game.love`, `userdata\pkg\osuUI.zip`,
`Ripresa.exe`, `bin\`, `conf.lua`). Archives are deleted before repacking so
stale entries cannot survive. `<play dir>\userdata\` — the player's charts,
scores, settings and skins — is created from `userdata-template/` on the first
build only and is never touched afterwards.

Start the game with `<play dir>\Ripresa.exe`; add `--console` for a console
window with logs. Chart imports, scores and skins live in
`<play dir>\userdata\` — never inside the repository.

Do **not** copy `legacy/love/` over `engine/`: that overlay produces the
upstream release layout, not the vendored source tree.

## Offline build (branch `offline`)

This branch removes every network path from the client. Nothing dials out at
startup or during play.

- **Transport block:** `engine/aqua/http.lua` refuses all requests
  (`return nil, "network disabled (offline build)"`). Callers already treat a
  nil result as failure, so any missed path fails closed.
- **Removed subsystems:** updater (`gucci_updater.lua`, `sphere/update/`),
  Discord RPC, online client/websocket (`sphere/online/`, `sea/difftables/`
  sync, `sea/app/remotes/ClientRemote*`), account login/session, online
  leaderboards, score submission, multiplayer/lobby/chat, osu!direct
  (`sphere/persistence/OsudirectModel.lua`, `libchart/libchart/osudirect.lua`).
- **Removed config:** `ConfigModel/online.lua`, `ConfigModel/urls.lua`,
  `settings.miscellaneous.autoUpdate` / `discordPresence`.
- **UI:** the multiplayer menu button, osu!direct buttons, chat overlay,
  online options tab, sign-in group, online leaderboard panel and the
  "Online Ranking"/online-user overlays are gone from both `engine/ui`
  (Default UI) and `packages/osu_ui`.
- **Unchanged:** local chart import, local scores and replays, osu! skin
  mounting from a local osu! install, local pack/`pkg` loading, MIDI.

The GPL-3.0 `sea/` server-side stack is still vendored (it is inert in the
client); it is not part of the game loop.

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
