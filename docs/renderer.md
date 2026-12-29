# ASCII Renderer — v0.6

The renderer converts the live 3D viewport into a character grid while
leaving the 3D scene, collision, camera and game logic independent.
The known-good v0.4 version is preserved on
`fix/ascii-screen-capture-diagnostics-v0.4`.

## Pipeline

- GL Compatibility / full-viewport ColorRect under AsciiEffect CanvasLayer.
- Explicit BackBufferCopy before the screen texture is sampled.
- Ten glyphs from the existing 160 x 20 bitmap `assets/glyph_atlas.png`.
  The old SVG is retained as historical source, not used at runtime.
- Five samples within each cell reduce aliasing; luminance selects the glyph,
  while color shading keeps geometry and lights legible.
- HUD is rendered in a separate higher layer and is not converted into ASCII.

## Tuning

| Property | Default |
| --- | ---: |
| Cell width | 8 |
| Cell height | 12 |
| Colorize | true |
| Contrast | 1.05 |
| Brightness | 0.07 |
| Saturation | 1.05 |

F1 switches between the raw source and ASCII view. F2 cycles 8 x 12,
12 x 18, and 6 x 10 glyph cells. The presets change visual granularity, not
guaranteed GPU performance. H toggles the independent HUD.
A dark threshold suppresses glyphs for nearly black source pixels.

## Verification

The previous renderer was manually validated on the owner's Mac in v0.4.
The new shader retains the same capture and glyph texture architecture, but
the current v0.6 variation has only been checked in headless mode. Shader
compilation on a real GL driver, lighting appearance, ASCII readability and
GPU performance need a local graphical run. In case of visual trouble, F1
allows comparison with the source scene if the shader compiles; the editor's
AsciiEffect visibility can also be disabled to isolate the effect.
