extends Node2D
## Small stylized pixel sparks; self-cleans after the burst.
var direction: Vector2 = Vector2.RIGHT
var particles: Array[Dictionary] = []
var age: float = 0.0
const DURATION: float = 0.29
const COLORS = [Color("fff4c5"), Color("f9d474"), Color("e6a84b"), Color("ffffff")]

func _ready() -> void:
	add_to_group("impact_particles")
	z_index = 12
	for i in range(12):
		var angle := direction.angle() + randf_range(-1.65, 1.65)
		var motion := Vector2.from_angle(angle) * randf_range(55.0, 150.0)
		particles.append({"motion":motion,"size":randf_range(2.5,5.0),"color":COLORS[i%COLORS.size()]})
	queue_redraw()

func _process(delta: float) -> void:
	age += delta
	if age>=DURATION:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var t := clampf(age/DURATION,0.0,1.0)
	for p in particles:
		var point: Vector2=p.motion*age* (1.0-0.35*t)+Vector2(0.0,45.0*age*age)
		var color: Color=p.color
		color.a=1.0-t
		var side: float=p.size*(1.0-0.65*t)
		draw_rect(Rect2(point.snapped(Vector2(1,1))-Vector2.ONE*side/2.0,Vector2.ONE*side),color)
	var ring_color:=Color(1.0,0.94,0.75,(1.0-t)*0.75)
	draw_arc(Vector2.ZERO,4.0+t*20.0,0,TAU,20,ring_color,1.5,true)
