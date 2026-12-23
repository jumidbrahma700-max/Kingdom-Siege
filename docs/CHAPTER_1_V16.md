# V16 — Princess escort pathfinding hotfix

The original V15 escort stalled around (1342.5, -2576.4) because it advanced to a new waypoint before reaching the exact previous coordinate. This left Elara on the wrong side of a cliff corner.

V16 builds the escort route from Elara's current position when she is rescued. She walks without skipping waypoint corners, uses the existing terrain and obstacle grid, and recalculates when navigation changes. If a segment becomes blocked, the recovery route uses an A* graph of actual 16-pixel terrain tile centers. She waits when the Commander falls behind (155 world pixels), and the objective explicitly changes to approaching the king only after she has reached the meeting location. Empty routes no longer count as arrival. Royal spacing, cliff restrictions and the V14 cinematic remain unchanged. The short royal walk also reaches its exact waypoint before advancing.

Validation: tests/v16_princess_escort.gd simulates the full original escort at 60 FPS from the displaced rescue position, verifies intentional waits, arrival and royal dialogue spacing, blocks a route cell to test dynamic replanning at 30 FPS, and tests the recovery graph directly from the reported stuck location. These were automated simulation tests, not a complete manual campaign playthrough.
