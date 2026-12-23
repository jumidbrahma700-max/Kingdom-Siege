extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(120).timeout.connect(func():quit(3))
func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	print("MAP ",g.ground.get_used_cells().size()," trees/resources ",g.resources.size()," buildings ",g.buildings.size()+1," civilian ",g.villagers.size()," workers ",g.worker_nodes.size()," sheep ",g.sheep_nodes.size())
	assert(g.ground.get_used_cells().size()==12199)
	assert(g.buildings.size()+1==9)
	assert(g.sheep_nodes.size()==3)
	assert(g.villagers.size()==3 and g.worker_nodes.size()==2 and g.population()==5)
	assert(g.music_player.stream!=null and g.music_player.stream.loop)
	assert(not g.map_layout.get_node("EnemyIslands").visible)
	assert(g.card_buttons.size()==8)
	print("LAND ",g.valid_ground(g.HERO_START)," ",g.valid_ground(g.RESCUE_POS)," route ",g.escort_route.size()," first entry ",g.valid_ground(g.goblin_entry))
	assert(g.valid_ground(g.HERO_START) and g.valid_ground(g.RESCUE_POS))
	assert(g.escort_route.size()>10)
	assert(not g.valid_ground(Vector2(-2600,1400)))
	var a=g.nearest_cell(g.goblin_entry)
	var b=g.nearest_cell(g.CASTLE_POS+Vector2(0,100))
	print("GOBLIN PATH ",g.nav.get_point_path(a,b).size())
	assert(g.nav.get_point_path(a,b).size()>50)
	g.start_intro()
	assert(g.dialogue.visible and not g.hero.activity)
	assert(g.music_player.playing)
	g.advance_dialogue()
	await create_timer(1.8).timeout
	assert(g.dialogue.visible and g.camera.position.distance_to(g.RESCUE_POS)<2)
	g.advance_dialogue()
	g.advance_dialogue()
	await create_timer(1.8).timeout
	assert(g.phase==g.Phase.APPROACH and g.hero.activity)
	g.hero.position=g.RESCUE_POS-Vector2(150,0)
	await physics_frame
	await physics_frame
	assert(g.phase==g.Phase.RESCUE)
	for e in g.enemies:e.take_damage(1000)
	await physics_frame
	await physics_frame
	assert(g.phase==g.Phase.ESCORT)
	g.advance_dialogue()
	g.route_index=g.escort_route.size()
	g.princess.position=g.king.position+Vector2(-25,20)
	g.hero.position=g.king.position+Vector2(0,20)
	await physics_frame
	await physics_frame
	assert(g.phase==g.Phase.KING_TALK)
	for i in 3:g.advance_dialogue()
	await create_timer(13).timeout
	assert(g.strategic_ready and not g.hero.visible)
	print("TIMER ",g.countdown)
	for troop in g.troops:print("TROOP ",troop.unit_name," ",troop.position," ",troop.get_meta("assignment")," order ",troop.order)
	var guard=g.troops[0]
	var archer=g.troops[1]
	assert(guard.get_meta("assignment")=="patrol")
	assert(archer.get_meta("assignment")=="tower")
	var tower=archer.get_meta("tower")
	assert(archer.position.distance_to(tower.position+Vector2(0,g.TOWER_PLATFORM_Y))<2)
	g.select_troop(archer)
	g.release_guard()
	await create_timer(8).timeout
	print("RECALLED ARCHER ",archer.position," ",archer.get_meta("assignment"))
	assert(archer.get_meta("assignment")=="camp")
	g.armed_card="archer"
	g.deploy_card(g.tower_nodes[1].position+Vector2(0,g.TOWER_PLATFORM_Y))
	await create_timer(14).timeout
	print("NEW TOWER ",archer.position," ",archer.get_meta("assignment"))
	assert(archer.get_meta("assignment")=="tower")
	g.zoom_map(.01)
	assert(g.strategic_zoom>=.12)
	print("PASS original map, buildings, NPCs/workers, sheep, audio, cards, coast, path, intro, tower, recall, redeploy")
	quit()
