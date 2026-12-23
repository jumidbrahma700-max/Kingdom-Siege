# Kingdom Siege — Chapter I V21

## Controls and new functionality
- Pause: click the top Pause button, or press P. Resume via the pause menu or P. Gameplay, animations, invasion and construction countdowns, and the live cinematic are paused; only the pause interface remains active.
- Construction and upgrading start on confirmation and progress during the journey. Workers move at 265 px/s, troops en route at 1.85 times normal speed, and builders prefer close, legal perimeter cells. Demolition still requires the worker to arrive; jobs pause during invasion as in previous versions.
- The Workers button opens individual workers. Select a worker, assign manual extraction on a tree/mineral deposit, a dropped pile, the next construction, or an upgrade/demolition. You can also select a gold deposit directly and assign a worker by number. Orders take priority over automatic harvests and resources are delivered inside the castle.
- Construction and upgrade cancellation refunds half the cost. The building panel displays live remaining time, training queue, tower slots, and next-level storage or castle durability. The shop is categorized into Homes, Economy and Military. The placement preview uses a green/red grid; tower selection shows range, and building sprites bounce briefly. Supplies fly from the castle to the resource bar and completed tasks trigger a notification at the top.
- Completing the atlas tutorial begins a 25-second preparation window when the atlas closes. Five goblins assemble at their western base and sail to the player's western shore in the automatic camera sequence. The same actors then approach the kingdom; winning starts the existing ten-minute countdown. No Start invasion button.
- Four enemy islands retain their actual garrison nodes and moving patrols between scout visits, with the authored terrain unchanged. Other faction invasions, enemy-base expansions, troop XP, tower capacity, allied letters, and air/ground rules remain inherited from V20. The Red Kingdom remains separate.
- Sparse animated coast foam uses the original pack's texture; no finite ocean rectangle is reintroduced. Intro audio is raised by 9 dB, keeping the fade transition.

## Decisions and limits
- The design uses original Kingdom Siege UI, not a copy of any proprietary game. The new timings, 50% refunds, 25-second tutorial countdown, and simplified raiding barge are initial balance/art decisions.
- The authored main map stays byte-identical to V20. Scout views are read-only, not a new island-conquest campaign. The introductory raid uses a scripted embarkation/crossing rather than a general-purpose ship-navigation system.
- Read and adapt the GDScript before the IITG submission, in accordance with the organisers' instruction about raw AI code.
- Headless tests exercise actual code paths, not the user's GPU or a manual full-game visual playthrough. The F3 monitor remains available.

## Automated verification
- V21: immediate build timer, pause/resume, cancellation, individual gold assignment through castle delivery, persistent moving island actors, automatic five-goblin departure and west-coast landing, tutorial completion.
- V19 regression: 30 seconds of idle roaming without route requests or A* searches; assigned tasks use a single retained route.
- V20 ramp/UI regression: lower patrol reached via a real ramp; all bottom HUD buttons fit 1280×720; valid landing cells for all factions; all three ground camps place correctly.
- V18 building/worker regression passed: shop, placement, relocation, hammer and axe animation, harvesting, delivery, upgrade and demolition (headless measured script frame peak 3.64 ms in the first V21 test).
