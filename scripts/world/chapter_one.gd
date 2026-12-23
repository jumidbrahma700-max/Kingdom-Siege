extends Node2D
## Chapter 1 is a small playable vertical slice. The original large world remains in main.tscn.
const IMPACT = preload("res://scripts/combat/impact_sparks.gd")
const Actor = preload("res://scripts/combat/chapter_actor.gd")
const COMMANDER = preload("res://scenes/characters/chapter_commander.tscn")
const WARRIOR = preload("res://scenes/troops/blue/chapter_warrior.tscn")
const ARCHER = preload("res://scenes/troops/blue/chapter_archer.tscn")
const GOBLIN = preload("res://scenes/enemies/goblinwarrior.tscn")
const GOBLIN_ARCHER = preload("res://scenes/enemies/goblinarcher.tscn")
const SLIME = preload("res://scenes/enemies/slime.tscn")
const ORC = preload("res://scenes/enemies/orc.tscn")
const ELF = preload("res://scenes/enemies/elfarcher.tscn")
const DRAGON = preload("res://scenes/enemies/dragon.tscn")
const SHEEP = preload("res://scenes/resources/sheep/sheep.tscn")
const CASTLE = preload("res://scenes/buildings/castle.tscn")
const BARRACKS = preload("res://scenes/buildings/barracks.tscn")
const ARCHERY = preload("res://scenes/buildings/archery.tscn")
const HOUSE = preload("res://scenes/buildings/house1.tscn")
const TOWER = preload("res://scenes/buildings/tower.tscn")
const WAREHOUSE = preload("res://scenes/buildings/house2.tscn")
const FARM = preload("res://scenes/buildings/house3.tscn")
const MONASTERY = preload("res://scenes/buildings/monastery.tscn")
const LANCER = preload("res://scenes/troops/blue/chapter_lancer.tscn")
const MONK = preload("res://scenes/troops/blue/chapter_monk.tscn")
const SHOP = {
 "house":{"scene":HOUSE,"title":"House","gold":20,"wood":45,"stone":0,"desc":"+20 housing"},
 "tower":{"scene":TOWER,"title":"Tower","gold":35,"wood":55,"stone":15,"desc":"Deploy an archer onto the tower"},
 "barracks":{"scene":BARRACKS,"title":"Barracks","gold":45,"wood":60,"stone":20,"desc":"Warriors and lancers"},
 "archery":{"scene":ARCHERY,"title":"Archery range","gold":45,"wood":50,"stone":15,"desc":"Train archers"},
 "monastery":{"scene":MONASTERY,"title":"Monastery","gold":60,"wood":55,"stone":30,"desc":"Train healers"},
 "warehouse":{"scene":WAREHOUSE,"title":"Warehouse","gold":25,"wood":50,"stone":20,"desc":"+150 each storage"},
 "farm":{"scene":FARM,"title":"Farm","gold":20,"wood":35,"stone":0,"desc":"Food production"},
 "lumber":{"scene":FARM,"title":"Lumber camp","gold":25,"wood":30,"stone":0,"desc":"Wood production"},
 "quarry":{"scene":FARM,"title":"Quarry","gold":30,"wood":35,"stone":0,"desc":"Stone production"}
}
const TRAINS = {"warrior":[30,18,"barracks"],"archer":[40,20,"archery"],"lancer":[45,22,"barracks"],"monk":[55,25,"monastery"],"axe":[60,28,"barracks"],"heavy":[85,35,"barracks"],"cavalry":[80,32,"barracks"],"siege":[100,40,"barracks"]}
const ROLE_NAMES = {"warrior":"Warrior","archer":"Archer","lancer":"Lancer","monk":"Monk","axe":"Axe Warrior","heavy":"Heavy Knight","cavalry":"Cavalry","siege":"Siege Cart"}
const UNIT_SCENES = {"warrior":WARRIOR,"archer":ARCHER,"lancer":LANCER,"monk":MONK,"axe":preload("res://scenes/troops/blue/chapter_axe.tscn"),"heavy":preload("res://scenes/troops/blue/chapter_heavy.tscn"),"cavalry":preload("res://scenes/troops/blue/chapter_cavalry.tscn"),"siege":preload("res://scenes/troops/blue/chapter_siege.tscn")}
const TRAIN_CAMP = Vector2(1810,650)
const FARM_POS = Vector2(1650,980)
const LAND = Rect2(64,64,2560,1472)
const CARD_ART = preload("res://assets/spritesheets/ui/cards/TroopCardConcept.png")
const WORKER_SCENE = preload("res://scenes/troops/blue/worker.tscn")
const FIRST_WAVE_SECONDS = 600.0
@export var first_wave_delay: float = 600.0
var card_panel: PanelContainer
var card_buttons: Dictionary = {}
var armed_card := ""
var drag_start := Vector2.ZERO
var card_held := false
var drag_ghost: Label
var intro_step := 0
var cinematic := false
var wave_preview := false
var wave_camera_locked := false
var camera_goal := Vector2(2010,830)
var strategic_zoom := 0.80
var nav := AStarGrid2D.new()
var worker_nodes: Array[Dictionary] = []
var slot_display: Label
var recall_button: Button
var wave_camera_return := Vector2.ZERO
var goblin_entry := Vector2(160,700)
var king_arrival := false
var troop_icon: Button
var strategic_ready := false
const TREES = [preload("res://scenes/tree1.tscn"),preload("res://scenes/tree2.tscn"),preload("res://scenes/tree3.tscn"),preload("res://scenes/tree4.tscn")]
const GOLD = preload("res://scenes/resources/gold/gold_stone_2.tscn")
const STONE = preload("res://scenes/resources/stone/rock_2.tscn")
const BUSH = preload("res://scenes/resources/bushes/bush_2.tscn")
const MAP_SIZE = Vector2(2688, 1600)
const CASTLE_POS = Vector2(2120, 690)
const RESCUE_POS = Vector2(1010, 730)
const NAMES = ["Aren", "Borin", "Cerin", "Dara", "Eland", "Fenn", "Garin", "Hale", "Ira", "Joren", "Kara", "Lio", "Mira", "Nox", "Oren", "Perrin", "Rhea", "Soren", "Tarin", "Vale"]
enum Phase { MENU, APPROACH, TALK, RESCUE, ESCORT, KING_TALK, PREPARE, WAVE, VICTORY, FAILED }
var phase: Phase = Phase.MENU
@onready var ground: TileMapLayer = $Ground
@onready var objects: Node2D = $WorldObjects
@onready var camera: Camera2D = $Camera
@onready var dialogue: CanvasLayer = $DialoguePanel
var hero: Actor
var princess: Node2D
var king: Node2D
var castle: Node2D
var troops: Array[Actor] = []
var enemies: Array[Actor] = []
var sheep_nodes: Array[Node2D] = []
var resources: Array[Dictionary] = []
var obstacles: Array[Vector2] = []
var selected: Actor
var overview: bool = false
var wander_goal := Vector2.ZERO
var wander_timer: float = 0
var gold: int = 110
var wood: int = 100
var food: int = 100
var castle_hp: int = 350
var castle_max: int = 350
var reputation: int = 0
var houses: int = 1
var stone: int = 70
var storage: int = 300
var workers: int = 2
var civilians: int = 1
var growth_clock: float = 0.0
var buildings: Array[Node2D] = []
var farm_count: int = 0
var lumber_count: int = 0
var quarry_count: int = 0
var princess_sprite: AnimatedSprite2D
var villagers: Array[Dictionary]=[]
var royals_entering: bool=false
var royal_exit:=Vector2(2120,740)
var route_index: int = 0
var escort_route: Array[Vector2] = [Vector2(1140,750),Vector2(1320,750),Vector2(1670,750),Vector2(1980,790),Vector2(2089,800)]
var resource_panel: PanelContainer
var resource_labels: Array[Label] = []
var resource_bars: Array[ProgressBar] = []
var population_label: Label
var shop_overlay: Control
var building_panel: PanelContainer
var building_column: VBoxContainer
var selected_building: Node2D
var shop_button: Button
var wave: int = 0
var countdown: float = FIRST_WAVE_SECONDS
var economy_clock: float = 0.0
var recruit_clock: float = 0.0
var recruit_queue: Array[String] = []
var name_count: int = 0
var dialogue_lines: Array = []
var dialogue_index: int = 0
var placing: String = ""
var status: String = ""
var status_time: float = 0.0
var hud: CanvasLayer
var top_label: Label
var objective_label: Label
var status_label: Label
var instructions: Label
var bottom: HBoxContainer
var train_warrior_button: Button
var train_archer_button: Button
var view_button: Button
var patrol_button: Button
var house_button: Button
var tower_button: Button
var wave_button: Button
var reinforce_button: Button
var roster: VBoxContainer
var menu: Control
var result_panel: Control
var tower_nodes: Array[Node2D] = []
var tower_clock: float = 0.0
var effects: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var raider: Actor
var raid_target: Node2D
var raid_time: float = 0.0

func _ready() -> void:
	rng.seed = 1835
	build_map()
	hero = spawn_actor(COMMANDER, Vector2(275, 748))
	hero.activity = false
	princess = place_scene(preload("res://scenes/characters/princess.tscn"), RESCUE_POS)
	princess_sprite = princess.get_node("AnimatedSprite2D")
	king = make_npc("King", CASTLE_POS + Vector2(4, 85), 65)
	# Ambushers wait for the first dialogue, keeping the start accessible.
	spawn_enemy(GOBLIN, RESCUE_POS + Vector2(-61, 20), false)
	spawn_enemy(GOBLIN, RESCUE_POS + Vector2(68, -14), false)
	dialogue.visible = false
	dialogue.get_node("%ContinueButton").pressed.connect(advance_dialogue)
	build_hud()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP_SIZE.x)
	camera.limit_bottom = int(MAP_SIZE.y)
	camera.zoom=Vector2.ONE*2.0
	camera.position = hero.global_position
	camera.reset_smoothing()
	rebuild_navigation()
	update_hud()

func build_map() -> void:
	# Reuse the ground textures from the supplied Tiny Swords world.
	var water := Sprite2D.new()
	water.texture=preload("res://assets/spritesheets/terrain/Tileset/Water Background color.png")
	water.centered=false
	water.scale=MAP_SIZE/water.texture.get_size()
	water.z_index=-20
	add_child(water)
	for y in range(1,24):
		for x in range(1,41):
			var source := 1
			if abs(y - 12) <= 1 and x > 2 and x < 39:
				source = 2
			elif x >= 26 and x <= 38 and y >= 6 and y <= 17:
				source = 4
			elif (x < 14 and (y < 8 or y > 16)) or (x > 15 and x < 24 and y < 6):
				source = 3
			var atlas := Vector2i(0 if x==1 else (2 if x==40 else 1),0 if y==1 else (2 if y==23 else 1))
			ground.set_cell(Vector2i(x,y),source,atlas)
	# Border forest and clusters, leaving a broad unobstructed road into town.
	for x in range(1,41,2):
		add_tree(Vector2(x*64+32, 80+rng.randf_range(0,50)))
		add_tree(Vector2(x*64+32, 1505-rng.randf_range(0,40)))
	for y in range(3,23,3):
		add_tree(Vector2(65,y*64))
		add_tree(Vector2(2610,y*64))
	for p in [Vector2(190,440),Vector2(350,410),Vector2(510,480),Vector2(715,410),Vector2(884,470),Vector2(1040,500),Vector2(1250,390),Vector2(1450,500),Vector2(200,1040),Vector2(390,1010),Vector2(565,1140),Vector2(750,1045),Vector2(930,1080),Vector2(1100,1150),Vector2(1330,1050),Vector2(1500,1200),Vector2(1680,390),Vector2(1770,1120),Vector2(2410,390),Vector2(2460,1190)]:
		add_tree(p)
	for p in [Vector2(280,550),Vector2(895,600),Vector2(1130,880),Vector2(1510,630),Vector2(1500,940),Vector2(2410,1040)]:
		place_scene(BUSH,p,0.75)
	castle = place_scene(CASTLE, CASTLE_POS, 0.60)
	block_at(CASTLE_POS + Vector2(0,-20),Vector2(100,52))
	register_building("barracks",Vector2(1810,650))
	register_building("archery",Vector2(2370,650))
	register_building("house",Vector2(1910,1015))
	register_building("tower",Vector2(2480,880))
	register_building("farm",FARM_POS)
	farm_count=1
	for p in [Vector2(1640,1090),Vector2(1740,1050),Vector2(1760,1140)]:
		var sheep := place_scene(SHEEP,p,0.83)
		sheep_nodes.append(sheep)
	for p in [Vector2(1440,900),Vector2(1520,1030),Vector2(1550,1160)]:
		add_resource(GOLD,p,"gold")
	for p in [Vector2(1300,960),Vector2(1200,1040)]:
		add_resource(STONE,p,"stone")
	add_worker(Vector2(1790,860),0)
	add_worker(Vector2(1700,1050),1)
	add_villager("VillagerChild",Vector2(2270,1000),35)
	# Walls prevent walking off this chapter's playable map.
	block_at(Vector2(42,800),Vector2(44,1600))
	block_at(Vector2(2646,800),Vector2(44,1600))
	block_at(Vector2(1344,42),Vector2(2688,44))
	block_at(Vector2(1344,1558),Vector2(2688,44))

func block_at(at: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	objects.add_child(body)
	return body

func place_scene(scene: PackedScene, at: Vector2, factor: float=1.0) -> Node2D:
	var node := scene.instantiate() as Node2D
	node.position = at
	node.scale = Vector2.ONE * factor
	objects.add_child(node)
	return node

func place_building(scene: PackedScene, at: Vector2) -> Node2D:
	var node := place_scene(scene, at, 0.78)
	block_at(at + Vector2(0,-12),Vector2(64,42))
	obstacles.append(at)
	return node

func register_building(kind: String, at: Vector2) -> Node2D:
	var n := place_building(SHOP[kind].scene,at)
	n.set_meta("built",true)
	n.set_meta("kind",kind)
	buildings.append(n)
	if kind=="tower": tower_nodes.append(n)
	if kind in ["farm","warehouse","lumber","quarry"]:
		var label:=Label.new()
		label.text=SHOP[kind].title
		label.position=Vector2(-48,5)
		label.add_theme_font_size_override("font_size",14)
		label.add_theme_color_override("font_outline_color",Color("222a23"))
		label.add_theme_constant_override("outline_size",5)
		n.add_child(label)
	return n

func add_tree(at: Vector2) -> void:
	var node := place_scene(TREES[rng.randi_range(0,3)], at, 0.76)
	var collision := block_at(at+Vector2(0,-6),Vector2(38,28))
	resources.append({"kind":"wood","node":node,"position":at,"collision":collision,"ready":true,"regrow":0.0})
	
func add_resource(scene: PackedScene, at: Vector2, kind: String) -> void:
	var node := place_scene(scene,at,0.65)
	resources.append({"kind":kind,"node":node,"position":at,"ready":true,"regrow":0.0})

func make_npc(kind: String, at: Vector2, height: float) -> Node2D:
	var n := Node2D.new()
	n.name=kind
	n.position=at
	var sprite:=AnimatedSprite2D.new()
	sprite.name="AnimatedSprite2D"
	var frames:=SpriteFrames.new()
	frames.remove_animation("default")
	var path: String="res://assets/spritesheets/characters/npcs/"+kind+"_Animations.png"
	var texture: Texture2D=load(path) if ResourceLoader.exists(path) else null
	if kind=="King":
		texture=preload("res://assets/spritesheets/characters/royal_blue/King_Blue_Spritesheet_v2.png")
		for anim in ["idle","walk"]:
			frames.add_animation(anim)
			frames.set_animation_speed(anim,6 if anim=="idle" else 10)
			for i in range(6):
				var tile:=AtlasTexture.new()
				tile.atlas=texture
				tile.region=Rect2(i*256,0 if anim=="idle" else 256,256,256)
				tile.filter_clip=true
				frames.add_frame(anim,tile)
		sprite.sprite_frames=frames
		sprite.scale=Vector2.ONE*0.36
		sprite.position.y=-32
		n.add_child(sprite)
		objects.add_child(n)
		sprite.play("idle")
		return n
	for anim in ["idle","walk"]:
		frames.add_animation(anim)
		frames.set_animation_speed(anim,3.0 if anim=="idle" else 7.0)
		frames.set_animation_loop(anim,true)
		for i in range(2):
			if texture!=null:
				var atlas:=AtlasTexture.new()
				atlas.atlas=texture
				atlas.region=Rect2((i+(2 if anim=="walk" else 0))*192,0,192,192)
				atlas.filter_clip=true
				frames.add_frame(anim,atlas,8.0 if anim=="idle" and i==0 else 1.0)
			else: frames.add_frame(anim,load("res://assets/spritesheets/characters/npcs/"+kind+".png"))
	sprite.sprite_frames=frames
	sprite.scale=Vector2.ONE*height/(160.0 if texture!=null else frames.get_frame_texture("idle",0).get_height())
	sprite.position.y=-height*0.52
	n.add_child(sprite)
	objects.add_child(n)
	sprite.play("idle")
	return n

func add_villager(kind: String, at: Vector2, height: float) -> void:
	var n:=make_npc(kind,at,height)
	villagers.append({"node":n,"home":at,"goal":at,"wait":rng.randf_range(1,3),"sheltered":false})

func add_worker(at: Vector2, job: int) -> void:
	var n:=make_npc("VillagerMan" if job==0 else "VillagerWoman",at,48)
	n.name="WorkerMan" if job==0 else "WorkerWoman"
	var model:=WORKER_SCENE.instantiate()
	var work_sprite: AnimatedSprite2D=model.get_node("AnimatedSprite2D").duplicate()
	model.free()
	work_sprite.name="WorkSprite"
	work_sprite.scale*=0.72
	work_sprite.position.y=-25
	n.add_child(work_sprite)
	work_sprite.hide()
	worker_nodes.append({"node":n,"job":job,"home":at,"goal":at,"wait":0.0,"sheltered":false,"working":false})

func move_workers(delta: float) -> void:
	for w in worker_nodes:
		var n: Node2D=w.node
		var sp: AnimatedSprite2D=n.get_node("WorkSprite")
		var civilian: AnimatedSprite2D=n.get_node("AnimatedSprite2D")
		if phase==Phase.WAVE and not wave_preview:
			w.goal=Vector2(1910,1025)
			if n.position.distance_to(w.goal)<10:
				n.hide()
				w.sheltered=true
				continue
		elif w.sheltered:
			n.show()
			w.sheltered=false
			w.goal=w.home
		var v: Vector2=w.goal-n.position
		if v.length()>5:
			sp.hide()
			civilian.show()
			walk_npc(n,w.goal,70,delta)
		else:
			civilian.hide()
			sp.show()
			sp.play("Pawn_Interact Hammer" if w.job==0 else "Pawn_Idle Wood")
			w.wait-=delta
			if w.wait<=0 and phase!=Phase.WAVE:
				w.wait=3.0
				var points: Array=[Vector2(1780,755),Vector2(1870,825),Vector2(1840,930)] if w.job==0 else [Vector2(1605,1060),Vector2(1690,1135),Vector2(1740,1020)]
				w.goal=points[rng.randi_range(0,points.size()-1)]

func walk_npc(n: Node2D, goal: Vector2, speed: float, delta: float) -> bool:
	var v:=goal-n.global_position
	var sprite: AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	if v.length()<4:
		sprite.play("idle")
		return true
	n.global_position+=v.normalized()*minf(v.length(),speed*delta)
	if absf(v.x)>1: sprite.flip_h=v.x<0
	sprite.play("walk",1.65 if speed>120 else 1.0)
	return false

func move_civilians(delta: float) -> void:
	if royals_entering:
		if princess.visible and walk_npc(princess,royal_exit,95,delta): princess.hide()
		if king.visible and walk_npc(king,royal_exit,82,delta): king.hide()
		if hero.visible:
			if hero.global_position.distance_to(royal_exit)<12:
				hero.hide()
				hero.activity=false
				hero.collision_layer=0
				hero.collision_mask=0
			else:
				# The entrance is inside the castle footprint, so use the cinematic walk.
				var offset:=royal_exit-hero.global_position
				hero.global_position+=offset.normalized()*minf(offset.length(),110*delta)
				hero.sprite.flip_h=offset.x<0
				hero.play_anim("run")
		if not king.visible and not princess.visible and not hero.visible:
			royals_entering=false
			strategic_ready=true
			notice("Chief of the Guard: open Troops to assign your soldiers.")
	move_workers(delta)
	for entry in villagers:
		var n: Node2D=entry.node
		if phase==Phase.WAVE:
			if entry.sheltered: continue
			var house: Node2D=null
			for building in buildings:
				if building.get_meta("kind","")=="house" and (house==null or building.global_position.distance_to(n.global_position)<house.global_position.distance_to(n.global_position)): house=building
			if house!=null and walk_npc(n,house.global_position+Vector2(0,8),145,delta):
				n.hide()
				entry.sheltered=true
		else:
			if entry.sheltered:
				entry.sheltered=false
				n.show()
				entry.goal=entry.home
				entry.wait=0.0
			if walk_npc(n,entry.goal,48,delta):
				entry.wait-=delta
				if entry.wait<=0:
					entry.goal=entry.home+Vector2(rng.randf_range(-42,42),rng.randf_range(-38,38))
					entry.wait=rng.randf_range(2.0,5.0)

func spawn_actor(scene: PackedScene, at: Vector2) -> Actor:
	var actor := scene.instantiate() as Actor
	actor.position = at
	objects.add_child(actor)
	actor.defeated.connect(on_defeat)
	actor.strike.connect(on_strike)
	return actor

func spawn_enemy(scene: PackedScene, at: Vector2, active: bool=true) -> Actor:
	var actor := spawn_actor(scene,at)
	actor.activity = active
	enemies.append(actor)
	return actor

func _physics_process(delta: float) -> void:
	if phase == Phase.MENU or phase == Phase.VICTORY or phase == Phase.FAILED:
		return
	if cinematic or dialogue.visible or phase == Phase.TALK or phase == Phase.KING_TALK:
		return
	hero.update_timers(delta)
	for e in enemies.duplicate():
		if is_instance_valid(e): e.update_timers(delta)
	for t in troops.duplicate():
		if is_instance_valid(t): t.update_timers(delta)
	if hero.alive and not overview:
		hero.blocking = Input.is_action_pressed("block")
		hero.drive(Input.get_vector("move_left","move_right","move_up","move_down"))
		if Input.is_action_just_pressed("attack"):
			hero.attack(nearest_enemy(hero.global_position,hero.reach+10.0))
	if phase == Phase.APPROACH and hero.global_position.distance_to(RESCUE_POS)<235:
		phase=Phase.RESCUE
		for e in enemies:
			if is_instance_valid(e): e.activity=true
		notice("Space: attack. Hold Q to block.")
	elif phase == Phase.RESCUE:
		if live_enemies() == 0:
			phase = Phase.ESCORT
			reputation += 10
			notice("Princess rescued! Follow her to the kingdom.")
			show_dialogue([["Princess Elara","Thank you! Follow me — I know the safe road to our kingdom.","princess"]])
	elif phase == Phase.ESCORT:
		var near := hero.global_position.distance_to(princess.global_position)<155
		if route_index<escort_route.size() and near:
			var travel := escort_route[route_index]-princess.global_position
			if travel.length()<5:
				route_index+=1
			else:
				princess.global_position+=travel.normalized()*minf(115.0*delta,travel.length())
				if absf(travel.x)>1: princess_sprite.flip_h=travel.x<0
				princess_sprite.play("walk")
		else:
			princess_sprite.play("idle")
		if route_index>=escort_route.size() and hero.global_position.distance_to(king.global_position)<105:
			princess_sprite.play("idle")
			phase = Phase.KING_TALK
			hero.drive(Vector2.ZERO)
			show_dialogue([
				["King Aldren","You saved my daughter. The kingdom owes you a great debt.","king"],
				["King Aldren","Our scouts warn of a new invasion. I appoint you Chief of the Guard.","king"],
				["Commander","I'll train our guard and defend this village.","player"]
			])
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.alive and e.activity:
			enemy_ai(e)
	for t in troops.duplicate():
		if is_instance_valid(t) and t.alive:
			troop_ai(t)
	if phase == Phase.PREPARE or phase == Phase.WAVE:
		update_kingdom(delta)
		move_civilians(delta)
	update_camera(delta)
	update_hud()

func enemy_ai(e: Actor) -> void:
	if e == raider and is_instance_valid(raid_target) and raid_target.is_inside_tree():
		var defender_near := hero.visible and hero.alive and hero.global_position.distance_to(e.global_position)<120
		for guard in troops:
			if is_instance_valid(guard) and guard.alive and guard.global_position.distance_to(e.global_position)<140:
				defender_near=true
		if not defender_near:
			if e.global_position.distance_to(raid_target.global_position)<34:
				e.drive(Vector2.ZERO)
				raid_time += get_physics_process_delta_time()
				if raid_time >= 2.5:
					sheep_nodes.erase(raid_target)
					raid_target.queue_free()
					raid_target=null
					reputation=maxi(0,reputation-8)
					e.alive=false
					e.queue_free()
					raider=null
					notice("A goblin stole a sheep! Reputation decreased.")
			else:
				navigate(e,raid_target.global_position,24)
			return
		raid_time=0.0
	var target: Actor = null
	if hero.visible and not overview and hero.alive and hero.global_position.distance_to(e.global_position) < 410:
		target = hero
	for t in troops:
		if is_instance_valid(t) and t.alive and t.global_position.distance_to(e.global_position) < 420:
			if target == null or t.global_position.distance_to(e.global_position) < target.global_position.distance_to(e.global_position):
				target = t
	if target != null:
		var dist := e.global_position.distance_to(target.global_position)
		if dist <= e.reach:
			e.drive(Vector2.ZERO)
			e.attack(target)
		else:
			navigate(e,target.global_position,e.reach*0.85)
	elif phase == Phase.WAVE:
		if e.global_position.distance_to(CASTLE_POS) <= e.reach+90:
			e.drive(Vector2.ZERO)
			e.attack(castle)
		else:
			navigate(e,CASTLE_POS+Vector2(0,85),e.reach+25)
	else:
		e.go_to(RESCUE_POS,45)

func troop_ai(t: Actor) -> void:
	var state: String=t.get_meta("assignment","camp")
	var role: String=t.get_meta("role","warrior")
	if state=="return":
		navigate(t,t.home,20)
		if t.global_position.distance_to(t.home)<26:
			t.set_meta("assignment","camp")
			t.order=t.home
			t.patrol_origin=patrol_point(t.home)
			refresh_cards()
			notice(t.unit_name+" is back at camp.")
		return
	if state=="deploy":
		navigate(t,t.order,16)
		if t.global_position.distance_to(t.order)<24:
			if t.has_meta("tower") and is_instance_valid(t.get_meta("tower")):
				t.set_meta("assignment","tower")
				t.sprite.position.y-=76
				t.z_index=6
				t.drive(Vector2.ZERO)
			else:
				t.set_meta("assignment","patrol")
				t.patrol_origin=patrol_point(t.order)
		return
	if role=="monk":
		var injured: Actor=null
		for ally in troops:
			if is_instance_valid(ally) and ally!=t and ally.alive and ally.hp<ally.max_hp and ally.position.distance_to(t.position)<230:
				injured=ally
				break
		if injured!=null:
			if t.position.distance_to(injured.position)<=t.reach:
				t.drive(Vector2.ZERO)
				t.attack(injured)
			else: navigate(t,injured.position,t.reach*0.8)
			return
	elif state=="tower":
		var victim:=nearest_enemy(t.position, t.reach+55)
		if victim!=null: t.attack(victim)
		return
	else:
		var target:=nearest_enemy(t.position,270 if t.ranged else 165)
		if target!=null and target.position.distance_to(t.order)<350:
			if t.position.distance_to(target.position)<=t.reach:
				t.drive(Vector2.ZERO)
				t.attack(target)
			else: navigate(t,target.position,t.reach*0.85)
			return
	var destination:=t.patrol_origin if t.patrol_flip else t.order
	if t.position.distance_to(destination)<16:
		t.patrol_flip=not t.patrol_flip
		destination=t.patrol_origin if t.patrol_flip else t.order
	navigate(t,destination,10)

func patrol_point(center: Vector2) -> Vector2:
	for i in range(12):
		var point:=center+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(30,78)
		if valid_ground(point): return point
	return center

func rebuild_navigation() -> void:
	nav.region=Rect2i(0,0,84,50)
	nav.cell_size=Vector2(32,32)
	nav.offset=Vector2(16,16)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in range(50):
		for x in range(84):
			var pt:=Vector2(x*32+16,y*32+16)
			var blocked:=not LAND.grow(-18).has_point(pt)
			if not blocked:
				for b in buildings:
					if Rect2(b.position-Vector2(48,39),Vector2(96,62)).has_point(pt):
						blocked=true
						break
				if not blocked and Rect2(CASTLE_POS-Vector2(64,58),Vector2(128,77)).has_point(pt): blocked=true
			if not blocked:
				for item in resources:
					if item.kind=="wood" and item.ready and pt.distance_to(item.position-Vector2(0,6))<35:
						blocked=true
						break
			if blocked: nav.set_point_solid(Vector2i(x,y))

func grid_cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x/32.0),floori(point.y/32.0))

func valid_ground(point: Vector2) -> bool:
	var id:=grid_cell(point)
	return nav.region.has_point(id) and not nav.is_point_solid(id)

func nearest_cell(point: Vector2) -> Vector2i:
	var origin:=grid_cell(point)
	if nav.region.has_point(origin) and not nav.is_point_solid(origin): return origin
	for r in range(1,6):
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				var c:=origin+Vector2i(x,y)
				if nav.region.has_point(c) and not nav.is_point_solid(c): return c
	return Vector2i(-1,-1)

func navigate(t: Actor, goal: Vector2, stop: float) -> void:
	if t.position.distance_to(goal)<=stop:
		t.drive(Vector2.ZERO)
		return
	var now:=Time.get_ticks_msec()
	var previous: Vector2=t.get_meta("route_goal",Vector2(-999,-999))
	var path: PackedVector2Array=t.get_meta("route",PackedVector2Array())
	if previous.distance_to(goal)>40 or (path.is_empty() and now>=int(t.get_meta("route_time",0))) or now>=int(t.get_meta("route_time",0))+1700:
		var a:=nearest_cell(t.position)
		var b:=nearest_cell(goal)
		if a.x<0 or b.x<0:
			t.drive(Vector2.ZERO)
			return
		path=nav.get_point_path(a,b,true)
		t.set_meta("route_goal",goal)
		t.set_meta("route_time",now+300)
	while not path.is_empty() and path[0].distance_to(t.position)<18: path.remove_at(0)
	t.set_meta("route",path)
	if path.is_empty(): t.go_to(goal,stop)
	else: t.go_to(path[0],5)


func nearest_enemy(pos: Vector2, radius: float) -> Actor:
	var winner: Actor = null
	var best := radius
	for e in enemies:
		if not is_instance_valid(e) or not e.alive or not e.activity: continue
		var dist := pos.distance_to(e.global_position)
		if dist < best:
			best = dist
			winner = e
	return winner

func live_enemies() -> int:
	var count := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive: count += 1
	return count

func on_strike(attacker: Actor, victim: Node2D) -> void:
	if not is_instance_valid(attacker) or not attacker.alive: return
	if attacker.team == "hero" and (not is_instance_valid(victim) or (victim is Actor and not victim.alive)):
		victim = nearest_enemy(attacker.global_position,attacker.reach)
	if not is_instance_valid(victim): return
	var distance := attacker.global_position.distance_to(victim.global_position)
	if victim == castle and phase == Phase.WAVE:
		if distance <= attacker.reach+92:
			castle_hp = maxi(0,castle_hp-attacker.damage)
			if castle_hp == 0: finish(false,"The castle has fallen.")
		return
	if victim is Actor:
		var target := victim as Actor
		if target.alive and distance <= attacker.reach+24+(55 if attacker.get_meta("assignment","")=="tower" else 0):
			if attacker.get_meta("role","")=="monk":
				if target.team!="enemy": target.hp=mini(target.max_hp,target.hp+attacker.damage)
				return
			if attacker.ranged:
				effects.append({"from":attacker.global_position-Vector2(0,25),"to":target.global_position-Vector2(0,20),"life":0.18})
			var hit_direction := (target.global_position-attacker.global_position).normalized()
			if hit_direction.is_zero_approx(): hit_direction=Vector2.LEFT if attacker.sprite.flip_h else Vector2.RIGHT
			spawn_impact(target.global_position-Vector2(0,22),hit_direction)
			target.take_damage(attacker.current_strike_damage(),hit_direction)
			if not target.alive: attacker.experience += 10
			if attacker.get_meta("role","") in ["axe","siege"]:
				var radius:=85.0 if attacker.get_meta("role","")=="axe" else 110.0
				for other in enemies:
					if is_instance_valid(other) and other!=target and other.alive and other.position.distance_to(target.position)<radius:
						other.take_damage(maxi(1,attacker.damage/2),(other.position-target.position).normalized())

func spawn_impact(at: Vector2, direction: Vector2) -> void:
	var burst := IMPACT.new()
	burst.position=at
	burst.direction=direction
	add_child(burst)

func on_defeat(actor: Actor) -> void:
	if actor.team == "hero":
		finish(false,"The Commander has fallen.")
	elif actor.team == "enemy":
		gold = mini(storage,gold+5)
		reputation += 1
	elif actor.team == "ally":
		reputation = maxi(0,reputation-2)
		if selected == actor: selected = null
		notice(actor.unit_name+" was defeated.")
	refresh_roster()

func update_kingdom(delta: float) -> void:
	economy_clock += delta
	if economy_clock >= 5.0:
		economy_clock = 0.0
		gold += workers*2
		wood += workers + lumber_count*mini(workers,3)
		stone += workers/2 + quarry_count*mini(workers,3)
		food += (workers+farm_count*mini(workers,4) if not sheep_nodes.is_empty() else farm_count*mini(workers,4))-ceili(float(population())/4.0)
	growth_clock += delta
	if growth_clock>=60.0:
		growth_clock=0.0
		if population()<houses*20 and food>=35 and reputation>=10:
			civilians+=1
			add_villager("VillagerMan" if civilians%2==0 else "VillagerWoman",Vector2(1910,1050)+Vector2(rng.randf_range(-50,50),rng.randf_range(-30,60)),48)
			food-=8
			notice("A new villager has joined the kingdom.")
	gold=clampi(gold,0,storage)
	wood=clampi(wood,0,storage)
	stone=clampi(stone,0,storage)
	food=clampi(food,0,storage)
	for item in resources:
		if not item.ready:
			item.regrow -= delta
			if item.regrow <= 0:
				if not occupied(item.position,85.0):
					item.ready = true
					item.node.show()
					if item.has("collision"): item.collision.process_mode = Node.PROCESS_MODE_INHERIT
					rebuild_navigation()
				else:
					item.regrow = 5.0
	if not recruit_queue.is_empty():
		recruit_clock -= delta
		if recruit_clock <= 0:
			var choice: String = recruit_queue.pop_front()
			var node := recruit_actor(choice,TRAIN_CAMP+Vector2(rng.randf_range(-55,55),92))
			notice(node.unit_name+" is ready at camp.")
			recruit_clock = 3.0
	if phase == Phase.PREPARE and strategic_ready and not wave_preview:
		countdown -= delta
		if countdown <= 0: start_wave()
	elif phase == Phase.WAVE and not wave_preview and live_enemies()==0:
		gold = mini(storage,gold+40+wave*10)
		wood = mini(storage,wood+20)
		food = mini(storage,food+25)
		reputation += 15
		for t in troops:
			if is_instance_valid(t) and t.alive:
				t.experience += 10
				t.damage += 2
				t.hp = mini(t.max_hp,t.hp+15)
		if wave >= 3:
			finish(true,"The village is safe. Your guard held all three waves.")
		else:
			phase = Phase.PREPARE
			countdown = 90.0
			notice("Wave cleared! Reward received. Survivors gained experience.")

func start_wave() -> void:
	if phase!=Phase.PREPARE or wave_preview: return
	wave_preview=true
	wave_camera_locked=true
	wave+=1
	var lineup: Array[PackedScene]=[GOBLIN,GOBLIN]
	if wave==2: lineup=[GOBLIN,GOBLIN_ARCHER,GOBLIN,GOBLIN]
	if wave==3: lineup=[GOBLIN,GOBLIN_ARCHER,GOBLIN,GOBLIN_ARCHER,GOBLIN,GOBLIN]
	for i in range(lineup.size()):
		spawn_enemy(lineup[i],goblin_entry+Vector2(65*(i/3),95*(i%3)),false)
	wave_camera_return=camera_goal
	armed_card=""
	card_panel.hide()
	notice("Scouts: goblin army approaching from the western island!")
	var tw:=create_tween()
	tw.tween_property(camera,"position",goblin_entry+Vector2(150,100),1.5)
	tw.parallel().tween_property(camera,"zoom",Vector2.ONE*1.35,1.5)
	camera.position_smoothing_enabled=false
	await tw.finished
	await get_tree().create_timer(2.5).timeout
	var back:=create_tween()
	back.tween_property(camera,"position",wave_camera_return,1.5)
	back.parallel().tween_property(camera,"zoom",Vector2.ONE*strategic_zoom,1.5)
	await back.finished
	camera.position_smoothing_enabled=true
	wave_camera_locked=false
	notice("Position your guards! Goblins advance in 15 seconds.")
	await get_tree().create_timer(15.0).timeout
	wave_preview=false
	phase=Phase.WAVE
	for e in enemies:
		if is_instance_valid(e): e.activity=true
	if wave==2 and not sheep_nodes.is_empty():
		raid_target=sheep_nodes[0]
		raider=spawn_enemy(GOBLIN,goblin_entry+Vector2(130,120),true)
		raid_time=0.0
		var alert:=Label.new()
		alert.text="!"
		alert.position=Vector2(-6,-68)
		alert.add_theme_font_size_override("font_size",27)
		alert.add_theme_color_override("font_color",Color("ff805a"))
		raider.add_child(alert)
		notice("Raid alert! A goblin is approaching the sheep pasture.")


func population() -> int:
	return workers+civilians

func has_building(kind: String) -> bool:
	for n in buildings:
		if is_instance_valid(n) and n.get_meta("kind","")==kind: return true
	return false

func train(kind: String) -> void:
	if phase != Phase.PREPARE and phase != Phase.WAVE: return
	if not TRAINS.has(kind): return
	var cost: Array=TRAINS[kind]
	if not has_building(cost[2]):
		notice("Build a "+str(cost[2])+" first.");return
	if civilians<=1:
		notice("No eligible adult available. Wait for population growth.");return
	if camp_used()+1>camp_capacity():
		notice("Training camp is full.");return
	if recruit_queue.size()>=4:
		notice("Training queue is full.");return
	if gold<cost[0] or food<cost[1]:
		notice("Not enough gold or food.");return
	gold-=cost[0]
	food-=cost[1]
	civilians-=1
	for i in range(villagers.size()-1,-1,-1):
		if villagers[i].node.name.begins_with("VillagerChild"): continue
		villagers[i].node.queue_free()
		villagers.remove_at(i)
		break
	if recruit_queue.is_empty(): recruit_clock=3.0
	recruit_queue.append(kind)
	notice("Training "+kind+" from existing population.")

func release_guard() -> void:
	if not is_instance_valid(selected) or not selected.alive: return
	var t:=selected
	var state: String=t.get_meta("assignment","camp")
	if state in ["camp","return"]: return
	if state=="tower":
		t.sprite.position.y+=76
		t.z_index=0
	if t.has_meta("tower"): t.remove_meta("tower")
	t.set_meta("assignment","return")
	t.order=t.home
	t.patrol_flip=false
	t.selected=false
	selected=null
	refresh_cards()
	notice(t.unit_name+" returning to camp.")


func active_troops() -> int:
	var n := 0
	for t in troops:
		if is_instance_valid(t) and t.alive: n += 1
	return n

func begin_kingdom() -> void:
	royals_entering=true
	phase=Phase.PREPARE
	hero.hp=hero.max_hp
	countdown=first_wave_delay
	overview=true
	camera_goal=Vector2(2010,830)
	strategic_ready=false
	var guard:=recruit_actor("warrior",TRAIN_CAMP+Vector2(0,90))
	assign_troop(guard,FARM_POS+Vector2(115,85))
	var archer:=recruit_actor("archer",TRAIN_CAMP+Vector2(50,90))
	assign_troop(archer,tower_nodes[0].global_position)
	refresh_roster()

func recruit_actor(role: String, point: Vector2) -> Actor:
	var t:=spawn_actor(UNIT_SCENES[role],point)
	t.set_meta("role",role)
	t.set_meta("assignment","camp")
	t.unit_name=NAMES[name_count%NAMES.size()]+" "+str(name_count+1)
	name_count+=1
	t.home=point
	t.order=point
	t.patrol_origin=patrol_point(point)
	t.patrol=true
	troops.append(t)
	refresh_roster()
	return t

func camp_capacity() -> int:
	var total:=0
	for b in buildings:
		if b.get_meta("kind","")=="barracks": total+=20
	return mini(total,houses*20)

func camp_used() -> int:
	var total:=recruit_queue.size()
	for t in troops:
		if is_instance_valid(t) and t.alive: total+=t.rank
	return total

func available_troop(role: String) -> Actor:
	for t in troops:
		if is_instance_valid(t) and t.alive and t.get_meta("assignment","")=="camp" and t.get_meta("role","")==role: return t
	return null

func assign_troop(t: Actor, point: Vector2) -> bool:
	if not is_instance_valid(t) or not t.alive or t.get_meta("assignment","")!="camp": return false
	if t.get_meta("role","")=="archer":
		for tower in tower_nodes:
			if point.distance_to(tower.position-Vector2(0,50))<110:
				for other in troops:
					if is_instance_valid(other) and other.alive and other.has_meta("tower") and other.get_meta("tower")==tower:
						notice("That tower already has an archer.")
						return false
				t.set_meta("tower",tower)
				point=tower.position+Vector2(0,48)
				break
	if not valid_ground(point):
		if t.has_meta("tower"): t.remove_meta("tower")
		notice("Choose clear land, not water or a building.")
		return false
	t.order=point
	t.set_meta("assignment","deploy")
	t.patrol_flip=false
	refresh_cards()
	notice(t.unit_name+" is running to the assigned post.")
	return true


func occupied(pos: Vector2, radius: float) -> bool:
	# Ignore hidden trees themselves; block new buildings and visible objects.
	for child in objects.get_children():
		if child.has_meta("built") and child.global_position.distance_to(pos)<radius: return true
	return false

func place_defense(pos: Vector2) -> void:
	if placing == "": return
	if not Rect2(1650,470,850,700).has_point(pos):
		notice("Build inside the village clearing."); return
	if pos.distance_to(CASTLE_POS)<150 or occupied(pos,145):
		notice("That space is occupied."); return
	for p in obstacles:
		if pos.distance_to(p)<70:
			notice("Too close to existing scenery."); return
	for item in resources:
		if item.ready and pos.distance_to(item.position)<70:
			notice("Clear the resource before building here.");return
	if not SHOP.has(placing): return
	var item: Dictionary=SHOP[placing]
	if wood<item.wood or gold<item.gold or stone<item.stone:
		notice("Not enough resources for "+item.title+".");return
	wood-=item.wood
	gold-=item.gold
	stone-=item.stone
	register_building(placing,pos)
	rebuild_navigation()
	match placing:
		"house": houses+=1
		"warehouse": storage+=150
		"farm": farm_count+=1
		"lumber": lumber_count+=1
		"quarry": quarry_count+=1
	notice(item.title+" built. "+item.desc)
	placing=""

func harvest() -> void:
	if phase != Phase.PREPARE and phase != Phase.WAVE: return
	var closest: Dictionary = {}
	var distance := 100.0
	for item in resources:
		if item.ready and hero.global_position.distance_to(item.position)<distance:
			distance=hero.global_position.distance_to(item.position)
			closest=item
	if closest.is_empty():
		notice("Approach a tree or gold deposit to gather."); return
	if closest.kind=="wood":
		wood = mini(storage,wood+20)
		closest.ready=false
		closest.regrow=45.0
		closest.node.hide()
		# Deferred collision switch is safe during the physics callback.
		if closest.has("collision"): closest.collision.set_deferred("process_mode",Node.PROCESS_MODE_DISABLED)
		rebuild_navigation()
		notice("+20 wood. Tree will regrow if the space remains free.")
	else:
		if closest.kind=="stone": stone=mini(storage,stone+15)
		else: gold=mini(storage,gold+15)
		closest.ready=false
		closest.regrow=25.0
		closest.node.hide()
		notice("+15 "+closest.kind+".")

func update_camera(delta: float) -> void:
	if cinematic or wave_camera_locked: return
	if overview:
		var edge:=Vector2.ZERO
		var mouse:=get_viewport().get_mouse_position()
		var vp:=get_viewport_rect().size
		if get_viewport_rect().has_point(mouse) and not shop_overlay.visible and not card_panel.visible:
			if mouse.x<22: edge.x=-1
			elif mouse.x>vp.x-22: edge.x=1
			if mouse.y<22: edge.y=-1
			elif mouse.y>vp.y-22: edge.y=1
		var keyboard:=Input.get_vector("move_left","move_right","move_up","move_down")
		camera_goal+=(edge+keyboard).limit_length()*600*delta/strategic_zoom
		camera_goal=clamp_camera(camera_goal,strategic_zoom)
		camera.position=camera_goal
		camera.zoom=Vector2.ONE*strategic_zoom
	else:
		camera.position=hero.global_position
		camera.zoom=Vector2.ONE*2.0

func clamp_camera(point: Vector2,z: float) -> Vector2:
	var half:=get_viewport_rect().size/(2*z)
	return Vector2(clampf(point.x,minf(half.x,MAP_SIZE.x/2),maxf(MAP_SIZE.x-half.x,MAP_SIZE.x/2)),clampf(point.y,minf(half.y,MAP_SIZE.y/2),maxf(MAP_SIZE.y-half.y,MAP_SIZE.y/2)))

func zoom_map(factor: float) -> void:
	var old:=strategic_zoom
	strategic_zoom=clampf(strategic_zoom*factor,0.50,1.65)
	var cursor:=get_viewport().get_mouse_position()-get_viewport_rect().size/2
	camera_goal+=cursor*(1.0/old-1.0/strategic_zoom)
	camera_goal=clamp_camera(camera_goal,strategic_zoom)

func start_intro() -> void:
	menu.hide()
	phase=Phase.TALK
	intro_step=1
	camera.position_smoothing_enabled=false
	camera.zoom=Vector2.ONE*2.0
	camera.position=hero.position
	camera.reset_smoothing()
	hero.activity=false
	show_dialogue([["Commander","Where am I? Which kingdom is this?","player"]])

func pan_intro(to: Vector2) -> void:
	cinematic=true
	var tw:=create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(camera,"position",to,1.6)
	await tw.finished
	cinematic=false


func show_dialogue(lines: Array) -> void:
	dialogue_lines=lines
	dialogue_index=0
	dialogue.visible=true
	show_line()

func show_line() -> void:
	var line: Array = dialogue_lines[dialogue_index]
	dialogue.get_node("%SpeakerName").text=line[0]
	dialogue.get_node("%DialogueText").text=line[1]
	dialogue.get_node("%Portrait").texture=load("res://assets/spritesheets/ui/dialogue/"+line[2]+"_portrait.tres")

func advance_dialogue() -> void:
	if not dialogue.visible: return
	dialogue_index+=1
	if dialogue_index<dialogue_lines.size():
		show_line()
		return
	dialogue.hide()
	if phase==Phase.TALK and intro_step==1:
		intro_step=2
		await pan_intro(RESCUE_POS)
		show_dialogue([["Princess Elara","Help me! Help me!","princess"],["Goblin","Khe khe khe!","goblin"]])
	elif phase==Phase.TALK and intro_step==2:
		intro_step=3
		await pan_intro(hero.position)
		camera.position_smoothing_enabled=true
		hero.activity=true
		phase=Phase.APPROACH
		notice("Follow the forest road east. Rescue the princess.")
	elif phase==Phase.KING_TALK:
		begin_kingdom()


func select_troop(t: Actor) -> void:
	if is_instance_valid(building_panel): building_panel.hide()
	if is_instance_valid(selected): selected.selected=false
	selected=t
	if is_instance_valid(t):
		t.selected=true
		notice(t.unit_name+" · "+str(t.get_meta("assignment","camp"))+" · Lv "+str(t.rank))
	if is_instance_valid(recall_button): recall_button.disabled=not is_instance_valid(t) or t.get_meta("assignment","camp") in ["camp","return"]
	refresh_roster()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if dialogue.visible and event.keycode==KEY_E:
			advance_dialogue()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_ESCAPE:
			placing=""
			armed_card=""
			shop_overlay.hide()
			building_panel.hide()
			card_panel.hide()
		if event.keycode==KEY_E and not overview: harvest()
	if not overview or not strategic_ready or cinematic or dialogue.visible: return
	if wave_camera_locked: return
	if event is InputEventMagnifyGesture:
		zoom_map(event.factor)
	elif event is InputEventPanGesture:
		camera_goal+=event.delta*40/strategic_zoom
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom_map(1.10)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom_map(1.0/1.10)
		elif event.button_index==MOUSE_BUTTON_LEFT and not shop_overlay.visible:
			var pos:=get_global_mouse_position()
			if armed_card!="":
				deploy_card(pos)
				return
			if placing!="":
				place_defense(pos)
				return
			for t in troops:
				if is_instance_valid(t) and t.alive:
					var visual:=t.position+Vector2(0,-76 if t.get_meta("assignment","")=="tower" else -18)
					if visual.distance_to(pos)<38:
						select_troop(t)
						return
			for n in buildings:
				if is_instance_valid(n) and n.global_position.distance_to(pos+Vector2(0,35))<75:
					open_building(n)
					return
			building_panel.hide()
			if is_instance_valid(selected): selected.selected=false
			selected=null
	elif event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_MIDDLE)!=0:
		camera_goal-=event.relative/strategic_zoom

func _input(event: InputEvent) -> void:
	if not card_held or armed_card=="": return
	if event is InputEventMouseMotion and event.position.distance_to(drag_start)>12:
		card_panel.hide()
		drag_ghost.show()
		drag_ghost.position=event.position+Vector2(12,12)
		drag_ghost.text="Deploy "+ROLE_NAMES[armed_card]
	elif event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		card_held=false
		var moved: bool=event.position.distance_to(drag_start)>12
		drag_ghost.hide()
		if moved and event.position.y<615 and not resource_panel.get_global_rect().has_point(event.position):
			deploy_card(get_global_mouse_position())
			get_viewport().set_input_as_handled()
		elif not moved:
			card_panel.hide()

func deploy_card(pos: Vector2) -> void:
	var t:=available_troop(armed_card)
	if t==null:
		notice("No trained "+ROLE_NAMES.get(armed_card,"troop")+" available.")
		armed_card=""
		return
	if assign_troop(t,pos):
		armed_card=""
		refresh_cards()


func toggle_view() -> void:
	notice("Kingdom command only after the rescue. Pan with pointer or middle mouse; pinch / wheel to zoom.")


func notice(message: String) -> void:
	status=message
	status_time=4.0

func _process(delta: float) -> void:
	status_time=maxf(0.0,status_time-delta)
	for effect in effects.duplicate():
		effect.life-=delta
		if effect.life<=0: effects.erase(effect)
	queue_redraw()

func _draw() -> void:
	for effect in effects:
		draw_line(effect.from,effect.to,Color("f5e4a3"),2.0,true)
	if is_instance_valid(raider) and raider.alive:
		draw_arc(raider.global_position,30,0,TAU,32,Color("f05f45"),2.5,true)
	if phase==Phase.ESCORT and route_index<escort_route.size():
		draw_arc(princess.global_position,26,0,TAU,32,Color("f6d27a"),2.0,true)
	if phase==Phase.APPROACH:
		draw_arc(RESCUE_POS,95,0,TAU,48,Color(1,0.78,0.34,0.75),3,true)
	if overview and armed_card!="":
		draw_arc(get_global_mouse_position(),32,0,TAU,36,Color("f4dd8b") if valid_ground(get_global_mouse_position()) else Color("e67c7c"),2,true)
	if placing!="":
		draw_arc(get_global_mouse_position(),65,0,TAU,48,Color("f4dd8b"),2,true)

func make_button(label: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text=label
	b.custom_minimum_size=Vector2(125,46)
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(callback)
	return b

func style_panel() -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.095,0.13,0.15,0.94)
	style.border_color=Color("b99a5a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left=14
	style.content_margin_right=14
	style.content_margin_top=10
	style.content_margin_bottom=10
	return style

func hud_panel(root: Control, at: Vector2, size: Vector2) -> PanelContainer:
	var panel:=PanelContainer.new()
	panel.position=at
	panel.size=size
	panel.add_theme_stylebox_override("panel",style_panel())
	root.add_child(panel)
	return panel

func make_label(size: int, color: Color=Color("f6efdb")) -> Label:
	var label:=Label.new()
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	return label

func open_shop() -> void:
	card_panel.hide()
	armed_card=""
	if not overview: toggle_view()
	building_panel.hide()
	shop_overlay.show()

func open_building(n: Node2D) -> void:
	selected_building=n
	for child in building_column.get_children():
		building_column.remove_child(child)
		child.queue_free()
	var kind: String=n.get_meta("kind","")
	var title:=make_label(20,Color("f1c776"))
	title.text=SHOP[kind].title
	building_column.add_child(title)
	for role in TRAINS:
		var cost: Array=TRAINS[role]
		if cost[2]==kind:
			building_column.add_child(make_button("%s  ·  %dg / %df" % [role.capitalize(),cost[0],cost[1]],func():train(role)))
	var description:=make_label(15)
	description.text=SHOP[kind].desc
	building_column.add_child(description)
	building_column.add_child(make_button("Close",func():building_panel.hide()))
	building_panel.show()

func build_hud() -> void:
	hud=CanvasLayer.new()
	hud.layer=10
	add_child(hud)
	var root:=Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	resource_panel=hud_panel(root,Vector2(15,15),Vector2(250,45))
	var res_col:=VBoxContainer.new()
	resource_panel.add_child(res_col)
	top_label=make_label(19,Color("f1c776"))
	res_col.add_child(top_label)
	var colors: Array[Color]=[Color("d5ac45"),Color("ae885b"),Color("a8b4c4"),Color("89bb76"),Color("73b7cd")]
	for i in range(5):
		var row:=HBoxContainer.new()
		res_col.add_child(row)
		var icon:=TextureRect.new()
		icon.texture=load("res://assets/spritesheets/ui/icons/"+["Gold","Wood","Stone","Food","Population"][i]+".png")
		icon.custom_minimum_size=Vector2(22,22)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var label:=make_label(15)
		row.add_child(label)
		resource_labels.append(label)
		var bar:=ProgressBar.new()
		bar.custom_minimum_size=Vector2(218,7)
		bar.show_percentage=false
		var fg:=StyleBoxFlat.new()
		fg.bg_color=colors[i];fg.set_corner_radius_all(3)
		var bg:=StyleBoxFlat.new()
		bg.bg_color=Color("343e3c");bg.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill",fg)
		bar.add_theme_stylebox_override("background",bg)
		res_col.add_child(bar)
		resource_bars.append(bar)
	population_label=make_label(13)
	res_col.add_child(population_label)
	var upper:=hud_panel(root,Vector2(850,15),Vector2(415,74))
	objective_label=make_label(16)
	objective_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size=Vector2(365,48)
	upper.add_child(objective_label)
	var lower:=hud_panel(root,Vector2(15,620),Vector2(1250,85))
	var low_column:=VBoxContainer.new()
	lower.add_child(low_column)
	status_label=make_label(15,Color("e8c782"))
	low_column.add_child(status_label)
	bottom=HBoxContainer.new()
	bottom.add_theme_constant_override("separation",8)
	low_column.add_child(bottom)
	shop_button=make_button("SHOP",open_shop)
	shop_button.icon=preload("res://assets/spritesheets/ui/icons/Shop.png")
	shop_button.expand_icon=true
	shop_button.add_theme_constant_override("icon_max_width",30)
	troop_icon=make_button("TROOPS",func():
		shop_overlay.hide()
		building_panel.hide()
		card_panel.visible=not card_panel.visible
		refresh_cards())
	troop_icon.icon=preload("res://assets/spritesheets/ui/icons/Defense.png")
	troop_icon.expand_icon=true
	troop_icon.add_theme_constant_override("icon_max_width",30)
	recall_button=make_button("Recall",release_guard)
	recall_button.disabled=true
	reinforce_button=make_button("Upgrade",func():
		if not is_instance_valid(selected) or not selected.alive:return
		if selected.rank>=3:
			notice("This soldier is at maximum rank.");return
		if camp_used()+1>camp_capacity():
			notice("Not enough camp slots for the next rank.")
			return
		if selected.experience>=10 and gold>=25:
			selected.experience-=10;gold-=25;selected.damage+=5;selected.max_hp+=15;selected.hp=selected.max_hp
			selected.rank+=1
			var role: String=selected.get_meta("role","warrior")
			var color: String="yellow" if selected.rank==2 else "purple"
			if role in ["warrior","archer"]:
				var new_frames: SpriteFrames=load("res://data/troops/upgrade_frames/"+role+"_"+color+".tres")
				if new_frames!=null:
					selected.sprite.sprite_frames=new_frames
					selected.sprite.play("idle")
			if role not in ["warrior","archer"]:
				selected.sprite.modulate=Color(1.0,0.84,0.50) if selected.rank==2 else Color(0.85,0.72,1.0)
			notice(selected.unit_name+" promoted to Rank "+str(selected.rank)+".")
			refresh_roster()
		else:notice("Upgrade needs 10 XP and 25 gold."))
	var map_button:=make_button("MAP",func():
		camera_goal=Vector2(2010,830)
		strategic_zoom=0.8)
	map_button.icon=preload("res://assets/spritesheets/ui/icons/Map.png")
	map_button.expand_icon=true
	map_button.add_theme_constant_override("icon_max_width",30)
	for b in [shop_button,troop_icon,map_button,recall_button,reinforce_button]:
		bottom.add_child(b)
	instructions=make_label(16)
	low_column.add_child(instructions)
	var side:=hud_panel(root,Vector2(1030,116),Vector2(235,410))
	side.name="RosterPanel"
	var col:=VBoxContainer.new()
	side.add_child(col)
	var header:=make_label(19,Color("f1c776"));header.text="Guard roster";col.add_child(header)
	var scroll:=ScrollContainer.new();scroll.custom_minimum_size=Vector2(198,340);col.add_child(scroll)
	roster=VBoxContainer.new();roster.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(roster)
	building_panel=hud_panel(root,Vector2(965,116),Vector2(300,240))
	building_column=VBoxContainer.new()
	building_panel.add_child(building_column)
	building_panel.hide()
	build_cards(root)
	shop_overlay=ColorRect.new()
	shop_overlay.color=Color(0.025,0.05,0.06,0.78)
	shop_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shop_overlay)
	var panel:=hud_panel(shop_overlay,Vector2(295,110),Vector2(690,490))
	var shop_col:=VBoxContainer.new()
	shop_col.add_theme_constant_override("separation",10)
	panel.add_child(shop_col)
	var shop_title:=make_label(26,Color("f1c776"))
	shop_title.text="Village construction"
	shop_col.add_child(shop_title)
	var grid:=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	shop_col.add_child(grid)
	for kind in SHOP:
		var item: Dictionary=SHOP[kind]
		var text: String="%s\n%dg  %dw  %ds\n%s" % [item.title,item.gold,item.wood,item.stone,item.desc]
		var btn:=make_button(text,func():
			placing=kind
			shop_overlay.hide()
			notice("Choose a clear location for "+SHOP[kind].title+"."))
		btn.custom_minimum_size=Vector2(205,102)
		var instance: Node2D=item.scene.instantiate()
		if instance.has_node("Sprite2D"):
			btn.icon=instance.get_node("Sprite2D").texture
			btn.expand_icon=true
			btn.add_theme_constant_override("icon_max_width",48)
		instance.free()
		grid.add_child(btn)
	shop_col.add_child(make_button("Close shop",func():shop_overlay.hide()))
	shop_overlay.hide()
	menu=make_overlay(root,"KINGDOM SIEGE","Chapter I  •  The Forest Rescue","A traveler enters the forest, saves the princess, and earns command of the village guard.","BEGIN CHAPTER",func():
		start_intro())
	result_panel=make_overlay(root,"CHAPTER COMPLETE","","","Play again",func():get_tree().reload_current_scene())
	result_panel.hide()

func make_overlay(root: Control, title: String, sub: String, body: String, button: String, cb: Callable) -> Control:
	var shade:=ColorRect.new()
	shade.color=Color(0.025,0.06,0.06,0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var panel:=hud_panel(shade,Vector2(340,180),Vector2(600,350))
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",18)
	panel.add_child(col)
	var heading:=make_label(38,Color("f1c776"));heading.name="Heading";heading.text=title;heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var subtitle:=make_label(22);subtitle.name="Subtitle";subtitle.text=sub;subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var text:=make_label(18);text.name="Body";text.text=body;text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;text.custom_minimum_size=Vector2(550,95);text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(heading);col.add_child(subtitle);col.add_child(text);col.add_child(make_button(button,cb))
	return shade

func refresh_roster() -> void:
	if not is_instance_valid(roster):return
	for child in roster.get_children():
		roster.remove_child(child)
		child.queue_free()
	for t in troops:
		if not is_instance_valid(t) or not t.alive: continue
		var type: String = str(t.get_meta("role","warrior")).capitalize()
		var label := ("%s · %s R%d\nHP %d/%d  XP %d" % [t.unit_name,type,t.rank,t.hp,t.max_hp,t.experience])
		var btn:=make_button(label,func():select_troop(t))
		roster.add_child(btn)
	refresh_cards()

func update_hud() -> void:
	if not is_instance_valid(top_label):return
	var strategic := phase==Phase.PREPARE or phase==Phase.WAVE
	var objective := ""
	match phase:
		Phase.MENU: objective="Chapter I — The Forest Rescue"
		Phase.APPROACH: objective="Find the princess in the forest clearing."
		Phase.RESCUE: objective="Defeat the goblins  •  Remaining: "+str(live_enemies())
		Phase.ESCORT: objective="Follow Princess Elara to the castle. She waits if you fall behind."
		Phase.PREPARE: objective="Scouts sighted goblins — prepare your defense!" if wave_preview else "Next invasion %02d:%02d" % [ceili(countdown)/60,ceili(countdown)%60]
		Phase.WAVE: objective="Defend the castle  •  Wave %d/3  •  Enemies %d" % [wave,live_enemies()]
		_:objective="Kingdom Siege"
	top_label.text="Kingdom supplies" if strategic else "HP %d/%d" % [hero.hp,hero.max_hp]
	var amounts: Array[int]=[gold,wood,stone,food,population()]
	var caps: Array[int]=[storage,storage,storage,storage,houses*20]
	var names: Array[String]=["Gold","Wood","Stone","Food","Population"]
	for i in range(5):
		resource_labels[i].get_parent().visible=strategic
		resource_bars[i].visible=strategic
		resource_labels[i].text="%s  %d / %d" % [names[i],amounts[i],caps[i]]
		resource_bars[i].max_value=caps[i]
		resource_bars[i].value=amounts[i]
	resource_panel.size=Vector2(250,278 if strategic else 45)
	population_label.visible=strategic
	population_label.text="Workers %d  •  Civilians %d  •  Troops %d" % [workers,civilians,active_troops()]
	objective_label.text=objective+ ("\nCastle %d/%d  ·  Reputation %d" % [castle_hp,castle_max,reputation] if strategic else "")
	status_label.text=status if status_time>0 else ("%s  •  Lv %d  •  HP %d/%d  •  XP %d" % [selected.unit_name,selected.rank,selected.hp,selected.max_hp,selected.experience] if is_instance_valid(selected) and selected.alive else ("Queue: "+str(recruit_queue.size())+"  |  Troops: drag to deploy  •  Pan: edge / middle mouse  •  Zoom: pinch / wheel" if strategic else "Explore the forest clearing."))
	bottom.visible=strategic and strategic_ready and not wave_camera_locked
	instructions.visible=not strategic
	instructions.text="WASD / arrows: move     Space: attack     Q: guard     E: interact"
	recall_button.disabled=not is_instance_valid(selected) or not selected.alive or selected.get_meta("assignment","camp") in ["camp","return"]
	reinforce_button.disabled=not is_instance_valid(selected) or not selected.alive
	hud.get_child(0).get_node("RosterPanel").visible=false
	if not strategic:
		building_panel.hide()
		card_panel.hide()
	if is_instance_valid(slot_display): slot_display.text="Training camp: %d / %d slots  •  Drag a card onto the map" % [camp_used(),camp_capacity()]

func build_cards(root: Control) -> void:
	card_panel=hud_panel(root,Vector2(150,391),Vector2(980,220))
	var column:=VBoxContainer.new()
	card_panel.add_child(column)
	slot_display=make_label(16,Color("f1c776"))
	column.add_child(slot_display)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	column.add_child(row)
	var index:=0
	for role in ROLE_NAMES:
		var btn:=Button.new()
		btn.custom_minimum_size=Vector2(112,175)
		btn.focus_mode=Control.FOCUS_NONE
		btn.clip_text=false
		btn.add_theme_font_size_override("font_size",13)
		btn.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		btn.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon=true
		btn.add_theme_constant_override("icon_max_width",100)
		var art:=AtlasTexture.new()
		art.atlas=CARD_ART
		var col:=index%4
		var r:=floori(float(index)/4.0)
		art.region=Rect2(50+col*352,103+r*525,282,240)
		art.filter_clip=true
		btn.icon=art
		var frame:=StyleBoxFlat.new()
		frame.bg_color=Color("183455")
		frame.border_color=Color("d3a45b")
		frame.set_border_width_all(2)
		frame.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal",frame)
		btn.button_down.connect(func():
			if available_troop(role)!=null:
				armed_card=role
				card_held=true
				drag_start=get_viewport().get_mouse_position()
				notice("Drag or click a valid map location for "+ROLE_NAMES[role]+"."))
		row.add_child(btn)
		card_buttons[role]=btn
		index+=1
	drag_ghost=make_label(18,Color("ffe0a1"))
	drag_ghost.mouse_filter=Control.MOUSE_FILTER_IGNORE
	drag_ghost.add_theme_color_override("font_outline_color",Color("132033"))
	drag_ghost.add_theme_constant_override("outline_size",6)
	root.add_child(drag_ghost)
	drag_ghost.hide()
	card_panel.hide()
	refresh_cards()

func refresh_cards() -> void:
	if not is_instance_valid(card_panel): return
	for role in card_buttons:
		var count:=0
		var level:=1
		for t in troops:
			if is_instance_valid(t) and t.alive and t.get_meta("role","")==role and t.get_meta("assignment","")=="camp":
				count+=1
				level=t.rank
		var b: Button=card_buttons[role]
		b.text="%s\nLv %d  ×%d" % [ROLE_NAMES[role],level,count]
		b.disabled=count==0
		b.modulate=Color.WHITE if count>0 else Color(0.62,0.65,0.7)


func finish(victory: bool, reason: String) -> void:
	phase=Phase.VICTORY if victory else Phase.FAILED
	var col:=result_panel.get_child(0).get_child(0)
	col.get_node("Heading").text="CHAPTER COMPLETE" if victory else "DEFENSE LOST"
	col.get_node("Subtitle").text="Reputation %d  •  Waves %d/3" % [reputation,wave]
	col.get_node("Body").text=reason
	result_panel.show()
