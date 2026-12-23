extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(25).timeout.connect(func():quit(2))
func run():
	var game=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.open_world_map()
	await process_frame
	await process_frame
	assert(game.map_overlay.visible)
	assert(not game.red_scout.visible)
	var image: TextureRect=game.atlas_map_image
	var hit: Button=game.atlas_red_hit
	var marker: Button=game.atlas_red_marker
	assert(image.texture.resource_path.ends_with("WorldMap_AllKingdoms.png"))
	assert(image.texture.get_size()==Vector2(4080,3360))
	assert(hit.is_visible_in_tree() and marker.is_visible_in_tree())
	assert(hit.size.x>70 and hit.size.y>25)
	var map_rect:=Rect2(Vector2.ZERO,image.size)
	assert(map_rect.encloses(hit.get_rect()))
	assert(map_rect.encloses(marker.get_rect()))
	print("Atlas bounds ",image.size," hit ",hit.get_rect()," marker ",marker.get_rect())
	hit.pressed.emit()
	assert(game.red_scout.visible)
	assert(game.red_scout_view.has_node("RedKingdom"))
	game.red_scout.hide()
	marker.pressed.emit()
	assert(game.red_scout.visible)
	assert(not game.map_layout.get_node("EnemyIslands").visible)
	assert(game.RANK_LABELS==["Blue","Yellow","Purple","Black"])
	print("PASS: six-island map texture, visible red hotspot aligned to map, marker click and independent scout")
	quit()
