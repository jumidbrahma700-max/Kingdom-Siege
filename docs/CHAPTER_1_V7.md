# Kingdom Siege V7 — Field manual and change log

## Opening
Goblins stand on opposite sides of Elara, face inward, and she alternates her gaze with a small nervous sway. Original portraits and terrain retained. Use WASD/arrows, Space attack, Q guard, E/Continue dialogue. Follow Elara to the king.

## Kingdom, construction and tutorial
The tutorial now waits for completed construction (not simply placing a building). A builder travels to the site and hammers; a scaffold outline, partially visible building and timer/progress bar show state. One worker per job; workers stop jobs during invasions and resume after shelter. New buildings do not count toward capacity until complete. Upgrades preserve old level until finished; tower guards must be recalled before upgrading. Buildings cannot relocate/demolish mid-job. Castle upgrades take 60, 100, 140, 180 seconds of active work. Construction times: house 15s, farm/lumber 20s, warehouse/quarry 25s, barracks/range/monastery 30s, tower 35s; other upgrades take construction time +10s. V6 costs remain unchanged. A finished structure is highlighted by a completion notification/sound.

## Terrain
Original Elevation and Elevation2 tile atlas coordinates inform directed navigation links, and manual hero movement rejects uphill transitions outside marked ramp tiles. Buildings must fit on a consistent surface. Downslope transitions use a short sprite hop. This is a 2D approximation rather than physical 3D height; the atlas classification and every individual edge/ramp still need visual playtesting. Some coarse-grid corners may require hand-authored navigation corrections.

## Military
Troops tab has separate Blue R1, Yellow R2, Purple R3 and Black R4 tabs. Drag/click map target; it deploys only a matching type/rank, preserving soldier identity. Rank 4 unlocks another slot cost using the existing black warrior/archer sheets; other roles use tinted sprites. Rally formation deploys available types of the selected rank with melee west and support east. Click a soldier for HP, damage, XP, morale, defeats and waves survived. Low morale triggers patrol retreat during invasions; peacetime restores morale; camp soldiers recover HP with food when a monastery is available. The high-ground ranged bonus is 30 pixels. Full combat balancing, exact formations and all cliff crossings still need playtesting.

## Tasks and field manual
F1 or GUIDE opens How to Play. TASKS contains council-style reports, one-time claimable rewards, merchant trade and western outpost scout. Optional outpost becomes available after the tutorial; click scout, deploy troops near the hut, defeat both guards and stand nearby to capture. Reward: 100 gold, 80 wood, 20 reputation, capped by storage. Merchant exchanges 30 wood for 45 gold once. These are introductory events; not a full dynamic diplomacy or council simulation.

## Save
In-game F5 or TASKS > Save peaceful checkpoint. Only available during preparation after royal arrival, with no wave preview, active building/training jobs or uncaptured started outpost. Continue checkpoint in title menu. Restores economy, buildings and levels, soldiers/ranks/health/XP/morale, tutorial and wave timer, resource depletion and drops, population counts and reward flags. Workers/villagers/sheep resume from safe starting areas, troops redeploy from camp. Exact NPC positions and active assignments aren't a full save-state simulation; captured outpost reward flag persists, not its visual hut. V6 saves are not imported.

## Verification and remaining work
Tested with Godot 4.8 headless. tests/v7_smoke.gd covers terrain preserved, facing, guide, worker collection, timer gate, completed construction, rank-specific deployment, castle upgrade, mission rewards. tests/v7_checkpoint.gd covers outpost capture and checkpoint restoration. Earlier tests are historical V5/V6 behavior and not all are compatible with new timers/dialogue.
No full GUI/live end-to-end playtest; weather events, full council NPC meetings, unfinished-building damage, allied island diplomacy and Red Kingdom final conquest not implemented. Red Kingdom remains a planned final level-five rival. The original map is byte-for-byte unchanged. Construction overlays are simple scaffold outlines using native Godot nodes, not custom new pixel-art sets. Test and adjust pricing and gameplay yourself. IITG instructions prohibit raw AI code in submissions; this is a learning prototype, and you should implement your own final code.
