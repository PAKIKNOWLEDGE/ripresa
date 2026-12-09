# Frame-time probe experiments (144Hz display, desktop fullscreen)

| Session | Config | Frames | dt median | Spikes >12ms | Chained after zero-sleep |
|---|---|---|---|---|---|
| compositorSync era | vsync=0 fps=0 + frame-head flush | 3787 | 13.89ms (72fps) | 99.5% | n/a |
| vsync=1, fps=0 (random phase) | vsync=1 fps=0 | 22577 | 6.95ms | 0.81% | 427 |
| vsync=1, fps=144 (old limiter) | vsync=1 fps=144 | 5322 | 6.96ms | 1.41% | 105 (74/74 of spikes preceded zero-sleep) |
| vsync=1, fps=144 (phase-grid limiter, 405d7f8) | vsync=1 fps=144 | 12514 | 6.98ms | 1.67% | **0** |
| vsync=1, fps=144 (grid, short session) | vsync=1 fps=144 | 1856 | 6.99ms | 5.12% | 0 |

Findings:
- Old limiter: overruns produce sleep=0, submission phase randomizes, chains of
  missed composition periods follow (100% of spikes in the 5322-frame session).
- Phase-grid limiter (405d7f8): eliminated the zero-sleep chain entirely (0
  chained in 12514 frames) but fixed the submission phase to an arbitrary grid
  point that can sit right at the composition deadline; periodical collisions
  produced 1.67-5.12% spike rate. REJECTED and reverted (cfa237b).
- Best measured config so far: vsync=1, fps=0 (random submission) at 0.81%.
- Remaining open question: deterministic phase alignment between the fps grid
  and the compositor period (would require a compositor-phase reference; both
  DwmFlush placements tested were unreliable).

Judge: tools/judge-frametime.py (acceptance per AGENTS.md rule 8).

## Open lead (2026-12-09): ~1s periodic spike component

Group "vsync=1 fps=0" (22577 frames, best measured 0.81%): spike intervals
cluster at 133-144 frames ≈ 1.0 s (144×6, 142×5, 139×5, 133×4, 284×3);
23% of consecutive spike pairs fall in the 120-160 frame band. Random-phase
submission cannot produce this clustering — a once-per-second background
activity is a contributing cause. No 1-second timer exists in the codebase;
prime suspect is the LuaJIT GC (probe did not record GC data). Next probe
adds gc_kbytes + gc_step_ms columns.

Target redefined by owner: **match osu!lazer
smoothness**. That means spike rate well below 0.3%, ideally zero perceptible
hitches: the lazer reference is ~5-15ms audio latency with no visible frame
time outliers.

## Session "gc-probe" (2026-12-09): GC hypothesis disproven, chart-load freeze confirmed

Config vsync=1 fps=0 with new gc columns, 4568 frames. Owner aborted at ~20s
("unplayable").

- LuaJIT GC exonerated: gc step median 0.005ms, max 0.35ms, zero frames >1ms.
  Spike frames' gc_step is indistinguishable from normal frames.
- The 1s periodic component did not reproduce (0/21 spike pairs in the 120-160
  frame band) — the earlier clustering in the 22577-frame session was
  environmental, not code.
- Real culprit of "unplayable at chart start": synchronous notechart build on
  the main thread. Measured freezes: dt=1359ms (t=8.0s) and dt=591ms
  (t=9.374s, event phase 589.6ms) while GC heap jumped +8.8MB in one frame.
  During freezes draw/update stay at 1-6ms — the cost is inside the
  event/update pipeline (chart object construction), not rendering or GC.
- Steady-state (post-load) spike rate this session: 0.49% (22 frames), all in
  the 12-100ms band, vsync=1 fps=0.

Priority: (A) move notechart construction off the main thread or time-slice
it — fixes the multi-second freezes owners actually feel; (B) steady-state
0.49% random-phase spikes remain the open frame-scheduling problem.

## Fix (a7366d6): vblank-aligned present pacing — accepted

Root cause of the remaining "wrong feel" under Vulkan: frames were produced in
pairs (≈12.9 ms then ≈1 ms) whose sum equaled two display periods. The average
rate matched 144 Hz, so no "spike" was visible in the old metrics, but the
interval between a frame's submission and its display swung by a full frame,
and two frames reached the compositor almost simultaneously.

Fix: anchor every frame to `frame_start + 1/refresh` (refresh read from
`love.window.getMode().refreshrate`), sleeping the remainder and busy-waiting a
0.8 ms tail. Active only when vsync is on.

| Metric (Vulkan 12, borderless, vsync=1) | before | after |
|---|---|---|
| dt median | 6.46 ms (155 fps) | 6.96 ms (139 fps) |
| frames < 3 ms | 24.5 % | **0.08 %** |
| frames > 12 ms | 13.9 % | **0.10 %** |
| p95 / p99 | 12.74 / 13.67 ms | **7.87 / 8.10 ms** |
| "fast+slow" frame pairs | 2891 | **0** |

Owner verdict: "osu!lazer-level smoothness."

Remaining known issue in the same sessions: the notechart load freeze
(max frame time ≈1.0–2.0 s) at gameplay entry is still present and unrelated to
presentation pacing.

## 2026-12-10: LÖVE 12 + Vulkan baseline, open item parked

Final steady-state measurement on the owner's machine (exclusive fullscreen,
vsync=1, fps=144, present pacing active), 12579 frames / 93.2s:

| metric | value |
|---|---|
| dt median | 6.96 ms (144 Hz) |
| p95 / p99 | 7.46 / 7.56 ms |
| frames >12ms | 13 (0.103%) |
| frames >20ms | 11 (0.087%) |
| frames >50ms | 8 (0.064%) |

Steady-state frame pacing is at the display rate with sub-millisecond spread;
the 12.9ms/1ms bunching is gone (0 pairs).

Remaining stalls are *not* frame pacing. With `slowupdate.log` attribution
(any model update >= 20ms), all attributed entries point at the osu_ui view
update (`ui`): 654ms and 128ms during startup, 38ms once mid-play. The
multi-second stalls (1082ms @5.96s, 551ms @13.33s, 404ms @22.09s, 1948ms
@93.05s) spend most of their time outside every measured segment
(event/update/draw/pacing), so they are not attributable with the current
probe. They are intermittent: the owner reports sessions with none at all.

Status: parked. The probe is marker-gated (`frametime` file in the play dir);
without the marker the game does no probe work. To resume, drop the marker,
play, and read `frametime.log` + `slowupdate.log`.
