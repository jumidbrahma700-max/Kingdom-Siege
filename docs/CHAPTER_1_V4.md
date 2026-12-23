# Kingdom Siege — Chapter 1 V4 prototype
Use project.godot with Godot 4. Chapter 1 is the default playable scene; the original larger map remains scenes/world/main.tscn for editing.

## Controls
- Begin chapter. Continue dialogues with the button or E.
- After the two camera shots and return to the hero, WASD/arrows move, Space attacks, Q guards.
- After the rescue, follow the princess. After the audience, the commander and royals enter the castle and the game remains in kingdom command view.
- Kingdom camera: move pointer to the screen edge, drag with middle mouse, or use WASD/arrows. Pinch gesture or mouse wheel zooms; a trackpad that emits scroll events also works for zoom. The MAP button resets the view.
- TROOPS: drag an available card onto clear land (or click once, then click the map). Units run from camp to their destination and patrol. Drop an archer near a free tower to assign it to the elevated firing position.
- To recall, click the actual soldier and press Recall. Cards are replenished when soldiers reach camp, not instantly. Unit names, ranks, XP and HP persist. Ground clicks never directly reposition soldiers.
- Train eligible adults from the training buildings; the child cannot be recruited. Initial civilians: two adult workers and one child. Two starting military units are counted separately. The guard patrols the farm and archer goes to the tower. Camp and housing each allow 20 rank-based military slots; another barracks and house expand the combined capacity.
- The first invasion warning occurs 600 seconds after the royal entrance ends. Later intervals are 90 seconds. The camera previews the incoming goblin formation and returns before the 15-second positioning period ends. For testing only, select ChapterOne in the editor and adjust First Wave Delay; reset it to 600 for intended gameplay.

## Notes
- Chapter 1's coast is surrounded by water and clamped to the chapter map. Other islands are preserved in the separate full-world scene, not loaded during the tutorial or kingdom mode.
- Exactly three sheep spawn around the farm. Sheep breeding, wool and milk production are intentionally future mechanics. Existing passive food economy remains.
- The farm uses the supplied third house sprite as a placeholder. The workers perform visual work cycles; their movement is not a complete economy simulation.
- Four new animated troop scenes use the blue sprite sheets and the new king has idle/walk animations. The generated troop-card concept provides card portraits; actual level and quantity are dynamic.
- No audio was supplied in the Tiny Swords pack or attached project archives inspected, so no music/sound was added.
- Checked using Godot 4.8 headless. Physical trackpad gestures and rendered UI on a Windows laptop still need manual playtesting.
- IITG recruitment explicitly says not to submit raw AI code. Treat this as a prototype to study, verify, adapt and implement yourself in keeping with their instructions.
