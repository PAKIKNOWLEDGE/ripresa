# AGENTS

Repository conventions for automated agents working in this checkout.

1. Read `HANDOFF.md` first; `docs/UPSTREAM.md` explains provenance, `THIRD_PARTY.md`
   licensing.
2. `engine/` is the only build source (`game.love` contents). `legacy/` is frozen
   history — never copy `legacy/love/` over `engine/`.
3. `dist/` is gitignored runtime. Rebuild with `tools\repack-game.bat` and
   `tools\repack-osu-ui.bat`; both scripts delete the target archive first.
4. `main` is the pristine 0.3-alpha3 baseline (tag `baseline-0.3-alpha3`).
   Feature work goes on `offline` (or a branch off it). Never rebase `main`.
5. Do not launch the game (`run.bat`, `dist\bin\win64\lovec.exe`) without
   explicit permission from the owner.
6. Keep the client offline: no network calls, no telemetry, no updater. If a
   change needs data, make it local-only.
7. Verify Lua edits with a parser plus a `require` audit; there is no unit-test
   runner wired into this build. `unzip -t` the repacked archives when the
   engine/UI tree changes.
