extends Control
var scenes: Dictionary
var inventory: Dictionary = {}
var terrain: TileMapLayer
var limit: int = 8
var role: String = "warrior"
var entries: Array[Dictionary] = []
var selected: int = -1
var dragging: bool = false
var zoom: float = 1.0
var pan := Vector2.ZERO
var panning := false
var previews := Node2D.new()

func _ready() -> void:
	clip_contents=true
	add_child(previews)
	resized.connect(refresh)
	refresh()

func center() -> Vector2:
	return size*0.5+pan

func refresh() -> void:
	previews.position=center()
	previews.scale=Vector2.ONE*zoom
	for e in entries:
		e.sprite.position=e.pos
	queue_redraw()

func remaining(kind: String) -> int:
	var count := int(inventory.get(kind,0))
	for e in entries:
		if e.role==kind: count-=1
	return count

func add_unit(at: Vector2, kind: String) -> void:
	if not kind.contains(":"):
		for key in inventory:
			if str(key).begins_with(kind+":") and remaining(str(key))>0:
				kind=str(key)
				break
	var base_role := kind.get_slice(":",0)
	if entries.size()>=limit or not scenes.has(base_role) or remaining(kind)<=0: return
	var pawn: Node2D=scenes[base_role].instantiate()
	var source: AnimatedSprite2D=pawn.get_node("AnimatedSprite2D")
	var sprite:=AnimatedSprite2D.new()
	sprite.sprite_frames=source.sprite_frames
	sprite.scale=source.scale
	sprite.offset=source.offset
	pawn.free()
	previews.add_child(sprite)
	sprite.play("idle")
	entries.append({"pos":at,"role":kind,"sprite":sprite})
	refresh()

func load_layout(layout: Dictionary) -> void:
	for e in entries: e.sprite.queue_free()
	entries.clear()
	selected=-1
	for key in layout:
		var at: Vector2=key if key is Vector2 else Vector2((int(key)%8-3.5)*48,(floori(int(key)/8.0)-2)*48)
		add_unit(at,str(layout[key]))
	refresh()

func get_layout() -> Dictionary:
	var result: Dictionary={}
	for e in entries: result[e.pos]=e.role
	return result

func rotate_layout(angle: float) -> void:
	for e in entries: e.pos=e.pos.rotated(angle)
	refresh()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("658a49"))
	if is_instance_valid(terrain) and terrain.tile_set != null:
		var cells:=terrain.get_used_cells()
		if not cells.is_empty():
			var sample:=cells[floori(cells.size()/2.0)]
			var tile_size:=Vector2(terrain.tile_set.tile_size)*zoom
			for y in range(-ceili(size.y/tile_size.y)-1,ceili(size.y/tile_size.y)+2):
				for x in range(-ceili(size.x/tile_size.x)-1,ceili(size.x/tile_size.x)+2):
					var cell:=sample+Vector2i(x%5,y%5)
					var sid:=terrain.get_cell_source_id(cell)
					if sid<0: continue
					var atlas:=terrain.tile_set.get_source(sid) as TileSetAtlasSource
					if atlas==null: continue
					var region:=atlas.get_tile_texture_region(terrain.get_cell_atlas_coords(cell))
					draw_texture_rect_region(atlas.texture,Rect2(center()+Vector2(x,y)*tile_size,tile_size),Rect2(region))
	for i in range(entries.size()):
		var at: Vector2=center()+entries[i].pos*zoom
		draw_set_transform(at,0,Vector2(1,0.45)*zoom)
		draw_circle(Vector2.ZERO,20,Color(0,0,0,0.35))
		if i==selected: draw_arc(Vector2.ZERO,24,0,TAU,32,Color.GOLD,2)
	draw_set_transform(Vector2.ZERO)
	var stock_text := "Available: "
	for key in inventory: stock_text += "%s (%d)  " % [key, remaining(str(key))]
	draw_string(ThemeDB.fallback_font,Vector2(12,44),stock_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(12,22),"%d/%d | Click to add, drag to move, right click to remove, wheel zoom, middle drag pan" % [entries.size(),limit],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var at: Vector2=(event.position-center())/zoom
		if event.button_index==MOUSE_BUTTON_MIDDLE:
			panning=event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom*(1.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.91),0.4,2.5)
			refresh()
		elif event.button_index==MOUSE_BUTTON_LEFT or event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed:
				selected=-1
				for i in range(entries.size()-1,-1,-1):
					if at.distance_to(entries[i].pos)<32:
						selected=i
						break
				if event.button_index==MOUSE_BUTTON_RIGHT and selected>=0:
					entries[selected].sprite.queue_free()
					entries.remove_at(selected)
					selected=-1
				elif event.button_index==MOUSE_BUTTON_LEFT:
					if selected<0 and entries.size()<limit:
						add_unit(at,role)
						selected=entries.size()-1 if not entries.is_empty() and entries[-1].pos==at else -1
					dragging=selected>=0
			else: dragging=false
			refresh()
		accept_event()
	elif event is InputEventMouseMotion:
		if panning: pan+=event.relative
		elif dragging and selected>=0: entries[selected].pos=(event.position-center())/zoom
		refresh()
