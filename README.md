# Qss:in — ASCII 3D Demo

**Project:** Qss:in  
**Genre direction:** 3D Soulslike  
**Visual direction:** colored, dense ASCII rendering  
**Engine:** Godot 4.8 (Apple Silicon development target)

## Current prototype

- Small 3D test arena
- Controllable CharacterBody3D player with a simple visible silhouette
- Third-person camera with mouse look
- Accelerated movement, smooth deceleration, sprint, and a temporary jump test
- Screen-space ASCII shader and ten-glyph SVG atlas
- Renderer tuning controls for cell size, contrast, brightness, saturation, and color mode

## Controls

- W, A, S, D — movement
- Shift — sprint
- Mouse — rotate view
- Space — temporary jump test
- Esc — release mouse capture; click the game window to capture again

## Open the project

1. Install Godot 4.x (standard build; .NET is not required).
2. Open Godot Project Manager.
3. Choose Import and select project.godot.
4. Run with F6 or F5.

## Development status

This is an early technical scaffold, not a playable combat demo. The current player foundation is a first pass and still requires local verification in Godot 4.8 on macOS. Combat, stamina, dodge, block, lock-on, enemy AI, animation, checkpoints, and world progression have not yet been implemented.

The renderer work in the Technical Demo 0.2 branch is an initial tuning pass.
It still requires local verification in Godot 4.8 on macOS, especially for
glyph readability, screen sampling, and color/contrast balance.

See docs/renderer.md for renderer design notes and a local verification checklist.

## Planned milestones

1. Stabilize the ASCII renderer and player camera.
2. Implement stamina, dodge, block, attacks, and lock-on.
3. Add enemy AI and a first boss encounter.
4. Build the first connected world area.

main is intended to contain stable, locally verified milestones. Larger
features should be developed on short-lived feature branches and merged after
local verification.
