# Third-party components and licenses

Read before redistributing. The tree mixes GPL-3.0 code, an MIT package,
Creative Commons assets, OFL fonts, and a **proprietary audio engine**.

## Code in this repository

| Path | License | Copyright / origin |
|---|---|---|
| `engine/` — `sphere/`, `aqua/`, `ncdk/`, `chartbase/`, `libchart/`, `resources/`, skins, `gucci.lua` and the rest | **GPL-3.0** | soundsphere © Nimue-lua, fork of rizu © semyon422; gucci layer © Nimue-lua |
| `packages/osu_ui/` | **MIT** | © 2024 Thetan — see `packages/osu_ui/LICENSE` |
| `packages/optional/MinaCalc/` | **MIT** | © 2024 Thetan — see its `LICENSE` |
| `packages/optional/PlayerProfile/` | **MIT** | © 2024 Thetan — see its `LICENSE` |
| `packages/optional/ManipFactor/` | **none shipped** | © Nimue-lua; no `LICENSE` file upstream. Absent an explicit grant, default copyright applies: do not relicense, and treat redistribution as GPL-3.0-of-the-project only while it stays a plugin of this GPL work |
| `legacy/` | GPL-3.0 | upstream launcher and packaging toolchain, kept for history |

The root `LICENSE` is GPL-3.0, byte-identical to `Nimue-lua/gucci-mania/LICENSE`
(MD5 `02c0c672045615afc0f0753ef82a6843`).

## Fonts

| Asset | License |
|---|---|
| `engine/resources/fonts/NotoSansCJK-Regular.ttc`, `NotoSansMono-Regular.ttf` | OFL 1.1 — `engine/resources/fonts/LICENSE_OFL.txt` |
| `packages/osu_ui/osu_ui/assets/ui_font/FontAwesome/` | OFL (icons) + MIT (code), FontAwesome 4 — `.../FontAwesome/LICENSE` |
| `packages/osu_ui/osu_ui/assets/ui_font/Quicksand/` | OFL 1.1 — `.../Quicksand/OFL.txt` |
| `packages/osu_ui/osu_ui/assets/ui_font/SpaceMono/` | OFL 1.1 — `.../SpaceMono/OFL.txt` |
| `packages/osu_ui/osu_ui/assets/ui_font/NotoSansJP/` | OFL 1.1 (Noto Sans JP); the licence text lives once at `engine/resources/fonts/LICENSE_OFL.txt` |
| `packages/osu_ui/osu_ui/assets/ui_font/Aller/` | Dalton Maag Free Licence — `.../Aller/Aller Font License.txt`. **Inherited caveat:** that licence permits redistribution only as the original zip, while the package ships the unpacked `.ttf` files exactly as upstream `osu_ui` does. Nothing was added or modified here; replacing Aller with an OFL face is tracked in the README roadmap. |
| `packages/osu_ui/osu_ui/assets/CREDITS.txt` menu-tab icons | OFL, `menu-{X]-tab.png` |

## Audio and image assets in `osu_ui` (CC)

`packages/osu_ui/osu_ui/assets/CREDITS.txt` is authoritative; the full list is
reproduced there. Highlights:

| Asset | License | Source |
|---|---|---|
| `menu-{X}-click.mp3` | **CC BY-NC 4.0** | freesound.org/people/ascap/sounds/242446 |
| `menuback.mp3` | **CC BY-NC 4.0** | freesound.org/people/Mellau/sounds/506052 |
| `welcome_piano.mp3` | CC BY 4.0 | freesound.org/people/eardeer/sounds/385281 |
| `click-short.mp3` | CC BY 4.0 | freesound.org/people/Department64/sounds/548291 |
| `select-expand.mp3` | CC BY 4.0 | freesound.org/people/Porphyr/sounds/191678 |
| `check-on.mp3`, `check-off.mp3` | CC0 1.0 | freesound.org/people/mariannadeoliveira/sounds/738829 |
| `menuhit.mp3` | CC0 1.0 | freesound.org/people/sgossner/sounds/375363 |
| `sliderbar.mp3` | CC0 1.0 | freesound.org/people/LudwigMueller/sounds/548508 |
| `menu-background.jpg` | Unsplash license | unsplash.com (see CREDITS.txt) |

**CC BY-NC 4.0 forbids commercial use.** Any commercial build must replace
`menu-{X}-click.mp3` and `menuback.mp3` (both are edited derivatives; the edits
carry the same NC restriction). CC BY 4.0 assets require attribution to the
original author with an indication of changes; keep `CREDITS.txt` intact.

## Proprietary: BASS

`dist/bin/win64/` ships `bass.dll` (**BASS 2.4**, © 1999-2018 Un4seen
Developments Ltd.), `bass_fx.dll` (**BASS_FX 2.4.12.1**, © 2002-2018 JOBnik!
[Arthur Aminov]), `bassopus.dll`, and their `bass.txt` / `bass_fx.txt` notices.
The engine calls them directly (`engine/aqua/bass/*`, `engine/aqua/audio/bass/*`).

- Free for **non-commercial** use under the Un4seen license terms in
  `bass.txt`; **commercial use requires a paid Un4seen license**.
- **GPL-3.0 compatibility is unresolved.** BASS is proprietary and cannot be
  treated as a GPL system library; a GPL-3.0 work linked to it is a combined
  work whose redistribution is legally murky. This is the project's biggest
  licensing hazard, inherited from upstream.
- Practical consequences:
  - Non-commercial fork: keep BASS, ship the BASS notices, ship full GPL-3.0
    source, and state that BASS is not GPL.
  - Commercial fork: replace BASS (e.g. OpenAL/MPG123 path, or an official
    Un4seen commercial license) **and** the CC BY-NC audio, or do not ship.

## Bundled runtime (from `dist/bin/win64/`)

`dist/bin/win64/license.txt` (72 KB) carries the upstream notices:

| Component | License |
|---|---|
| LÖVE (`love.dll`, `love.exe`, `lovec.exe`) | zlib, © 2006-2023 LÖVE Development Team |
| ENet | MIT/Expat, © 2002-2016 Lee Salzman |
| FreeType | FreeType License, © 2006-2017 David Turner, Robert Wilhelm, Werner Lemberg |
| GLAD | MIT/Expat, © 2013 David Herberth, modified by Sasha Szpakowski |
| SDL2, OpenAL Soft, libcurl, SQLite, mpg123, zlib, 7-Zip, OpenSSL, libfftw3, discord-rpc, MSVC runtime | per `license.txt` (zlib / MIT / Apache-2.0 / LGPL / GPL mixes — read the file) |
| FFmpeg modules (`avcodec-61`, `avformat-61`, `avfilter-10`, `avutil-59`, `swscale-8`, `swresample-5`, `postproc-58`, `video.dll`) | depends on build flags; **unverified**. Confirm GPL vs LGPL before any redistribution |

`dist/` is gitignored; these binaries ship only in assembled builds, so their
notices must be included in the artifact you distribute.

## Trademarks

"osu!" and the osu! logo are trademarks of ppy Pty Ltd. This project is an
unofficial continuation of gucci!mania, renamed to Ripresa, and mimics osu! UI conventions; do not
claim affiliation, endorsement, or official status.

## Distribution obligations

### Non-commercial distribution (default)

1. Ship the complete corresponding source for the GPL-3.0 parts (this repo,
   including `engine/` and any local modifications).
2. Keep `LICENSE` (GPL-3.0), `packages/osu_ui/LICENSE` (MIT), the OFL font
   licenses, `osu_ui/assets/CREDITS.txt`, `bass.txt`, `bass_fx.txt`, and
   `dist/bin/win64/license.txt`.
3. State that BASS/BASS_FX are proprietary Un4seen components, non-commercial
   only without a commercial license.
4. State that `menu-{X}-click.mp3` and `menuback.mp3` are CC BY-NC 4.0.
5. Do not imply osu!/Un4seen endorsement.

### Commercial distribution

Blocked until all of the following are done:

1. Replace BASS/BASS_FX/BASS Opus with a permissively licensed audio path, or
   obtain an Un4seen commercial license (the GPL conflict then remains).
2. Replace every CC BY-NC asset: `menu-{X}-click.mp3`, `menuback.mp3`.
3. Re-verify the FFmpeg build flags and every DLL in `dist/bin/win64/license.txt`.
4. Resolve `packages/optional/ManipFactor` (no upstream license file).
5. Keep all GPL-3.0 corresponding-source obligations.
