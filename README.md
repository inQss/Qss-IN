# Qss:in — The Silent Forum | v0.16 Windborne (movement and clarity playtest)

Original 3D action game in colored ASCII. Responsive locomotion and deliberate, demanding melee combat in an interconnected world.

Godot 4.8 Standard · GL Compatibility · no external assets, plug-ins or recordings.

## Play

Import project.godot in Godot 4.8 and run F5. The world and articulated character are generated at runtime. Start in Stillwater Court. The five-layer chromatic ASCII renderer starts in the finer 8×12 grid; F2 switches to balanced 10×16 and coarse 14×20 for comparison. The only persistent HUD elements are HP, stamina and magic (dim until Silver Thread); there is no minimap. Interaction prompts and the sanctuary menu appear when needed. F3 cycles five, four, three, two and one layers. The fourth adds signed material detail, the fifth restores thin chromatic silhouettes; smooth areas are quieter. H hides the HUD for a visual comparison. F1 shows the raw 3D source. Collect three resonances, open its eastern shortcut, then explore the northern Silent Forum. Switch between twinblade and scythe with Z from the start. Take the optional Silver Thread in the western gallery (unlocks Resonant Pulse), activate the sanctuary checkpoint, defeat the two Vigils and the Hollow Conductor, open the gallery shortcut, return to the start. The run timer stops only after the combined route is completed. You may explore the northern region before completing the first gate.

| Action | Keyboard / mouse | Controller (standard mapping) |
| --- | --- | --- |
| Move / camera | WASD / mouse | Left / right stick |
| Sprint / jump | Shift / Space | L shoulder / A (Cross) |
| Quiet movement | Hold V | Partial left-stick deflection |
| Roll | C | Left stick press |
| Light attack / guard-parry | Left / right mouse | X (Square) / right stick press |
| Heavy attack / charge | J (hold and release to charge) | RT / R2 |
| Lock-on | X | D-pad up |
| Mend / interact | T / F | D-pad left / Y (Triangle) |
| Switch weapon (both available from start) | Z | D-pad right |
| Resonant Pulse (relic, 20 magic) | G | LT / L2 |
| Level attributes at active sanctuary | F, move keys, F confirm, Q leave | Y, left stick, Y confirm, B leave |
| Save / restore checkpoint | K / L | auto-save / D-pad down |
| Reset run | R | Start |
| ASCII / raw 3D; grid preset; 1–5 layers; HUD | F1; F2; F3; H | — |
| Release mouse | Esc | — |

The sanctuary replenishes health, stamina, magic and mends, and lets you spend Marks on four attributes. Resonances and unique defeated enemies award Marks; repeated wardens after death do not award extra Marks. The new run resets attributes, while an old checkpoint can be restored (missing attributes default to zero). The v0.16 record is separate from earlier versions because combat and movement rules changed. The checkpoint format is retained; a saved weapon value of 1 now means scythe.

The checkpoint restores progress at the sanctuary or start, not mid-combat. A resumed run is excluded from session/persistent records. Interactions auto-save; R starts a fresh run without deleting the saved checkpoint. Physical gamepad and browser input still need verification.

## Separate world design laboratory — Ashglass v0.17

Open `scenes/ashglass_lab.tscn` in Godot and run **F6** to test a separate
three-level world with ravens, original stained glass, two interconnected
routes, two physical shortcuts and the reversible Ash Veil curse. **F5
still runs the accepted v0.16 demo.** The lab does not use or change the
campaign checkpoint save. See [the designer atlas and test guide](docs/world/ASHGLASS_LAB.md)
and [the creative research notes (Polish)](docs/world/DIRECTION.md).

## Combat practice
Light attack three times inside the combo window, use J for a slower heavy,
or press light attack while sprinting, shortly after a roll, or in the air.
Twinblade is quicker; consecutive confirmed light attacks build cadence (up to three), strengthening subsequent light cuts and refunding a little stamina on a third chain hit. Scythe is slower with greater reach: successive confirmed hits mark each target independently; three marks produce a violet resonance break with bonus damage and balance impact. A charged heavy can add two marks. Hold J/RT to charge a heavy, release to attack (auto-release at full charge). Real blade contact creates sparks and a very short local hit pause; the rest of the world keeps moving.
Attack direction aligns during anticipation, then commits. Contact comes
from the actual animated cutting segments, not the old forward cone. A
target can be hit at most once per attack. Standing idle for 15 seconds
starts a short fidget, and player input interrupts it. E and Q combat
abilities are removed; Q is menu return only. Roll and jump are retained.

## Release history

- v0.7 Art of Motion: roll, distinct i-frames, stamina, timed guard/parry, mending, Flow and three-strike chains, articulated coat/armor.
- v0.8 Visual Identity: edge-aware ASCII, architectural details, original synthetic action sounds.
- v0.9 First Encounter: Vigils, two-phase Hollow Conductor, attacks, telegraphs, recovery and lock-on.
- v0.10 Interconnected World: high spine, branching lower galleries, relic stance, boss-unlocked shortcut and timed return.
- v0.16 Windborne: planted-foot IK, spring cloth, continuous roll curve and compact tuck, buffered jumps, improved attack entry, charged heavies, weapon-specific cadence/resonance, world-space wind and impact feedback, fine grid and selective clarity, three-resource HUD.
- v0.15 Twin & Crescent: original twinblade and scythe movesets (three chained light attacks, heavy, run, roll counter, air), two-hand procedural IK, animated swept blade contact and short trails, responsive movement and three idle gestures; remove pirouette and quickstep. Five-layer renderer unchanged.
- v0.14 Penta Detail: five independently selectable ASCII layers, signed texture glyphs, selective reduction of smooth-field noise, localized chromatic silhouette recovery, distance-filtered stone grain. No gameplay or camera changes.
- v0.13 Chromatic Court: visual-only iteration, 24 original glyphs, three scales, source hue retention, golden-hour sandstone, cool forum slate, gradient sky, distant ridges, colorful foliage and banners, cleaner HUD bars. Movement, camera, balance, progression and encounters unchanged from v0.12.
- v0.12 Demo RC: dual-size color ASCII, world-space stone, bright garden/water accents, camera and locking, hidden balance, sound/sight/resonance perception, leveling, HP/magic HUD and optional original magic pulse.
- v0.11 Vertical Slice: checkpoint persistence, best time, HUD boss bar, death pause, HUD redraw throttling, non-threaded Web preset, integrated tests.

## Tests

```sh
godot --headless --editor --import --quit
for t in court combat encounter world save renderer systems weapons motion; do
  godot --headless --fixed-fps 60 --script "res://tests/${t}_smoke.gd" || exit 1
done
```

These tests verify logic and physics, not rendered images, input feel, audio fidelity or GPU performance. The character is a procedural articulated prototype, not a fully skinned production model. AI uses explicit arena state machines, not navigation meshes; procedural weapons and combat balance are first-pass. No final boss animation, full inventory or production art pipeline is claimed.

## Web build

Install the export templates matching Godot 4.8 from the editor (Editor → Manage Export Templates). The repository includes a Web preset with threading disabled.

```sh
mkdir -p build/web
godot --headless --export-release Web build/web/index.html
python3 -m http.server 8000 --directory build/web
```

Open localhost:8000. Export was attempted, but the development environment did not contain web_nothreads release/debug templates. No working web build is claimed or published. Verify browser pointer lock, gamepad, audio, storage and frame rate on the target Mac before public distribution.

See docs/v0.16.md for the current playtest, tuning, and test scope. docs/v0.15.md and docs/v0.14.md describe earlier combat and visual iterations.
