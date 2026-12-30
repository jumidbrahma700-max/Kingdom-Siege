extends CanvasLayer
const TITLES=["The Lost Princess","Build the Kingdom","The Goblin Threat","Secrets of the Forest","Mountain of Iron","The Last Dragon","The Broken Alliance","The Traitor's Shadow","The Final Siege","The United Kingdoms"]
const NUMBERS=["I","II","III","IV","V","VI","VII","VIII","IX","X"]
var game:Node2D
var overlay:ColorRect
var list:VBoxContainer
var row_buttons:Array[Button]=[]
var row_art:Array[TextureRect]=[]
var row_locks:Array[TextureRect]=[]
var row_titles:Array[Label]=[]
var row_states:Array[Label]=[]
var lock_texture:Texture2D
var from_pause:=false
var confirmation:ConfirmationDialog
var selected_number:=1
var back_button:Button
var continue_button:Button

func setup(g:Node2D)->void:
	game=g
	name="ChapterSelector"
	layer=52
	lock_texture=make_lock_texture()
	process_mode=Node.PROCESS_MODE_ALWAYS
	overlay=ColorRect.new()
	overlay.color=Color("111d29")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame:=MarginContainer.new()
	overlay.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:frame.add_theme_constant_override("margin_"+side,180)
	for side in ["top","bottom"]:frame.add_theme_constant_override("margin_"+side,26)
	var column:=VBoxContainer.new()
	frame.add_child(column)
	column.add_theme_constant_override("separation",10)
	var header:=HBoxContainer.new();column.add_child(header)
	var heading:Label=game.make_label(30,Color("f1c776"))
	heading.text="KINGDOM SIEGE  ·  CHAPTERS"
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	continue_button=game.make_button("Continue checkpoint",func():game.request_checkpoint_load())
	header.add_child(continue_button)
	back_button=game.make_button("Menu",close)
	header.add_child(back_button)
	var info:Label=game.make_label(15)
	info.text="Complete each chapter to unlock the next. Replay any unlocked chapter; your progress is saved automatically."
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	column.add_child(info)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	list=VBoxContainer.new();list.add_theme_constant_override("separation",7)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for i in range(10):
		var btn:=Button.new()
		btn.custom_minimum_size=Vector2(0,98)
		btn.focus_mode=Control.FOCUS_NONE
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.add_theme_stylebox_override("normal",game.style_panel())
		var hover:StyleBoxFlat=game.style_panel()
		hover.border_color=Color("f1c776")
		btn.add_theme_stylebox_override("hover",hover)
		var locked_style:StyleBoxFlat=game.style_panel()
		locked_style.bg_color=Color("17212b")
		locked_style.border_color=Color("45525c")
		btn.add_theme_stylebox_override("disabled",locked_style)
		btn.pressed.connect(func():choose(i+1))
		list.add_child(btn);row_buttons.append(btn)
		var row:=HBoxContainer.new();btn.add_child(row);row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left=8;row.offset_right=-8;row.offset_top=5;row.offset_bottom=-5
		row.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var art_box:=Control.new();art_box.custom_minimum_size=Vector2(164,86);art_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(art_box)
		var art:=TextureRect.new();art.texture=load("res://assets/cinematic/chapters/backgrounds/chapter_%02d.png"%(i+1))
		art.custom_minimum_size=Vector2(164,86);art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		art_box.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_art.append(art)
		var lock_icon:=TextureRect.new()
		lock_icon.name="LockedIcon";lock_icon.texture=lock_texture
		lock_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		lock_icon.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		art_box.add_child(lock_icon)
		lock_icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock_icon.offset_left=-24;lock_icon.offset_top=-24;lock_icon.offset_right=24;lock_icon.offset_bottom=24
		row_locks.append(lock_icon)
		var labels:=VBoxContainer.new();labels.alignment=BoxContainer.ALIGNMENT_CENTER;labels.size_flags_horizontal=Control.SIZE_EXPAND_FILL;labels.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(labels)
		var title:Label=game.make_label(23,Color("f3da9f"));title.text="Chapter "+NUMBERS[i]+"  ·  "+TITLES[i];title.mouse_filter=Control.MOUSE_FILTER_IGNORE
		labels.add_child(title);row_titles.append(title)
		var state:Label=game.make_label(14,Color("a9c5ca"));state.name="State";state.mouse_filter=Control.MOUSE_FILTER_IGNORE
		labels.add_child(state);row_states.append(state)
	confirmation=ConfirmationDialog.new()
	confirmation.title="Change chapter?"
	confirmation.ok_button_text="Start chapter"
	confirmation.confirmed.connect(func():game.request_chapter_change(selected_number))
	add_child(confirmation)
	refresh_rows()
	overlay.hide()

func make_lock_texture()->Texture2D:
	# Original pixel-art lock, with a gold body and dark outline.
	var img:=Image.create(24,24,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var outline:=Color("241a14")
	var gold:=Color("eec477")
	var highlight:=Color("fff0bb")
	img.fill_rect(Rect2i(5,2,14,11),outline)
	img.fill_rect(Rect2i(7,4,10,10),gold)
	img.fill_rect(Rect2i(9,6,6,8),outline)
	img.fill_rect(Rect2i(10,7,4,6),Color.TRANSPARENT)
	img.fill_rect(Rect2i(3,10,18,13),outline)
	img.fill_rect(Rect2i(5,12,14,9),gold)
	img.fill_rect(Rect2i(5,12,14,2),highlight)
	img.fill_rect(Rect2i(17,14,2,7),Color("b27d41"))
	img.fill_rect(Rect2i(10,15,4,3),outline)
	img.fill_rect(Rect2i(11,18,2,2),outline)
	return ImageTexture.create_from_image(img)

func refresh_rows()->void:
	back_button.disabled=game.chapter_loading
	continue_button.disabled=game.chapter_loading
	for i in range(row_buttons.size()):
		var number:=i+1
		var unlocked:bool=game.is_chapter_unlocked(number)
		var completed:bool=game.is_chapter_completed(number)
		var state:Label=row_states[i]
		row_buttons[i].disabled=not unlocked or game.chapter_loading
		row_locks[i].visible=not unlocked
		row_art[i].modulate=Color.WHITE if unlocked else Color(0.30,0.33,0.36,1)
		row_titles[i].add_theme_color_override("font_color",Color("f3da9f") if unlocked else Color("9da8af"))
		state.add_theme_color_override("font_color",Color("b9e1b3") if completed else (Color("a9c5ca") if unlocked else Color("929ba1")))
		if not unlocked:
			state.text="LOCKED · Complete Chapter "+NUMBERS[i-1]
		elif completed:
			state.text="COMPLETE · Replay available"
		else:
			state.text="UNLOCKED · Ready to play"
		if from_pause and game.current_chapter_number()==number and unlocked:state.text+=" · Current chapter"

func open(paused:bool=false)->void:
	from_pause=paused
	back_button.text="Back" if paused else "Menu"
	continue_button.visible=not paused and FileAccess.file_exists(game.SAVE_FILE)
	refresh_rows()
	overlay.show()

func close()->void:
	overlay.hide()

func choose(number:int)->void:
	if game.chapter_loading or not game.is_chapter_unlocked(number):return
	selected_number=number
	if from_pause:
		confirmation.dialog_text="Start Chapter "+NUMBERS[number-1]+"? The current scene will close. Your saved checkpoints are retained."
		confirmation.popup_centered()
	else:game.request_chapter_change(number)


func _input(event:InputEvent)->void:
	if game.chapter_loading:return
	if overlay.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
