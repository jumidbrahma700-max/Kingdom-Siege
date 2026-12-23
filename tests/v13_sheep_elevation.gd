extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(60).timeout.connect(func(): quit(2))

func run():
	var game = load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(game)
	await process_frame
	assert(game.sheep_nodes.size() == 3)
	for sheep in game.sheep_nodes:
		assert(sheep.terrain_step.is_valid())
		print("Pasture spawn: ", sheep.global_position, " elevation ", game.elevation_type(sheep.global_position))
		assert(game.is_land(sheep.global_position))
		assert(game.safe_sheep_spawn(sheep.global_position))
	var sheep = game.sheep_nodes[0]
	var found_cliff := false
	var found_ramp := false
	var cliff_from := Vector2.ZERO
	var cliff_to := Vector2.ZERO
	for c in game.elevation_cells:
		var center := Vector2(c) * 16.0 + Vector2(8,8)
		if not game.is_land(center):
			continue
		for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var neighbor: Vector2 = center + direction * 16.0
			if not game.is_land(neighbor):
				continue
			var a: int = game.elevation_type(center)
			var b: int = game.elevation_type(neighbor)
			if a > 0 and a < 10 and b == 0:
				assert(not sheep.can_walk(center, neighbor))
				assert(not sheep.can_walk(neighbor, center))
				found_cliff = true
				cliff_from = neighbor
				cliff_to = center
			if a >= 10 and b == 0:
				assert(sheep.can_walk(center, neighbor))
				assert(sheep.can_walk(neighbor, center))
				found_ramp = true
		if found_cliff and found_ramp:
			break
	assert(found_cliff and found_ramp)
	# Force a real sheep to try crossing a real cliff tile.
	sheep.global_position = cliff_from
	sheep.home = cliff_from
	sheep.destination = cliff_to
	sheep.state = "move"
	sheep.remaining = 5.0
	for i in range(70):
		await physics_frame
		assert(game.elevation_type(sheep.global_position) == 0)
		if sheep.state != "move":
			break
	assert(sheep.state != "move")
	print("PASS: actual sheep cannot cross cliff; ramps permitted both ways")
	var lamb = game.place_scene(game.SHEEP, game.FARM_POS + Vector2(70,100), 0.75)
	assert(lamb.terrain_step.is_valid())
	print("PASS: new/restored sheep inherit same terrain check")
	quit()
