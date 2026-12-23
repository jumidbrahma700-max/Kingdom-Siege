extends Node2D
const FLAMES=preload("res://assets/spritesheets/effects/Fire_02.png")
var game: Node2D
var owner_dragon: Node2D
var radius:=72.0
var damage:=5
var remaining:=4.5
var tick:=0.8
var clock:=0.0

func setup(g: Node2D, at: Vector2, size:float, hurt:int, source:Node2D) -> void:
	game=g;global_position=at;radius=size;damage=hurt;owner_dragon=source
	z_index=4
	queue_redraw()

func advance(delta: float) -> bool:
	if not is_instance_valid(owner_dragon) or not owner_dragon.alive: return false
	remaining-=delta;clock+=delta;tick-=delta
	if remaining<=0: return false
	if tick<=0:
		tick+=0.85
		game.dragon_area_hit(global_position,radius,damage,ceili(damage*0.55),owner_dragon,0.0)
	queue_redraw()
	return true

func _draw() -> void:
	var alpha:=clampf(remaining,0.0,1.0)
	draw_circle(Vector2.ZERO,radius,Color(0.75,0.18,0.03,0.18*alpha))
	draw_arc(Vector2.ZERO,radius,0,TAU,36,Color(1,0.38,0.12,0.6*alpha),2,true)
	for i in range(6):
		var center:=Vector2.from_angle(float(i)*TAU/6.0)*radius*0.65
		var frame:=int(clock*12.0+float(i)*2)%10
		draw_texture_rect_region(FLAMES,Rect2(center-Vector2(19,26),Vector2(38,38)),Rect2(frame*64,0,64,64),Color(1,0.86,0.66,alpha))
