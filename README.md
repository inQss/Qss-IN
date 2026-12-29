# Qss:in — The Stillwater Court (v0.6)

An original 3D action-game prototype rendered in colored ASCII. The goal is
deliberate combat with the flowing, precise movement of a dancer.

**Engine:** Godot 4.8 Standard · GL Compatibility · no external assets or plugins.

## Play the first court

1. Open `project.godot` in Godot 4.8 and let it import the assets.
2. Run the main scene with **F5**. The map and character are built when the game starts.
3. Explore both cloisters and the raised northern sanctuary. Attune the three
   glowing resonances with **F** (gamepad Y), open the eastern gate and return
   to the arrival marker. The timer stops on completion.
4. Activate the sanctuary marker with F to establish a respawn point.
5. The three practice targets in the arena react to a cut. Press R to restart
   the run; session best time is retained until you close the game.

## Controls

| Action | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Move | WASD | Left stick |
| Camera | Mouse | Right stick |
| Sprint | Shift | Left shoulder |
| Jump | Space | South face button (A / Cross) |
| Quickstep | Q + direction | East face button (B / Circle) + direction |
| Backstep | Q without direction | East face button without direction |
| Pirouette glide | E | Right shoulder |
| Training cut | Left mouse button | West face button (X / Square) |
| Interact | F | North face button (Y / Triangle) |
| Reset run | R | Start |
| Compare source 3D / ASCII | F1 | — |
| ASCII cell presets | F2 | — |
| Toggle HUD | H | — |
| Release mouse | Esc (click to recapture) | — |

The gameplay buttons are configured in the project InputMap; physical gamepad
testing is still pending. On macOS, function keys may require Fn.

## What's in this milestone

- A hand-designed, interconnected layout: arrival courtyard, central practice
  ring, western and eastern cloisters, northern sanctuary, rising ramp, and
  an unlockable shortcut.
- An articulated procedural character with a mask, mantle, armor, blade and
  independent visual facing. Gait, leaning, sway, leap poses and pirouette
  are generated from movement, not played as external animations.
- Responsive collision-based walking/sprinting, jump, backstep, quickstep,
  steerable glide, short action buffer, and stamina.
- A provisional cut and reactive practice targets; no enemy AI, damage,
  hit-point system, invulnerability frames, inventory, or finished combat yet.
- Collision-aware orbit camera using a SpringArm3D.
- The proven PNG glyph atlas and GL Compatibility screen-capture pipeline;
  improved five-tap cell sampling, adjustable grid presets, raw-3D comparison.
- A non-ASCII HUD with a minimap, stamina, run timer, objectives and prompts.

## Verification

Run the automated checks from the repository root:

```sh
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 --script res://tests/court_smoke.gd
```

The smoke test checks the actual physics scene, inputs, actions, ramp and
both cloisters, closed/open gate collision, checkpoint, practice hit,
and timed-run reset. It does not replace a graphical playtest.

Development baseline v0.5 was verified by the project owner in Godot on macOS.
The v0.6 package was tested using Godot 4.8 headless. GPU-rendered appearance,
physical gamepad feel, performance on Apple Silicon, and HTML5 export still
require hands-on verification.

See [map and implementation notes](docs/court-v0.6.md) and
[renderer notes](docs/renderer.md).
