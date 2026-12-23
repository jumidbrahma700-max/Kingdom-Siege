# Chapter I — V23: Volcanic Dragon

The complete V22 Godot project remains the base. The original map, source dragon
art/legacy scene and previous worker systems are retained. The main world loads
`scenes/enemies/volcanic_dragon.tscn`; the 16-pose original boss artwork is in
`assets/spritesheets/characters/enemies/organized/Volcanic_Dragon_Boss.png`.
AtlasTexture region/margins align all frames to a shared 344×336 virtual canvas.

## Combat
- One boss in the fourth (southern) invasion; 720 HP. The dragon is visible on
  its own island in scout mode, where two resident dragons are shown.
- Flight, diving and takeoff target restrictions: only archers and siege can
  strike while airborne. Ground troops may strike during the five-second
  landing phase.
- The boss circles toward a deployed defender or castle. Attack order is
  fireball, fire breath, dive; every attack has a warning.
- Fireball: 1.45-second warning, 0.68-second travel, 100px impact radius,
  34 troop / 27 building damage, burning ground.
- Fire breath: 1.35-second warning, 255px cone, repeated 13 troop / 11 building
  damage pulses during the breath; lingering flames.
- Dive: 1.65-second warning; 120px impact radius; 28 troop / 23 building damage.
  Land only on navigable ground near the target; wing gust follows with a
  further warning, 14 troop damage, terrain-safe knockback.
- Enrage below or at 30% HP: 28% faster flight, 32% more damage and 18% shorter
  warning/recovery timings. Boss health and current attack are shown in a HUD.
- Fire patches last 4.5s (at most four simultaneously). A scorched building
  retains its position but disabled facilities cannot train/host troops.
  Select a damaged building and use Repair (20 wood, restores 85 durability).
- Defeat plays a fall sequence, removes burning hazards, and grants 150 gold
  (storage-capped), 25 reputation, plus the ordinary wave rewards.
- Original temporary dragon roar and fire SFX accompany the attacks.
- Flying state machine uses direct movement (no per-frame A* search); safe
  landing route is selected once at the start of the dive. Burning effects are
  bounded and pause with the simulation.

## Tests
Run the headless regression with Godot 4.8:
`godot --headless --path . --script res://tests/v23_dragon_boss.gd`.
The test validates the state transitions, sprite regions, targeting constraints,
damage geometry, scorch/repair, enrage HUD, rewards and cleanup. The V21 and V22
regression suites were also run. Full combat balancing and visual feel should
be reviewed in a real play session.
