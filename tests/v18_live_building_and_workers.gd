extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(120).timeout.connect(func():quit(2))

func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.menu.hide();g.dialogue.hide()
	var tree_count:=0
	for r in g.resources:
		if r.kind=="wood": tree_count+=1
	assert(g.streamlined_trees.size()==tree_count)
	assert(g.static_collision_root.get_child_count()>tree_count)
	print("Runtime sprites ",g.streamlined_trees.size()," trees; static collider nodes ",g.static_collision_root.get_child_count())
	g.phase=g.Phase.PREPARE;g.strategic_ready=true;g.overview=true
	g.tutorial_intro_seen=true;g.gathered=10;g.tutorial_step=1
	g.camera_goal=g.VILLAGE_VIEW
	g.camera.position=g.VILLAGE_VIEW;g.camera.zoom=Vector2.ONE*g.strategic_zoom
	g.camera.reset_smoothing();g.camera.force_update_scroll()
	g.set_physics_process(false);g.set_process(false);g.tutorial_guide.set_process(false)
	g.gold=290;g.wood=290;g.stone=290
	# Exercise the real shop and relocate callbacks, not just methods.
	g.open_shop();g.shop_items["house"].pressed.emit()
	g.tutorial_guide._process(0.1)
	assert(g.placing=="house")
	var spot:Vector2=g.tutorial_guide.suggested_point("build")
	assert(spot!=Vector2.INF and g.can_place(spot))
	g.update_placement_indicators(spot)
	assert(g.placement_indicator.visible and g.placement_indicator.global_position==spot)
	assert(g.placement_indicator.texture!=null and g.preview_valid)
	var max_frame_ms:=0.0
	for i in range(90):
		var start:=Time.get_ticks_usec()
		g._physics_process(1.0/60)
		g._process(1.0/60);g.tutorial_guide._process(1.0/60)
		g.update_placement_indicators(spot+Vector2((i%4)*32,0))
		max_frame_ms=maxf(max_frame_ms,(Time.get_ticks_usec()-start)/1000.0)
		await process_frame
	g.place_defense(spot)
	assert(g.build_jobs.size()==1)
	g.update_placement_indicators(spot)
	assert(not g.placement_indicator.visible)
	var job:Dictionary=g.build_jobs[0]
	var house:Node2D=job.node
	var builder:Dictionary
	for w in g.worker_nodes:
		if w.has("build_job"): builder=w
	assert(not builder.is_empty())
	# Send the builder to the construction site and test hammer frame continuity.
	var goal:Vector2=g.worker_work_point(builder,house.position,g.building_nav_rect(house),house.position+Vector2(0,38),house.get_instance_id())
	assert(goal!=Vector2.INF and g.valid_ground(goal))
	builder.node.global_position=goal
	g.clear_walk(builder.node)
	for i in range(90):
		g.move_workers(1.0/60)
		if builder.node.get_node("AnimatedSprite2D").animation=="Pawn_Interact Hammer": break
	var sprite:AnimatedSprite2D=builder.node.get_node("AnimatedSprite2D")
	assert(sprite.animation=="Pawn_Interact Hammer")
	sprite.set_frame_and_progress(1,0.5)
	g.move_workers(1.0/60)
	assert(sprite.animation=="Pawn_Interact Hammer" and sprite.frame==1 and sprite.frame_progress>=0.5)
	var observed:Dictionary={}
	for i in range(12):
		await create_timer(0.055).timeout
		g.move_workers(0.055)
		observed[sprite.frame]=true
	assert(observed.size()>=2,"Hammer animation must advance during construction")
	g.finish_job(job,builder)
	g.tutorial_step=2
	g.open_building(house)
	for child in g.building_column.get_children():
		if child is Button and child.text=="Relocate": child.pressed.emit();break
	assert(g.placing=="relocate")
	var dest:=Vector2.INF
	for y in range(-2784,-1840,32):
		for x in range(1472,3424,32):
			var p:=Vector2(x,y)
			if p.distance_to(spot)>180 and g.can_place(p,house) and g.valid_ground(p):
				dest=p;break
		if dest!=Vector2.INF: break
	assert(dest!=Vector2.INF)
	g.update_placement_indicators(dest)
	assert(g.placement_indicator.visible and g.preview_valid)
	g.place_defense(dest)
	assert(house.position==dest)
	for i in range(90):
		var start:=Time.get_ticks_usec()
		g._physics_process(1.0/60);g._process(1.0/60)
		max_frame_ms=maxf(max_frame_ms,(Time.get_ticks_usec()-start)/1000.0)
	# Immediate building upgrade while builder is deliberately far away.
	g.castle_level=2;g.wood=290;g.gold=290
	g.upgrade_building(house)
	assert(g.build_jobs.size()==1)
	job=g.build_jobs[0]
	for w in g.worker_nodes:
		if w.has("build_job"): builder=w
	builder.node.global_position=g.nav_world(g.nearest_cell(g.CASTLE_POS+Vector2(0,105)))
	builder.node.remove_meta("walk_path");builder.node.remove_meta("walk_arrived")
	var initial:float=job.left
	g.move_workers(0.1)
	assert(job.left<initial)
	assert(job.text.text.begins_with("Upgrade"))
	g.finish_job(job,builder)
	# Castle upgrade also starts before builder arrives.
	g.castle_level=1;g.wood=290;g.gold=290
	g.request_castle_upgrade()
	assert(g.castle_upgrade_pending and g.build_jobs.size()==1)
	job=g.build_jobs[0]
	for w in g.worker_nodes:
		if w.has("build_job"): builder=w
	initial=job.left
	g.move_workers(0.1)
	assert(job.left<initial)
	g.finish_job(job,builder)
	# Test an actual harvest, including the axe animation and full drop carry.
	g.wood=30
	var tree:Dictionary={}
	var closest:=INF
	for r in g.resources:
		if r.kind!="wood" or not r.ready: continue
		var distance:float=builder.node.global_position.distance_to(r.position)
		if distance<closest and not g.route_between(builder.node.global_position,r.position).is_empty():
			tree=r;closest=distance
	assert(not tree.is_empty())
	for w in g.worker_nodes:
		if not w.get("resource",{}).is_empty(): w.resource.reserved=false
		w.resource={};w.drop={};w.carry=0
	builder.resource=tree;tree.reserved=true;builder.wait=0.0
	builder.node.global_position=g.nav_world(g.nearest_cell(tree.position))
	builder.node.remove_meta("walk_path");builder.node.remove_meta("walk_arrived")
	sprite=builder.node.get_node("AnimatedSprite2D")
	for i in range(90):
		g.move_workers(1.0/60)
		if sprite.animation=="Pawn_Interact Axe": break
	assert(sprite.animation=="Pawn_Interact Axe")
	sprite.set_frame_and_progress(1,0.35);g.move_workers(1.0/60)
	print("Axe continuity ",sprite.animation," frame ",sprite.frame," progress ",sprite.frame_progress); assert(sprite.animation=="Pawn_Interact Axe" and sprite.frame==1 and sprite.frame_progress>=0.34)
	builder.wait=8.0
	g.move_workers(1.0/60)
	assert(not tree.ready and not tree.node.visible)
	assert(g.nav_graph_builds==1)
	var drop:Dictionary
	for d in g.drops:
		if d.kind=="wood": drop=d;break
	assert(not drop.is_empty())
	for w in g.worker_nodes:
		if w!=builder and not w.get("resource",{}).is_empty(): w.resource.reserved=false
	drop.reserved=true;builder.drop=drop
	var quantity:int=drop.amount
	builder.node.global_position=g.nav_world(g.nearest_cell(drop.position))
	builder.node.remove_meta("walk_arrived");builder.node.remove_meta("walk_path")
	for i in range(90):
		g.move_workers(1.0/60)
		if int(builder.get("carry",0))>0: break
	assert(builder.carry==quantity)
	var castle_door:Vector2=g.castle_approach()
	assert(g.storage_destination(builder.node.global_position)==castle_door)
	var old_wood:int=g.wood
	builder.node.global_position=castle_door
	g.clear_walk(builder.node)
	for i in range(240):
		g.move_workers(1.0/60)
		if builder.carry==0 and not builder.has("delivery_state"): break
	assert(g.wood>=old_wood+quantity and not builder.has("delivery_state"))
	# Demolish and simulate following frames with NPCs still running.
	g.demolish_building(house)
	assert(g.build_jobs.size()==1)
	job=g.build_jobs[0]
	for w in g.worker_nodes:
		if w.has("build_job"): builder=w
	g.finish_job(job,builder)
	for i in range(90):
		var start:=Time.get_ticks_usec()
		g._physics_process(1.0/60);g._process(1.0/60)
		max_frame_ms=maxf(max_frame_ms,(Time.get_ticks_usec()-start)/1000.0)
	assert(g.nav_full_initializations==1 and g.nav_graph_builds==1)
	print("PASS V18 actual UI, placement cursor, hammer/axe frames, immediate upgrades, tree harvest, full castle delivery, demolition. Max measured script frame ",max_frame_ms," ms")
	quit()
