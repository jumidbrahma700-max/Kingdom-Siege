extends Node2D
## Shared eight-frame pixel flame; illumination is not capped; a small additive halo remains visible on low-end renderers.
static var flame_atlas: ImageTexture
@onready var flame: Sprite2D=$Flame
@onready var light: PointLight2D=$FireLight
var offset := 0.0
var halo:Sprite2D

func _ready() -> void:
	light.shadow_enabled=false
	if flame_atlas==null: flame_atlas=make_flame_atlas()
	flame.texture=flame_atlas
	halo=Sprite2D.new()
	halo.name="WarmGlow"
	halo.position=light.position
	halo.texture=light.texture
	halo.scale=Vector2.ONE*light.texture_scale
	halo.z_index=2
	halo.light_mask=0
	var mat:=CanvasItemMaterial.new()
	mat.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
	halo.material=mat
	add_child(halo)
	offset=fposmod(global_position.x*0.019+global_position.y*0.013,TAU)
	update_fire(0.0,0.0,false)

func update_fire(darkness: float,clock: float,within_light_budget: bool=true) -> void:
	var burning: bool=get_meta("built",true) and not get_meta("under_construction",false) and not get_meta("dragon_disabled",false)
	flame.visible=burning
	if burning:
		flame.frame=int(clock*12.0+offset*2.0)%flame.hframes
		flame.self_modulate=Color(1.25,1.13,0.92,1.0)
	light.enabled=burning and within_light_budget and darkness>0.02
	halo.visible=light.enabled
	if light.enabled:
		var flicker:=0.74+0.08*sin(clock*11.0+offset)+0.04*sin(clock*17.0+offset)
		light.energy=darkness*flicker
		# The additive sprite also lights entrances when many PointLight2D
		# sources overlap the same terrain canvas item.
		halo.self_modulate=Color(1.0,0.57,0.24,0.24*darkness*flicker)


static func make_flame_atlas() -> ImageTexture:
	var img:=Image.create(32*8,32,false,Image.FORMAT_RGBA8)
	var palette: Array[Color]=[Color("c34525"),Color("ff8c29"),Color("ffdc68"),Color("fff4bf")]
	for f in range(8):
		var a:=TAU*float(f)/8.0
		var lean:=roundi(sin(a)*3.0)
		var h:=roundi(cos(a)*2.0)
		var layers: Array[PackedVector2Array]=[
			PackedVector2Array([Vector2(7,28),Vector2(5,22),Vector2(8,16),Vector2(10,19),Vector2(10,12),Vector2(14+lean,6+h),Vector2(15+lean,1+h),Vector2(19+lean,10),Vector2(21,16),Vector2(24,11),Vector2(26,20),Vector2(25,27),Vector2(21,30),Vector2(11,30)]),
			PackedVector2Array([Vector2(9,27),Vector2(8,22),Vector2(12,16),Vector2(13,21),Vector2(13,13),Vector2(15+lean,7+h),Vector2(19+lean,16),Vector2(21,21),Vector2(24,17),Vector2(24,25),Vector2(21,29),Vector2(12,29)]),
			PackedVector2Array([Vector2(12,27),Vector2(11,24),Vector2(14,19),Vector2(14,15),Vector2(17+lean/2.0,11+h),Vector2(19,20),Vector2(22,24),Vector2(21,28),Vector2(15,29)]),
			PackedVector2Array([Vector2(15,28),Vector2(13,25),Vector2(16,19),Vector2(18,16+h),Vector2(18,23),Vector2(20,26),Vector2(19,28)])
		]
		for y in range(32):
			for x in range(32):
				var point:=Vector2(x+0.5,y+0.5)
				for layer in range(layers.size()):
					if Geometry2D.is_point_in_polygon(point,layers[layer]):
						img.set_pixel(f*32+x,y,palette[layer])
		var spark_y:=3+(f*3)%10
		img.set_pixel(f*32+25-(f%3),spark_y,Color("ffc653"))
	return ImageTexture.create_from_image(img)
