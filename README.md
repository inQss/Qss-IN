# Qss:in — ASCII 3D Demo

**Project:** Qss:in  
**Genre direction:** 3D Soulslike  
**Visual direction:** colored, dense ASCII rendering  
**Engine:** Godot 4.x (opened by the project owner in Godot 4.8 on Apple Silicon)

## Current prototype
- Small 3D test arena
- Controllable `CharacterBody3D` player
- Third-person camera with mouse look
- Basic movement and temporary jump test
- Experimental screen-space ASCII shader and glyph atlas

## Controls
- `W`, `A`, `S`, `D` — movement
- Mouse — rotate view
- `Space` — temporary jump test
- `Esc` — release mouse capture; click the game window to capture again

## Open the project
1. Install Godot 4.x (standard build; .NET is not required).
2. Open Godot Project Manager.
3. Choose **Import** and select `project.godot`.
4. Run with `F6` or `F5`.

## Development status
This is an early technical scaffold, not a playable combat demo. Combat, stamina, lock-on, enemy AI, animation, checkpoints, and world progression have not been implemented. The ASCII renderer is experimental and needs further work on glyph readability, luminance mapping, color, lighting, and platform compatibility.

## Planned milestones
1. Stabilize the ASCII renderer.
2. Build the player movement and camera foundation.
3. Implement stamina, dodge, block, attacks, and lock-on.
4. Add enemy AI and a first boss encounter.
5. Build the first connected world area.

`main` is intended to contain stable, runnable milestones. Larger features should be developed on short-lived feature branches and merged after local verification.
