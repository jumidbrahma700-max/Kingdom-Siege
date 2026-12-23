extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(70).timeout.connect(func():quit(2))
func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.phase=g.Phase.PREPARE
	g.overview=true
	g.strategic_ready=true
	g.hero.hide()
	g.hero.activity=false
	# Drop tutorial enemies; simulate first wave in strategy mode.
	for e in g.enemies:
		e.queue_free()
	g.enemies.clear()
	var t=g.recruit_actor("warrior",g.TRAIN_CAMP+Vector2(0,100))
	t.set_meta("patrol_destination",t.position+Vector2(-55,0))
	t.set_meta("patrol_wait",0.0)
	await create_timer(.45).timeout
	print("PATROL ",t.velocity.length()," animation ",t.sprite.animation," anim speed ",t.sprite.speed_scale)
	assert(t.velocity.length()>10 and t.velocity.length()<t.speed*0.6)
	var idle_seen=false
	for i in range(30):
		await create_timer(.15).timeout
		if t.sprite.animation=="idle" and t.get_meta("patrol_wait",0.0)>0: idle_seen=true
	assert(idle_seen)
	assert(g.storage_icon.texture!=null and g.timer_icon.texture!=null and g.reputation_row.get_child(0).texture!=null)
	var assets=["alarm","bow","build","click","dialogue","impact","step","sword","train"]
	for key in assets:assert(ResourceLoader.exists("res://assets/audio/sfx/"+key+".wav"))
	g.play_ui_sound("alarm")
	assert(g.audio_world.get_child_count()>0)
	g.countdown=.01
	await create_timer(.5).timeout
	assert(g.wave_preview and g.wave==1 and g.enemies.size()==2)
	await create_timer(6.5).timeout
	assert(not g.wave_camera_locked)
	await create_timer(15).timeout
	assert(g.phase==g.Phase.WAVE)
	assert(g.enemies[0].activity and g.enemies[1].activity)
	print("PASS patrol slow walk/idle, HUD icons, audio streams, first goblin wave preview")
	quit()
