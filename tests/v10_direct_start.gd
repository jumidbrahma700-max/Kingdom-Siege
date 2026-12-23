extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(20).timeout.connect(func():quit(2))
func run():
	var game=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var start: Button
	for node in game.menu.find_children("*","Button",true,false):
		if node.text=="BEGIN CHAPTER": start=node
	assert(start!=null)
	start.pressed.emit()
	await process_frame
	assert(not game.menu.visible)
	assert(game.dialogue.visible)
	assert(game.hud.visible)
	assert(not game.cinematic)
	assert(not game.map_layout.get_node("EnemyIslands").visible)
	assert(game.camera.zoom.x==2.0)
	assert(game.map_layout.has_node("EnemyIslands/RedKingdom"))
	print("PASS: Begin Chapter directly opens original forest dialogue; no title cinematic; Red Kingdom retained.")
	quit()
