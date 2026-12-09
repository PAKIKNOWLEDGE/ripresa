# Debug switches

Runtime diagnostics are enabled by empty marker files, so a normal build stays
clean. Paths are relative to the play directory's write dir
(`<play dir>\userdata\`, the game's own userdata folder).

| Marker file | Scope | Effect |
|---|---|---|
| `userdata\check1024` | gameplay input | Re-enables `LogicEngine.check1024`: errors when an input event's timestamp is earlier than the current chart time, and asserts the 1024 Hz time grid. Off by default; pressing keys during the prepare phase trips it. |
| `reqprof` | startup | Enables `reqprof.ProfileDecorator()` (per-require profiling). |
| `frametime` | startup | Writes `frametime.log` next to `Ripresa.exe`: one line per frame (`frame t dt sleep_us event_ms update_ms draw_ms`). Use it to diagnose stutter: the `dt` column shows the jitter period, `sleep_us` shows whether the limiter or the compositor dominates. |
| `typecheck` | startup | Enables strict typecheck decorators (`TypeDecorator`, `ClassDecorator`). |

Create an empty file to enable, delete it to disable; both are read at startup,
so restart the game after changing them. Marker files are runtime state inside
the play directory — never commit them.

Command-line diagnostics:

| Invocation | Effect |
|---|---|
| `bin\win64\lovec.exe . test` | Runs the in-engine test suite (`arg[2] == "test"`), optional pattern in `arg[3]`/`arg[4]`. |
| `Ripresa.exe --console` | Normal run with a console attached (stdout/stderr visible). |

To reproduce the timing assertion on purpose: create `userdata\check1024` in
the play directory, start a chart, and press a key during the prepare countdown.
