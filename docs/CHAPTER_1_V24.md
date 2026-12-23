# Kingdom Siege — V24: User-project merge + redesigned dragon

## Base and preservation
- Base: user-uploaded .godot(2).zip, complete Godot project, based on V21.
- User's modified `scenes/enemies/elfarcher.tscn` and
  `scenes/enemies/goblinwarrior.tscn` were copied from the upload unchanged.
- Both original world scenes, all terrain, and all other user game assets
  were retained. Imported-cache directory `.godot/` is omitted because Godot
  regenerates it. Original source `project.godot` is included.
- The V22 and V23 gameplay changes were merged into the user’s unmodified
  V21 world controller instead of replacing their archive with an older project.

## Worker and resource changes
- Immediate confirmed construction and upgrade progress, without waiting for
  the builder to arrive (V21 behavior preserved).
- Worker contact points are determined from the real collision perimeter.
  Workers use a safe approach, then stop at 9 px body clearance; they face
  the object and hammer, chop or mine at the contact point.
- On reassignment, workers retreat along the same safe local segment.
  Their assigned route is reused; idle work does not continually request A*.
- Axe and pickaxe strikes flash the resource white at the strike frame.
  After depletion, the resource hides, collision is removed and a drop appears.
- Depleted wood regrows after 180 s only if the footprint is clear;
  exhausted gold and stone do not regrow.
- Resource amounts depend on resource size/variant. Workers carry the full
  drops to the castle, enter through its gate, wait one second, and exit.
- Existing manual resource tasks, task completion toast, tutorial, pause,
  island scouts and other V21 features are preserved.

## New dragon animations
- Redrawn Ember flight atlas, 224x224 pixel cells (10 columns x 4 rows).
  Six-frame flight loop at 9 fps; four-frame breath animation at 7 fps
  in down, left, right and up views. Body pivots remain aligned.
- Newly added matching 4x4 grounded Ember atlas, used for touchdown,
  ground idle, wing-gust windup and defeat; takeoff blends grounded poses
  with flight poses. The art direction and size remain consistent.
- Direction switches preserve the current wing-flap frame and interpolation
  progress. Flight and attack visuals have matching directional mouth origins.
- 720 HP southern boss, fireball, fire cone, dive, gust, burning ground,
  enraged phase, building durability/repair and boss health HUD all retained.
- Ember is used in the current boss battle and dragon island scouts. The
  other five elemental HD sheets are included for future foes; they share
  the same silhouette, with different elemental colors.
- Base flight and attack pose sequence is visually recreated, not identical
  pixel-for-pixel to the original Pixel Dragons artwork.
- All animation art is in
  `assets/spritesheets/characters/enemies/organized/ElementalDragons/`.

## Test commands
Use Godot 4.8, import project.godot, or run these headless regression scripts:
```
godot --headless --path . --script res://tests/v21_updates.gd
godot --headless --path . --script res://tests/v22_contact_resources.gd
godot --headless --path . --script res://tests/v23_dragon_boss.gd
```
The updated dragon test includes all four direction mappings, exact six/four
animation counts, atlas regions, phase preservation, and V23 boss mechanics.
