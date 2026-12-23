# Kingdom Siege — V25: Volcanic Dragon and village lighting

- Full V24 project including the user's previously edited elves/goblins, original world scenes, cinematic/audio, workers, resource extraction and combat.
- Removed the old generic dragon scene, previous generic sprite sheet, and superseded V23 volcanic art. The directional Ember Volcanic Dragon is the only dragon used in gameplay. Existing five unused elemental future-art variants remain available.
- The southern island contains one resident boss. A 32-second loop includes rest, takeoff, a broad terrain-checked ellipse, descent and rest. The boss flies about 170 world pixels above the ground and has a separately sorted, soft ground shadow. It also keeps the prior southern invasion boss mechanics.
- 240-second cycle: day 120s, dusk 30s, night 60s, dawn 30s. Smooth CanvasModulate tint on the shared world canvas, independent HUD. Clock starts after the strategic introduction, pauses with gameplay, and is included in peaceful checkpoints. Old checkpoints default to daytime.
- Fire stand: Castle Lv1, Shop → Decorations; 8 gold, 15 wood, 5 stone; 6 seconds construction. New original pixel-art brazier and eight-frame, shared procedural pixel flame. Warm, flickering additive PointLight2D at night, day flame remains visible. Flame and light switch off while unfinished or disabled; repair restores them. Relocation and demolition work like other buildings. No torch upgrades and no automatic starting torches.
- Performance: one tint update at 20Hz, shared flame atlas, cached radial light texture, fire updates at about 12Hz, 12 closest visible active light sources maximum. Dragon flight uses arithmetic waypoints, not ground A*.
- Full project source is included; .godot generated import cache excluded.

## Verification
`godot --headless --path . --script res://tests/v25_day_night_torches.gd`
checks day/dusk/night/dawn, wrap, real shop purchase, immediate build,
flame frames, illumination, damage, relocation eligibility, scout identity,
ground shadow and land-bound flight.

Regression results:
- V25 lighting and patrol checks passed.
- V20 royal gate, tower, scout, patrol, invasion and outpost checks passed.
- V22 resource contact/flash/depletion/delivery passed at fixed 60 FPS.
- V23 boss attack/damage/animation/defeat checks passed.
- Main world and user-edited elf/goblin scenes byte-identical to V24.
- No live GPU-rendered visual comparison was conducted in this headless environment.
