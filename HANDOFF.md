# HANDOFF

State of this fork for whoever picks it up next (human or agent). Everything
here is cwd-independent: paths are absolute, scripts resolve themselves.

## Where things are

| What | Path |
|---|---|
| Repo (git) | `C:\DEV\develop\gucci-maintained` |
| Runtime dir (gitignored) | `C:\DEV\develop\gucci-maintained\dist` |
| Upstream evidence (outside repo) | `C:\DEV\develop\gucci-src\reference\0.3-alpha3` |
| Research clones (outside repo) | `C:\DEV\develop\gucci-src\{gucci-mania,soundsphere,osu_ui,plugins}` |
| Fork | `https://github.com/PAKIKNOWLEDGE/gucci-mania` |

Remotes: `origin` = fork, `upstream` = `Nimue-lua/gucci-mania`,
`engine` = `Nimue-lua/soundsphere`. GitHub needs a proxy on this machine:
`git -c http.proxy=http://127.0.0.1:7890 <cmd>` (already stored in
`.git/config` for this checkout).

## Branch model

| Branch | Commit | Meaning |
|---|---|---|
| `main` | `d0b30c9` + tag `baseline-0.3-alpha3` | Exact 0.3-alpha3 release source, no behavior change |
| `offline` | `993fbd4`, `3173e6a` | All network features and telemetry removed |

`main` is the reference point for diffing upstream behavior. `offline` is what
is actually played. Do not rebase one onto the other; keep `main` pristine.

## Build / run / pack

`dist/` is the runtime directory and is **not** committed. It was assembled from
the release build (`reference\0.3-alpha3\extracted\build`); recreate it the same
way if lost, then:

```bat
C:\DEV\develop\gucci-maintained\tools\repack-game.bat
C:\DEV\develop\gucci-maintained\tools\repack-osu-ui.bat
C:\DEV\develop\gucci-maintained\run.bat
```

- `engine/` is the only build source. `legacy/` is the frozen upstream
  launcher/toolchain; never copy `legacy/love/` over `engine/`.
- Repack scripts delete the target archive first (7z `a` would keep stale entries).
- `dist/game.love` and `dist/userdata/pkg/osuUI.zip` are regenerated; `dist/`
  is gitignored.

## What is verified, what is not

Verified statically (see commit messages and `docs/UPSTREAM.md`):

- `engine/` is byte-identical to the release `game.love` payload (1335 files at
  baseline time; 1293 after the offline cut).
- Repacked archives pass `unzip -t`; required entries (`main.lua`,
  `sphere/views/SequenceView.lua`, `osu_ui/pkg.json`) present.
- Every Lua file changed by the offline cut parses (`luaparser`); repo-wide
  `require` audit shows only pre-existing unresolved names in untouched files.
- Offline `aqua/http.lua` and the nickname editor are inside the shipped
  artifacts.

**Not verified:** any GUI behavior. Do not start `run.bat` / `lovec.exe`
without the owner's explicit go-ahead; the owner runs the game themselves.

Manual verification checklist:

1. `run.bat` → reaches main menu.
2. Console shows **no** `UPDATER:` line and **no** `connecting to websocket`.
3. Options → General → *Offline nickname* → Apply; name changes top-left and
   on the result screen; still there after restart (config writes on quit).
4. No multiplayer button, no osu!direct button, no online leaderboard tab/panel.
5. Play a chart; score is stored locally and appears in the local score list.

## Known gaps / decisions

- `sea/` server stack is still vendored (GPL-3.0) but unreachable from the
  client; `sea/multi` likewise. Deleting it is optional cleanup, not required
  for offline behavior.
- Default UI (`engine/ui`) never had a nickname editor and still renders the
  literal placeholder `username` for local scores. Only `osu_ui` has the
  nickname setting; `osu_ui` is the default `userInterface`.
- `packages/optional/ManipFactor` ships no license file upstream.
- BASS / BASS_FX / BASS Opus stay bundled: fine for the owner's non-commercial
  use, commercial distribution requires replacement or an Un4seen license.
  `menu-{X}-click.mp3` and `menuback.mp3` are CC BY-NC 4.0.
- Pre-existing dangling requires in untouched upstream files (e.g.
  `packages/osu_ui/osu_ui/ui/SkinPreview.lua` → `osu_ui.ui.HoverState`,
  `engine/compute_app.lua` → `web.socket.LuasocketServer`). Left as-is.

## Resuming work from a session started elsewhere

Run the session with the **repo root as cwd**; tools, `bash`, and relative paths
then agree with each other. The evidence tree sits at `..\gucci-src\reference`
from there, so it is reachable relatively — `--add-dir` is only needed if the
session cannot start in the repo.

`omp` has no plain `cd`, but two built-ins change the workspace without a
relaunch:

```text
/move C:\DEV\develop\gucci-maintained      # change the session cwd
/add-dir C:\DEV\develop\gucci-src          # attach the evidence dir as an extra root
/remove-dir C:\DEV\develop\gucci-src
```

`/move` rescans the workspace tree and re-discovers `AGENTS.md`/context from the
new directory. `/add-dir` only adds a tool-visible root: relative paths and
`bash` still start in the session cwd, but `read`/`write`/`grep`/`glob` accept
paths inside the added root, and that root's `AGENTS.md` is discovered too.

A relaunch works the same way:

```bat
omp --cwd C:\DEV\develop\gucci-maintained -c
```

Inspect state first:

```bat
git -C C:\DEV\develop\gucci-maintained status
git -C C:\DEV\develop\gucci-maintained log --oneline -3
git -C C:\DEV\develop\gucci-maintained diff --stat main..offline
```

Upstream engine changes: diff against the `engine` remote and cherry-pick;
never merge `Nimue-lua/soundsphere` master wholesale into `engine/`.
