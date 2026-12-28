# ASCII Renderer — Technical Demo 0.2

## Goals

The renderer converts the live 3D viewport into a character grid while leaving
movement, collision, lighting, and gameplay in the normal 3D scene.

## Current implementation

- A full-screen ColorRect in a CanvasLayer samples the viewport using
  Godot's hint_screen_texture.
- The viewport is divided into cells (default: 12 × 18 pixels).
- One representative color is sampled per cell.
- Luminance selects one of ten glyphs in assets/glyph_atlas.svg.
- The sampled cell color is retained for colored ASCII output.
- Contrast, brightness, saturation, and monochrome/color modes are exposed
  through the AsciiEffect node.

## Tuning

Select AsciiEffect in scenes/main.tscn and adjust:

| Property | Default | Purpose |
| --- | ---: | --- |
| Cell Width | 12 | Horizontal glyph size in viewport pixels |
| Cell Height | 18 | Vertical glyph size in viewport pixels |
| Colorize | true | Use the sampled scene color |
| Contrast | 1.15 | Increase separation between dark and bright glyphs |
| Brightness | 0.06 | Raise or lower the luminance used for glyph selection |
| Saturation | 1.0 | Adjust the strength of scene colors |

## Known limitations

- The atlas is a simple ten-glyph SVG atlas; glyph shape and font fallback can
  vary between platforms.
- Sampling one color per cell loses small details by design.
- This change is an initial renderer tuning pass and still requires a local
  Godot 4.8 run on macOS before it should be considered verified.
- No depth-aware edge treatment or temporal effects are included yet.

## Verification checklist

1. Open the project in Godot 4.8.
2. Run the main scene with F5.
3. Confirm that the arena and player remain visible through the ASCII effect.
4. Toggle AsciiEffect.visible off to compare the raw 3D scene.
5. Check that the character grid is legible at 1280 × 720.
6. Adjust contrast and brightness in the Inspector if the scene is too dark.
