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
