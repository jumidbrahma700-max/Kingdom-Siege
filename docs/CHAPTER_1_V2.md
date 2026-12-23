# Chapter I version 2 — review prototype
- The princess uses a 6-frame idle and 6-frame walk animation. She leads the player east along waypoints; she waits when the player is farther than 155 world pixels.
- King and princess walk into the castle after the appointment. Three representative villagers have a 2-frame idle (with blink) and 2-frame walk loop, wander locally, speed up toward the nearest house during a wave, disappear inside and emerge after the wave.
- All four resources have storage caps. Warehouse raises each by 150. Housing supports 20 people per house. Starting population: 5 workers, 3 free villagers and 2 guards (commander is separate). Recruits reserve a free villager; deaths lower population; discharging a guard returns a free villager. Population can grow every 24 seconds if food, reputation and housing permit.
- Click Shop at the bottom, select a building, then click clear village ground. Click barracks, archery range or monastery to train role-specific units. Click a house to assign/release workers. Lancers have extended reach; monks heal allies.
- Farm, warehouse, lumber camp, quarry reuse existing house artwork with visible labels for now. NPCs use simple waypoint/direct movement, not navigation meshes; citizens represent aggregate counts rather than individual simulation.
- This is a review prototype, not the final recruitment submission. Review and rewrite AI-assisted logic yourself according to recruitment rules.
- The original full world remains in scenes/world/main.tscn. F5 starts the playable Chapter I.
