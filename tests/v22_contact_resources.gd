extends SceneTree

func _initialize():
	call_deferred("run")
	create_timer(120).timeout.connect(func():quit(2))

func rect_distance(rect: Rect2,at: Vector2) -> float:
	return at.distance_to(at.clamp(rect.position,rect.end))

func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false);g.set_physics_process(false);g.tutorial_guide.set_process(false)
	g.menu.hide();g.dialogue.hide()
	g.phase=g.Phase.PREPARE;g.strategic_ready=true;g.overview=true;g.tutorial_done=true
	for e in g.enemies: e.queue_free()
	g.enemies.clear()
	for w in g.worker_nodes:
		g.clear_worker_order(w);w.preference="none"
	var yields:Dictionary={}
	for item in g.resources:
		if not item.get("farm",false):
			assert(item.yield==g.RESOURCE_VARIANTS[item.variant][0])
			yields[item.variant]=item.yield
	assert(yields.size()==14,"All four tree, six gold and four stone variants expected")
	print("PASS unique resource values by variant: ",yields)
	var w:Dictionary=g.worker_nodes[0]
	# Choose a starting house and let a worker genuinely follow its route and dock.
	var house:Node2D
	for b in g.buildings:
		if b.get_meta("kind")=="house": house=b;break
	assert(house!=null)
	var goal:Vector2=g.worker_work_point(w,house.global_position,g.building_nav_rect(house),house.global_position+Vector2(0,38),house.get_instance_id())
	assert(goal!=Vector2.INF)
	var arrived:=false
	for i in range(1800):
		if g.worker_walk(w,goal,1.0/60,"Pawn_Run Hammer","Pawn_Interact Hammer"):
			arrived=true;break
	assert(arrived)
	var dist:=rect_distance(g.collision_rect(house),w.node.global_position)
	assert(absf(dist-g.WORKER_CONTACT_GAP)<0.1)
	var searches:int=g.nav_astar_searches
	for i in range(120):
		assert(g.worker_walk(w,goal,1.0/60,"Pawn_Run Hammer","Pawn_Interact Hammer"))
	assert(g.nav_astar_searches==searches)
	print("PASS house hammering at actual collision edge: ",dist,"px; no repeated A*")
	g.release_work_point(w)
	# Return to safe ground automatically before a different task.
	var dock:Dictionary=w.node.get_meta("worker_contact")
	var retreat:Vector2=dock.anchor
	for i in range(180):
		if g.worker_walk(w,retreat,1.0/60,"Pawn_Run"): break
	assert(g.valid_ground(w.node.global_position) and not w.node.has_meta("worker_contact"))
	print("PASS safe retreat from close contact")
	for kind in ["wood","gold","stone"]:
		g.gold=0;g.wood=0;g.stone=0
		g.clear_worker_order(w)
		var items:Array=[]
		for item in g.resources:
			if item.kind==kind and item.ready: items.append(item)
		items.sort_custom(func(a,b):return w.node.position.distance_squared_to(a.position)<w.node.position.distance_squared_to(b.position))
		var item:Dictionary={}
		for candidate in items:
			g.request_extraction(candidate,0)
			if w.get("resource",{})==candidate:
				item=candidate;break
		assert(not item.is_empty(),"Reachable "+kind+" expected")
		var plan:Dictionary=w.work_plan
		var tool:="Axe" if kind=="wood" else "Pickaxe"
		arrived=false
		for i in range(3600):
			if g.worker_walk(w,plan.anchor,1.0/60,"Pawn_Run "+tool,"Pawn_Interact "+tool):
				arrived=true;break
		assert(arrived,kind+" arrival")
		dist=rect_distance(g.collision_rect(item.node),w.node.global_position)
		assert(absf(dist-g.WORKER_CONTACT_GAP)<0.1)
		var sp:AnimatedSprite2D=w.node.get_node("AnimatedSprite2D")
		sp.set_frame_and_progress(2,0.0)
		g.worker_tree_strike(w)
		var visual:CanvasItem=item.node.get_node("AnimatedTreeSprite") if kind=="wood" else item.node.get_node("AnimatedSprite2D")
		assert(visual.material.get_shader_parameter("flash")>0.9)
		await create_timer(0.20).timeout
		assert(visual.material.get_shader_parameter("flash")<0.1)
		var value:int=g.resource_yield(item)
		w.wait=8.0
		g.move_workers(1.0/60)
		assert(not item.ready and not item.node.visible and item.remaining==0,kind+" depleted")
		assert(not g.nav_footprints.has(item.node.get_instance_id()))
		assert(item.regrow==180.0 if kind=="wood" else item.regrow==-1.0)
		assert(w.drop.amount==value)
		var delivered:=false
		for i in range(5000):
			g.move_workers(1.0/60)
			if int(g.get(kind))>=value:
				delivered=true;break
		assert(delivered,kind+" delivered")
		# Finish the 1-second indoor wait and leave the castle for next test.
		for i in range(180):
			g.move_workers(1.0/60)
			if not w.has("delivery_state"): break
		assert(not w.has("delivery_state"))
		print("PASS ",kind," contact ",dist,"px, strike flash reset, full depletion, drop ",value," and delivery")
	print("V22 contact and extraction checks complete.")
	quit()
