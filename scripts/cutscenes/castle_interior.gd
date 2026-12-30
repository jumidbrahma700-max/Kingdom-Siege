extends Node2D
## Standalone, editor-friendly throne-room scene. A future Chapter I controller
## may instantiate it after the exterior castle entry, then await completed.
signal dialogue_started
signal completed
signal exit_covered

enum Stage { REVEAL, ARRIVAL, DIALOGUE, DEPARTURE, COMPLETE }
@export var preview_mode := true
@export_range(30.0, 220.0, 1.0) var walking_speed := 100.0
@export_range(0.15, 3.0, 0.05) var cloud_duration := 1.15
@export_range(10.0, 100.0, 1.0) var letters_per_second := 43.0

const LINES := [
	["King Aldren", "Elara! Where have you been? I was worried about you.", "king", 2],
	["Princess Elara", "Father, goblins surrounded me in the forest. This soldier saved my life.", "princess", 2],
	["King Aldren", "You have my gratitude, young soldier. Tell me, where do you come from?", "king", 1],
	["Soldier", "I don't know these lands, Your Majesty. I found myself wandering through the forest.", "player", 1],
	["King Aldren", "A traveler, then. You certainly arrived at an interesting time.", "king", 3],
	["Soldier", "What do you mean?", "player", 1],
	["King Aldren", "Our kingdom was once prosperous. But the alliance between the islands has fallen apart.", "king", 2],
	["Princess Elara", "Our enemies are growing stronger, and our people are becoming afraid.", "princess", 2],
	["King Aldren", "We lack resources, soldiers and proper defenses. I fear another invasion may come soon.", "king", 2],
	["Soldier", "Is there anything I can do to help?", "player", 2],
	["King Aldren", "You have already proven your courage by rescuing my daughter.", "king", 1],
	["King Aldren", "I would like you to stay and help rebuild our kingdom.", "king", 3],
	["Soldier", "I accept, Your Majesty.", "player", 2],
	["King Aldren", "Excellent. Tomorrow, we begin rebuilding.", "king", 1],
	["King Aldren", "I have granted you a private residence near the castle. Rest there whenever your services are not needed.", "king", 3],
	["King Aldren", "Garrick, Mira and Rowan will show you how to build, manage our economy and gather resources.", "king", 0],
	["Princess Elara", "Welcome to the Blue Kingdom, Commander.", "princess", 4]
]

@onready var king: Node2D = $Characters/King
@onready var princess: Node2D = $Characters/Princess
@onready var soldier: Node2D = $Characters/Soldier
@onready var markers: Node2D = $Markers
@onready var dialogue: CanvasLayer = $UI/DialoguePanel
@onready var text_box: RichTextLabel = dialogue.get_node("%DialogueText")
@onready var clouds: ColorRect = $UI/CloudTransition
@onready var skip_button: Button = $UI/SkipDialogue
@onready var replay_button: Button = $UI/Replay
@onready var dialogue_audio: AudioStreamPlayer = $DialogueAudio

var custom_lines:Array=[]
var return_audience:=false
var princess_present:=true
var reunited_royals:=false
var elf_guest_present:=false
var elf_guest:Node2D
var elf_guest_arrived:=false
var red_king:Node2D
var red_princess:Node2D
const CRIMSON=preload("res://assets/shaders/red_royal_palette.gdshader")
const VILLAGE_FACES=preload("res://scripts/ui/village_story.gd")

func red_material()->ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=CRIMSON
	return mat

func setup_reunited_royals()->void:
	if not is_instance_valid(red_king):
		red_king=king.duplicate() as Node2D;red_king.name="KingVeyr"
		$Characters.add_child(red_king);_sprite(red_king).material=red_material()
	if not is_instance_valid(red_princess):
		red_princess=princess.duplicate() as Node2D;red_princess.name="PrincessRhea"
		$Characters.add_child(red_princess);_sprite(red_princess).material=red_material()
	king.position=Vector2(590,345);red_king.position=Vector2(690,345)
	princess.position=Vector2(690,448);red_princess.position=Vector2(500,448)
	_idle(red_king,true);_idle(red_princess,false)
var healer_present:=false
var healer_enters:=false
var royal_healer:Node2D
var loyal_spy:Node2D
var spy_arrived:=false
var spy_enters:=true
var traitor_present:=false
var traitor_already_present:=false
var traitor_name:=""
var traitor_frames:SpriteFrames
var escorted_traitor:Node2D
var traitor_guards:Array[Node2D]=[]

func conversation_lines()->Array:
	return custom_lines if not custom_lines.is_empty() else LINES

var stage := Stage.REVEAL
var line_index := 0
var type_clock := 0.0
var sound_clock := 0.0
var fire_clock := 0.0
var scene_busy := false

func _ready() -> void:
	# All characters are visual-only sprites; no combat scripts, physics
	# movement, camera controls, player input or world simulation are active.
	dialogue.hide()
	skip_button.hide()
	replay_button.hide()
	dialogue.get_node("%ContinueButton").pressed.connect(advance_dialogue)
	skip_button.pressed.connect(skip_dialogue)
	replay_button.pressed.connect(play_cutscene)
	for stand in $Torches.get_children():
		stand.update_fire(0.9, 0.0, true)
	play_cutscene()

func play_cutscene() -> void:
	if scene_busy:
		return
	scene_busy = true
	stage = Stage.REVEAL
	line_index = 0
	spy_arrived=false
	elf_guest_arrived=false
	if is_instance_valid(elf_guest):elf_guest.queue_free();elf_guest=null
	if is_instance_valid(escorted_traitor):escorted_traitor.queue_free()
	escorted_traitor=null
	for guard in traitor_guards:
		if is_instance_valid(guard):guard.queue_free()
	traitor_guards.clear()
	if is_instance_valid(loyal_spy):
		loyal_spy.queue_free()
		loyal_spy=null
	dialogue.hide()
	skip_button.hide()
	replay_button.hide()
	king.position = markers.get_node("KingPosition").position
	$Characters/GuardLeft.position = markers.get_node("GuardLeftPosition").position
	$Characters/GuardRight.position = markers.get_node("GuardRightPosition").position
	soldier.position = markers.get_node("SoldierEntrance").position
	princess.position = markers.get_node("PrincessPosition" if return_audience else "PrincessEntrance").position
	soldier.show()
	princess.visible=princess_present
	if reunited_royals:setup_reunited_royals()
	if healer_present:
		if not is_instance_valid(royal_healer):
			var sample:=preload("res://scenes/troops/blue/chapter_monk.tscn").instantiate()
			royal_healer=Node2D.new();royal_healer.name="RoyalHealer"
			var shadow:Node2D=soldier.get_node("GroundShadow").duplicate()
			royal_healer.add_child(shadow)
			var visual:=sample.get_node("AnimatedSprite2D").duplicate() as AnimatedSprite2D
			visual.name="AnimatedSprite2D";royal_healer.add_child(visual);$Characters.add_child(royal_healer)
			sample.free()
			# Match the visible height of the commander, not the dimensions of the padded sprite sheet.
			var commander_image:=_sprite(soldier).sprite_frames.get_frame_texture("idle",0).get_image()
			var healer_image:=visual.sprite_frames.get_frame_texture("idle",0).get_image()
			var commander_bounds:=commander_image.get_used_rect()
			var healer_bounds:=healer_image.get_used_rect()
			var height:=float(commander_bounds.size.y)*_sprite(soldier).scale.y
			var factor:=height/maxf(1.0,float(healer_bounds.size.y))
			visual.scale=Vector2.ONE*factor
			visual.position=Vector2(0,-(float(healer_bounds.end.y)-healer_image.get_height()*0.5)*factor)
		royal_healer.position=markers.get_node("PrincessEntrance" if healer_enters else "PrincessPosition").position
		if not healer_enters and princess_present:royal_healer.position.x+=60.0
		_idle(royal_healer,true)
	_idle(soldier, false)
	_idle(princess, true)
	if traitor_present and traitor_already_present:await escort_traitor_to_council()
	clouds.show()
	clouds.material.set_shader_parameter("cover", 1.0)
	await _transition(0.0)
	clouds.hide()
	stage = Stage.ARRIVAL
	await _walk_pair("SoldierPosition", "PrincessPosition", false)
	if traitor_present and not traitor_already_present:await escort_traitor_to_council()
	stage = Stage.DIALOGUE
	line_index = 0
	_show_line()
	dialogue.show()
	skip_button.show()
	scene_busy = false
	dialogue_started.emit()

func _process(delta: float) -> void:
	fire_clock += delta
	for stand in $Torches.get_children():
		stand.update_fire(0.9, fire_clock, true)
	if stage != Stage.DIALOGUE or not dialogue.visible:
		return
	var total := text_box.get_total_character_count()
	if text_box.visible_characters < 0 or text_box.visible_characters >= total:
		return
	type_clock += delta * letters_per_second
	sound_clock += delta
	var advance := floori(type_clock)
	if advance > 0:
		type_clock -= advance
		text_box.visible_characters = mini(total, text_box.visible_characters + advance)
		if sound_clock >= 0.092 and not dialogue_audio.playing:
			sound_clock = 0.0
			dialogue_audio.play()

func _sprite(actor: Node2D) -> AnimatedSprite2D:
	return actor.get_node("AnimatedSprite2D") as AnimatedSprite2D

func _idle(actor: Node2D, flip: bool) -> void:
	var sprite := _sprite(actor)
	sprite.flip_h = flip
	sprite.speed_scale = 1.0
	sprite.play("idle")

func _walk_pair(soldier_marker: String, princess_marker: String, leaving: bool) -> void:
	var destination_s: Vector2 = markers.get_node(soldier_marker).position
	var destination_p: Vector2 = markers.get_node(princess_marker).position
	var time_s := maxf(0.02, soldier.position.distance_to(destination_s) / walking_speed)
	var ss := _sprite(soldier)
	ss.play("run")
	ss.speed_scale = 0.76
	ss.flip_h = leaving
	var movement := create_tween().set_parallel(true)
	movement.tween_property(soldier, "position", destination_s, time_s).set_trans(Tween.TRANS_LINEAR)
	# Only Chapter I's escorted arrival moves Elara. In later audiences she is already standing still.
	if princess_present and not return_audience:
		var time_p := maxf(0.02, princess.position.distance_to(destination_p) / walking_speed)
		var ps := _sprite(princess)
		ps.play("walk")
		ps.speed_scale = 1.0
		ps.flip_h = not leaving
		movement.tween_property(princess, "position", destination_p, time_p).set_trans(Tween.TRANS_LINEAR)
	else:
		_idle(princess,true)
	if healer_enters and is_instance_valid(royal_healer):
		var destination_h:=destination_p+Vector2(64,0)
		var hs:=_sprite(royal_healer)
		hs.play("run")
		hs.speed_scale=0.8
		hs.flip_h=true
		movement.tween_property(royal_healer,"position",destination_h,time_s).set_trans(Tween.TRANS_LINEAR)
	await movement.finished
	_idle(soldier, leaving)
	_idle(princess, not leaving)
	if is_instance_valid(royal_healer):_idle(royal_healer,true)

# Visual-only copies: no new soldiers or combat AI are spawned in the room.
func escort_traitor_to_council()->void:
	var entrance:Vector2=markers.get_node("Entrance").position+Vector2(0,35)
	var destination:=Vector2(640,505)
	escorted_traitor=soldier.duplicate() as Node2D
	escorted_traitor.name="EscortedTraitor"
	$Characters.add_child(escorted_traitor)
	if traitor_frames!=null and traitor_frames.has_animation("idle"):
		var visual:=_sprite(escorted_traitor)
		var reference:=_sprite(soldier)
		var reference_image:=reference.sprite_frames.get_frame_texture("idle",0).get_image()
		var current_image:=traitor_frames.get_frame_texture("idle",0).get_image()
		var actual_bounds:=current_image.get_used_rect()
		var factor:=float(reference_image.get_used_rect().size.y)*reference.scale.y/maxf(1.0,float(actual_bounds.size.y))
		visual.sprite_frames=traitor_frames
		visual.scale=Vector2.ONE*factor
		visual.position=Vector2(0,-(float(actual_bounds.end.y)-current_image.get_height()*0.5)*factor)
	escorted_traitor.position=entrance
	var guard_sample:=preload("res://scenes/troops/blue/chapter_lancer.tscn").instantiate()
	var guard_frames:SpriteFrames=guard_sample.get_node("AnimatedSprite2D").sprite_frames
	guard_sample.free()
	for i in range(2):
		var template:Node2D=$Characters/GuardLeft if i==0 else $Characters/GuardRight
		var guard:=template.duplicate() as Node2D
		guard.name="EscortGuard%d"%(i+1)
		$Characters.add_child(guard)
		_sprite(guard).sprite_frames=guard_frames
		guard.position=entrance+Vector2(-68 if i==0 else 68,14)
		traitor_guards.append(guard)
	var actors:Array[Node2D]=[escorted_traitor,traitor_guards[0],traitor_guards[1]]
	if traitor_already_present:
		for i in range(actors.size()):
			actors[i].position=destination+(Vector2.ZERO if i==0 else Vector2(-68 if i==1 else 68,14))
			_idle(actors[i],i==2)
		return
	var movement:=create_tween().set_parallel(true)
	for i in range(actors.size()):
		var actor:=actors[i]
		var goal:=destination+(Vector2.ZERO if i==0 else Vector2(-68 if i==1 else 68,14))
		var visual:=_sprite(actor)
		if visual.sprite_frames.has_animation("run"):visual.play("run",0.8)
		visual.flip_h=i==2
		movement.tween_property(actor,"position",goal,maxf(0.25,actor.position.distance_to(goal)/walking_speed)).set_trans(Tween.TRANS_LINEAR)
	await movement.finished
	for i in range(actors.size()):_idle(actors[i],i==2)

func _transition(target: float) -> void:
	clouds.show()
	var tween := create_tween()
	tween.tween_property(clouds.material, "shader_parameter/cover", target, cloud_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished

func _show_line() -> void:
	var line: Array = conversation_lines()[line_index]
	dialogue.get_node("%SpeakerName").text = line[0]
	text_box.text = line[1]
	text_box.visible_characters = 0
	type_clock = 0.0
	sound_clock = 0.0
	var role: String = line[2]
	var crimson:bool=role in ["red_king","red_princess"]
	dialogue.get_node("%Portrait").material=red_material() if crimson else null
	if role=="red_king":role="king"
	if role=="red_princess":role="princess"
	# Use the same portraits as village reports, including named council heads.
	if role in ["boy","man","woman","shepherd","worker","officer","scout","economy","resources","workers"]:
		var village_portrait:Texture2D=VILLAGE_FACES.face(role,int(line[3]))
		if village_portrait is AtlasTexture:village_portrait.filter_clip=true
		dialogue.get_node("%Portrait").texture=village_portrait
		dialogue_audio.pitch_scale=1.1 if role in ["woman","economy"] else (1.2 if role=="boy" else 0.82)
		return
	if role=="elf_guest":
		if elf_guest_present and not elf_guest_arrived:
			elf_guest_arrived=true
			var sample:=preload("res://scenes/enemies/elfarcher.tscn").instantiate()
			elf_guest=Node2D.new();elf_guest.name="QueenSylva"
			elf_guest.add_child(soldier.get_node("GroundShadow").duplicate())
			var visual:=sample.get_node("AnimatedSprite2D").duplicate() as AnimatedSprite2D
			visual.name="AnimatedSprite2D";visual.scale*=1.35;visual.position*=1.35
			elf_guest.add_child(visual);$Characters.add_child(elf_guest);sample.free()
			elf_guest.position=Vector2(760,670);visual.play("run")
			var movement:=create_tween()
			movement.tween_property(elf_guest,"position",Vector2(790,440),1.3)
			movement.tween_callback(func():_idle(elf_guest,true))
		dialogue.get_node("%Portrait").texture=preload("res://assets/spritesheets/ui/dialogue/elf_queen_portrait.png")
		dialogue_audio.pitch_scale=1.1
		return
	if role=="spy" and spy_enters and not spy_arrived:
		spy_arrived=true
		loyal_spy=soldier.duplicate() as Node2D
		loyal_spy.name="LoyalBlueSpy"
		$Characters.add_child(loyal_spy)
		loyal_spy.position=markers.get_node("SoldierEntrance").position
		_sprite(loyal_spy).modulate=Color(0.65,0.8,1.0)
		_sprite(loyal_spy).play("run")
		var destination:=soldier.position+Vector2(65,18)
		var travel:=create_tween()
		travel.tween_property(loyal_spy,"position",destination,maxf(0.3,loyal_spy.position.distance_to(destination)/walking_speed))
		travel.tween_callback(func(): _idle(loyal_spy,true))
	if role=="spy": role="player"
	if role=="traitor" and is_instance_valid(escorted_traitor):
		var frames:=_sprite(escorted_traitor).sprite_frames
		var texture:=frames.get_frame_texture("idle",0)
		var portrait_crop:=AtlasTexture.new()
		portrait_crop.atlas=texture
		var bounds:=texture.get_image().get_used_rect()
		portrait_crop.region=Rect2(bounds)
		portrait_crop.filter_clip=true
		dialogue.get_node("%Portrait").texture=portrait_crop
		dialogue_audio.pitch_scale=0.82
		return
	if role=="traitor":role="player"
	if role=="healer":
		var pawn:=preload("res://scenes/troops/blue/chapter_monk.tscn").instantiate()
		dialogue.get_node("%Portrait").texture=pawn.get_node("AnimatedSprite2D").sprite_frames.get_frame_texture("idle",0)
		pawn.free()
		dialogue_audio.pitch_scale=0.9
		return
	var portrait := AtlasTexture.new()
	var heroes := role != "king"
	portrait.atlas = preload("res://assets/spritesheets/ui/dialogue/hero_expressions.png") if heroes else preload("res://assets/spritesheets/ui/dialogue/royal_expressions.png")
	var columns := 5 if heroes else 4
	var cell := Vector2(float(portrait.atlas.get_width()) / columns, portrait.atlas.get_height() / 2.0)
	portrait.region = Rect2(Vector2(cell.x * clampi(int(line[3]), 0, columns-1), cell.y if role == "princess" else 0.0), cell)
	portrait.filter_clip = true
	dialogue.get_node("%Portrait").texture = portrait
	dialogue_audio.pitch_scale = float({"king": 0.7, "princess": 1.3, "player": 0.95}[role])

func advance_dialogue() -> void:
	if stage != Stage.DIALOGUE or not dialogue.visible:
		return
	if text_box.visible_characters >= 0 and text_box.visible_characters < text_box.get_total_character_count():
		text_box.visible_characters = -1
		return
	line_index += 1
	if line_index >= conversation_lines().size():
		finish_conversation()
	else:
		_show_line()

func skip_dialogue() -> void:
	if stage == Stage.DIALOGUE:
		finish_conversation()

func finish_conversation() -> void:
	if scene_busy or stage != Stage.DIALOGUE:
		return
	scene_busy = true
	stage = Stage.DEPARTURE
	dialogue.hide()
	skip_button.hide()
	dialogue_audio.stop()
	# Elara stays with King Aldren; only the Commander leaves the room.
	var destination:Vector2=markers.get_node("SoldierExit").position
	var ss:=_sprite(soldier)
	ss.play("run",0.76)
	ss.flip_h=false
	_idle(princess,true)
	var movement:=create_tween()
	movement.tween_property(soldier,"position",destination,maxf(0.02,soldier.position.distance_to(destination)/walking_speed)).set_trans(Tween.TRANS_LINEAR)
	await movement.finished
	_idle(soldier,false)
	await _transition(1.0)
	stage = Stage.COMPLETE
	exit_covered.emit()
	completed.emit()
	if preview_mode:
		# Standalone F6 review: return to the room with a replay button.
		# The campaign will set preview_mode=false and swap scenes under clouds.
		soldier.hide()
		await _transition(0.0)
		clouds.hide()
		replay_button.show()
	scene_busy = false

func _unhandled_input(event: InputEvent) -> void:
	if stage != Stage.DIALOGUE:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E):
		advance_dialogue()
		get_viewport().set_input_as_handled()
