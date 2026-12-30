# Qss:in — The Silent Forum | v0.14 Penta Detail (visual playtest)

Original 3D action game in colored ASCII. A duelist's graceful, ballet-inspired movement meets deliberate, demanding combat in an interconnected world.

Godot 4.8 Standard · GL Compatibility · no external assets, plug-ins or recordings.

## Play

Import project.godot in Godot 4.8 and run F5. The world and articulated character are generated at runtime. Start in Stillwater Court. The five-layer chromatic ASCII renderer is enabled by default: F3 cycles five, four, three, two and one layers. The fourth adds signed material detail, the fifth restores thin chromatic silhouettes; smooth areas are quieter. H hides the HUD for a visual comparison. F1 shows the raw 3D source. Collect three resonances, open its eastern shortcut, then explore the northern Silent Forum. Take the optional Silver Thread in the western gallery (unlocks the alternative stance and Resonant Pulse), activate the sanctuary checkpoint, defeat the two Vigils and the Hollow Conductor, open the gallery shortcut, return to the start. The run timer stops only after the combined route is completed. You may explore the northern region before completing the first gate.

| Action | Keyboard / mouse | Controller (standard mapping) |
| --- | --- | --- |
| Move / camera | WASD / mouse | Left / right stick |
| Sprint / jump | Shift / Space | L shoulder / A (Cross) |
| Quiet movement | Hold V | Partial left-stick deflection |
| Quickstep / backstep | Q + direction / no direction | B (Circle) |
| Roll / pirouette glide | C / E | Left stick press / R shoulder |
| Cut / guard-parry | Left / right mouse | X (Square) / right stick press |
| Lock-on | X | D-pad up |
| Mend / interact | T / F | D-pad left / Y (Triangle) |
| Switch stance (relic) | Z | D-pad right |
| Resonant Pulse (relic, 20 magic) | G | LT / L2 |
| Level attributes at active sanctuary | F, move keys, F confirm, Q leave | Y, left stick, Y confirm, B leave |
| Save / restore checkpoint | K / L | auto-save / D-pad down |
| Reset run | R | Start |
| ASCII / raw 3D; grid preset; 1–5 layers; HUD | F1; F2; F3; H | — |
| Release mouse | Esc | — |

The sanctuary replenishes health, stamina, magic and mends, and lets you spend Marks on four attributes. Resonances and unique defeated enemies award Marks; repeated wardens after death do not award extra Marks. The new run resets attributes, while an old checkpoint can be restored (missing attributes default to zero). The v0.12 record is separate from v0.11 because combat and movement rules changed.

The checkpoint restores progress at the sanctuary or start, not mid-combat. A resumed run is excluded from session/persistent records. Interactions auto-save; R starts a fresh run without deleting the saved checkpoint. Physical gamepad and browser input still need verification.

## Release history

- v0.7 Art of Motion: roll, distinct i-frames, stamina, timed guard/parry, mending, Flow and three-strike chains, articulated coat/armor.
- v0.8 Visual Identity: edge-aware ASCII, architectural details, original synthetic action sounds.
- v0.9 First Encounter: Vigils, two-phase Hollow Conductor, attacks, telegraphs, recovery and lock-on.
- v0.10 Interconnected World: high spine, branching lower galleries, relic stance, boss-unlocked shortcut and timed return.
- v0.14 Penta Detail: five independently selectable ASCII layers, signed texture glyphs, selective reduction of smooth-field noise, localized chromatic silhouette recovery, distance-filtered stone grain. No gameplay or camera changes.
- v0.13 Chromatic Court: visual-only iteration, 24 original glyphs, three scales, source hue retention, golden-hour sandstone, cool forum slate, gradient sky, distant ridges, colorful foliage and banners, cleaner HUD bars. Movement, camera, balance, progression and encounters unchanged from v0.12.
- v0.12 Demo RC: dual-size color ASCII, world-space stone, bright garden/water accents, camera and locking, hidden balance, sound/sight/resonance perception, leveling, HP/magic HUD and optional original magic pulse.
- v0.11 Vertical Slice: checkpoint persistence, best time, HUD boss bar, death pause, HUD redraw throttling, non-threaded Web preset, integrated tests.

## Tests

```sh
godot --headless --editor --import --quit
for t in court combat encounter world save renderer systems; do
  godot --headless --fixed-fps 60 --script "res://tests/${t}_smoke.gd" || exit 1
done
```

These tests verify logic and physics, not rendered images, input feel, audio fidelity or GPU performance. The character is a procedural articulated prototype, not a fully skinned production model. AI uses explicit arena state machines, not navigation meshes; weapon stance and combat balance are first-pass. No final boss animation, full inventory or production art pipeline is claimed.

## Web build

Install the export templates matching Godot 4.8 from the editor (Editor → Manage Export Templates). The repository includes a Web preset with threading disabled.

```sh
mkdir -p build/web
godot --headless --export-release Web build/web/index.html
python3 -m http.server 8000 --directory build/web
```

Open localhost:8000. Export was attempted, but the development environment did not contain web_nothreads release/debug templates. No working web build is claimed or published. Verify browser pointer lock, gamepad, audio, storage and frame rate on the target Mac before public distribution.

See docs/v0.14.md for the current visual playtest and remaining limitations; docs/v0.13.md records the color direction and docs/v0.12.md describes the underlying gameplay.
