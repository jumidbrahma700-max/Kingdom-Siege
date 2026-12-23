# V5 — Original kingdom map integration

The starting scene is now scenes/world/original_kingdom.tscn. It instances the actual scenes/world/main.tscn, preserving the original island, terrain layers, building positions, forests, resources, decorative objects and other islands. The main.tscn file has the same SHA-256 hash as V4. No procedural terrain generation happens in the new gameplay scene.

- Original map: 12,199 expanded-ground cells, 9 initial buildings, four island scenes. The other islands are hidden in Chapter I gameplay, but remain present in the editable original map. The old test player and two test enemies are replaced at runtime by the tutorial characters.
- The camera pans over the original main island and its immediate shoreline. Zoom range 0.12–1.65; edge pointer, WASD or middle-mouse drag pan; pinch/scroll zoom.
- The rescue starts in the western forest, with the hero and princess in separate shots. An AStar grid and coast collision are derived from the existing map. The escort follows a route through the existing terrain, and goblin invasions enter from the western shoreline direction.
- Two workers use independent worker character scenes and working animation sets. A man, woman and child use civilian roaming animations. Initial total civilian/worker population is five (three roaming NPCs and two workers), in addition to two ready military units. Three sheep remain at the farm. Civilians and workers seek shelter during an invasion.
- Camp and deployed patrols walk slowly, pause in idle for 1.3–2.8 seconds, then walk to another nearby destination. Tiny Swords supplies run frames for the basic troops, so the walking animation uses slower run frames; deployment/recall uses full speed.
- Archer deployment to a tower: walk to its base, climb to platform, face targets, then descend and walk back to camp on Recall. Both existing towers work. One archer per tower.
- All 12 HUD icons are used: gold, wood, stone, food, population, storage, workers, timer, reputation, shop, defense (troop cards) and map.
- The supplied Tiny Swords Free Pack has no audio. Per user approval, V5 includes an original temporary fantasy music loop and original synthesized effects (sword, bow, impacts, footsteps, interface clicks, dialogue, building, troop training and wave alert). Audio toggle is available in kingdom mode. Files are under assets/audio/music and assets/audio/sfx; they can be replaced later with approved sounds.
- The ten-minute timer, card deployment, troop experience, resource limits and waves from V4 remain intact.

## Testing
Godot 4.8 headless scripts verified original map identity, route validity, tutorial stages, opening camera shots, music stream, three sheep, separate NPC/worker populations, tower/platform position, archer recall and redeployment between both towers, slow patrol pauses, HUD icons, and goblin-wave preview. See CHAPTER_1_V5_TEST_RESULTS.txt. Manually test visible rendering, actual audio balance and laptop touchpad behavior.

Run the included smoke checks after importing assets:
```
godot --headless --path . --script tests/original_kingdom_smoke.gd --fixed-fps 60
godot --headless --path . --script tests/original_kingdom_audio_patrol.gd --fixed-fps 60
```

The original map file is editable separately in the Godot editor. Press F5 to play the new wrapper scene. Before IITG submission, study and adapt the prototype yourself in compliance with the club's prohibition on raw AI code.
