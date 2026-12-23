extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(150).timeout.connect(func():quit(2))

func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.menu.hide()
	g.dialogue.hide()
	for e in g.enemies: e.queue_free()
	g.enemies.clear()
	g.phase=g.Phase.ESCORT
	g.princess.global_position=g.RESCUE_POS+Vector2(3.2,0)
	g.prepare_escort_route()
	assert(g.escort_route.size()>10)
	# She should wait for Commander, not wander ahead.
	g.hero.global_position=g.princess.global_position-Vector2(240,0)
	var waiting_at:Vector2=g.princess.global_position
	for i in range(30): g.advance_princess_escort(1.0/60)
	assert(g.princess.global_position==waiting_at)
	# Reproduce the reported stuck corner, walking the complete real route.
	var still:=0
	var walked:=0.0
	for i in range(1400):
		var before:Vector2=g.princess.global_position
		g.hero.global_position=before+Vector2(-55,0)
		g.advance_princess_escort(1.0/60)
		var after:Vector2=g.princess.global_position
		assert(g.step_allowed(before,after))
		assert(g.valid_ground(after))
		walked+=before.distance_to(after)
		if g.escort_arrived: break
		if before.distance_to(after)<0.001: still+=1
		else: still=0
		assert(still<90,"Princess has stopped before reaching the castle")
	assert(g.escort_arrived and g.princess.global_position.distance_to(g.escort_meeting)<3)
	print("PASS full 60 FPS escort from actual princess spawn, distance ",walked," to ",g.princess.global_position)
	# Commander comes into the meeting area and the real meeting state advances.
	g.hero.global_position=g.CASTLE_POS+Vector2(15,150)
	for i in range(240):
		g._physics_process(1.0/60)
		if g.phase==g.Phase.KING_TALK: break
	assert(g.phase==g.Phase.KING_TALK and g.dialogue.visible)
	assert(g.princess.global_position.distance_to(g.king.global_position)>=70)
	assert(g.hero.global_position.distance_to(g.princess.global_position)>=70)
	print("PASS royal dialogue and spacing")
	# Test dynamic route regeneration when a previously valid nav cell changes.
	g.dialogue.hide();g.phase=g.Phase.ESCORT
	g.princess.global_position=g.RESCUE_POS-Vector2(3.9,0)
	g.prepare_escort_route()
	var blocked:Vector2i=g.grid_cell(g.escort_route[3])
	g.nav.set_point_solid(blocked,true)
	g.navigation_revision+=1
	g.elevation_graph_dirty=true
	for i in range(1300):
		var before:Vector2=g.princess.global_position
		g.hero.global_position=before+Vector2(-45,0)
		g.advance_princess_escort(1.0/30)
		assert(g.step_allowed(before,g.princess.global_position))
		assert(g.valid_ground(g.princess.global_position))
		if g.escort_arrived: break
	assert(g.escort_arrived)
	print("PASS changed obstacle / replanned full 30 FPS escort")
	# Explicitly exercise detail-path recovery from a position near the failing corner.
	g.nav.set_point_solid(blocked,false)
	g.navigation_revision+=1;g.elevation_graph_dirty=true
	g.princess.global_position=Vector2(1342.512,-2576.435)
	g.prepare_escort_route(true)
	assert(not g.escort_route.is_empty())
	for i in range(1100):
		g.hero.global_position=g.princess.global_position+Vector2(-40,0)
		g.advance_princess_escort(1.0/30)
		if g.escort_arrived: break
	assert(g.escort_arrived)
	print("PASS fine-grid recovery from the original stuck position")
	g.queue_free()
	await process_frame
	quit()
