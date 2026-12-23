extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	assert(g.ground.get_used_cells().size()==12199)
	assert(g.worker_nodes.size()==2 and g.sheep_nodes.size()==3)
	g.start_intro()
	assert(g.dialogue.visible)
	g._process(0.5)
	assert(g.dialogue.get_node("%DialogueText").visible_characters>0)
	g.dialogue.hide()
	g.phase=g.Phase.PREPARE
	g.overview=true
	g.strategic_ready=true
	g.hero.hide()
	g.add_farm_sources()
	var original_countdown: float=g.countdown
	for i in range(1000):
		g.move_workers(0.12)
		g.update_kingdom(0.12)
		if i%50==0: await process_frame
	print("GATHERED ",g.gathered," drops ",g.drops.size()," worker ",g.worker_nodes[0].node.position," ",g.worker_nodes[1].node.position)
	assert(g.gathered>=10)
	assert(g.countdown==original_countdown)
	var pos=Vector2.ZERO
	for x in range(1472,3440,32):
		for y in range(-2784,-1820,32):
			if g.can_place(Vector2(x,y)):
				pos=Vector2(x,y)
				break
		if pos!=Vector2.ZERO:break
	assert(pos!=Vector2.ZERO)
	g.gold=250
	g.wood=250
	g.stone=200
	g.placing="house"
	g.place_defense(pos)
	assert(g.placed_count==1)
	var b=g.buildings.back()
	var second=Vector2.ZERO
	for x in range(1472,3440,32):
		for y in range(-2784,-1820,32):
			if Vector2(x,y).distance_to(pos)>160 and g.can_place(Vector2(x,y),b):
				second=Vector2(x,y)
				break
		if second!=Vector2.ZERO:break
	assert(second!=Vector2.ZERO)
	g.move_building=b
	g.placing="relocate"
	g.place_defense(second)
	assert(g.relocated_count==1 and b.position==second)
	g.open_building(g.castle)
	g.gold=300;g.wood=300
	g.request_castle_upgrade()
	assert(g.castle_upgrade_pending)
	g.complete_castle_upgrade()
	assert(g.castle_level==2)
	g.open_world_map()
	assert(g.map_overlay.visible and g.map_seen)
	g.map_overlay.hide()
	g.demolish_building(b)
	assert(not g.buildings.has(b))
	print("PASS V6 map, dialogue, physical collection, countdown gate, placement, relocation, castle upgrade, world map and demolition")
	quit()
