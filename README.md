# Kingdom Siege — Chapter I V25
Import project.godot in Godot 4.8 and run. Begin Chapter starts directly with the forest-rescue dialogue. F1 opens the field manual, and F5 during gameplay saves a peaceful checkpoint.

Map → Scout Red Kingdom opens the independent level-five rival island. Its garrison is not a rank or recruitment option. Player building colors cap at black even at level 5. Red conquest combat is reserved for a later chapter.

V11 expands the rival island into a capital with a full elite army, civilian NPCs, a king, farms and resources. Scout view now has district camera buttons. See docs/CHAPTER_1_V11.md.

V12: all six islands appear on the world atlas. Click the Red Kingdom island or its Level 5 marker to scout it. The main village camera, map layout, and troop progression remain unchanged.

V13: Sheep terrain-aware wandering prevents crossing cliff faces and direct elevation changes; ramps remain walkable. Original terrain and soldier navigation remain unchanged.

V14: live title cinematic after the royal appointment; seamless camera return, uniform ocean, transparent title, music crossfades and interactive arrow-guided onboarding. See docs/CHAPTER_1_V14.md.

V15: shared strict ramp-only terrain rules, household assignments and civilian travel, builder demolition, manual resource work orders, distinct farm icons, shepherd grazing and rank-specific card portraits. See docs/CHAPTER_1_V15.md.

V16: princess escort pathfinding fix. Elara follows exact waypoints, replans from her current position if a route becomes blocked, and uses 16-pixel terrain tile centers for recovery. The tutorial directs the player to the king when she arrives. See docs/CHAPTER_1_V16.md.

V17: performance update. Static terrain navigation is built once; construction, relocation, demolition and resource changes update local obstacle cells. Route caching, spatial resource lookup, and throttled HUD/tutorial updates remove repeated expensive work. See docs/CHAPTER_1_V17.md for test results and implementation details.

V18: remove placement redraws from the world root, use 617 lightweight animated tree sprites at runtime, isolate static collision bodies, cache sound effects and retain still-valid paths after obstacle changes. Workers play continuous axe/pickaxe/hammer animations; full collected loads go to the castle, while warehouses increase storage. Building and castle upgrading starts immediately upon confirmation. F3 toggles the optional FPS and CPU/physics monitor. See docs/CHAPTER_1_V18.md.

V19: task-only route planning. Civilians, ordinary sheep and idle guards use bounded local roaming/patrol with terrain and obstacle checks, not A*. Workers plan after their resource/build/delivery task is selected, deployed units retain their assigned route, and fixed objectives no longer repath on a periodic timer. Necessary routes remain for escort, sheltering, herding and combat; blocked or meaningfully changed task routes can replan. F3 now includes total route requests and actual A* searches. See docs/CHAPTER_1_V19.md.

V20: gate-based royal and worker entry, one-second inside delivery, reachable work positions, axe-strike white flash, faster task movement, immediate upgrades, tower slots by level, barracks card access, seven-stage tutorial with practice invasion, four directional faction waves, growing enemy camps, island scouts, and royal courier exchanges. See docs/CHAPTER_1_V20.md.

V21: immediate construction and upgrade timers, individual manual extraction/collection and worker assignment, faster worker/task travel, cancel construction with half-cost refund, categorized shop, selection range/grid and bounce, resource delivery icons, task-completion notifications, persistent island garrisons, automatic western tutorial raid, coastal foam, louder live introduction and true Pause/Resume (P). See docs/CHAPTER_1_V21.md.

V22: workers approach the actual object collision edge using a checked local contact segment; then return to the safe navigation grid before starting another job. Wood, gold and stone deposits have individual values by original sprite variant. Both axe and pickaxe impacts flash white, exhausted minerals disappear permanently, and depleted trees retain their original regrowth rule. See docs/CHAPTER_1_V22.md.

V23: the southern Volcanic Dragon is a full boss with a new aligned sprite atlas, flight, fireballs, fire breath, dive, vulnerable landing, wing gust, takeoff and defeat. At 30% HP it enrages. Burn zones and building damage create new defensive decisions; repair damaged buildings using wood. See docs/CHAPTER_1_V23.md.

V24: merged the user-supplied V21 project without replacing their elf archer, goblin warrior or world scenes. Includes V22 close-contact resource work and V23 boss combat. The Volcanic Dragon uses the redesigned six-flight/four-breath-frame atlas with four-way facing, separate matching ground, gust, takeoff and defeat poses. See docs/CHAPTER_1_V24.md.

V25: the old generic dragon scene and atlas are removed. One Volcanic Dragon patrols the southern island in four directions, with independent ground shadow and periodic landing. A smooth 4-minute daylight cycle affects the world. Build animated fire stands from Shop → Decorations for warm PointLight2D lighting at night. See docs/CHAPTER_1_V25.md.
