extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(120).timeout.connect(func():quit(2))

func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false);g.set_process(false)
	g.menu.hide();g.dialogue.hide()
	g.phase=g.Phase.PREPARE;g.overview=true;g.strategic_ready=true
	for enemy in g.enemies: enemy.queue_free()
	g.enemies.clear()
	for entry in g.villagers:
		entry.home_transfer=false
		entry.roam_wait=0.0
	var t=g.recruit_actor("warrior",g.TRAIN_CAMP+Vector2(0,100))
	t.set_meta("patrol_wait",0.0)
	var origin:Vector2=t.position
	t.set_meta("patrol_destination",g.local_roam_target(origin,t.order,102.0,28.0,65.0))
	var initial_requests:int=g.nav_route_requests
	var initial_searches:int=g.nav_astar_searches
	var initial_steps:int=g.nav_local_walk_steps
	var walked:=0.0
	var patrol_distance:=0.0
	# Simulate 30 seconds of local roaming/patrol, including real movement.
	# No autonomous jobs or active escort during the idle benchmark.
	var far_cell:Vector2i=g.nearest_cell(g.goblin_entry)
	for tick in range(1800):
		# An unrelated map edit must not make wandering agents request paths.
		if tick==800: g.apply_nav_updates({-1901:Rect2i(far_cell,Vector2i.ONE)})
		if tick==1000: g.apply_nav_updates({-1901:null})
		for v in g.villagers:
			var before:Vector2=v.node.global_position
			g.roam_civilian(v,1.0/60)
			var after:Vector2=v.node.global_position
			assert(g.step_allowed(before,after))
			assert(g.valid_ground(after))
			walked+=before.distance_to(after)
		var before:Vector2=t.global_position
		g.troop_ai(t)
		patrol_distance+=before.distance_to(t.global_position)
		assert(g.step_allowed(before,t.global_position))
		assert(g.valid_ground(t.global_position))
		for sheep in g.sheep_nodes:
			var old:Vector2=sheep.global_position
			sheep._physics_process(1.0/60)
			assert(g.step_allowed(old,sheep.global_position))
	assert(walked>100 and patrol_distance>25)
	assert(g.nav_route_requests==initial_requests and g.nav_astar_searches==initial_searches,"Wandering or patrol invoked A*")
	print("PASS 30 seconds idle roaming: civilian distance ",walked,", guard distance ",patrol_distance,", local steps ",g.nav_local_walk_steps-initial_steps,", zero route requests and zero A* searches")
	# Select one resource without invoking A*, then create a route on assignment.
	var w:Dictionary=g.worker_nodes[0]
	g.wood=10;g.gold=10;g.food=10
	var target:Dictionary=g.pick_worker_resource(w)
	assert(not target.is_empty())
	assert(g.nav_route_requests==initial_requests and g.nav_astar_searches==initial_searches)
	var node:Node2D=w.node
	node.remove_meta("walk_path");node.remove_meta("walk_arrived")
	var goal:Vector2=target.position
	var count:int=g.nav_route_requests
	var arrived:=false
	for tick in range(2400):
		var state:int=g.travel_node(node,goal,120,1.0/60)
		if state==2:
			arrived=true;break
	assert(arrived)
	assert(g.nav_route_requests-count==1,"Worker recalculated unchanged job")
	for tick in range(120): assert(g.travel_node(node,goal,120,1.0/60)==2)
	assert(g.nav_route_requests-count==1,"Completed job recalculated its path")
	print("PASS selected worker job: exactly one route request; no repeated pathfinding on arrival")
	target.reserved=false
	# Reassigning to castle creates a distinct route.
	var castle:Vector2=g.storage_destination(node.global_position)
	count=g.nav_route_requests
	arrived=false
	for tick in range(2400):
		if g.travel_node(node,castle,120,1.0/60)==2:
			arrived=true;break
	assert(arrived and g.nav_route_requests-count==1)
	print("PASS distinct castle delivery task: exactly one route request")
	# An explicit troop deployment is allowed to plan exactly once.
	var deploy_goal:=Vector2.INF
	for y in range(-2656,-2000,32):
		for x in range(1750,2750,32):
			var p:=Vector2(x,y)
			if p.distance_to(t.global_position)>100 and p.distance_to(t.global_position)<350 and g.valid_ground(p) and not g.route_between(t.global_position,p).is_empty():
				deploy_goal=p;break
		if deploy_goal!=Vector2.INF: break
	assert(deploy_goal!=Vector2.INF)
	count=g.nav_route_requests
	assert(g.assign_troop(t,deploy_goal))
	assert(g.nav_route_requests-count==1)
	var search_count:int=g.nav_astar_searches
	for tick in range(1200):
		g.troop_ai(t)
		if t.get_meta("assignment")=="patrol": break
	assert(t.get_meta("assignment")=="patrol","Guard did not reach its assigned post")
	assert(g.nav_astar_searches==search_count and g.nav_route_requests-count==1)
	print("PASS explicit troop deployment reused its assigned path through arrival")
	assert(g.nav_graph_builds==1 and g.nav_full_initializations==1)
	quit()
