extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(90).timeout.connect(func():quit(2))
func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	assert(g.ground.get_used_cells().size()==12199)
	assert(g.enemies.size()==2)
	assert(not g.enemies[0].sprite.flip_h and g.enemies[1].sprite.flip_h)
	print("ELEVATION: ",g.elevation_cells.size()," escort ",g.escort_route.size()," entry path ",g.terrain_path(g.nearest_cell(g.goblin_entry),g.nearest_cell(g.CASTLE_POS+Vector2(0,100))).size())
	assert(g.escort_route.size()>10)
	assert(not g.elevation_link(0,1) and g.elevation_link(1,0) and g.elevation_link(0,11))
	g.open_guide()
	assert(g.guide_overlay.visible)
	g.guide_overlay.hide()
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
	print("GATHERED ",g.gathered," worker ",g.worker_nodes[0].node.position," ",g.worker_nodes[1].node.position)
	assert(g.gathered>=10)
	assert(g.countdown==original_countdown)
	var pos=Vector2.ZERO
	for x in range(1472,3440,32):
		for y in range(-2784,-1820,32):
			if g.can_place(Vector2(x,y)):
				var a=g.nearest_cell(g.worker_nodes[0].node.position)
				var b=g.nearest_cell(Vector2(x,y)+Vector2(0,65))
				if not g.terrain_path(a,b).is_empty():
					pos=Vector2(x,y)
					break
		if pos!=Vector2.ZERO:break
	assert(pos!=Vector2.ZERO)
	g.gold=250
	g.wood=250
	g.stone=200
	g.placing="house"
	g.place_defense(pos)
	assert(g.build_jobs.size()==1 and g.placed_count==0)
	var b=g.buildings.back()
	assert(not b.get_meta("built"))
	for i in range(1000):
		g.move_workers(0.12)
		if i%50==0: await process_frame
		if g.build_jobs.is_empty(): break
	print("COMPLETED ",g.build_jobs.size(), " at ",pos)
	assert(g.build_jobs.is_empty() and b.get_meta("built") and g.placed_count==1)
	var blue=g.recruit_actor("warrior",g.TRAIN_CAMP+Vector2(10,90))
	var yellow=g.recruit_actor("warrior",g.TRAIN_CAMP+Vector2(40,90))
	yellow.rank=2
	assert(g.available_troop("warrior",1)==blue)
	assert(g.available_troop("warrior",2)==yellow)
	g.rank_filter=2;g.refresh_cards()
	assert("R2" in g.card_buttons["warrior"].text)
	g.armed_card="warrior";g.armed_rank=2
	g.deploy_card(g.TRAIN_CAMP+Vector2(0,120))
	assert(yellow.get_meta("assignment")!="camp" and blue.get_meta("assignment")=="camp")
	g.gold=300;g.wood=300
	g.request_castle_upgrade()
	assert(g.castle_upgrade_pending and g.build_jobs.size()==1)
	for i in range(1700):
		g.move_workers(0.12)
		if i%80==0: await process_frame
		if g.build_jobs.is_empty():break
	assert(g.castle_level==2)
	g.gold=0;g.wood=0
	g.gathered=60
	g.claim_missions()
	assert(g.mission_claimed.has("Supply stores"))
	g.mission_overlay.hide()
	print("PASS V7 elevation, opening character directions, guide, worker delivery, timed construction, rank-specific cards, castle upgrade, mission rewards")
	quit()
