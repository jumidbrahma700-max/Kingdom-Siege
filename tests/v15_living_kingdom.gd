extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(150).timeout.connect(func():quit(2))

func run():
	var game=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(game)
	await process_frame
	print("ESCORT ROUTE LENGTH ",game.escort_route.size())
	assert(not game.escort_route.is_empty(),"Forest must connect to the royal meeting")
	for i in range(1,game.escort_route.size()):
		assert(game.step_allowed(game.escort_route[i-1],game.escort_route[i]))
	var walls:=0
	var ramps:=0
	for cell in game.elevation_cells:
		var a:=Vector2(cell)*16+Vector2(8,8)
		if not game.is_land(a): continue
		for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			var b:Vector2=a+d*16
			if not game.is_land(b): continue
			var ea:int=game.elevation_type(a)
			var eb:int=game.elevation_type(b)
			if ea<0 or eb<0 or (ea>=0 and ea<10 and eb>=0 and eb<10 and ea!=eb):
				assert(not game.step_allowed(a,b) and not game.step_allowed(b,a))
				walls+=1
			if (ea>=10 and eb==ea-10) or (eb>=10 and ea==eb-10) or (ea>=10 and eb==ea-11) or (eb>=10 and ea==eb-11):
				if game.step_allowed(a,b): ramps+=1
	assert(walls>0 and ramps>0)
	print("WALL EDGES BLOCKED ",walls," RAMP EDGES VALID ",ramps)
	for b in game.buildings:
		if b.get_meta("kind","")=="house":
			assert(game.house_members(b)>0)
	for e in game.villagers+game.worker_nodes:
		assert(is_instance_valid(e.house))
		assert(game.valid_ground(e.home),"Home doorway must be walkable")
	for rank in range(1,5):
		game.rank_filter=rank
		game.refresh_cards()
		for r in game.card_buttons:
			assert(game.card_buttons[r].icon!=null)
	assert(game.rank_portrait("warrior",1)!=game.rank_portrait("warrior",2))
	# Simulate builder arriving and ending demolition. The building must stand until then.
	game.phase=game.Phase.PREPARE
	game.strategic_ready=true
	game.overview=true
	game.menu.hide()
	game.dialogue.hide()
	game.set_physics_process(false)
	var candidate: Node2D
	for b in game.buildings:
		if b.get_meta("kind")=="monastery": candidate=b;break
	assert(candidate!=null)
	game.demolish_building(candidate)
	assert(candidate in game.buildings and candidate.get_meta("under_construction"))
	assert(game.build_jobs.size()==1 and game.build_jobs[0].kind=="demolish")
	var job:Dictionary=game.build_jobs[0]
	var worker: Dictionary
	for w in game.worker_nodes:
		if w.has("build_job"): worker=w
	assert(not worker.is_empty())
	var goal:Vector2=candidate.position+Vector2(0,65)
	assert(not game.route_between(worker.node.global_position,goal).is_empty(),"Builder must reach worksite")
	game.finish_job(job,worker)
	assert(candidate not in game.buildings and game.build_jobs.is_empty())
	assert(game.valid_ground(candidate.position), "Demolition should reopen the cleared terrain")
	var source:Dictionary
	for r in game.resources:
		if r.kind=="wood" and r.ready and not game.route_between(game.worker_nodes[0].node.global_position,r.position).is_empty():
			source=r;break
	assert(not source.is_empty())
	game.request_extraction(source)
	assert(source in game.requested_resources)
	assert(source.reserved)
	game.make_resource_drop("wool",source.position,10)
	assert(game.drops[-1].node.get_child(0).texture.resource_path.ends_with("Wool.svg"))
	game.ensure_shepherd()
	assert(is_instance_valid(game.shepherd))
	var pasture:Vector2=game.choose_pasture()
	assert(pasture!=Vector2.ZERO)
	game.herd_state="outbound";game.pasture=pasture
	game.update_herd(0.1)
	for sheep in game.sheep_nodes:
		assert(sheep.herd_active and sheep.route_finder.is_valid())
		assert(not game.route_between(sheep.global_position,sheep.herd_goal).is_empty())
	print("PASS V15: legal ramp edges, escort route, occupied houses, ranked portraits, timed demolition, manual extraction, wool and herd routing")
	quit()
