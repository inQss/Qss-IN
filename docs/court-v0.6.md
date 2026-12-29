# The Stillwater Court — v0.6 design and implementation

The court is a self-contained practice space built around the character's
flow, not a reconstruction of another game's world or a final story location.

## Layout

```
                         NORTH
       +-----------------------------------+
       |       raised sanctuary (3)        |
       |                ^ ramp             |
       | west       arch / north       east|
       | cloister        |          cloister
       |    (1) --- practice ring --- (2)   |
       |       \    three targets    /     |
       |        \                   /      |
       |       main portal      locked gate|
       |               arrival             |
       +-----------------------------------+
                         SOUTH
```

Both side routes can be explored via gaps in the inner courtyard walls. The
east gate requires three collected resonances. Once open, it reconnects the
east cloister directly to the arrival area. Return to the gold arrival marker
to stop the timer. Activation of the northern sanctuary is optional and
updates the falling/respawn checkpoint.

The principal floor is 40 x 48 world units, with collidable exterior walls,
inner walls, pillars, benches, and a collision-based ramp to the north dais.
Resonances, floor inlays, lanterns and training targets are intentionally
non-blocking. Decorative elements and the rig are made of original primitive
meshes. The world is generated at runtime: the editor's viewport does not show
the full built court before running F5.

## Architecture

- `scenes/main.tscn`: fixed scene structure, lighting, camera, character
  collision, ASCII overlay, HUD.
- `scripts/court.gd`: world geometry and collision, resonances, shortcut,
  checkpoint, and reactive training dummies.
- `scripts/player.gd`: state-based movement, inputs, stamina, action timing,
  steering, interaction and strike signals. Physics controls movement;
  rendered anatomy never moves the collision capsule.
- `scripts/dancer_rig.gd`: articulated primitive geometry, procedural gait,
  body lean, turn sway, jumps, and attack poses.
- `scripts/court_run.gd`: timer, run reset, respawn, interactions.
- `scripts/court_hud.gd`, `scripts/court_minimap.gd`: overlay drawn above
  the ASCII layer; the schematic follows the actual court layout.
- `scripts/ascii_effect.gd`, `shaders/ascii_screen.gdshader`: screen capture,
  bitmap glyph sampling and adjustable grid.
- `tests/court_smoke.gd`: deterministic headless checks.

## Movement tuning (provisional)

Walk 4.5 m/s, sprint 8 m/s, quickstep 12 m/s for 0.18 s, glide starts at
15 m/s for 0.32 s and slows as it ends. Backstep consumes less stamina and
preserves facing through its recovery when there is no directional input.
Glide permits limited steering and visually spins a full turn; the camera
and capsule do not spin. A 0.23-second action buffer allows a late input
during recovery to execute when ready. Costs: Q 12 (backstep 10),
E 22, cut 14, sprint 9/sec. Regeneration is 30/sec after a short delay.

These are initial parameters, not finalized balance. The segmented rig is
not a skinned character model, and the cut is a training-only short-range
cone query rather than a full combat hitbox. The timer is local to the
session; no leaderboard or persistent save is included.

## Manual acceptance checklist

- Run F5 on macOS M1. Check ASCII image, source image (F1), and all three cell
  presets (F2), including resized window. Inspect debugger for shader errors.
- Test keyboard and an actual controller. Confirm input response, camera near
  walls, no collision clipping, jump and landing, backstep facing, glide
  chaining and the silhouette in both render modes.
- Explore both cloisters and the ramp, collect 3 resonances, activate
  sanctuary, open the gate, return to arrival. Test reset and practice hits.
- Evaluate the feel of the choreography: responsiveness, spin speed,
  camera distance, energy usage, and readability in the ASCII renderer.
- Measure performance on Apple Silicon. Verify browser export separately
  before publishing a web demo.

The automated headless check does not render real GPU frames. A graphical
playtest is specifically required before promoting this branch to a stable
release.
