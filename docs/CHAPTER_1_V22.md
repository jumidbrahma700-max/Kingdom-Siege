# Kingdom Siege — Chapter I V22

- Workers use their original A* assignment route to a legal nearby waypoint, then a short checked approach to the actual collision perimeter. They stop 9 pixels beyond the collision rectangle (body clearance), face the object, and only then animate harvesting or hammering. They return along the same segment to the ordinary navigation grid when dismissed or reassigned. Placement and regrowth avoid blocking a worker's active contact corridor.
- Tree and mineral collision footprints reflect the original sprite variants. Every pickaxe/axe impact at animation frame 2 flashes the object white, returning to normal in 0.13 seconds. When extraction completes, the object disappears with a small dust effect, its collision and navigation footprint are released, and the worker collects and delivers its full resource drop to the castle.
- Each tree regrows after 180 seconds if the ground is clear. Gold and stone deposits are exhausted in a single completed mining job and do not regrow. Saved V21 ready deposits migrate to a single extraction; already-depleted deposits stay depleted.

## Initial balancing
| Asset variant | Yield |
| --- | ---: |
| Tree 4 (small) | 15 wood |
| Tree 3 (medium) | 20 wood |
| Tree 1 (large) | 35 wood |
| Tree 2 (giant) | 45 wood |
| Gold variants 1–6 | 20, 22, 35, 40, 55, 70 gold |
| Rock variants 1, 3, 2, 4 (ascending size) | 15, 25, 35, 45 stone |

The values are initial tuning choices based on visible sizes; change RESOURCE_VARIANTS in scripts/world/original_kingdom.gd to rebalance. Selecting a deposit shows its size and exact yield. The authored map and artwork are unchanged.

## Verification
The V22 headless contact test verifies all 14 resource variants, house contact, safe retreat, tree/gold/stone arrival at 9 px clearance, white flash/reset, depletion, navigation footprint removal, quantity of drop and castle delivery. Previous V18–V21 regression tests passed (placement, builder/axe animation, upgrades, pathfinding, pause, island scouts and tutorial). Full visual review on the laptop remains recommended.
