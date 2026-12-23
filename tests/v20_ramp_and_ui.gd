extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false);g.set_physics_process(false);g.tutorial_guide.set_process(false)
	g.phase=g.Phase.PREPARE;g.overview=true;g.strategic_ready=true
	g.menu.hide();g.dialogue.hide()
	g.update_hud()
	await process_frame
	var bounds:Rect2=g.get_viewport_rect()
	for b in g.bottom.get_children():
		assert(bounds.encloses(b.get_global_rect()),str(b.text)+" is outside the viewport")
	print("PASS every HUD bottom button within 1280x720 viewport")
	var upper:=Vector2.INF
	var lower:=Vector2.INF
	var route:PackedVector2Array
	# Find two real 32px grid points through a legal elevation ramp.
	for c in g.nav_static_edges:
		var point:Vector2=g.nav_world(c)
		if g.nav.is_point_solid(c) or g.elevation_type(point)!=1: continue
		for adj in g.nav_static_edges[c]:
			var ramp:Vector2=g.nav_world(adj)
			if g.elevation_type(ramp)!=11 or g.nav.is_point_solid(adj): continue
			for end in g.nav_static_edges[adj]:
				var at:Vector2=g.nav_world(end)
				if g.elevation_type(at)==0 and not g.nav.is_point_solid(end):
					route=g.route_between(point,at)
					if route.size()>=2:
						upper=point;lower=at;break
			if upper!=Vector2.INF: break
		if upper!=Vector2.INF: break
	if upper==Vector2.INF:
		# Some authored ramps contain more than one ramp-cell in the graph.
		for c in g.nav_static_edges:
			var p:Vector2=g.nav_world(c)
			if g.nav.is_point_solid(c) or g.elevation_type(p)!=1: continue
			for adj in g.nav_static_edges[c]:
				if g.elevation_type(g.nav_world(adj))!=11 or g.nav.is_point_solid(adj): continue
				for y in range(-4,5):
					for x in range(-4,5):
						var dest:Vector2=g.nav_world(adj+Vector2i(x,y))
						if g.elevation_type(dest)!=0 or not g.valid_ground(dest): continue
						route=g.route_between(p,dest)
						if route.size()>=2:
							upper=p;lower=dest;break
					if upper!=Vector2.INF: break
				if upper!=Vector2.INF: break
			if upper!=Vector2.INF: break
	assert(upper!=Vector2.INF,"No ramp path found in map")
	var troop=g.recruit_actor("warrior",upper)
	assert(g.assign_troop(troop,lower))
	var count:int=g.nav_astar_searches
	for i in range(3000):
		var before:Vector2=troop.position
		g.troop_ai(troop)
		assert(g.step_allowed(before,troop.position))
		if troop.get_meta("assignment")=="patrol": break
	assert(troop.get_meta("assignment")=="patrol" and troop.position.distance_to(lower)<4)
	assert(g.elevation_type(troop.position)==0 and g.nav_astar_searches==count)
	print("PASS elevated guard travels down ramp to assigned lower patrol with no additional A*")
	for faction in g.WAVE_FACTIONS:
		var entry:Vector2=g.approach_spawn(g.ENEMY_APPROACH[faction],g.castle_approach())
		assert(entry!=Vector2.INF and g.valid_ground(entry))
		assert(not g.route_between(entry,g.castle_approach()).is_empty())
		if faction!="dragon":
			var base:Dictionary=g.create_enemy_base(faction,entry+Vector2(90,150))
			assert(not base.is_empty(),"Base did not find clearing: "+faction)
	print("PASS each faction entry on reachable land; all three ground faction camps placed")
	g.queue_free()
	await process_frame
	quit()
