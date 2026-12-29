# Qss:in — Project Status

## Current prototype branch: v0.6 — The Stillwater Court

- Godot 4.8 GL Compatibility, ASCII bitmap renderer with F1 raw-source toggle.
- v0.4 renderer and v0.5 movement controller are preserved on their branches.
- v0.6: first original connected location, articulated dancer silhouette,
  procedural movement poses, stamina, backstep, quickstep, steerable pirouette
  glide, first training cut, collision-aware camera and input bindings for
  keyboard/mouse plus gamepad.
- Three resonances, a sanctuary checkpoint, gated shortcut, minimap and
  session speedrun timer.
- Automated headless scene/physics/logic test included in tests/court_smoke.gd.

## Scope and limitations

The character and world are original runtime-built primitive prototypes.
The practice cut has no real damage or enemy AI; the renderer and motion
need a visual playtest and tuning on Apple Silicon. Physical controller use,
GPU performance and web export have not yet been verified.

## Next work

1. Complete local graphical and gameplay verification of the full v0.6 package.
2. Tune dancer motion, silhouette, ASCII readability, dash timing and stamina.
3. Design the first real enemy, lock-on, telegraphs, hurtboxes and combat loop.
4. Extend the interconnected world after the combat foundation is solid.
