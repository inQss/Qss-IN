# Qss:in — Ashglass Lab v0.17

An isolated experimental scene based on the verified v0.16 code.
F5 still runs the original Stillwater Court / Silent Forum demo.
The lab is deliberately a separate F6 experiment; no campaign save,
leveling balance, or previous region has been replaced.

## Run

In Godot 4.8, open `scenes/ashglass_lab.tscn`, then press **F6** (run current
scene). Use the same movement, camera and two weapons as v0.16.
F / Y interacts with a latch or lantern. R resets this experiment.
Magic is unlocked in the lab from the beginning so it can also be tested.
The guards are reused from the original demo, not new encounter designs.
The checkpoint, gate states and curse are in-memory only; the campaign
save file is never read or overwritten.

## Physical layout

![Designer atlas — three floor elevations](ashglass-layout.png)

The topology file is the source of truth for both floor geometry and
the above out-of-game technical atlas. Run
`python tools/draw_ashglass_map.py` (matplotlib required) to regenerate it.
No map appears in the HUD.

```mermaid
flowchart LR
   A[Cinder Perch] --- B[Nave of Broken Light]
   B --- C[Forked Cloister]
   C --- U[Raven's Traverse +5] --- V[Shattered Choir +5] --- W[High Rookery +5] --- G[Bell Court]
   C --- D[Ash Scriptorium -5] --- E[Drowned Orrery -5] --- F[Dry Well -5] --- G
   G -. far-side latch .- B
   E -. far-side latch .- B
```

- **10 places; 12 physical links; 3 floor levels:** -5, 0, +5 units.
- Two open branches converge at Bell Court. No boss gate prevents either
  exploration route in this lab. An optional lower latch allows a direct
  ascent back to the Nave. A second latch opens Bell Court → Nave. Each gate raises with a short physical tween.
- Measured centerline path lengths from arrival: lower branch ~136.7 units;
  upper branch ~129.4; unlocked direct route to Bell Court ~44.1.
  These are graph lengths, not human playtimes or exact speedrun times.
- The upper bridge crosses above the arrival area. The main stained-glass
  rose and bell structure provide visible landmarks rather than headings.
- All passage surfaces and barriers are real collision, sampled in tests.
  Decorative arches, colored floor patches and distant silhouettes are
  procedural art; the space is still a blockout with limited detail.
- A dark material palette stays readable through source-color highlights
  and the existing five ASCII layers. Four original two-sided radial
  stained-glass meshes use triangles and lead gaps. Floor light uses
  stylized patches and point lights, not physical transparent shadows.

## Testable new mechanics

Six articulated ravens perch and fly in recognizable routes. Some react
to the player's approach; all have independent timing. They are atmosphere
and early path cues, not navigational AI or quest markers.

Ash Veil builds over ~3.2 s in the violet field of Ash Scriptorium, reducing
stamina regeneration by up to 40%. Leaving the field clears it over ~4.5 s;
colored light clears it much faster. Temporary contextual text plus an
in-world boundary and carried violet shards communicate the state. There
is no permanent extra HUD bar. The curse never automatically damages HP.

The lantern near Bell Court can become the in-session checkpoint; F rests,
refills resources, clears curse and resets ordinary guards. Death or falling
returns to the selected lantern while retaining opened shortcuts; R
explicitly resets the lab. World state is not persisted to disk.

## Tests

```sh
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 --script res://tests/ashglass_smoke.gd
```

The test drives the actual player through both physical branches end-to-end,
opens latches on the far side, checks collision removal and a shortcut return,
samples 46 floor/ramp positions, checks the curse effects and clearing,
and verifies bird flight plus checkpoint and reset behavior. The accepted
nine v0.16 smoke suites remain separately available.

**Limits:** headless verification establishes logic/collision only, not the
real visual impression, lighting quality, gamepad handling or GPU frame
rate on Apple M1. Geometry is a prototype, not final production gothic art.
The final lore, names, world size, progression, curse balance and enemy
placement need owner approval after a real playtest. No copyrighted game
geometry, music, animation or art was imported.

See [DIRECTION.md](DIRECTION.md) for the Polish creative/research notes.
