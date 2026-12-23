extends Node2D
var age:=0.0
var particles:Array[Vector2]=[]
func _ready() -> void:
	z_index=14
	for i in range(15):
		particles.append(Vector2(randf_range(-46,46),randf_range(-42,4)))
func _process(delta:float) -> void:
	age+=delta
	if age>=0.7: queue_free()
	else: queue_redraw()
func _draw() -> void:
	var t:=clampf(age/0.7,0,1)
	for i in particles.size():
		var pos:=particles[i]*(1.0+t*0.65)-Vector2(0,17*t)
		var side:=4.0+6.0*t
		var color:=Color("d4bd95") if i%2==0 else Color("9b846d")
		color.a=(1.0-t)*0.68
		draw_rect(Rect2(pos,Vector2.ONE*side),color)
