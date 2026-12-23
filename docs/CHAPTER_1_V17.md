# Kingdom Siege Chapter I — V17 performance update

The original V16 map, Tiny Swords artwork, cinematic, troops, resources, NPCs, and gameplay are retained.

## Changes
- Cache the immutable 63,600-cell terrain grid and elevation edge graph.
- Add reference-counted dynamic obstacle footprints. Construction, moving buildings, demolition, harvesting and regrowth update affected cells and nearby diagonal connections only; overlapping footprints remain blocked until every obstruction is removed.
- Keep valid active paths when unrelated obstacles change; cache bounded terrain paths and clear them when the walkable grid changes.
- Index resources spatially, prioritize nearby worker goals, and defer idle-worker retries.
- Cache placement preview legality and tutorial pointer search; avoid redundant HUD layout updates, update HUD at 10 Hz and resource-regrowth checks at 5 Hz while preserving elapsed time.
- Preserve ramp-only elevation rules and the V16 princess escort recovery.

## Measured in Godot 4.8 headless
Same benchmark, V16 versus V17 (milliseconds; single measured runs, not guaranteed device FPS):

| Operation | V16 | V17 |
| --- | ---: | ---: |
| First route after navigation rebuild (first iteration) | 3204.489 | 2.390 |
| Rebuild/reconcile (first iteration) | 33.255 | 1.724 |
| 200 placement checks | 19.100 | 1.302 |
| 8 worker resource selections | 29.606 | 2.245 |
| Scene startup | 6577.648 | 6327.457 |

V17 actual operations: build 2.197 ms, relocate 0.672 ms, subsequent route 1.908 ms, demolish 2.370 ms. These are script call timings, not renderer frame-time measurements. Performance on a laptop depends on hardware, display settings, and workload.

## Regression tests
- v17_performance: actual build, move, demolition, overlap accounting, resource regrowth, no repeated graph initialization.
- v16_princess_escort: complete escort at 60 and 30 FPS, route replanning, stuck-corner recovery and royal spacing.
- v15_living_kingdom: elevation walls and ramps, house residents, card colors, manual extraction, herd routes.
- v15_simulation: royals, grazing cycle, harvesting, builder demolition.
- v14_cinematic_tutorial: cinematic return, title/UI/audio fade, atlas and shop tutorial.

All five passed. Tests were headless; renderer/GPU performance has not been measured.

## Suggested Git commit
`Optimize terrain navigation and local building updates (V17)`
