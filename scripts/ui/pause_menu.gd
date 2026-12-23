extends CanvasLayer
## Separate from the gameplay canvas: only these controls process while paused.
var game: Node2D
var button: Button
var overlay: ColorRect
var resume: Button

func setup(g: Node2D) -> void:
	game=g
	layer=40
	process_mode=Node.PROCESS_MODE_ALWAYS
	var root:=Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button=g.make_button("Ⅱ  Pause",toggle)
	button.position=Vector2(718,12)
	button.custom_minimum_size=Vector2(110,36)
	button.size=Vector2(110,36)
	button.focus_mode=Control.FOCUS_NONE
	root.add_child(button)
	overlay=ColorRect.new()
	overlay.color=Color(0.045,0.08,0.10,0.84)
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:PanelContainer=g.hud_panel(overlay,Vector2(450,246),Vector2(380,230))
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",14)
	panel.add_child(column)
	var title:Label=g.make_label(30,Color("f1c776"))
	title.text="KINGDOM PAUSED"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var detail:Label=g.make_label(16)
	detail.text="All gameplay and timers are frozen.\nPress P to resume."
	detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(detail)
	resume=g.make_button("Resume game",toggle)
	resume.focus_mode=Control.FOCUS_ALL
	column.add_child(resume)
	overlay.hide()

func _process(_delta: float) -> void:
	if not is_instance_valid(game): return
	button.visible=not game.menu.visible and game.phase not in [game.Phase.VICTORY,game.Phase.FAILED] and not overlay.visible

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_P and (button.visible or overlay.visible):
		toggle()
		get_viewport().set_input_as_handled()

func toggle() -> void:
	if get_tree().paused:
		get_tree().paused=false
		overlay.hide()
		button.show()
	else:
		overlay.show()
		button.hide()
		get_tree().paused=true
		resume.grab_focus()
