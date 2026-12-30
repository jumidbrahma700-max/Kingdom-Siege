extends CharacterBody2D
## A reusable combat pawn. The chapter controller decides destinations; the pawn owns movement, animation and health.
signal defeated(actor: CharacterBody2D)
signal strike(actor: CharacterBody2D, victim: Node2D)
signal attack_started(actor: CharacterBody2D)
signal footstep(actor: CharacterBody2D)
var step_clock := 0.0
@export var unit_name: String = "Unit":
	set(value):
		unit_name=value
		if is_instance_valid(nameplate):nameplate.text=value
var nameplate:Label
@export var team: String = "enemy"
@export var max_hp: int = 40
@export var speed: float = 100.0
@export var damage: int = 10
@export var reach: float = 52.0
@export var ranged: bool = false
@export var attack_animation: StringName = &"attack"
@export var attack_delay: float = 0.23
@export var attack_duration: float = 0.62
@export var combo_enabled: bool = false
@export var knockback_distance: float = 16.0
@export var knockback_duration: float = 0.14
@export var flash_duration: float = 0.10
const HIT_SHADER = preload("res://assets/shaders/hit_flash.gdshader")
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var hp: int
var alive: bool = true
var blocking: bool = false
var experience: int = 0
var rank: int = 1
var morale: float = 100.0
var kills: int = 0
var battles_survived: int = 0
var selected: bool = false
var home: Vector2
var order: Vector2
var patrol: bool = false
var patrol_origin: Vector2
var patrol_flip: bool = false
var attack_left: float = 0.0
var attack_target: Node2D
var hit_sent: bool = false
var hurt_left: float = 0.0
var cooldown: float = 0.0
var activity: bool = true
var combo_step: int = 0
var knockback_left: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var flash_left: float = 0.0
@export var recovery_delay:float=8.0
@export var recovery_rate:float=0.04 # Fraction of maximum HP per second.
var recovery_wait:float=8.0
var recovery_fraction:float=0.0
var flash_material: ShaderMaterial
var terrain_step: Callable

func _ready() -> void:
	hp = max_hp
	flash_material = ShaderMaterial.new()
	flash_material.shader = HIT_SHADER
	sprite.material = flash_material
	home = global_position
	order = global_position
	sprite.play("idle")
	if team=="ally" or team=="hero":
		nameplate=Label.new()
		nameplate.name="SoldierName"
		nameplate.text=unit_name
		nameplate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		nameplate.mouse_filter=Control.MOUSE_FILTER_IGNORE
		nameplate.z_index=15
		var unshaded:=CanvasItemMaterial.new()
		unshaded.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
		nameplate.material=unshaded
		nameplate.add_theme_font_size_override("font_size",14)
		nameplate.add_theme_color_override("font_color",Color("fff1c9"))
		nameplate.add_theme_color_override("font_outline_color",Color("101820"))
		nameplate.add_theme_constant_override("outline_size",4)
		nameplate.size=Vector2(168,20)
		add_child(nameplate)
		refresh_nameplate()

func refresh_nameplate()->void:
	if not is_instance_valid(nameplate):return
	nameplate.visible=alive
	# Keep the label above the health bar and above the larger troop sprites.
	var head:float=-maxf(65.0,-sprite.position.y+47.0)
	nameplate.position=Vector2(-84,head-20.0)

func tick_recovery(delta:float)->void:
	if not alive or team not in ["ally","hero"]:return
	if hp>=max_hp:
		recovery_wait=0.0;recovery_fraction=0.0
		return
	var healing_time:=maxf(0.0,delta-recovery_wait)
	recovery_wait=maxf(0.0,recovery_wait-delta)
	if healing_time<=0:return
	recovery_fraction+=maxf(1.0,float(max_hp)*recovery_rate)*healing_time
	var amount:=floori(recovery_fraction)
	if amount>0:
		hp=mini(max_hp,hp+amount)
		recovery_fraction-=amount
		queue_redraw()

func update_timers(delta: float) -> void:
	tick_recovery(delta)
	for effect in ["spell_haste","spell_protection"]:
		if has_meta(effect):set_meta(effect,maxf(0.0,float(get_meta(effect))-delta))
	if flash_left>0.0:
		flash_left=maxf(0.0,flash_left-delta)
		flash_material.set_shader_parameter("flash",1.0 if flash_left>0.0 else 0.0)
	if not alive:
		return
	refresh_nameplate()
	if knockback_left>0.0:
		var step := minf(delta,knockback_left)
		knockback_left=maxf(0.0,knockback_left-delta)
		var before:=global_position
		if not terrain_step.is_valid() or terrain_step.call(before,before+knockback_velocity*step):
			move_and_collide(knockback_velocity*step)
			if terrain_step.is_valid() and not terrain_step.call(before,global_position): global_position=before
	step_clock-=delta
	if velocity.length()>15 and step_clock<=0:
		step_clock=0.45 if get_meta("slow_patrol",false) else 0.28
		footstep.emit(self)
	cooldown = maxf(0.0, cooldown - delta)
	hurt_left = maxf(0.0, hurt_left - delta)
	if attack_left > 0.0:
		attack_left = maxf(0.0, attack_left - delta)
		if not hit_sent and attack_left <= attack_duration - attack_delay:
			hit_sent = true
			# A target can be freed during the attack animation (including
			# between combo hits). Never emit a deleted Object through a
			# typed Node2D signal; null is a valid miss/hero retarget.
			var victim:Node2D=null
			if is_instance_valid(attack_target) and not attack_target.is_queued_for_deletion():
				victim=attack_target
			strike.emit(self,victim)
		if attack_left<=0.0 and combo_enabled and combo_step==1:
			combo_step=2
			attack_left=attack_duration
			hit_sent=false
			sprite.stop()
			sprite.play("attack2")
			attack_started.emit(self)
		elif attack_left<=0.0:
			combo_step=0
	queue_redraw()

func drive(direction: Vector2) -> void:
	if not alive or not activity or attack_left > 0.0 or hurt_left > 0.0 or knockback_left > 0.0:
		velocity = Vector2.ZERO
		return
	if absf(direction.x) > 0.01:
		sprite.flip_h = direction.x < 0.0
	var slow: bool=get_meta("slow_patrol",false)
	velocity = direction.limit_length() * speed * (1.35 if float(get_meta("spell_haste",0))>0 else 1.0) * (0.35 if blocking else (0.46 if slow else 1.0))
	sprite.speed_scale=0.65 if slow and direction.length_squared()>0.01 else 1.0
	var before:=global_position
	if terrain_step.is_valid() and not terrain_step.call(before,before+velocity*get_physics_process_delta_time()):
		velocity=Vector2.ZERO
	else:
		move_and_slide()
		if terrain_step.is_valid() and not terrain_step.call(before,global_position):
			global_position=before
			velocity=Vector2.ZERO
	if blocking and sprite.sprite_frames.has_animation("guard"):
		play_anim("guard")
	elif direction.length_squared() > 0.01:
		play_anim("run")
	else:
		play_anim("idle")

func go_to(point: Vector2, stop_distance: float = 7.0) -> void:
	var v := point - global_position
	drive(v.normalized() if v.length() > stop_distance else Vector2.ZERO)

func attack(victim: Node2D = null) -> void:
	if not alive or not activity or cooldown > 0.0 or attack_left > 0.0 or hurt_left > 0.0 or knockback_left > 0.0:
		return
	if is_instance_valid(victim):
		var dx := victim.global_position.x - global_position.x
		if absf(dx) > 1.0:
			sprite.flip_h = dx < 0.0
	attack_target = victim
	attack_left = attack_duration
	combo_step = 1 if combo_enabled else 0
	cooldown = attack_duration * (2.0 if combo_enabled else 1.0) + 0.20
	hit_sent = false
	velocity = Vector2.ZERO
	sprite.stop()
	sprite.speed_scale=1.0
	sprite.play(attack_animation)
	attack_started.emit(self)

func current_strike_damage() -> int:
	if not combo_enabled: return damage
	return ceili(damage/2.0) if combo_step==1 else floori(damage/2.0)

func take_damage(amount: int, hit_direction: Vector2=Vector2.ZERO) -> void:
	if not alive:
		return
	if amount>0:
		recovery_wait=recovery_delay
		recovery_fraction=0.0
	if float(get_meta("spell_protection",0))>0:amount=maxi(1,roundi(amount*0.55))
	flash_left=flash_duration
	flash_material.set_shader_parameter("flash",1.0)
	hp = maxi(0, hp - (maxi(1, int(amount * 0.35)) if blocking else amount))
	if bool(get_meta("story_survivor",false)):hp=maxi(1,hp)
	if team=="ally": morale=maxf(0,morale-float(amount)*0.6)
	if hp == 0 and get_meta("forest_guard",false):
		# Non-lethal resolution for the forest watch. The battlefield handles retreat.
		hp=1;alive=false;activity=false
		collision_layer=0;collision_mask=0;velocity=Vector2.ZERO
		defeated.emit(self)
		return
	if hp == 0:
		alive = false
		if is_instance_valid(nameplate):nameplate.hide()
		collision_layer = 0
		collision_mask = 0
		velocity = Vector2.ZERO
		defeated.emit(self)
		if sprite.sprite_frames.has_animation("defeat"):
			sprite.play("defeat")
		else:
			sprite.modulate = Color(0.6, 0.6, 0.6, 0.55)
		if team != "hero":
			get_tree().create_timer(0.75).timeout.connect(queue_free)
	else:
		if team=="enemy" and not hit_direction.is_zero_approx():
			knockback_left=knockback_duration
			knockback_velocity=hit_direction.normalized()*knockback_distance/maxf(0.01,knockback_duration)
			hurt_left=knockback_duration
			attack_left=0.0
			combo_step=0
			velocity=Vector2.ZERO
			if sprite.sprite_frames.has_animation("hurt"):
				sprite.play("hurt")
			else:
				sprite.play("idle")
		elif attack_left<=0.0 and sprite.sprite_frames.has_animation("hurt"):
			hurt_left=0.15
			sprite.play("hurt")
		queue_redraw()

func play_anim(anim: StringName) -> void:
	if sprite.animation != anim or not sprite.is_playing():
		if sprite.sprite_frames.has_animation(anim):
			sprite.play(anim)

func _draw() -> void:
	if not alive:
		return
	if selected:
		draw_arc(Vector2(0, -3), 21, 0, TAU, 36, Color("fff0a0"), 2.0, true)
	if hp < max_hp:
		var y: float = -maxf(45.0, sprite.position.y * -1.0 + 28.0)
		draw_rect(Rect2(-20, y, 40, 5), Color("291e25"))
		draw_rect(Rect2(-20, y, 40 * float(hp) / max_hp, 5), Color("94db72") if team != "enemy" else Color("db7967"))
