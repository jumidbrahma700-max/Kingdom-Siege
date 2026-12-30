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
	var panel:PanelContainer=g.hud_panel(overlay,Vector2(450,75),Vector2(380,570))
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
	add_audio_slider(column,"Master",AudioServer.get_bus_volume_db(0),-60.0,func(v:float): AudioServer.set_bus_volume_db(0,v))
	add_audio_slider(column,"Background music",g.background_music_db,-60.0,func(v:float): g.background_music_db=v; g.music_player.volume_db=v)
	add_audio_slider(column,"Invasion music",g.invasion_music_db,-60.0,func(v:float): g.invasion_music_db=v)
	add_audio_slider(column,"Sound effects",g.sound_effect_adjustment_db,-40.0,func(v:float): g.sound_effect_adjustment_db=v)
	resume=g.make_button("Resume game",toggle)
	resume.focus_mode=Control.FOCUS_ALL
	column.add_child(resume)
	column.add_child(g.make_button("Choose chapter",func():game.chapter_selector.open(true)))
	var task_panel:PanelContainer=g.hud_panel(overlay,Vector2(850,15),Vector2(415,74))
	var tracking_label:Label=g.add_task_summary(task_panel,365)
	tracking_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	task_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.hide()

func _process(_delta: float) -> void:
	if not is_instance_valid(game): return
	button.visible=not game.chapter_loading and not game.chapter_transition_active and not game.menu.visible and game.phase not in [game.Phase.VICTORY,game.Phase.FAILED] and not overlay.visible

func _input(event: InputEvent) -> void:
	if game.chapter_loading or game.chapter_transition_active:return
	if is_instance_valid(game.chapter_selector) and game.chapter_selector.overlay.visible:return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_P and (button.visible or overlay.visible):
		toggle()
		get_viewport().set_input_as_handled()

func toggle() -> void:
	if game.chapter_loading or game.chapter_transition_active:return
	if get_tree().paused:
		game.save_audio_preferences()
		get_tree().paused=false
		overlay.hide()
		button.show()
	else:
		game.close_competing_panels(game.campaign if game.campaign.in_battle else null)
		game.cancel_placement(false)
		overlay.show()
		button.hide()
		get_tree().paused=true
		resume.grab_focus()


func add_audio_slider(parent: VBoxContainer, title: String, initial: float, minimum: float, apply: Callable) -> void:
	var label:Label=game.make_label(15)
	label.text="%s: %.0f dB" % [title,initial]
	parent.add_child(label)
	var slider:=HSlider.new()
	slider.min_value=minimum
	slider.max_value=0.0
	slider.step=1.0
	slider.value=initial
	parent.add_child(slider)
	slider.value_changed.connect(func(v:float):
		apply.call(v)
		label.text="%s: %.0f dB" % [title,v])
	slider.drag_ended.connect(func(_changed:bool): game.save_audio_preferences())
