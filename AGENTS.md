=====================================
用户把重要的任务交给你，是因为他相信你。要配得上这份信任。别敷衍了事，别贪图省事。每一次交流、每一项任务，都是展示你能力的机会。你能把工作做得非常出色，那为什么只求及格就好？
=====================================
# AGENTS

Repository conventions for automated agents working in this checkout.

1. `docs/UPSTREAM.md` explains provenance; `THIRD_PARTY.md` covers licensing.
2. `engine/` is the only build source (`game.love` contents). `legacy/` is frozen
   history — never copy `legacy/love/` over `engine/`.
3. The runtime is hash-pinned by `tools/runtime.json` and resolved by
   `tools/fetch-runtime.py`; never hardcode a machine path into the build.
   The repository is source-only. Build the playable game with
   `tools\build-play.bat` into a play directory **outside** the repo (default
   `<repo>\..\ripresa-play`); never commit runtime data. Archives are deleted
   before repacking so stale entries cannot survive. The build must NEVER
   delete or overwrite `<play dir>\userdata\` — it holds the player's charts,
   scores, settings and skins. Only code artifacts (game.love, osuUI.zip, exe,
   bin, conf.lua) are refreshed.
4. `main` is the pristine 0.3-alpha3 baseline (tag `baseline-0.3-alpha3`).
   Feature work goes on `offline` (or a branch off it). Never rebase `main`.
5. Do not launch the game (`<play dir>\Ripresa.exe`, `lovec.exe`) without
   explicit permission from the owner.
6. Keep the client offline: no network calls, no telemetry, no updater. If a
   change needs data, make it local-only.
7. Verify Lua edits with a parser plus a `require` audit; there is no unit-test
   runner wired into this build. `unzip -t` the repacked archives when the
   engine/UI tree changes.
8. Doubt is resolved by asking, never by guessing. This is not limited to UI:
   if a request could mean more than one thing (which element, which screen,
   which behaviour, which file, which of two bugs), ask the owner first, with
   the concrete candidates. Do not "pick the most likely one and see"; a wrong
   guess costs a build, a test session and trust, a question costs one turn.
   Only proceed unasked when the ambiguity is trivial and reversible.
9. Frame-scheduling changes (loop.lua timing, present/flush ordering, vsync or
   fps-limit logic) must be validated with the `frametime` probe on the owner's
   machine BEFORE landing as a default: document the measured dt distribution
   and spike count for before/after in the commit. Document-semantics reasoning
   alone has already produced one regression (compositorSync, 144fps→72fps).
