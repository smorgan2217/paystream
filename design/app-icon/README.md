# PayStream app icon

Chosen by Seth on 18 Dec 2026: **F2b, area chart on PayStream blue**. The canvas with every option and the final board is [PayStream app icon options](https://claude.ai/artifact/Y1TvAatE6NABCawnqWngYs) (board "F2b in every iOS style").

The balance so far is drawn as straight segments with the area under them filled, ending on a green dot where the projection lands. Straight segments, not a smooth curve: the curve read as a worm.

These files are art only. They are not in the app yet (`App/Assets.xcassets/AppIcon.appiconset` is still empty); a later build adds them.

## Files

| File | What it is |
| --- | --- |
| `flat/AppIcon-default.png` | 1024 px, square, unmasked: the Default icon |
| `flat/AppIcon-dark.png` | 1024 px: the Dark icon (slate field, lifted slightly so the edge shows on black) |
| `flat/AppIcon-tinted.png` | 1024 px: grayscale on black, for iOS to tint |
| `flat/*.svg` | The same three, as vectors |
| `layers/1-area.svg`, `2-line.svg`, `3-dot.svg` | Foreground layers for Icon Composer, back to front, on a transparent 1024 canvas |

## Colors

| Part | Default | Dark |
| --- | --- | --- |
| Background (top to bottom gradient) | `#2183E6` to `#0A52AD` | `#2A3746` to `#18212B` |
| Area | `#FFFFFF` at 28% | `#8CCBFF` at 35% |
| Line, 64 px, round ends and joins | `#FFFFFF` | `#EEF3F7` |
| Dot, radius 74 | `#62D394` | `#62D394` |

The blue matches the app's accent; the green is the palette's dark-theme "money in" green.

## Two ways to put it in the app

1. **Simplest:** drop the three PNGs into `AppIcon.appiconset` as the Any, Dark and Tinted images. iOS splits the art into layers and adds the glass effect itself.
2. **Best glass effect:** in Icon Composer (comes with Xcode 26), set the background to the gradient above, import the three layer SVGs in order, set the area layer's opacity to 28%, add the Dark colors from the table, and save `AppIcon.icon` into `App/`. iOS then draws Clear and Tinted from the real layers.
