extends SceneTree

func _initialize():
	call_deferred("run")
	create_timer(90).timeout.connect(func():quit(2))

func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false);g.set_physics_process(false);g.tutorial_guide.set_process(false)
	g.menu.hide();g.dialogue.hide()
	g.phase=g.Phase.PREPARE;g.strategic_ready=true;g.overview=true
	g.tutorial_intro_seen=true;g.tutorial_done=true
	for e in g.enemies: e.queue_free()
	g.enemies.clear()
	g.gold=250;g.wood=250;g.stone=100
	g.camera_goal=g.VILLAGE_VIEW;g.camera.position=g.VILLAGE_VIEW;g.camera.zoom=Vector2.ONE*g.strategic_zoom;g.camera.reset_smoothing();g.camera.force_update_scroll()
	g.placing="house"
	var at:Vector2=g.tutorial_guide.suggested_point("build")
	assert(at!=Vector2.INF)
	g.place_defense(at)
	assert(g.build_jobs.size()==1)
	var job:Dictionary=g.build_jobs[0]
	var w:Dictionary={}
	for b in g.worker_nodes:
		if b.has("build_job"): w=b
	assert(not w.is_empty())
	var initial:float=job.left
	g.move_workers(0.1)
	assert(job.left<initial,"New construction should start immediately")
	g.set_physics_process(true)
	g.pause_menu.toggle()
	var prev:Vector2=w.node.global_position
	var remaining:float=job.left
	var countdown:float=g.countdown
	await create_timer(0.25,true).timeout
	assert(paused and job.left==remaining and g.countdown==countdown and w.node.global_position==prev)
	g.pause_menu.toggle()
	assert(not paused)
	g.set_physics_process(false)
	g.cancel_build_job(job)
	assert(g.build_jobs.is_empty())
	print("PASS immediate building timer, real pause/resume, cancellation")
	g.gold=50
	for b in g.worker_nodes:
		g.clear_worker_order(b)
		b.preference="wool"
	w=g.worker_nodes[0]
	var deposit:Dictionary={}
	var distance:=INF
	for item in g.resources:
		if item.kind=="gold" and item.ready and w.node.position.distance_to(item.position)<distance:
			distance=w.node.position.distance_to(item.position);deposit=item
	assert(not deposit.is_empty())
	g.request_extraction(deposit,0)
	assert(w.get("manual_target",{})==deposit and w.resource==deposit)
	var found:=false
	for i in range(5000):
		g.move_workers(1.0/60)
		if g.gold>=75:
			found=true;break
	assert(found,"Assigned gold was not delivered")
	print("PASS individual gold order, extraction, drop pickup and castle delivery")
	var goblin:Node2D=g.actual_islands.goblin
	g.open_enemy_scout("goblin")
	assert(g.scout_land==goblin)
	var actor:Node2D=g.island_garrisons.goblin[0].actor
	var old_pos:=actor.position
	g.update_garrisons(1.0)
	g.open_enemy_scout("elf")
	g.open_enemy_scout("goblin")
	assert(g.scout_land==goblin and g.island_garrisons.goblin[0].actor==actor)
	print("PASS same persistent island and actor across scouts, moved ",old_pos.distance_to(actor.position))
	g.scout_overlay.hide();g.map_overlay.hide()
	g.tutorial_done=false;g.tutorial_step=6;g.practice_countdown=0.01
	g.update_kingdom(0.02)
	assert(g.practice_started and g.wave_preview and g.enemies.size()==5)
	for e in g.enemies: assert(e.global_position.distance_to(goblin.global_position)<1000)
	print("PASS automatic five-goblin invasion begins from actual western base")
	await create_timer(10.5).timeout
	assert(g.phase==g.Phase.WAVE and not g.wave_preview)
	for e in g.enemies: assert(e.global_position.distance_to(g.wave_entry)<300 and e.activity)
	print("PASS five original actors landed on mainland west coast")
	for e in g.enemies: e.alive=false;e.queue_free()
	g.enemies.clear()
	g.update_kingdom(0.016)
	assert(g.tutorial_done and g.countdown==g.first_wave_delay)
	print("PASS tutorial completion and ten-minute timer")
	quit()
