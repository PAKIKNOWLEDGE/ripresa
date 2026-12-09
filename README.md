# Ripresa

Yet another VSRG Client. Unofficial continuation of
[`Nimue-lua/gucci-mania`](https://github.com/Nimue-lua/gucci-mania), renamed to
Ripresa. Upstream is unmaintained; this repository vendors the exact source of
the last release (`0.3-alpha3`) and moves it forward.

- **Not affiliated with osu! / ppy Pty Ltd.** "osu!" is their trademark; nothing
  here is official or endorsed.
- **No Un4seen affiliation.** BASS / BASS_FX are proprietary (see `THIRD_PARTY.md`).
- GPL-3.0 (`LICENSE`). Shipping a modified build requires shipping the source.

---

# English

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

The two pinned sources are the LÖVE 12 Windows runtime published as a release
asset of this repository (zlib/SDL3 licensed) and the upstream `gucci-mania`
release `build.zip`, which carries the game's proprietary native libraries
(BASS, FFmpeg). Neither lives in git and no absolute path appears in any script.
Full reference: `docs/BUILD.md`.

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
| `docs/` | `BUILD.md`, `UPSTREAM.md`, `DEBUG.md`, `FRAME-TIME-EXPERIMENTS.md` |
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

---

# 中文

## 这个分支改了什么

下面每一条都在维护者的机器上实测过（144 Hz 笔记本屏、RTX 4060、Windows 10
22H2），并已提交到本仓库。

| 方面 | 上游 `0.3-alpha3` | Ripresa |
|---|---|---|
| 运行时 | LÖVE 11.5、OpenGL、SDL2 | **LÖVE 12、Vulkan、SDL3** |
| 仓库形态 | release 转储 + 启动器工具链 | **纯源码仓库**；可玩目录在仓库外组装，谱面/成绩/皮肤永远不会弄脏 git |
| 帧调度 | 画完就提交，任其被合成器丢弃 | **对齐 vblank 的提交节奏**（数据见下） |
| 全屏 | 桌面无边框，合成器抖动 | **独占全屏**（SDL3 + Vulkan）——不发生显示模式切换，alt-tab 依旧秒切 |
| 音频延迟 | 30 ms 设备缓冲 | **20 ms** |
| 输入法 | 候选窗从不显示 | **原生候选窗**（`SDL_IME_SHOW_UI`，文本输入矩形跟随焦点框） |
| 搜索 | type-to-search 是死的 | **可用**，且过滤结果为空时不再让选曲树崩溃 |
| 切换窗口 | 丢掉 vsync/msaa/resizable 等 flag | **整表保留** |
| 启动器 | 依赖当前目录的转发器，失败信息打到看不见的控制台 | **`Ripresa.exe`**，按自身目录定位，失败弹窗，`--console` 看日志 |
| 谱面缓存 | 把解不了的文件也建索引 | **直接丢弃** |
| 1024 时序断言 | 常开 | **改为 marker 文件按需开启** |
| 在线代码 | 更新器、Discord RPC、遥测、bancho 风格界面 | **全部移除**，客户端不联网 |
| 诊断能力 | 无 | **帧时序探针 + 判读工具 + 慢更新归因**（留在源码里，见下） |

## 帧调度的数字

上游的帧循环是"画完就交"，144 Hz 屏幕上塞不进的帧由合成器丢弃。修复前在
Vulkan 路径实测：帧成对产出（约 12.9 ms 然后约 1 ms），两帧之和恰好等于两个
显示周期——单次会话出现 2891 对，游玩期间 25.6% 的帧在 3 ms 内返回。

修复后（vblank 对齐节奏 + 高精度可等待定时器 + 与 fps 限帧器不重复睡眠），
一次 93 秒的会话：

| 指标 | 数值 |
|---|---|
| dt 中位 | **6.96 ms**（144 Hz） |
| dt p95 / p99 | **7.46 / 7.56 ms** |
| 超过 12 ms 的帧 | 0.103% |
| 超过 20 ms 的帧 | 0.087% |
| 12.9/1 ms 挤压帧对 | **0** |

稳态已经完全落在显示刷新率上，离散度不到 1 ms。

已知未结项（已搁置）：每局会出现几次 0.1–2 秒的停顿，其耗时落在所有已计时区段
之外，而且是间歇性的（存在完全没有停顿的局）。能归因的样本都指向 osu_ui 的界面
更新。探针与实验记录都留在仓库里，恢复排查时不需要重建环境。

## 构建与运行

仓库只放源码，运行时也不进仓库。`tools/runtime.json` 用「文件大小 + sha256」钉住
运行时的每个文件，并声明它来自哪两个公开压缩包；`tools\build-play.bat` 先解析、
逐文件校验，通过后才组装可玩目录。

```bat
tools\build-play.bat
```

- 可玩目录：`%RIPERSA_PLAY%`，默认 `<repo>\..\ripresa-play`
- 运行时：`%RIPERSA_RUNTIME%`，否则用缓存
  `%LOCALAPPDATA%\Ripresa\runtime\<manifest 版本>`（`%RIPERSA_CACHE%` 可改位置）
- 首次使用会自动下载并校验：`python tools\fetch-runtime.py`
  （另有 `--verify DIR`、`--import DIR`、`--offline`、`--print-dir`）

两个固定来源：本仓库以发布资产形式提供的 LÖVE 12 Windows 运行时（zlib/SDL3 授权），
以及上游 `gucci-mania` release 的 `build.zip`（含 BASS、FFmpeg 等专有原生库）。
两者都不进 git，任何脚本里都没有本机绝对路径。完整说明见 `docs/BUILD.md`。

构建会先删除 `bin` 与旧压缩包，旧 DLL 不会残留；`<play dir>\userdata\`（谱面、
成绩、设置、皮肤）只在首次从 `userdata-template/` 生成，之后永不触碰。用
`<play dir>\Ripresa.exe` 启动，加 `--console` 看日志。

## 诊断（源码自带，默认关闭）

探针代码随游戏一起发布，但你不主动打开它就完全不工作：

1. 在可玩目录放一个名为 `frametime` 的空文件。
2. 正常游玩。游戏会写两个文件：
   - `frametime.log`——每帧一行：`t dt sleep_us event_ms update_ms draw_ms gc_kb`
   - `slowupdate.log`——某个模型单帧更新 ≥ 20 ms 时才写，并点出模型名
     （`app`、`joystick`、`cache`、`background`、`chartPreview`、`ui`、`notification`）
3. 用自带工具判读：

   ```bat
   python tools\judge-frametime.py <play dir>\frametime.log
   ```

   它按 `AGENTS.md` 的验收规则输出 PASS/FAIL。
4. 删掉 marker 即回到零开销。

所有实验记录（含失败的尝试）在 `docs/FRAME-TIME-EXPERIMENTS.md`，marker 说明在
`docs/DEBUG.md`。

## 未来计划

以下都还没有设计，只是记录意向，不是排期。

- **StepMania `.ssc`** — 已有解码器（`chartbase/stepmania/SscChartDecoder.lua`），但它走的是 SM
  那套转换路径；SSC 特有的 timing（warp、stop、变速段）需要逐项验证，选曲树也要能正确呈现。
- **osu!direct** — 已随整个网络栈一起移除。要恢复它，先得回答「离线优先的客户端允许什么样的在线
  功能」，目前没有设计。
- **进谱加载与间歇性停顿** — 稳态帧率已贴着刷新率；剩下 0.1–2 秒的停顿已搁置，测量记录在
  `docs/FRAME-TIME-EXPERIMENTS.md`。
- **跨显示器的 DPI 缩放** — 窗口尺寸假设只有一个缩放系数；多显示器不同缩放的场景还没处理。
- **剩余品牌资产** — 菜单美术与图标仍是旧名；代码标识符有意不动。
- **跟进上游** — 引擎上游已停更，但 `Nimue-lua/soundsphere` 与 `semyon422/rizu` 里仍适用的修复
  值得定期回看。

## 目录结构

| 路径 | 内容 |
|---|---|
| `engine/` | 游戏源码（`game.love` 内容）。**唯一构建源。** |
| `packages/osu_ui/` | osu! 风格 UI 包（MIT，© Thetan） |
| `packages/optional/` | 可选插件：MinaCalc、PlayerProfile、ManipFactor |
| `tools/` | `build-play.bat`、`judge-frametime.py` |
| `docs/` | `BUILD.md`、`UPSTREAM.md`、`DEBUG.md`、`FRAME-TIME-EXPERIMENTS.md` |
| `THIRD_PARTY.md` | 授权：GPL/MIT/OFL/CC、BASS、分发义务 |
| `AGENTS.md` | 本仓库的自动化代理规则 |
| `legacy/` | 冻结的上游启动器/构建工具链，不参与构建 |
| `userdata-template/` | 新可玩目录的默认用户数据 |

## 来源（简版）

- 基线：release `0.3-alpha3`，`game.love` 内容 → `engine/`。
- 引擎提交 `4f5d3e92228fc14b8206921178e84607de2c0011`（见 `engine/version.lua`；
  `Nimue-lua/soundsphere`，本身是 `semyon422/rizu` 的 fork）。
- 产品 tag `0.3-alpha3` → `d8b4473de974049fb59124df0756352c8ef1d729`。
- 公开 tag 无法重建 release（release 的 `main.lua` 为 4888 字节，tag 里是 2090
  字节），所以才内置 release 源码。
- 完整哈希见 `docs/UPSTREAM.md`。

## 授权摘要

| 组件 | 授权 |
|---|---|
| `engine/`（soundsphere、gucci、aqua、ncdk、chartbase、libchart、resources、skins） | GPL-3.0 |
| `packages/osu_ui/` | MIT |
| `packages/optional/MinaCalc`、`PlayerProfile` | MIT |
| `packages/optional/ManipFactor` | 无授权文件；仅在得到上游许可时按 GPL-3.0 兼容处理 |
| 字体 | OFL |
| `osu_ui` 音频 | CC BY 4.0 / CC0 / **CC BY-NC 4.0** |
| BASS、BASS_FX、BASS Opus | 专有（Un4seen） |

上游发布的即是「非商业分发」许可。商业分发必须替换 BASS 与 CC BY-NC 音频——
详见 `THIRD_PARTY.md`。
