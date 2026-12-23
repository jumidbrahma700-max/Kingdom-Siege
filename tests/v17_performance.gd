extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(120).timeout.connect(func():quit(2))

func candidate(g, ignore: Node2D=null) -> Vector2:
	for y in range(-2784,-1840,32):
		for x in range(1472,3424,32):
			var p:=Vector2(x,y)
			if is_instance_valid(ignore) and p.distance_to(ignore.position)<200: continue
			if not g.can_place(p,ignore) or not g.valid_ground(p): continue
			if not g.route_between(g.worker_nodes[0].node.global_position,p+Vector2(0,65)).is_empty(): return p
	return Vector2.INF

func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.menu.hide();g.dialogue.hide()
	g.phase=g.Phase.PREPARE;g.strategic_ready=true;g.overview=true
	g.wood=10000;g.gold=10000;g.stone=10000
	assert(g.nav_full_initializations==1 and g.nav_graph_builds==1)
	var p:=candidate(g)
	assert(p!=Vector2.INF)
	var revision:int=g.navigation_revision
	var cells:int=g.nav_cells_changed
	g.placing="house"
	var start:=Time.get_ticks_usec()
	g.place_defense(p)
	var build_ms:float=(Time.get_ticks_usec()-start)/1000.0
	assert(g.build_jobs.size()==1)
	var job:Dictionary=g.build_jobs[0]
	var house:Node2D=job.node
	assert(g.nav.is_point_solid(g.grid_cell(p)))
	assert(g.navigation_revision>revision and g.nav_cells_changed-cells<=20)
	var worker:Dictionary
	for w in g.worker_nodes:
		if w.has("build_job"): worker=w
	assert(not worker.is_empty())
	g.finish_job(job,worker)
	var dest:=candidate(g,house)
	assert(dest!=Vector2.INF)
	cells=g.nav_cells_changed
	g.move_building=house;g.placing="relocate"
	start=Time.get_ticks_usec()
	g.place_defense(dest)
	var move_ms:float=(Time.get_ticks_usec()-start)/1000.0
	assert(house.position==dest)
	assert(g.nav.is_point_solid(g.grid_cell(dest)))
	assert(not g.nav.is_point_solid(g.grid_cell(p)))
	assert(g.nav_cells_changed-cells<=40)
	start=Time.get_ticks_usec()
	var route:PackedVector2Array=g.route_between(g.goblin_entry,g.CASTLE_POS+Vector2(0,95))
	var path_ms:float=(Time.get_ticks_usec()-start)/1000.0
	assert(not route.is_empty())
	for i in range(1,route.size()): assert(g.step_allowed(route[i-1],route[i]))
	g.demolish_building(house)
	assert(g.build_jobs.size()==1)
	job=g.build_jobs[0]
	for w in g.worker_nodes:
		if w.has("build_job"): worker=w
	start=Time.get_ticks_usec()
	g.finish_job(job,worker)
	var demolish_ms:float=(Time.get_ticks_usec()-start)/1000.0
	assert(not g.nav.is_point_solid(g.grid_cell(dest)))
	assert(g.nav_full_initializations==1 and g.nav_graph_builds==1)
	# Overlapping dynamic blockers must not reopen cells prematurely.
	var c:Vector2i=g.grid_cell(dest)
	var rect:=Rect2i(c,Vector2i.ONE)
	g.apply_nav_updates({-101:rect,-102:rect})
	assert(g.nav.is_point_solid(c) and g.elevation_graph.is_point_disabled(g.nav_id(c)))
	g.apply_nav_updates({-101:null})
	assert(g.nav.is_point_solid(c))
	g.apply_nav_updates({-102:null})
	assert(not g.nav.is_point_solid(c) and not g.elevation_graph.is_point_disabled(g.nav_id(c)))
	# Resource depletion and regrowth update just their own footprint.
	for item in g.resources:
		if item.kind=="wood" and item.ready and g.nav_base_walkable.has(g.grid_cell(item.position)) and g.nav_block_counts.get(g.grid_cell(item.position),0)==1:
			var at:Vector2i=g.grid_cell(item.position)
			item.ready=false;g.update_resource_navigation(item)
			assert(not g.nav.is_point_solid(at))
			item.ready=true;g.update_resource_navigation(item)
			assert(g.nav.is_point_solid(at))
			break
	assert(g.nav_graph_builds==1)
	print("PASS V17 actual build ",build_ms," ms; relocation ",move_ms," ms; route ",path_ms," ms; demolition ",demolish_ms," ms; overlapping blockers and resource regrowth")
	quit()
