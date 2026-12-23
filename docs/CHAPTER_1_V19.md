# V19 — Task-only pathfinding

## Changes
- Civilians alternate between short local walks and idle pauses. Their households anchor the wandering range; adults may explore farther than children. No full path search is needed for wandering.
- Local movement checks include land, elevation, dynamic obstacle cells, and diagonal corners. Retreat from a building placed beneath an agent uses a nearby legal cell, not A*.
- Unassigned soldiers use bounded walk/idle patrols rather than repeatedly calling navigation. Active movement orders, recalls and combat objectives retain destination pathfinding.
- Sheep use short local grazing walks; shepherd-directed journeys retain a route and only retry if blocked, the herd destination changes, or a previous unreachable route becomes possible after a navigation revision.
- Workers first choose a resource with distance and static terrain-region checks. They plan a route when the resource task is assigned, not for every candidate. Manual resource assignment and troop deployment initialize their selected route directly.
- Fixed destinations no longer replan periodically. A route can be retained through unrelated obstacle edits, with replanning only for invalidated routes, meaningful changes in a moving objective, or actual blocked movement. Unreachable fixed tasks wait rather than repeatedly searching every frame.
- Automatic worker assignments, emergency sheltering, escort, herding, household relocation and combat count as meaningful tasks, so those retain necessary route calculations.
- F3 displays cumulative route requests and A* searches alongside FPS, CPU and physics time.

## Verification
The V19 task-only automated test simulated 30 seconds of civilian, sheep and guard wandering (including adding and removing an unrelated obstacle). Civilians and guards walked 1971.99 and 341.16 total pixels respectively, with 2821 local steps, zero route requests and zero A* searches. Selecting a worker resource invoked no path search; travel to the resource and the new castle-delivery task each requested exactly one route. An explicit soldier deployment retained its assigned route until arrival.

All relevant V18 regressions also passed: placement and relocation, harvest and worker animations, castle delivery, immediate upgrades, dynamic obstacles, princess escort, elevation walls/ramps, living kingdom and herding, cinematic and tutorial.

The original map scene remains byte-identical to V18 (SHA-256 362617291807868e25493b3c41c5af276926702fb4c5eab3b55fdedaa728b8ef). All measurements are script-level/headless tests, not graphics-driver frame timings on the user's laptop.

Suggested Git commit: V19 - Local NPC roaming and task-only pathfinding
