# Kingdom Siege — Chapter I V6
Prototype for learning and testing. Original map scene unchanged.
Open project.godot in Godot 4.8 (tested headlessly). Start Chapter I. E or Continue reveals the current dialogue, then advances on a second press. WASD/arrow movement, Space attack, Q guard. After the royal escort, strategic view opens.
 
## Tutorial and economy
1. Rescue Elara, escort her and meet the king. 
2. Watch workers collect 10 resources (40 gold + 40 wood reward).
3. Build a house/tower (20 gold reward).
4. Select and relocate a building (30 food reward).
5. Train a warrior, deploy a troop, and open the map. Completion grants 60 gold, 60 wood and 10 reputation.
6. Only then does the 600-second invasion countdown run. Defend 3 waves; survivors gain XP.
Workers gather and drop physical resource piles, carry 5 units and deliver to castle or warehouse. Workers button cycles collection priorities. Wood regrows in 180 seconds if clear of buildings by 200 px; rock/gold deposits are finite. Farm supplies share the food total (wheat, milk, meat); wool is separate. Meat gathering requires explicitly selecting meat priority and uses a sheep. The farm's production points are simplified, not individual crop fields. Two sheep can reproduce, up to 6 per farm, every 60 seconds when enough food is available. Workers use existing axe/pickaxe/knife/carry animations and routefinding.
 
## Construction
Shop costs: house 20g/45w, tower 35g/55w/15s, barracks 45g/60w/20s, archery 45g/50w/15s, lumber camp 25g/30w, farm 20g/35w. Warehouse and quarry unlock at level 2; monastery level 3. Existing starting buildings are retained. Select a building to upgrade (50g/40w), relocate with snapped green/red preview or demolish with confirmation and half base-cost refund. Starting camp, range, farm and castle protected from removal/relocation except upgrades (avoids breaking the fixed tutorial layout); tower guards must return before moving a tower. Castle upgrade assigns the first worker and runs only while working at castle:
| Upgrade | Gold | Wood | Stone | Work time |
|---|---:|---:|---:|---:|
| 1 → 2 | 160 | 120 | 0 | 35 s |
| 2 → 3 | 240 | 180 | 90 | 45 s |
| 3 → 4 | 380 | 280 | 180 | 55 s |
| 4 → 5 | 550 | 400 | 280 | 65 s |
Upgrade warehouses for storage for later costs. Building upgrades are immediate in this prototype; castle upgrades take time. No new building art beyond the existing pack, so some buildings share graphics. Some early building functions are still simplified.
 
## Suggested chapter progression — design plan, not yet playable
- Chapter I: earn the title Chief of the Guard; repel 3 goblin waves; build economy. Make the player choose where to put scarce troops, and reward keeping named soldiers alive.
- Chapter II (Castle 2): Scout goblin territory, recover a stolen supply wagon, clear outposts, rescue captured workers. Suggested rewards: 100 gold, 80 wood, 20 reputation. Stone unlock; build walls and repair damaged defenses.
- Chapter III (Castle 3): Elf forest diplomacy and orc border conflict. Choose trade or battle for iron; unlock cavalry and axe warriors. Suggested reward: 150 gold, 100 stone, allied scout.
- Chapter IV (Castle 4): Reach dragon island, collect volcanic crystals, defend supply paths, build siege workshop. Suggested reward: 250 gold, 150 stone, siege blueprint.
- Chapter V (Castle 5): The Red Kingdom is the most advanced human kingdom. Its island should have fortified gates, layered walls, archers, elite knights and a powerful castle. The player must acquire allies and develop siege units first. Capture outer settlements, secure a supply route, capture the fortress, then raise the blue banner. Victory means conquering the island, not simply surviving additional waves.
- Castle 5 is an endgame goal; Red Kingdom, its playable island, diplomacy, conquest and later chapter missions are not implemented. The world atlas depicts existing islands and lists the uncharted Red Kingdom as a future rival.
 
## Testing and limitations
Headless test in tests/v6_smoke.gd verifies original terrain size, physical resource delivery, dialogue, tutorial timer gate, building placement/relocation/demolition, castle-level upgrade and map visibility. The real-time full intro, all three invasions, all resource priorities and UI layout have not been fully playtested. No persistent save/tutorial skip, tactical enemy resource theft beyond previous sheep raids, distinct iron/crystal production, or final conquest in V6. Review all AI-assisted scripts and implement your own final code in accordance with the IITG recruitment instructions (do not submit raw AI code).
At Castle level 2 and above, the castle panel can recruit additional workers from existing adult villagers for 35 gold and 20 food; capacity is castle level + 1. Castle repairs restore up to 100 HP for 20 wood in peacetime. Farm delivery figures count delivered products (food shares one storage balance).
