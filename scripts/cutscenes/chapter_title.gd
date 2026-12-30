extends CanvasLayer
signal completed
const TITLE=preload("res://assets/cinematic/chapters/chapter_1_5s.ogv")
const INTRO_DURATION:=5.0
const FADE_OUT_START:=4.3
const CHAPTER_MUSIC_PATH:="res://assets/cinematic/chapters/music/chapter_%02d.ogg"
const SERIF=preload("res://assets/cinematic/chapters/chapter_serif.ttf")
const FX=preload("res://scripts/cutscenes/chapter_effects.gd")
const NUMBERS=["I","II","III","IV","V","VI","VII","VIII","IX","X"]
const NAMES=["THE LOST PRINCESS","BUILD THE KINGDOM","THE GOBLIN THREAT","SECRETS OF THE FOREST","MOUNTAIN OF IRON","THE LAST DRAGON","THE BROKEN ALLIANCE","THE TRAITOR'S SHADOW","THE FINAL SIEGE","THE UNITED KINGDOMS"]
var chapter_number:=1
var player:VideoStreamPlayer
var soundtrack:AudioStreamPlayer
var holder:Control
var backdrop:TextureRect
var effects:Control
var heading:Label
var title_label:Label
var signature:Label
var rule:Label
var ending:=false
var elapsed:=0.0
var enabled_audio:=true

func centered_text(txt:String,font_size:int,y:float,color:Color)->Label:
	var l:=Label.new()
	holder.add_child(l)
	l.anchor_left=0.0;l.anchor_right=1.0;l.anchor_top=y;l.anchor_bottom=y
	l.offset_left=18;l.offset_right=-18;l.offset_top=-font_size*0.8;l.offset_bottom=font_size*0.8
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",SERIF)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.65))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.text=txt
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.modulate.a=0
	return l

func start(with_audio:bool=true,chapter:int=1)->void:
	chapter_number=clampi(chapter,1,10)
	enabled_audio=with_audio
	layer=65
	holder=Control.new()
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter=Control.MOUSE_FILTER_STOP
	var bg:=ColorRect.new()
	bg.color=Color.BLACK
	holder.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if chapter_number==1:
		# Retain Chapter I art and recording, recut to five seconds with a smooth ending.
		player=VideoStreamPlayer.new()
		holder.add_child(player)
		player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		player.expand=true
		player.stream=TITLE
		player.volume_db=-5.0 if with_audio else -80.0
		player.play()
	else:
		backdrop=TextureRect.new()
		backdrop.texture=load("res://assets/cinematic/chapters/backgrounds/chapter_%02d.png"%chapter_number)
		backdrop.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		holder.add_child(backdrop);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
		backdrop.modulate.a=0
		effects=FX.new()
		effects.set("chapter",chapter_number)
		holder.add_child(effects);effects.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		effects.mouse_filter=Control.MOUSE_FILTER_IGNORE
		effects.modulate.a=0
		heading=centered_text("C H A P T E R  "+NUMBERS[chapter_number-1],31,0.36,Color("daba72"))
		title_label=centered_text(NAMES[chapter_number-1],58,0.48,Color("f6d189"))
		rule=centered_text("──────────  ◆  ──────────",19,0.565,Color("daba72"))
		signature=centered_text("K I N G D O M   S I E G E",19,0.635,Color("c5ae7d"))
		soundtrack=AudioStreamPlayer.new()
		soundtrack.stream=load(CHAPTER_MUSIC_PATH%chapter_number)
		soundtrack.volume_db=-5.0 if with_audio else -80.0
		add_child(soundtrack)
		soundtrack.play()
	var skip:=Button.new()
	skip.text="Skip intro  (Esc)"
	skip.focus_mode=Control.FOCUS_NONE
	holder.add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left=-168
	skip.offset_right=-20
	skip.offset_top=20
	skip.offset_bottom=62
	skip.pressed.connect(finish)

func _process(delta:float)->void:
	if not is_instance_valid(holder) or ending:return
	elapsed+=delta
	if chapter_number!=1:
		backdrop.modulate.a=clampf(elapsed/0.7,0,1)
		effects.modulate.a=backdrop.modulate.a
		heading.modulate.a=smoothstep(0.2,0.9,elapsed)
		title_label.modulate.a=smoothstep(0.55,1.4,elapsed)
		rule.modulate.a=smoothstep(0.9,1.6,elapsed)
		signature.modulate.a=smoothstep(1.1,1.8,elapsed)
	# All chapter titles end at five seconds INCLUDING the visual/audio fade.
	# The files already contain a tapered audio tail; don't append another fade.
	if elapsed>=FADE_OUT_START:
		holder.modulate.a=1.0-smoothstep(FADE_OUT_START,INTRO_DURATION,elapsed)
	if elapsed>=INTRO_DURATION:
		ending=true
		complete_now()

func finish()->void:
	if ending or not is_instance_valid(holder):return
	ending=true
	var t:=create_tween().set_parallel()
	t.tween_property(holder,"modulate:a",0.0,0.4)
	if is_instance_valid(player):t.tween_property(player,"volume_db",-80.0,0.4)
	if is_instance_valid(soundtrack):t.tween_property(soundtrack,"volume_db",-80.0,0.4)
	await t.finished
	complete_now()

func complete_now()->void:
	holder.hide()
	if is_instance_valid(player):
		player.stop()
		player.stream=null
	if is_instance_valid(soundtrack):
		soundtrack.stop()
		soundtrack.stream=null
	completed.emit()
	queue_free()

func _input(event:InputEvent)->void:
	if not ending and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		finish()
