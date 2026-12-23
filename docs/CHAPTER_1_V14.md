# V14 — Live opening cinematic and guided tutorial

After the King appoints the Chief, the camera reveals the full six-island world and returns to the village. The underlying game simulation continues in real time, rather than playing a recording backward. The HUD fades away before the title starts at 2.8 seconds; the transparent title animation holds and fades, and the HUD returns at the end of the 38-second shot. Escape skips the introduction. The uniform ocean surrounds the existing terrain to avoid seams at the wide camera zoom. No island terrain is redrawn.

The in-game title is an alpha sprite atlas animation, independent of the MP4. The game music and the supplied cinematic soundtrack crossfade over the first three and last four seconds. Normal music is restored afterward. The supplied reference soundtrack is included at the user's request; confirm distribution rights before publicly sharing the project.

The interactive tutorial highlights the actual HUD controls and suggested clear ground with a gold arrow. It begins with forest movement, combat and escorting the princess, then explains resources, workers, camera movement, building, construction progress, relocation, training, rank-separated troop cards, deployment, the world atlas, upgrading, missions and recall. The field manual is also accessible through Guide or F1. The existing tutorial objectives remain action-based; the wave countdown begins after completion. The Red Kingdom remains an independent rival, not a troop upgrade level.

## Running
Import project.godot in Godot 4.8. Run the main scene and choose Begin Chapter. If testing the whole sequence, complete the forest rescue and the royal appointment. Start a new chapter rather than continuing an old checkpoint to see the cinematic.

## Validation
The new headless test `tests/v14_cinematic_tutorial.gd` verifies camera start/full map/return, transparent title texture, HUD fade and restoration, normal music restoration, introductory resource guide, shop button guidance and a valid build location. It does not replace testing the full story and all tutorial actions interactively on the target machine.
