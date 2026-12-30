extends Node2D
## A self-contained rival capital. Its inhabitants are never registered in the
## player's blue roster or added to Chapter I's goblin invasion.
const FACTION := "red"
const CASTLE_LEVEL := 5
const ASSETS := "res://assets/spritesheets/"
const TILES := preload("res://scenes/world/islands/island_tileset.tres")
const ROYAL_SHADER := preload("res://assets/shaders/red_royal_palette.gdshader")
const ROYAL_FILES := {
	"axe":"Axe_Warrior", "heavy":"Armoured_Swordsman", "cavalry":"Mounted_Knight",
	"siege":"Siege_Cart", "king":"King"
}
const VILLAGER_FILES := {"man":"VillagerMan","woman":"VillagerWoman","child":"VillagerChild"}
const CIVILIAN_NAMES := ["Adela","Beren","Cora","Darin","Elin","Fara","Galen","Hana","Ivo","Jora","Kellan","Lina","Mira","Nolan","Orin","Pia","Rina","Soren"]
var patrols: Array[Dictionary] = []
var defenders: Array[AnimatedSprite2D] = []
var civilians: Array[AnimatedSprite2D] = []
var workers: Array[AnimatedSprite2D] = []
var frames_cache: Dictionary = {}
var actors: Node2D
var royal_material: ShaderMaterial
var united:=false

func _ready() -> void:
	set_meta("faction", FACTION)
	set_meta("castle_level", CASTLE_LEVEL)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	royal_material = ShaderMaterial.new()
	royal_material.shader = ROYAL_SHADER
	make_terrain()
	actors = Node2D.new()
	actors.name = "RedGarrison"
	actors.y_sort_enabled = true
	add_child(actors)
	build_capital()
	build_military()
	build_civilians()
	build_resources()

func build_capital() -> void:
	building("castle", "Castle", Vector2(0,-345), 1.7)
	# Two residential neighbourhoods, with courtyards for civilian patrols.
	for side in [-1,1]:
		for row in range(2):
			for i in range(4):
				var kind := (row*4+i)%3+1
				building("house%d"%kind,"House%d"%kind,Vector2(side*(615+i*180),-465+row*240),0.92)
	for p in [Vector2(-1420,-445),Vector2(1420,-445),Vector2(-1510,25),Vector2(1510,25),Vector2(-1340,535),Vector2(1340,535),Vector2(-400,-525),Vector2(400,-525)]:
		var tower := building("tower","Tower",p,1.03)
		unit("archer",p+Vector2(0,-175),Vector2.ZERO,tower.z_index+2)
		unit("warrior",p+Vector2(70,25),Vector2(35,0))
	building("barracks","Barracks",Vector2(-590,45),1.15)
	building("archery","Archery",Vector2(590,45),1.15)
	building("monastery","Monastery",Vector2(0,250),0.95)
	building("barracks","Barracks",Vector2(-1115,205),1.0)
	building("archery","Archery",Vector2(1115,205),1.0)
	# The king stays near his palace, rather than joining the army roster.
	unit("king",Vector2(0,-260),Vector2(90,0))

func build_military() -> void:
	for i in range(6):
		unit("warrior",Vector2(-520+i*83,132),Vector2(26,0))
		unit("archer",Vector2(105+i*83,132),Vector2(28,0))
	for i in range(4):
		unit("lancer",Vector2(-405+i*270,345),Vector2(48,0))
	for i in range(2):
		unit("monk",Vector2(-145+i*290,245),Vector2(24,0))
	# Elite troops assemble in the southern training district.
	for i in range(6):
		unit("axe",Vector2(-1190+i*146,410),Vector2(30,0))
		unit("heavy",Vector2(-1190+i*146,570),Vector2(24,0))
	for i in range(4):
		unit("cavalry",Vector2(-230+i*200,455),Vector2(45,0))
	for i in range(3):
		unit("siege",Vector2(-195+i*235,635),Vector2(25,0))

func build_civilians() -> void:
	for i in range(18):
		var role: String=["man","woman","child"][i%3]
		var side := -1 if i<9 else 1
		var j := i%9
		var p := Vector2(side*(690+(j%3)*220+(j%2)*19),-351+int(j/3)*93+(j%3)*14)
		# Most townsfolk walk around the residential courtyards; use a short
		# route parallel to the row, with idle pauses.
		var npc := unit(role,p,Vector2((25+float(j%4)*7)*side,0))
		npc.set_meta("display_name",CIVILIAN_NAMES[i])
	for i in range(8):
		var p := Vector2(-1400+i*95,290) if i<4 else Vector2(940+(i-4)*140,370)
		unit("worker",p,Vector2(0,35))

func build_resources() -> void:
	# Coastal trees, woodland, mining deposits and a sheep pasture to the east.
	for i in range(11):
		decor("res://scenes/tree%d.tscn"%(i%4+1),Vector2(-1130+i*226,-645),0.7)
	for i in range(10):
		decor("res://scenes/tree%d.tscn"%(i%4+1),Vector2(-1040+i*230,730),0.65)
	for p in [Vector2(-1510,-205),Vector2(1510,-205),Vector2(-1470,215),Vector2(1470,250),Vector2(-1270,715),Vector2(1250,700)]:
		decor("res://scenes/tree2.tscn",p,0.65)
	for i in range(4):
		decor("res://scenes/resources/gold/gold_stone_%d.tscn"%(i+1),Vector2(-1410+i%2*110,120+i/2*85),0.95)
		decor("res://scenes/resources/stone/rock_%d.tscn"%(i+1),Vector2(1190+i%2*100,-80+i/2*85),1.0)
	building("house3","House3",Vector2(1040,455),1.03).set_meta("role","farm")
	building("house2","House2",Vector2(1255,410),1.03).set_meta("role","warehouse")
	for i in range(6):
		var sheep := decor("res://scenes/resources/sheep/sheep.tscn",Vector2(855+i%3*125,555+i/3*100),0.85)
		sheep.set("wander_radius",38.0)
		sheep.set_meta("faction",FACTION)
	for i in range(7):
		decor("res://scenes/resources/bushes/bush_%d.tscn"%(i%4+1),Vector2(-1400+i*420,-570),0.66)

func decor(path: String, at: Vector2, size: float) -> Node2D:
	var n := load(path).instantiate() as Node2D
	n.position = at
	n.scale = Vector2.ONE*size
	actors.add_child(n)
	return n

func make_terrain() -> void:
	var ground := TileMapLayer.new()
	ground.name = "Terrain"
	ground.tile_set = TILES
	ground.z_index = -6
	add_child(ground)
	var land: Dictionary = {}
	for y in range(-12,13):
		var extent := 26-maxi(0,absi(y)-8)*2
		for x in range(-extent,extent+1):
			land[Vector2i(x,y)]=true
	for cell: Vector2i in land:
		var ax := 0 if not land.has(cell+Vector2i.LEFT) else (2 if not land.has(cell+Vector2i.RIGHT) else 1)
		var ay := 0 if not land.has(cell+Vector2i.UP) else (2 if not land.has(cell+Vector2i.DOWN) else 1)
		ground.set_cell(cell,2,Vector2i(ax,ay))
	var road := TileMapLayer.new()
	road.name = "Roads"
	road.tile_set = TILES
	road.z_index = -5
	road.self_modulate = Color(0.92,0.83,0.66)
	add_child(road)
	for x in range(-22,23):
		for y in [2,3,-2]:
			if land.has(Vector2i(x,y)): road.set_cell(Vector2i(x,y),4,Vector2i(1,1))
	for y in range(-5,11):
		for x in [-1,0, -10,10]:
			road.set_cell(Vector2i(x,y),4,Vector2i(1,1))

func building(kind: String, filename: String, at: Vector2, size: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = filename
	s.texture = load(ASSETS+"buildings/"+kind+"/red/"+filename+".png")
	s.position = at
	s.offset = Vector2(0,-s.texture.get_height()*0.39)
	s.scale = Vector2.ONE*size
	s.set_meta("faction",FACTION)
	s.set_meta("level",CASTLE_LEVEL)
	s.set_meta("building_kind",kind)
	s.set_meta("building_file",filename)
	actors.add_child(s,true)
	return s

func unit(role: String, at: Vector2, route: Vector2, depth: int=0) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.name = role.capitalize()
	s.sprite_frames = get_frames(role)
	s.position = at
	s.offset = Vector2(0,-24)
	s.scale = Vector2.ONE*(0.88 if role=="lancer" else 0.95)
	if ROYAL_FILES.has(role):
		s.material = royal_material
		s.offset = Vector2(0,-112)
		s.scale = Vector2.ONE*float({"axe":0.62,"heavy":0.73,"cavalry":0.75,"siege":0.80,"king":0.61}[role])
	elif VILLAGER_FILES.has(role):
		s.material = royal_material
		s.offset = Vector2(0,-84)
		s.scale = Vector2.ONE*(0.40 if role=="child" else 0.50)
	s.z_index = depth
	s.set_meta("faction",FACTION)
	s.set_meta("level",CASTLE_LEVEL)
	s.set_meta("role",role)
	actors.add_child(s,true)
	s.play("idle")
	if role=="worker": workers.append(s)
	elif VILLAGER_FILES.has(role) or role=="king": civilians.append(s)
	else: defenders.append(s)
	if route != Vector2.ZERO:
		patrols.append({"sprite":s,"home":at,"route":route,"clock":float(patrols.size()%5)*0.55})
	return s

func add_row(frames: SpriteFrames, tex: Texture2D, anim: String, row: int, cell: int, count: int, fps: float, start: int=0) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim,fps)
	frames.set_animation_loop(anim,anim!="attack")
	for i in range(count):
		var frame := AtlasTexture.new()
		frame.atlas = tex
		frame.region = Rect2((start+i)*cell,row*cell,cell,cell)
		frame.filter_clip = true
		frames.add_frame(anim,frame)

# Capture changes only the decorative capital, never the player's troop
# roster. Both palettes remain available for replaying earlier chapters.
func set_united(value:bool)->void:
	if united==value:return
	united=value
	var palette:="blue" if united else "red"
	set_meta("faction",palette)
	for n in actors.get_children():
		if not n.has_meta("faction"):continue
		n.set_meta("faction",palette)
		if n is Sprite2D and n.has_meta("building_kind"):
			var path:=ASSETS+"buildings/"+str(n.get_meta("building_kind"))+"/"+palette+"/"+str(n.get_meta("building_file"))+".png"
			if ResourceLoader.exists(path):
				n.texture=load(path)
				n.offset=Vector2(0,-n.texture.get_height()*0.39)
		elif n is AnimatedSprite2D:
			var role:String=n.get_meta("role","")
			if role.is_empty():continue
			var anim:StringName=n.animation
			n.sprite_frames=get_frames(role)
			n.material=royal_material if not united and (ROYAL_FILES.has(role) or VILLAGER_FILES.has(role)) else null
			n.play(anim if n.sprite_frames.has_animation(anim) else &"idle")
			if role=="king":n.visible=not united

func get_frames(role: String) -> SpriteFrames:
	var palette:="blue" if united else "red"
	var cache_key:=role+":"+palette
	if frames_cache.has(cache_key): return frames_cache[cache_key]
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	if ROYAL_FILES.has(role):
		var tex: Texture2D = load(ASSETS+"characters/royal_blue/"+ROYAL_FILES[role]+"_Blue_Spritesheet_v2.png")
		add_row(frames,tex,"idle",0,256,6,6)
		add_row(frames,tex,"run",1,256,6,10)
		if role!="king": add_row(frames,tex,"attack",2,256,6,6 if role=="heavy" else 9)
	elif VILLAGER_FILES.has(role):
		var tex: Texture2D = load(ASSETS+"characters/npcs/"+VILLAGER_FILES[role]+"_Animations.png")
		add_row(frames,tex,"idle",0,192,2,3)
		add_row(frames,tex,"run",0,192,2,7,2)
	else:
		var prefix: String = {"warrior":"Warrior_","archer":"Archer_","lancer":"Lancer_","monk":"","worker":"Pawn_"}[role]
		var size := 320 if role=="lancer" else 192
		for anim in ["idle","run"]:
			var tex: Texture2D = load(ASSETS+"characters/"+role+"/"+palette+"/"+prefix+anim.capitalize()+".png")
			add_row(frames,tex,anim,0,size,tex.get_width()/size,8.0 if anim=="idle" else 10.0)
	frames_cache[cache_key] = frames
	return frames

func _process(delta: float) -> void:
	for p in patrols:
		p.clock += delta
		var t := fmod(p.clock,6.0)
		var s: AnimatedSprite2D = p.sprite
		var motion := 0.0
		if t<2.0: motion=t/2.0
		elif t<3.0: motion=1.0
		elif t<5.0: motion=1.0-(t-3.0)/2.0
		s.position=p.home+p.route*motion
		if absf(p.route.x)>0.01:
			s.flip_h=(p.route.x<0)!=(t>=3.0 and t<5.0)
		s.play("run" if t<2.0 or (t>=3.0 and t<5.0) else "idle")
