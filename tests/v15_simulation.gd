extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(150).timeout.connect(func():quit(2))
func run():
	var game=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.menu.hide();game.dialogue.hide()
	game.phase=game.Phase.PREPARE
	game.overview=true
	game.strategic_ready=false
	game.royals_entering=true
	game.princess.global_position=game.escort_route[-1]
	game.hero.global_position=game.CASTLE_POS+Vector2(-100,140)
	for i in range(320):
		game.move_civilians(0.05)
		if not game.royals_entering:break
	print("Royals finished? ",not game.royals_entering," ",game.king.global_position," ",game.princess.global_position," ",game.hero.global_position)
	assert(not game.royals_entering)
	# Set up farm and a shepherd, then step live motion over the outward/grazing/returning cycles.
	game.add_farm_sources()
	game.herd_clock=0.0
	var visited:Dictionary={}
	for i in range(4500):
		game.update_herd(0.1)
		for sheep in game.sheep_nodes:
			if sheep.herd_active: sheep.follow_herd(0.1)
		visited[game.herd_state]=true
		if game.herd_bonus and game.herd_state=="farm": break
		if i%500==0: print("Herd ",i," ",game.herd_state," target ",game.pasture," sheep ",game.sheep_nodes[0].global_position)
	print("Herd states ",visited, " bonus ", game.herd_bonus)
	assert(visited.has("outbound") and visited.has("grazing") and visited.has("returning") and game.herd_state=="farm")
	# Assign a real worker to wood and simulate extraction + nearby drop collection.
	var src:Dictionary={}
	for r in game.resources:
		if r.kind=="wood" and r.ready and not r.get("reserved",false) and not game.route_between(game.worker_nodes[0].node.global_position,r.position).is_empty():
			src=r;break
	assert(not src.is_empty())
	game.request_extraction(src)
	for i in range(3000):
		game.move_workers(0.05)
		if not src.ready: break
	print("Worker harvested ",not src.ready)
	assert(not src.ready)
	var demolition:Node2D
	for b in game.buildings:
		if b.get_meta("kind")=="monastery": demolition=b;break
	game.demolish_building(demolition)
	assert(demolition in game.buildings)
	for i in range(1600):
		game.move_workers(0.05)
		if demolition not in game.buildings: break
	assert(demolition not in game.buildings,"Builder should reach and complete timed demolition")
	print("PASS V15 simulation: royals, full grazing cycle, actual harvesting and physical demolition")
	quit()
