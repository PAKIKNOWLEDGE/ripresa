# Debug switches

Runtime diagnostics are enabled by empty marker files, so a normal build stays
clean. Paths are relative to the runtime directory (`dist/`, the write dir).

| Marker file | Scope | Effect |
|---|---|---|
| `dist/userdata/check1024` | gameplay input | Re-enables `LogicEngine.check1024`: errors when an input event's timestamp is earlier than the current chart time, and asserts the 1024 Hz time grid. Off by default; pressing keys during the prepare phase trips it. |
| `dist/reqprof` | startup | Enables `reqprof.ProfileDecorator()` (per-require profiling). |
| `dist/typecheck` | startup | Enables strict typecheck decorators (`TypeDecorator`, `ClassDecorator`). |

Create an empty file to enable, delete it to disable; both are read at startup,
so restart the game after changing them. `dist/` is gitignored — never commit
the marker files.

Command-line diagnostics:

| Invocation | Effect |
|---|---|
| `bin\win64\lovec.exe . test` | Runs the in-engine test suite (`arg[2] == "test"`), optional pattern in `arg[3]`/`arg[4]`. |
| `run-console.bat` | Normal run with a console attached (stdout/stderr visible). |

To reproduce the timing assertion on purpose: create `dist\userdata\check1024`,
start a chart, and press a key during the prepare countdown.
