extends "res://scripts/combat/chapter_actor.gd"
## Volcanic Dragon. Attack timings and warning shapes are driven by one
## physics state machine; no autonomous timers or pathfinding while flying.
const FLAMES = preload("res://assets/spritesheets/effects/Fire_01.png")
const EXPLOSION = preload("res://assets/spritesheets/effects/Explosion_01.png")
const FLIGHT_HEIGHT := 78.0
const FIREBALL_RADIUS := 100.0
const BREATH_RANGE := 255.0
const BREATH_ANGLE := 0.48
const DIVE_RADIUS := 120.0
const GUST_RADIUS := 154.0
const LAND_SECONDS := 5.0

var mode := "flight"
var mode_time := 0.0
var mode_total := 1.0
var altitude := FLIGHT_HEIGHT
var flight_clock := 0.0
var next_attack := 0
var enraged := false
var aim := Vector2.RIGHT
var attack_point := Vector2.ZERO
var start_point := Vector2.ZERO
var projectile_origin := Vector2.ZERO
var strike_clock := 0.0
var landed_left := 0.0
var boss_game: Node2D
var base_sprite_y := -65.0
var defeat_elapsed := 0.0
var attack_hits := 0
var facing_direction := "down"
var visual_forward := Vector2.DOWN
var shadow: Sprite2D

func _ready() -> void:
	super._ready()
	base_sprite_y=sprite.position.y
	set_meta("airborne",true)
	set_meta("faction","dragon")
	knockback_distance=0
	collision_layer=0
	collision_mask=0
	z_index=6
	terrain_step=Callable()
	shadow=Sprite2D.new()
	shadow.name="GroundShadow"
	shadow.z_as_relative=false
	shadow.z_index=2
	shadow.texture=preload("res://assets/spritesheets/effects/DragonShadow.tres")
	add_child(shadow)
	set_altitude(FLIGHT_HEIGHT)
	play_anim("idle")

func configure(game: Node2D) -> void:
	boss_game=game

func set_altitude(value: float) -> void:
	altitude=value
	sprite.position.y=base_sprite_y-altitude
	if is_instance_valid(shadow):
		var fade:=clampf(altitude/180.0,0.0,1.0)
		shadow.scale=Vector2(lerpf(1.08,1.42,fade),lerpf(0.40,0.50,fade))
		shadow.modulate.a=lerpf(0.57,0.30,fade) if alive else maxf(0.0,0.35*(1.0-defeat_elapsed/1.5))

func state_label() -> String:
	match mode:
		"fireball_warning": return "FIREBALL — move away from the circle!"
		"fireball": return "Fireball incoming"
		"breath_warning": return "FIRE BREATH — avoid the cone!"
		"breath": return "Scorching fire"
		"dive_warning": return "DIVE — clear the landing circle!"
		"dive": return "Diving!"
		"gust_warning": return "WING GUST — spread out!"
		"grounded": return "GROUNDED — melee troops can strike"
		"takeoff": return "Taking flight"
		"defeat": return "Defeated"
		_: return "AIRBORNE — archers and siege only"

func set_mode(value: String, seconds: float, anim: String) -> void:
	mode=value
	mode_time=seconds
	mode_total=maxf(0.001,seconds)
	velocity=Vector2.ZERO
	sprite.speed_scale=1.0
	sprite.stop()
	play_anim(anim)
	queue_redraw()

func duration(value: float) -> float:
	return value*0.82 if enraged else value

func scaled_damage(value: int) -> int:
	return roundi(value*1.32) if enraged else value

func face(point: Vector2) -> void:
	var direction:=point-global_position
	if direction.length_squared()<1.0: return
	# Four views have the same centered body pivot. At near-diagonal angles
	# retain the current axis to prevent flickering direction swaps.
	var ax:=absf(direction.x)
	var ay:=absf(direction.y)
	var horizontal:=ax>ay
	if absf(ax-ay)<maxf(ax,ay)*0.12:
		horizontal=facing_direction in ["left","right"]
	if horizontal:
		facing_direction="left" if direction.x<0 else "right"
		visual_forward=Vector2.LEFT if direction.x<0 else Vector2.RIGHT
	else:
		facing_direction="up" if direction.y<0 else "down"
		visual_forward=Vector2.UP if direction.y<0 else Vector2.DOWN
	sprite.flip_h=false

func directional_animation(anim: StringName) -> StringName:
	var purpose:=str(anim)
	if purpose in ["idle","run"]: purpose="fly"
	if purpose=="hurt" and mode=="grounded": purpose="ground_hurt"
	return StringName(purpose+"_"+facing_direction)

func play_anim(anim: StringName) -> void:
	var next:=directional_animation(anim)
	if not sprite.sprite_frames.has_animation(next): return
	if sprite.animation==next and sprite.is_playing(): return
	var same_cycle:=str(sprite.animation).begins_with("fly_") and str(next).begins_with("fly_")
	var old_frame:=sprite.frame
	var old_progress:=sprite.frame_progress
	sprite.play(next)
	if same_cycle:
		sprite.set_frame_and_progress(mini(old_frame,sprite.sprite_frames.get_frame_count(next)-1),old_progress)

func mouth_world() -> Vector2:
	var offset:=Vector2.ZERO
	match facing_direction:
		"down": offset=Vector2(0,48)
		"up": offset=Vector2(0,-62)
		"left": offset=Vector2(-98,-4)
		"right": offset=Vector2(98,-4)
	return sprite.global_position+offset

func visual_hit_point() -> Vector2:
	return sprite.global_position+visual_forward*24.0


func choose_target(game: Node2D) -> Vector2:
	var best:Vector2=game.castle.global_position+Vector2(0,28)
	var distance:=minf(320.0,global_position.distance_to(best))
	for t in game.troops:
		if is_instance_valid(t) and t.alive and t.get_meta("assignment","camp") not in ["return","camp"] and t.global_position.distance_to(global_position)<distance:
			best=t.global_position
			distance=global_position.distance_to(best)
	return best

func tick_boss(game: Node2D,delta: float) -> void:
	if not alive or not activity: return
	boss_game=game
	flight_clock+=delta
	if not enraged and hp<=max_hp*0.30:
		enraged=true
		game.notice("The Volcanic Dragon is enraged! Its attacks are faster and harder.")
		game.play_ui_sound("alarm")
		game.play_world_sound("dragon_roar",global_position,-8)
	mode_time=maxf(0.0,mode_time-delta)
	var progress:=1.0-mode_time/mode_total
	match mode:
		"flight":
			var goal:=choose_target(game)
			face(goal)
			set_altitude(FLIGHT_HEIGHT+sin(flight_clock*4.5)*8.0)
			if global_position.distance_to(goal)>178.0:
				var before:=global_position
				global_position=global_position.move_toward(goal,speed*(1.28 if enraged else 1.0)*delta)
				velocity=Vector2.ZERO
				if before.distance_to(global_position)>0.01 and hurt_left<=0.0: play_anim("run")
			else:
				if hurt_left<=0.0: play_anim("idle")
				if mode_time<=0.0: begin_attack(game,goal)
		"fireball_warning":
			set_altitude(FLIGHT_HEIGHT+sin(flight_clock*4.0)*4.0)
			if mode_time<=0.0:
				projectile_origin=mouth_world()
				set_mode("fireball",0.68,"attack")
				game.play_world_sound("dragon_fire",global_position,-10)
		"fireball":
			if mode_time<=0.0:
				game.dragon_area_hit(attack_point,FIREBALL_RADIUS,scaled_damage(34),scaled_damage(27),self,0.0)
				game.make_dragon_burn(attack_point,72.0,scaled_damage(5),self)
				game.dragon_burst(attack_point,1.1)
				attack_hits+=1
				set_mode("flight",duration(1.10),"idle")
		"breath_warning":
			if mode_time<=0.0:
				set_mode("breath",1.02,"attack")
				strike_clock=0.0
				game.play_world_sound("dragon_fire",global_position,-8)
		"breath":
			strike_clock-=delta
			if strike_clock<=0.0:
				strike_clock+=0.5
				game.dragon_cone_hit(global_position,aim,BREATH_RANGE,BREATH_ANGLE,scaled_damage(13),scaled_damage(11),self)
				attack_hits+=1
			if mode_time<=0.0:
				var scorch:=global_position+aim*BREATH_RANGE*0.72
				game.make_dragon_burn(scorch,78.0,scaled_damage(5),self)
				set_mode("flight",duration(1.12),"idle")
		"dive_warning":
			face(attack_point)
			set_altitude(FLIGHT_HEIGHT+sin(flight_clock*4.0)*5.0)
			if mode_time<=0.0:
				start_point=global_position
				set_mode("dive",0.56,"dive")
				game.play_world_sound("dragon_roar",global_position,-13)
		"dive":
			global_position=start_point.lerp(attack_point,progress*progress)
			set_altitude(lerpf(FLIGHT_HEIGHT,0.0,progress))
			if mode_time<=0.0:
				global_position=attack_point
				set_altitude(0)
				set_meta("airborne",false)
				z_index=0
				game.dragon_area_hit(attack_point,DIVE_RADIUS,scaled_damage(28),scaled_damage(23),self,24.0)
				game.dragon_burst(attack_point,1.25)
				attack_hits+=1
				landed_left=LAND_SECONDS
				set_mode("gust_warning",1.05,"gust")
		"gust_warning":
			landed_left-=delta
			if mode_time<=0.0:
				game.dragon_area_hit(global_position,GUST_RADIUS,scaled_damage(14),0,self,64.0)
				game.dragon_burst(global_position,0.8)
				attack_hits+=1
				set_mode("grounded",maxf(1.0,landed_left),"ground")
		"grounded":
			if mode_time<=0.0:
				set_meta("airborne",true)
				z_index=6
				set_mode("takeoff",0.90,"takeoff")
		"takeoff":
			set_altitude(lerpf(0.0,FLIGHT_HEIGHT,progress))
			if mode_time<=0.0:
				set_mode("flight",duration(1.0),"idle")
	if hurt_left>0.0 and mode in ["flight","grounded"]: play_anim("hurt")
	queue_redraw()

func begin_attack(game: Node2D,goal: Vector2) -> void:
	attack_point=goal
	aim=(goal-global_position).normalized()
	if aim.is_zero_approx(): aim=visual_forward
	face(goal)
	var selection:=next_attack%3
	next_attack+=1
	match selection:
		0:
			set_mode("fireball_warning",duration(1.45),"charge")
		1:
			set_mode("breath_warning",duration(1.35),"charge")
		2:
			# Land on real walkable ground near the selected threat. No ground
			# unit has to climb a cliff or enter a building to reach the boss.
			var landing:Vector2=game.dragon_landing_point(goal,global_position)
			if landing==Vector2.INF:
				# No legal landing nearby; choose a ranged attack instead.
				set_mode("fireball_warning",duration(1.45),"charge")
			else:
				attack_point=landing
				set_mode("dive_warning",duration(1.65),"charge")
	game.play_world_sound("dragon_roar",global_position,-16)

func update_timers(delta: float) -> void:
	super.update_timers(delta)
	if not alive:
		defeat_elapsed+=delta
		set_altitude(maxf(0.0,altitude-135.0*delta))
		sprite.modulate.a=1.0-clampf((defeat_elapsed-1.0)/0.65,0,1)
		queue_redraw()
	elif hurt_left>0 and mode in ["flight","grounded"] and sprite.sprite_frames.has_animation(directional_animation("hurt")):
		# Brief visible flinch plus the inherited white hit flash; no stun-lock.
		play_anim("hurt")
	elif mode=="grounded" and str(sprite.animation).begins_with("ground_hurt_"):
		play_anim("ground")

func take_damage(amount: int, _hit_direction: Vector2=Vector2.ZERO) -> void:
	if not alive: return
	hp=maxi(0,hp-maxi(0,amount))
	flash_left=flash_duration
	flash_material.set_shader_parameter("flash",1.0)
	if hp<=0:
		alive=false
		activity=false
		collision_layer=0
		collision_mask=0
		velocity=Vector2.ZERO
		set_meta("airborne",false)
		set_mode("defeat",1.65,"defeat")
		defeated.emit(self)
		# Unlike an ordinary pawn, the large fall/defeat sequence can finish.
		get_tree().create_timer(1.70,false).timeout.connect(queue_free)
	else:
		hurt_left=0.18
	queue_redraw()

func draw_warning_circle(point: Vector2,radius: float,color: Color) -> void:
	var local:=to_local(point)
	draw_circle(local,radius,Color(color.r,color.g,color.b,0.18))
	draw_arc(local,radius,0,TAU,48,color,3.0,true)
	var fill:=1.0-mode_time/maxf(0.001,mode_total)
	draw_arc(local,radius-7,0,maxf(0.02,TAU*fill),48,Color("ffedab"),3.5,true)
	draw_line(local-Vector2(12,0),local+Vector2(12,0),color,2.0)
	draw_line(local-Vector2(0,12),local+Vector2(0,12),color,2.0)

func draw_cone(active: bool) -> void:
	var points:=PackedVector2Array([Vector2.ZERO])
	for i in range(19):
		points.append(aim.rotated(lerpf(-BREATH_ANGLE,BREATH_ANGLE,float(i)/18.0))*BREATH_RANGE)
	draw_colored_polygon(points,Color(1.0,0.27 if active else 0.57,0.04,0.31 if active else 0.17))
	for angle in [-BREATH_ANGLE,BREATH_ANGLE]:
		draw_line(Vector2.ZERO,aim.rotated(angle)*BREATH_RANGE,Color("ffac4e"),3.0,true)
	draw_arc(Vector2.ZERO,BREATH_RANGE,aim.angle()-BREATH_ANGLE,aim.angle()+BREATH_ANGLE,20,Color("ffc866"),3,true)
	if active:
		var normal:=Vector2(-aim.y,aim.x)
		for i in range(7):
			var along:=45.0+float(i)*32
			var width:=along*tan(BREATH_ANGLE)*0.72
			var wobble:=sin(flight_clock*12.0+i*2.3)*width
			var center:=aim*along+normal*wobble
			var frame:=int(flight_clock*15+i)%8
			var side:=54.0+float(i)*4.0
			draw_texture_rect_region(FLAMES,Rect2(center-Vector2.ONE*side*0.5,Vector2.ONE*side),Rect2(frame*64,0,64,64),Color(1,0.82,0.63,0.95))

func _draw() -> void:
	if not alive: return
	if enraged:
		draw_arc(Vector2.ZERO,66,0,TAU,32,Color(1.0,0.24,0.06,0.60+0.2*sin(flight_clock*8)),3,true)
	if mode in ["fireball_warning","fireball"]: draw_warning_circle(attack_point,FIREBALL_RADIUS,Color("ff8e43"))
	if mode in ["dive_warning","dive"]: draw_warning_circle(attack_point,DIVE_RADIUS,Color("ff6352"))
	if mode=="gust_warning": draw_warning_circle(global_position,GUST_RADIUS,Color("f4b96b"))
	if mode in ["breath_warning","breath"]: draw_cone(mode=="breath")
	if mode=="fireball":
		var progress:=clampf(1.0-mode_time/mode_total,0,1)
		var center:=to_local(projectile_origin.lerp(attack_point,progress))
		for j in range(3,0,-1):
			var trail:=to_local(projectile_origin.lerp(attack_point,maxf(0,progress-float(j)*0.07)))
			draw_circle(trail,14.0-float(j)*2,Color(1,0.29,0.03,0.36))
		draw_circle(center,17,Color("b53a18"))
		draw_circle(center,12,Color("ff953b"))
		draw_circle(center,7,Color("fff2ab"))
