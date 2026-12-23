# Kingdom Siege — Chapter I (review prototype)

## Open
1. Extract the ZIP to a new folder (do not overwrite your existing Git project).
2. Import project.godot in Godot 4.x (tested with Godot 4.8 headless).
3. Press F6 on chapter_one.tscn or F5 to start the game.
4. Your original world and enemy islands are still in scenes/world/main.tscn. The new chapter is the default startup scene and uses a smaller focused forest/village layout with the same shared terrain and building assets.

## Play
- WASD or arrows: control the commander. Initial camera remains fixed.
- Approach the princess, read her dialogue, and press Continue (or E).
- Space: attack; Q: guard. Defeat both goblins and escort her east along the road to the king.
- After appointment as chief, Tab switches between RPG and kingdom command view. Your hero wanders near the castle during kingdom view.
- Click a guard/roster entry then click a ground position. Patrol toggles two-point patrol.
- Train warrior (30 gold + 18 food) or archer (40 gold + 20 food). Queue takes 3 seconds per soldier and holds four waiting recruits.
- A house adds 20 troop slots. Place towers for automatic attacks; houses and towers require wood/gold. Click an open position inside the village.
- In RPG view approach a tree/gold deposit and press E to gather. Trees regrow if space is not occupied. Passive income occurs every five seconds.
- Survive three progressively larger monster waves. The second wave includes a sheep-stealing raider with an alert. Protect livestock to keep food production and reputation.
- Guards gain XP from surviving waves; upgrade with 10 XP + 25 gold. Blue -> yellow -> purple gives damage and health bonuses.
- Victory and defeat screens offer restart.

## Asset organization
- assets/spritesheets/characters/enemies/organized: full aligned sheets for goblin warrior, archer, slime (three directions), orc, elf and dragon.
- scenes/enemies: individual editable CharacterBody2D monster scenes with SpriteFrames, collision shape, AI-ready stats.
- scenes/legacy: your prior custom enemy scene experiments preserved.
- scripts/combat/chapter_actor.gd: movement, animation, damage and hit timing.
- scripts/world/chapter_one.gd: tutorial, spawn logic, wave rules, UI and commands.
- scripts/resources/sheep.gd: randomized idle/graze/wander, bounded by home radius. Sheep has three animations: idle 6, move 4, graze 12 (22 total).
- data/troops/upgrade_frames: alternate faction colors for upgraded guards.
- docs/prior_notes: previous project notes.

## Relative sizes
Visible frame height at idle (not the entire transparent sprite cell):
Commander 56 px; goblin warrior 46; goblin archer 44; slime 30; elf 54; orc 70; dragon 94. All enemy cells are 229 x 229 and the scene scales the visible sprite/feet origin against the commander. The dragon scene is prepared for a later chapter, not spawned in the basic three-wave sequence.

## Testing
Godot 4.8 headless import and startup succeeded. The original main.tscn loads. tests/chapter_smoke.gd verifies 23 integration checks: actual movement/attack damage, dialogue progression, sheep wandering, training, building, army AI, promotion, wave/raid creation and victory. The test teleports the hero/escort to shorten travel and directly defeats later-wave enemies to verify state changes; it is not a complete hands-on balance playtest.

Run: godot --headless --path . --fixed-fps 60 --script res://tests/chapter_smoke.gd

## Prototype boundaries
This is a review build, not a finished submission. No save/load, multiplayer, dynamic council management, full pathfinding, dragon boss mission, large-world quest travel, advanced worker gathering UI, full building upgrading or enemy territorial settlements yet. Some code and new enemy/NPC art were produced with AI assistance. The recruitment instruction forbids raw AI code: study the systems, rewrite/implement your own version as required, and verify permission for any additional assets before submitting. Preserve original asset creator licensing. Do not publish the bundled asset pack as a standalone public download.
