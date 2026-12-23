# Chapter I V18 — placement, harvesting and worker fixes

## Performance
- Static, reusable placement/deployment ring textures replace per-frame draw_arc calls on the y-sorted world root.
- Transient effects draw on a separate layer, not the root.
- 617 original animated single-tile tree layers are replaced at runtime by lightweight Sprite2D visuals, using their exact existing horizontal eight-frame, 11 FPS sheets, transforms, and tree parents. Only trees in or near the current view update their frame; hidden/depleted trees skip work.
- 761 static collider nodes are outside the y-sorted rendering hierarchy. Collision geometry/layers remain unchanged.
- Sound effects are cached at startup before button callbacks.
- Keep still-valid cached navigation paths after obstacle changes; use bounded FIFO eviction and cache immutable terrain components. Failed routes and worker resource searches now have retries/bounds instead of repeatedly searching during the same frame.
- Resource selection checks sorted nearby candidates in small batches. Warehouses still expand storage; the castle is the only worker delivery point.
- FPS/CPU/physics monitor can be enabled with F3; disabled by default.

## Worker and progress fixes
- A worker no longer restarts an idle animation every time a work-site arrival is checked. Axe, pickaxe, knife and hammer animations play continuously.
- Pick up the entire resource drop (up to available storage capacity) rather than carrying five items at a time; walk to the castle entrance and deposit.
- Castle and building upgrades begin counting down immediately after approval. Existing builder capacity, costs and invasion restrictions remain. Builders still travel to the site and hammer when they arrive. New construction and demolition still start their actual work on arrival.
- Job progress visual refresh is throttled to 10 Hz.

## Verification
The authored map scene (main.tscn) retains the exact same SHA-256 as V17:
362617291807868e25493b3c41c5af276926702fb4c5eab3b55fdedaa728b8ef

The V18 headless regression exercises real Shop/House/Relocate callbacks, green/red placement cursor, post-mutation simulation frames, construction hammer and axe frame continuity, immediate upgrades, actual harvest/depletion, full-load castle delivery and demolition. It confirms 617 tree sprites, 761 static collider nodes and a one-time navigation graph build. The largest measured manually driven script frame in the final test was 4.983 ms (not GPU/render frame time). Five previous regression tests also pass, including the full princess escort, elevation rules, herd/worker simulation, navigation and cinematic/tutorial.

The available environment is headless; laptop GPU/graphics-driver behavior has not been verified. A few Godot resource cleanup warnings occur when some tests quit; no assertion failures were observed in the final suite. If freezing persists, run V18, press F3, and report FPS/CPU/physics readings or the Godot Debugger Errors output.

Suggested commit: V18 - Fix placement rendering, worker animations and castle deliveries
