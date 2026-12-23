extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(60).timeout.connect(func():quit(2))
func run():
	var scene=load("res://scenes/world/original_kingdom.tscn")
	var g=scene.instantiate()
	root.add_child(g)
	await process_frame
	g.phase=g.Phase.PREPARE
	g.strategic_ready=true
	g.overview=true
	g.hero.hide()
	g.add_farm_sources()
	g.gold=210;g.wood=177
	g.tutorial_done=true
	g.countdown=320
	var troop=g.recruit_actor("warrior",g.TRAIN_CAMP+Vector2(10,90))
	troop.rank=2;troop.hp=23;troop.experience=17
	g.make_resource_drop("wood",g.TRAIN_CAMP+Vector2(80,110),15)
	g.start_outpost()
	assert(g.outpost_started and g.outpost_guards.size()==2)
	assert(g.live_enemies()==2) # starting rescue goblins exist in this synthetic setup; excludes outpost
	for e in g.outpost_guards: e.take_damage(999)
	troop.position=g.outpost.position+Vector2(0,60)
	g.update_outpost()
	assert(g.outpost_captured)
	g.gold=210;g.wood=177
	g.save_checkpoint()
	assert(FileAccess.file_exists(g.SAVE_FILE))
	g.queue_free()
	await process_frame
	var restored=scene.instantiate()
	root.add_child(restored)
	await process_frame
	restored.load_checkpoint()
	assert(restored.phase==restored.Phase.PREPARE and restored.tutorial_done)
	assert(restored.gold==210 and restored.wood==177)
	assert(restored.troops.size()==1 and restored.troops[0].rank==2 and restored.troops[0].hp==23)
	assert(restored.drops.size()==1 and restored.sheep_nodes.size()==3)
	assert(restored.buildings.size()==8 and restored.worker_nodes.size()==2)
	assert(restored.outpost_captured)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(restored.SAVE_FILE))
	print("PASS peaceful checkpoint restore")
	quit()
