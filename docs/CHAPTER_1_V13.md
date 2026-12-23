# V13 — Sheep elevation fix

- Blue Kingdom sheep use the world's existing elevation and land checks for wander destinations and every movement step.
- They can use diagonal ramps but cannot walk across exposed cliff faces or jump directly between elevation levels; soldiers retain their existing downhill jump.
- Collision sliding cannot bypass the terrain rule.
- The three original sheep are moved to the closest safe pasture points when their spawn is on or too near an elevation boundary. New or restored sheep use the same safe-spawn function.
- Original map, terrain artwork, troop navigation, red kingdom and UI remain unchanged.

Headless Godot regression test: `godot --headless --path . --script res://tests/v13_sheep_elevation.gd`
Verified three safe starting locations, rejection of direct cliff travel, ramp traversal in both directions, actual sheep stopping at an elevation boundary, and terrain rules applied to newly spawned sheep.
