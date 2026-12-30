# ASCII Renderer — v0.14 Penta Detail

The live 3D viewport is converted into colored ASCII without changing physics,
camera, collision or game logic. The proven explicit viewport BackBufferCopy and
GL Compatibility canvas shader are retained; the HUD is rendered above ASCII.

## Pipeline

- Colored underpainting preserves the live scene's local material hue and
  luminance without replacing every material with a teal tint.
- Layer 1: a five-tap structure grid selects glyphs from a density ramp.
  Stable punctuation variation and gaps reduce repetition in flat fields.
- Layer 2: an offset half-scale grid samples directional local changes.
  Directional glyphs occupy edges and negative space rather than duplicating
  the first layer's brightness ramp.
- Layer 3: an offset quarter-scale grid places sparse small glints near bright
  local contrast. It is intentionally subtle, not a full independent carpet.
- Layer 4: a separate offset 0.64-scale material grid compares local source
  pigment against nearby samples and the coarse sample. Positive and negative
  contrast creates bright flecks and dark texture glyphs, while local paper
  restores texture color and smooth fields receive lower glyph contrast.
- Layer 5: an offset, finer 0.38-scale grid samples genuine local gradients;
  orientation-specific ASCII strokes and local pigment correction restore thin
  silhouettes, seams and color boundaries without adding a full-screen carpet.
- The 24-tile 288 x 18 bitmap is original and generated reproducibly by
  `python3 tools/make_ascii_atlas.py`. Legacy atlases remain in the repository.
- No depth texture, multiple screen readbacks, Forward+ or compute shader.
  Apparent depth comes from multiscale contours and the actual 3D light/fog,
  occlusion and world geometry; this is not a depth-buffer reconstruction.

## Controls and inspector

| Property | Default |
| --- | ---: |
| Cell width / height | 10 / 16 |
| Layers | 5 |
| Detail strength | 0.82 |
| Accent strength | 0.72 |
| Texture strength | 0.86 |
| Micro contour strength | 0.90 |
| Flat noise reduction | 0.44 |
| Paper strength | 0.43 |
| Contrast | 1.13 |
| Brightness | 0.015 |
| Saturation | 1.48 |
| Colorize | true |

F1 toggles raw 3D / ASCII. F2 cycles 10×16, 14×20, 8×12. F3 cycles
5 → 4 → 3 → 2 → 1 → 5 ASCII layers. H hides the HUD. Inspector properties on
AsciiEffect allow adjusting the layered look. Raw mode bypasses the shader
effect when it compiles; if a platform shows black, disable the AsciiEffect
CanvasLayer in the editor to isolate it.

## Verification

Headless Godot validation covers configuration, layer cycling, HUD separation,
atlas dimensions, palette transitions, scenery and gameplay regression.
The shader's equivalent standalone GLES3 fragment also compiled and rendered
on Mesa llvmpipe with an abstract five-color chart; each color's dominant
channel survived all five modes, each layer produced distinct pixels, smooth
field contrast was reduced in five-layer mode, and raw capture was unchanged. This is not a Godot window screenshot or Apple M1 performance test.
Actual Godot rendering and visual art direction from gameplay still need
manual testing on the target Mac.

Layer 4/5 adds eight source taps per fragment at maximum (19 versus 11 in
three-layer mode), plus glyph lookups. Actual Mac FPS is not measured;
compare F3 modes and use the lower layer count if needed. Lower layer modes
retain the previous compositing algorithm, though v0.14 source masonry
includes the new distance-filtered stone grain in all modes.
