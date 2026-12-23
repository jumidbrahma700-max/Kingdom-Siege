extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(35).timeout.connect(func():quit(2))
func run():
	var game=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var original_count: int=game.troops.size()
	game.open_world_map()
	game.open_red_scout()
	await process_frame
	var island=game.red_scout_view.get_node("RedKingdom")
	assert(island.get_node("Terrain").get_used_cells().size()>1100)
	assert(island.defenders.size()==53)
	assert(island.civilians.size()==19)
	assert(island.workers.size()==8)
	var roles: Dictionary={}
	for soldier in island.defenders:
		assert(soldier.get_meta("faction")=="red")
		var role: String=soldier.get_meta("role")
		roles[role]=roles.get(role,0)+1
		if role in ["axe","heavy","cavalry","siege"]:
			assert(soldier.material is ShaderMaterial)
			assert(soldier.sprite_frames.has_animation("attack"))
			assert(soldier.sprite_frames.get_frame_count("attack")==6)
	assert(roles["axe"]==6 and roles["heavy"]==6 and roles["cavalry"]==4 and roles["siege"]==3)
	var walker: AnimatedSprite2D=island.civilians[1]
	var before: Vector2=walker.position
	await create_timer(0.6).timeout
	assert(walker.position!=before)
	game.set_red_scout_camera(Vector2(-900,-120),0.60)
	assert(game.red_scout_camera.position==Vector2(-900,-120))
	assert(game.red_scout_camera.zoom.is_equal_approx(Vector2.ONE*0.60))
	assert(game.troops.size()==original_count)
	game.red_scout.hide()
	assert(island.process_mode==Node.PROCESS_MODE_DISABLED)
	print("PASS: 53 defenders, 19 civilian/royal NPCs, 8 workers, elite red animations, expanded terrain, moving civilians, district camera and faction isolation")
	quit()
