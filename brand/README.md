# Brand assets

Vector sources for the Ripresa visual identity, plus a one-command export into
the game's asset folders.

```
brand/
  mark.svg        # round badge: R! on the pink-purple gradient disc
  copyright.svg   # signature plate: wordmark + tagline + lineage
  options.svg     # Options hover banner
  welcome.svg     # welcome banner (currently unreferenced by the game)
  build.mjs       # renders every SVG to PNG / multi-size ICO
```

## Rebuild

```bat
cd brand
npm install        # @resvg/resvg-js (npm mirror is configured)
node build.mjs
```

`build.mjs` writes:

| Output | Purpose |
|---|---|
| `packages/osu_ui/osu_ui/assets/menu-gucci-logo@2x.png` (1080px) | main menu + song select logo |
| `packages/osu_ui/osu_ui/assets/menu-gucci-copyright@2x.png` (974px) | main menu signature |
| `packages/osu_ui/osu_ui/assets/menu-button-options-over-gucci@2x.png` (1166px) | Options hover banner |
| `packages/osu_ui/osu_ui/assets/gucci-welcome@2x.png` + `assets/gucci-welcome@2x.png` | welcome banner |
| `engine/resources/icon.png` (256px) | window icon |
| `engine/resources/icon.ico` (16…256px) | multi-size icon |

The file names keep the `gucci` prefix on purpose: the asset loader resolves
them by name, so the art can be swapped without touching any Lua.

## Fonts

Text is rendered with **Quicksand** (SIL Open Font License), the font the game
already ships in `packages/osu_ui/osu_ui/assets/ui_font/Quicksand`. No new font
is introduced and no new license obligation is created.

## Changing the identity

Edit the SVGs, run `node build.mjs`, and commit the regenerated PNGs together
with the SVG change. Colours used by the badge:

| Stop | Colour |
|---|---|
| 0 | `#f75cf5` |
| 0.5 | `#e050c0` |
| 1 | `#a83a86` |

The Options banner uses a darker ramp: `#f060a0 → #c0438a → #7d2b5f`.
