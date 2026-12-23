extends Node2D
## Original world-map integration; no terrain is generated.
const TREE_FLASH_SHADER = preload("res://assets/shaders/hit_flash.gdshader")
const ROYAL_LETTER = preload("res://assets/spritesheets/ui/icons/RoyalLetter.png")
const CASTLE_DOOR_OFFSET := Vector2(-35,-23)
const CASTLE_APPROACH_OFFSET := Vector2(-35,64)
const WORKER_RUN_SPEED := 265.0
const TROOP_TRAVEL_MULTIPLIER := 1.85
const FACTION_SCENES = {"goblin":preload("res://scenes/world/islands/goblin_island.tscn"),"orc":preload("res://scenes/world/islands/orc_island.tscn"),"elf":preload("res://scenes/world/islands/elf_island.tscn"),"dragon":preload("res://scenes/world/islands/dragon_island.tscn")}
const ENEMY_TITLES = {"goblin":"Goblin Island • West","orc":"Orc Mountains • East","elf":"Elf Forest • North","dragon":"Dragon Volcano • South"}
const ENEMY_APPROACH = {"goblin":Vector2(-1850,-2430),"orc":Vector2(4960,-2450),"elf":Vector2(2304,-4600),"dragon":Vector2(2304,-680)}
const WAVE_FACTIONS = ["goblin","orc","elf","dragon"]
var active_wave_faction := "goblin"
var wave_entry := Vector2.ZERO
var practice_countdown := 25.0
var practice_active := false
var pause_menu: CanvasLayer
var task_toast: PanelContainer
var task_toast_label: Label
var toast_tween: Tween
var preferred_worker := -1
var manual_pick_mode := ""
var active_job_label: Label
var training_queue_label: Label
var selection_range: Sprite2D
var island_garrisons: Dictionary = {}
var actual_islands: Dictionary = {}
var garrison_clock := 0.0
var shore_foam: Array[Sprite2D] = []
var shore_clock := 0.0
var shore_frame := 0
var practice_started := false
var practice_archer_ready := false
var enemy_bases: Array[Dictionary] = []
var base_serial := 0
var scout_overlay: Control
var scout_view: SubViewport
var scout_camera: Camera2D
var scout_title: Label
var scout_land: Node2D
var letter_panel: PanelContainer
var letter_text: Label
var letter_accept: Button
var letter_decline: Button
var letter_button: Button
var letter_index := 0
var letter_clock := 28.0
var letter_pending := false
var messenger: Node2D
const LETTER_OFFERS = [
	{"sender":"Amber March","text":"Our borders are quiet, Chief. Send us 40 wood and a trained archer will join your guard.","resource":"wood","cost":40,"role":"archer","count":1},
	{"sender":"Silver Coast","text":"We need gold to repair our harbor. For 65 gold, we can send two warriors to your training camp.","resource":"gold","cost":65,"role":"warrior","count":2},
	{"sender":"Oakmere","text":"The road is safe again. Send us 50 food and we will dispatch a lancer to your service.","resource":"food","cost":50,"role":"lancer","count":1}
]

const KINGDOM_CINEMATIC = preload("res://scripts/world/kingdom_cinematic.gd")
const KINGDOM_TUTORIAL = preload("res://scripts/ui/kingdom_tutorial.gd")
const DEMOLITION_DUST = preload("res://scripts/world/demolition_dust.gd")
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
const DRAGON = preload("res://scenes/enemies/volcanic_dragon.tscn")
const DRAGON_BOSS = preload("res://scripts/combat/dragon_boss.gd")
const DRAGON_BURN = preload("res://scripts/combat/dragon_burn_zone.gd")
const DRAGON_EXPLOSION = preload("res://assets/spritesheets/effects/Explosion_01.png")
var dragon_burns: Array[Node2D] = []
var boss_panel: PanelContainer
var boss_name: Label
var boss_state: Label
var boss_health: ProgressBar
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
const FIRE_STAND = preload("res://scenes/buildings/fire_stand.tscn")
const DAY_NIGHT = preload("res://scripts/world/day_night_cycle.gd")
const SHOP = {
 "fire_stand":{"scene":FIRE_STAND,"title":"Fire stand","gold":8,"wood":15,"stone":5,"desc":"Warm light at night"},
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
const TRAIN_CAMP = Vector2(1984,-2312)
const FARM_POS = Vector2(2480,-2210)
const LAND = Rect2(-2432,-4928,10112,6336)
const CAMERA_BOUNDS = Rect2(-2640,-5136,10528,6752)
const BUILD_AREA = Rect2(1430,-2810,2020,1000)
const HERO_START = Vector2(80,-2740)
const VILLAGE_VIEW = Vector2(2304,-2310)
const NPC_HOUSE = Vector2(1856,-2520)
const TOWER_PLATFORM_Y = -128.0
const INVALID_CELL = Vector2i(999999,999999)
const BUILD_UNLOCK = {"house":1,"tower":1,"barracks":1,"archery":1,"farm":1,"lumber":1,"warehouse":2,"quarry":2,"monastery":3,"fire_stand":1}
const TROOP_UNLOCK = {"warrior":1,"archer":1,"lancer":2,"monk":3,"axe":3,"heavy":4,"cavalry":3,"siege":4}
const CASTLE_COST = {1:[160,120,0],2:[240,180,90],3:[380,280,180],4:[550,400,280]}
const RESOURCE_YIELD = {"wood":20,"gold":25,"stone":20,"wheat":15,"milk":10,"wool":10,"meat":10}
# Values follow the visible sizes of the actual Tiny Swords variants.
# [amount, size name, collision width, collision depth]
const RESOURCE_VARIANTS = {
	"tree1":[35,"Large",36,26], "tree2":[45,"Giant",40,28],
	"tree3":[20,"Medium",30,22], "tree4":[15,"Small",24,18],
	"gold_stone_1":[20,"Small",26,16], "gold_stone_2":[22,"Small+",27,17],
	"gold_stone_3":[35,"Medium",44,23], "gold_stone_4":[40,"Medium+",48,26],
	"gold_stone_5":[55,"Large",58,32], "gold_stone_6":[70,"Giant",72,36],
	"rock_1":[15,"Small",26,16], "rock_2":[35,"Large",40,24],
	"rock_3":[25,"Medium",32,20], "rock_4":[45,"Giant",48,28]
}
const WORKER_CONTACT_GAP := 9.0
const RANK_COLORS = [Color("347bcb"),Color("c7a23e"),Color("8755b8"),Color("363f50")]
const RANK_LABELS = ["Blue","Yellow","Purple","Black"]
const BUILD_SECONDS = {"house":15.0,"farm":20.0,"warehouse":25.0,"barracks":30.0,"archery":30.0,"tower":35.0,"lumber":20.0,"quarry":25.0,"monastery":30.0,"fire_stand":6.0}
var rank_filter := 1
var card_portraits: Dictionary = {}
var requested_resources: Array[Dictionary] = []
var navigation_revision := 0
var placement_revision := 0
var nav_initialized := false
var nav_base_walkable: Dictionary = {}
var nav_footprints: Dictionary = {}
var nav_block_counts: Dictionary = {}
var nav_static_edges: Dictionary = {}
var nav_graph_initialized := false
var terrain_path_cache: Dictionary = {}
var terrain_path_order: Array[Vector2i] = []
var static_components: Dictionary = {}
const PATH_CACHE_LIMIT := 512
var resource_buckets: Dictionary = {}
const RESOURCE_BUCKET_SIZE := 160.0
var resource_index_ready := false
var farm_resources: Array[Dictionary] = []
var regrow_clock := 0.0
var hud_refresh_clock := 0.0
var world_overlay_was_visible := false
var effect_overlay: Node2D
var static_collision_root: Node2D
var streamlined_trees: Array[Sprite2D] = []
var tree_anim_clock := 0.0
var tree_anim_frame := 0
var placement_indicator: Sprite2D
var deployment_indicator: Sprite2D
var placement_preview_kind := ""
var cached_sounds: Dictionary = {}
var perf_label: Label
var perf_clock := 0.0
var preview_cell := Vector2.INF
var preview_revision := -1
var preview_ignore_id := -1
var preview_valid := false
# Counters make the hot path measurable in tests without logging every frame.
var nav_full_initializations := 0
var nav_graph_builds := 0
var nav_cells_changed := 0
# Performance counters distinguish route requests from actual A* searches.
var nav_route_requests := 0
var nav_astar_searches := 0
var nav_local_walk_steps := 0
var herd_state := "farm"
var herd_clock := 30.0
var pasture := Vector2.ZERO
var shepherd: Node2D
var herd_bonus := false
var herd_route_clock := 0.0
var meeting_active := false
var meeting_hero_goal := CASTLE_POS+Vector2(88,146)
var escort_meeting := CASTLE_POS+Vector2(-86,120)
var escort_arrived := false
var escort_nav_revision := -1
var escort_retry := 0.0
var escort_fine_path := false
const ESCORT_SPEED := 115.0
const ESCORT_FOLLOW_DISTANCE := 155.0
const HERD_GRAZE_SECONDS := 60.0
const HERD_REST_SECONDS := 30.0
var soldier_panel: PanelContainer
var soldier_stats: Label
var formation_armed := false
var heal_clock := 0.0
const SAVE_FILE="user://kingdom_siege_v7.save"
var armed_rank := 1
var rank_tabs: Array[Button]=[]
var build_jobs: Array[Dictionary]=[]
var guide_overlay: Control
var guide_body: RichTextLabel
var mission_overlay: Control
var mission_text: RichTextLabel
var mission_claimed := {}
var outpost: Node2D
var outpost_started:=false
var outpost_captured:=false
var outpost_guards: Array[Actor]=[]
var outpost_label: Label
var merchant_used:=false
var intro_look_clock := 0.0
var castle_level := 1
var kingdom_cinematic_active := false
var kingdom_intro: Node
var tutorial_guide: Control
var tutorial_intro_seen := true
var tutorial_step := 0
var tutorial_done := false
var tutorial_baseline := 0
var gathered := 0
var placed_count := 0
var relocated_count := 0
var trained_count := 0
var deployed_count := 0
var map_seen := false
var map_overlay: Control
var red_scout: Control
var red_scout_view: SubViewport
var atlas_map_image: TextureRect
var atlas_red_hit: Button
var atlas_red_marker: Button
var red_scout_camera: Camera2D
const RED_KINGDOM_SCENE = preload("res://scenes/world/islands/red_kingdom.tscn")
var move_building: Node2D
var shop_items: Dictionary = {}
var drops: Array[Dictionary] = []
var farm_stock := {"wheat":0,"milk":0,"wool":0,"meat":0}
var dialogue_clock := 0.0
var dialogue_tick := 0.0
var dialogue_pitch := 1.0
var castle_upgrade_time := 0.0
var castle_upgrade_pending := false
var gather_preferences := ["wood","gold","stone","wheat","milk","wool","meat"]
var worker_preference := "auto"
var music_player: AudioStreamPlayer
var audio_world: Node2D
var worker_icon_row: HBoxContainer
var storage_icon: TextureRect
var timer_icon: TextureRect
var reputation_row: HBoxContainer
var reputation_label: Label
var audio_button: Button
var audio_enabled := true
var worker_home: Array[Vector2] = [Vector2(1940,-2160),Vector2(2540,-2110)]
var land_cells: Dictionary = {}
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
var camera_goal := VILLAGE_VIEW
var strategic_zoom := 0.80
var nav := AStarGrid2D.new()
var elevation_cells: Dictionary={}
var elevation_graph:=AStar2D.new()
var elevation_graph_dirty:=true
var elevation_layers: Array[TileMapLayer]=[]

var worker_nodes: Array[Dictionary] = []
var slot_display: Label
var recall_button: Button
var wave_camera_return := Vector2.ZERO
var goblin_entry := Vector2(-1850,-2430)
var king_arrival := false
var troop_icon: Button
var strategic_ready := false
var day_cycle: Node
var daylight_label: Label
var fire_stands: Array[Node2D]=[]
var fire_clock:=0.0
var fire_update_clock:=0.0
const TREES = [preload("res://scenes/tree1.tscn"),preload("res://scenes/tree2.tscn"),preload("res://scenes/tree3.tscn"),preload("res://scenes/tree4.tscn")]
const GOLD = preload("res://scenes/resources/gold/gold_stone_2.tscn")
const STONE = preload("res://scenes/resources/stone/rock_2.tscn")
const BUSH = preload("res://scenes/resources/bushes/bush_2.tscn")
const MAP_SIZE = CAMERA_BOUNDS.size
const CASTLE_POS = Vector2(2304,-2520)
const RESCUE_POS = Vector2(900,-2700)
const NAMES = ["Aren", "Borin", "Cerin", "Dara", "Eland", "Fenn", "Garin", "Hale", "Ira", "Joren", "Kara", "Lio", "Mira", "Nox", "Oren", "Perrin", "Rhea", "Soren", "Tarin", "Vale"]
enum Phase { MENU, APPROACH, TALK, RESCUE, ESCORT, KING_TALK, PREPARE, WAVE, VICTORY, FAILED }
var phase: Phase = Phase.MENU
@onready var ground: TileMapLayer = $MapLayout/ExpandedGround
@onready var map_layout: Node2D = $MapLayout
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
var civilians: int = 3
var growth_clock: float = 0.0
var buildings: Array[Node2D] = []
var farm_count: int = 0
var lumber_count: int = 0
var quarry_count: int = 0
var princess_sprite: AnimatedSprite2D
var villagers: Array[Dictionary]=[]
var royals_entering: bool=false
var royal_exit:=CASTLE_POS+Vector2(0,5)
var route_index: int = 0
var escort_route: Array[Vector2] = []
var resource_panel: PanelContainer
var resource_labels: Array[Label] = []
var resource_bars: Array[ProgressBar] = []
var population_label: Label
var farm_label: Label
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
	setup_audio()
	static_collision_root=Node2D.new()
	static_collision_root.name="StaticWorldCollisions"
	static_collision_root.top_level=true
	# Shapes still collide; exclude physics-only canvas nodes from y-sorting.
	static_collision_root.hide()
	add_child(static_collision_root)
	build_map()
	# Exact same color as the old water texture, without a finite tile rectangle.
	var sea:=Color8(71,171,169)
	map_layout.get_node("ExpandedWater").hide()
	var ocean: Polygon2D=map_layout.get_node("OuterOcean")
	ocean.color=sea
	ocean.polygon=PackedVector2Array([Vector2(-100000,-100000),Vector2(100000,-100000),Vector2(100000,100000),Vector2(-100000,100000)])
	RenderingServer.set_default_clear_color(sea)
	read_elevation()
	hero = spawn_actor(COMMANDER, HERO_START)
	hero.activity = false
	princess = place_scene(preload("res://scenes/characters/princess.tscn"), RESCUE_POS)
	princess_sprite = princess.get_node("AnimatedSprite2D")
	king = make_npc("King", CASTLE_POS + Vector2(4, 85), 65)
	# Ambushers wait for the first dialogue, keeping the start accessible.
	var left_goblin:=spawn_enemy(GOBLIN, RESCUE_POS + Vector2(-72, 10), false)
	var right_goblin:=spawn_enemy(GOBLIN, RESCUE_POS + Vector2(72, 10), false)
	left_goblin.sprite.flip_h=false
	right_goblin.sprite.flip_h=true
	dialogue.visible = false
	dialogue.get_node("%ContinueButton").pressed.connect(advance_dialogue)
	day_cycle=DAY_NIGHT.new()
	day_cycle.name="DayNightCycle"
	add_child(day_cycle)
	build_hud()
	pause_menu=preload("res://scripts/ui/pause_menu.gd").new()
	add_child(pause_menu)
	pause_menu.setup(self)
	setup_world_overlays()
	setup_perf_monitor()
	tutorial_guide=KINGDOM_TUTORIAL.new()
	hud.get_child(0).add_child(tutorial_guide)
	tutorial_guide.setup(self)
	camera.limit_left = int(CAMERA_BOUNDS.position.x)
	camera.limit_top = int(CAMERA_BOUNDS.position.y)
	camera.limit_right = int(CAMERA_BOUNDS.end.x)
	camera.limit_bottom = int(CAMERA_BOUNDS.end.y)
	camera.make_current()
	camera.zoom=Vector2.ONE*2.0
	camera.position = hero.global_position
	camera.reset_smoothing()
	rebuild_navigation()
	balance_homes()
	for entry in villagers+worker_nodes:
		if not valid_ground(entry.node.global_position): entry.node.global_position=entry.home
	for sheep in sheep_nodes:
		configure_sheep(sheep)
	prepare_escort_route()
	update_hud()

func build_map() -> void:
	# The original scene stays byte-for-byte unchanged; replace only legacy test pawns at runtime.
	for key in ["Player","Slime","StaticBody2D"]:
		var n:=map_layout.get_node_or_null(key)
		if n!=null:
			map_layout.remove_child(n)
			n.queue_free()
	var islands:=map_layout.get_node("EnemyIslands")
	var red_island := RED_KINGDOM_SCENE.instantiate() as Node2D
	red_island.position = Vector2(9040,-8800)
	islands.add_child(red_island)
	initialize_garrisons(islands)
	islands.hide()
	islands.process_mode=Node.PROCESS_MODE_DISABLED
	objects.z_index=3
	for key in ["Buildings","Resources","Tree1"]:
		var group: Node2D=map_layout.get_node(key)
		group.z_index=3
		group.y_sort_enabled=true
	var old_buildings:=map_layout.get_node("Buildings")
	castle=old_buildings.get_node("Castle")
	castle.set_meta("kind","castle")
	castle.set_meta("level",1)
	castle.set_meta("collision",block_at(CASTLE_POS+Vector2(0,-24),Vector2(250,60)))
	for key in ["Barracks","Archery","Monastery","House1","House2","Farm","TowerWest","TowerEast"]:
		var b: Node2D=old_buildings.get_node(key)
		var kind: String={"Barracks":"barracks","Archery":"archery","Monastery":"monastery","House1":"house","House2":"house","Farm":"farm","TowerWest":"tower","TowerEast":"tower"}[key]
		b.set_meta("kind",kind)
		b.set_meta("built",true)
		buildings.append(b)
		obstacles.append(b.position)
		var footprint:=Vector2(92,42) if kind in ["barracks","archery","monastery"] else Vector2(64,40)
		b.set_meta("level",1)
		b.set_meta("collision",block_at(b.position+Vector2(0,-14),footprint))
		if kind=="tower": tower_nodes.append(b)
	houses=2
	farm_count=1
	for tree in map_layout.get_node("Tree1").get_children():
		if tree is Node2D:
			streamline_tree(tree)
			resources.append(make_resource_record(tree,"wood"))
	for pair in [["GoldDeposits","gold"],["StoneDeposits","stone"]]:
		for n in map_layout.get_node("Resources/"+pair[0]).get_children():
			if n is Node2D:
				resources.append(make_resource_record(n,pair[1]))
	for sheep in map_layout.get_node("Resources/Sheep").get_children():
		if sheep is Node2D:
			sheep_nodes.append(sheep)
	for c in ground.get_used_cells(): land_cells[c]=true
	build_shore_foam()
	build_shore_collision()
	add_villager("VillagerMan",Vector2(1840,-2410),48)
	add_villager("VillagerWoman",Vector2(2445,-2360),48)
	add_villager("VillagerChild",Vector2(2200,-2140),35)
	add_worker(worker_home[0],0)
	add_worker(worker_home[1],1)

func build_shore_collision() -> void:
	# Invisible segment shapes on the original land/water tile boundaries.
	var shore:=StaticBody2D.new()
	shore.name="CoastCollision"
	shore.collision_layer=1
	shore.collision_mask=0
	static_collision_root.add_child(shore)
	var dirs: Array[Vector2i]=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
	for c in land_cells:
		var base:=Vector2(c)*64.0
		var corners: Array[Vector2]=[base,base+Vector2(64,0),base+Vector2(64,64),base+Vector2(0,64)]
		for i in range(4):
			if land_cells.has(c+dirs[i]): continue
			var shape:=SegmentShape2D.new()
			shape.a=corners[i]
			shape.b=corners[(i+1)%4]
			var cs:=CollisionShape2D.new()
			cs.shape=shape
			shore.add_child(cs)

func prepare_escort_route(use_fine: bool=false) -> void:
	# Build from Elara's actual feet, never the old spawn or a previous waypoint.
	escort_route.clear()
	route_index=0
	escort_arrived=false
	escort_nav_revision=navigation_revision
	escort_fine_path=use_fine
	var start:=princess.global_position if is_instance_valid(princess) else RESCUE_POS
	var path:=escort_detail_path(start,escort_meeting) if use_fine else route_between(start,escort_meeting)
	if path.is_empty() and not use_fine:
		escort_fine_path=true
		path=escort_detail_path(start,escort_meeting)
	for v in path: escort_route.append(v)
	escort_retry=0.7 if escort_route.is_empty() else 0.0

func escort_detail_path(start: Vector2,goal: Vector2) -> PackedVector2Array:
	# Recovery graph uses the actual 16 px terrain tile centers. This avoids
	# ambiguous cliff boundaries and routes around changed solid cells.
	var graph:=AStar2D.new()
	var low:=Vector2(minf(start.x,goal.x),minf(start.y,goal.y))-Vector2(600,600)
	var high:=Vector2(maxf(start.x,goal.x),maxf(start.y,goal.y))+Vector2(600,600)
	var first:=Vector2i(floori(low.x/16),floori(low.y/16))
	var last:=Vector2i(ceili(high.x/16),ceili(high.y/16))
	var width:=last.x-first.x+1
	var points: Dictionary={}
	var from_id:=-1
	var to_id:=-1
	var from_dist:=INF
	var to_dist:=INF
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var cell:=Vector2i(x,y)
			var at:=Vector2(cell)*16+Vector2(8,8)
			if not valid_ground(at): continue
			var id:=(y-first.y)*width+x-first.x
			points[cell]=id
			graph.add_point(id,at)
			var d:=start.distance_squared_to(at)
			if d<from_dist and d<=160.0*160.0 and step_allowed(start,at):
				from_id=id;from_dist=d
			d=goal.distance_squared_to(at)
			if d<to_dist and d<=160.0*160.0 and step_allowed(at,goal):
				to_id=id;to_dist=d
	if from_id<0 or to_id<0: return PackedVector2Array()
	for cell in points:
		var id: int=points[cell]
		for offset in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i(1,1),Vector2i(-1,1)]:
			var next: Vector2i=cell+offset
			if not points.has(next): continue
			if offset.x!=0 and offset.y!=0 and (not points.has(cell+Vector2i(offset.x,0)) or not points.has(cell+Vector2i(0,offset.y))): continue
			var to: int=points[next]
			if step_allowed(graph.get_point_position(id),graph.get_point_position(to)):
				graph.connect_points(id,to,true)
	var path:=graph.get_point_path(from_id,to_id)
	if not path.is_empty() and valid_ground(goal) and step_allowed(path[-1],goal): path.append(goal)
	return path

func advance_princess_escort(delta: float) -> void:
	if escort_arrived:
		princess_sprite.play("idle")
		return
	# Preserve the intentional wait, but never confuse waiting with completion.
	if hero.global_position.distance_to(princess.global_position)>ESCORT_FOLLOW_DISTANCE:
		princess_sprite.play("idle")
		return
	if escort_nav_revision!=navigation_revision:
		prepare_escort_route()
	escort_retry=maxf(0.0,escort_retry-delta)
	if escort_retry>0:
		princess_sprite.play("idle")
		return
	if escort_route.is_empty():
		if escort_retry<=0: prepare_escort_route(true)
		if escort_route.is_empty():
			princess_sprite.play("idle")
			return
	var budget:=ESCORT_SPEED*delta
	var moved:=false
	while budget>0.0001 and route_index<escort_route.size():
		var before:=princess.global_position
		var target: Vector2=escort_route[route_index]
		var distance:=before.distance_to(target)
		var amount:=minf(distance,budget)
		# On arrival use the exact coordinate, rather than skipping within 2 px.
		# The next edge therefore begins at the same point A* validated.
		var next:=target if distance<=budget else before.move_toward(target,amount)
		if not step_allowed(before,next) or not valid_ground(next):
			prepare_escort_route(true)
			escort_retry=maxf(0.25,escort_retry)
			princess_sprite.play("idle")
			return
		princess.global_position=next
		if absf(next.x-before.x)>0.01: princess_sprite.flip_h=next.x<before.x
		if distance>0.001: moved=true
		budget-=amount
		if distance<=amount: route_index+=1
		else: break
	if route_index>=escort_route.size():
		# A route ending near the destination is acceptable only inside the
		# meeting area, not when pathfinding returns an empty route.
		if princess.global_position.distance_to(escort_meeting)<=24:
			escort_arrived=true
			princess_sprite.play("idle")
		else:
			prepare_escort_route(true)
			princess_sprite.play("idle")
	else:
		princess_sprite.play("walk" if moved else "idle")

func is_land(point: Vector2) -> bool:
	return land_cells.has(Vector2i(floori(point.x/64.0),floori(point.y/64.0)))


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
	static_collision_root.add_child(body)
	return body

func place_scene(scene: PackedScene, at: Vector2, factor: float=1.0) -> Node2D:
	var node := scene.instantiate() as Node2D
	node.position = at
	node.scale = Vector2.ONE * factor
	objects.add_child(node)
	if scene == SHEEP:
		configure_sheep(node)
	return node

func place_building(scene: PackedScene, at: Vector2) -> Node2D:
	var node := place_scene(scene, at, 0.78)
	node.set_meta("collision",block_at(at + Vector2(0,-12),Vector2(64,42)))
	node.set_meta("level",1)
	obstacles.append(at)
	return node

func register_building(kind: String, at: Vector2) -> Node2D:
	var n: Node2D
	if kind=="fire_stand":
		n=place_scene(FIRE_STAND,at)
		n.set_meta("collision",block_at(at + Vector2(0,-5),Vector2(24,18)))
		n.set_meta("level",1)
		obstacles.append(at)
		fire_stands.append(n)
	else: n=place_building(SHOP[kind].scene,at)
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

func streamline_tree(tree: Node2D) -> void:
	var layer:=tree.get_node_or_null("AnimatedTree") as TileMapLayer
	if layer==null or layer.tile_set==null: return
	var cells:=layer.get_used_cells()
	if cells.size()!=1: return
	var cell: Vector2i=cells[0]
	var source:=layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
	if source==null or source.texture==null: return
	var atlas:=layer.get_cell_atlas_coords(cell)
	var frame_count:=source.get_tile_animation_frames_count(atlas)
	if frame_count!=8 or source.texture.get_width()!=source.texture_region_size.x*frame_count or source.texture.get_height()!=source.texture_region_size.y: return
	var data:=layer.get_cell_tile_data(cell)
	if data==null: return
	var visual:=Sprite2D.new()
	visual.name="AnimatedTreeSprite"
	visual.texture=source.texture
	visual.hframes=frame_count
	visual.frame=tree_anim_frame
	visual.position=layer.transform*(layer.map_to_local(cell)+Vector2(data.texture_origin))
	visual.scale=layer.scale
	visual.rotation=layer.rotation
	visual.modulate=layer.modulate
	visual.self_modulate=layer.self_modulate
	visual.z_index=layer.z_index
	# Remove only the one-cell visual layer, never the authored tree parent,
	# world coordinates, resource record or collision footprint.
	tree.remove_child(layer)
	layer.queue_free()
	tree.add_child(visual)
	streamlined_trees.append(visual)

func animate_tree_sprites(delta: float) -> void:
	tree_anim_clock+=delta*11.0
	if tree_anim_clock<1.0: return
	var steps:=int(tree_anim_clock)
	tree_anim_clock-=float(steps)
	tree_anim_frame=(tree_anim_frame+steps)%8
	# Only visible/near-screen trees need their frame changed. A newly visible
	# tree catches up on the next 11 Hz tick, including the cinematic zoom.
	var half: Vector2=get_viewport_rect().size/(camera.zoom*2.0)+Vector2(250,250)
	var view:=Rect2(camera.get_screen_center_position()-half,half*2.0)
	for sprite in streamlined_trees:
		if is_instance_valid(sprite) and sprite.is_visible_in_tree() and view.has_point(sprite.global_position):
			if sprite.frame!=tree_anim_frame: sprite.frame=tree_anim_frame

func make_resource_record(node: Node2D, kind: String) -> Dictionary:
	var variant:=node.scene_file_path.get_file().get_basename()
	var stats:Array=RESOURCE_VARIANTS.get(variant,[RESOURCE_YIELD[kind],"Medium",34,24])
	var at:=node.global_position
	var size:=Vector2(float(stats[2]),float(stats[3]))
	var collision:=block_at(at+Vector2(0,-6 if kind=="wood" else -5),size)
	node.set_meta("collision",collision)
	return {"node":node,"kind":kind,"position":at,"collision":collision,"ready":true,"regrow":0.0,"remaining":1,"yield":int(stats[0]),"size_label":str(stats[1]),"variant":variant}

func resource_yield(item: Dictionary) -> int:
	return int(item.get("yield",RESOURCE_YIELD[item.kind]))

func collision_rect(node: Node2D) -> Rect2:
	if not node.has_meta("collision"): return Rect2(node.global_position-Vector2(18,12),Vector2(36,24))
	var body:Node2D=node.get_meta("collision")
	if not is_instance_valid(body): return Rect2(node.global_position-Vector2(18,12),Vector2(36,24))
	var shape:CollisionShape2D=body.get_child(0)
	var box:=shape.shape as RectangleShape2D
	var size:=box.size*shape.global_scale.abs()
	return Rect2(shape.global_position-size/2.0,size)

func add_tree(at: Vector2) -> void:
	var node := place_scene(TREES[rng.randi_range(0,3)], at, 0.76)
	streamline_tree(node)
	var item:=make_resource_record(node,"wood")
	resources.append(item)
	if resource_index_ready:
		index_resource(item)
		update_resource_navigation(item)
	
func add_resource(scene: PackedScene, at: Vector2, kind: String) -> void:
	var node := place_scene(scene,at,0.65)
	var item:=make_resource_record(node,kind)
	resources.append(item)
	if resource_index_ready:
		index_resource(item)
		update_resource_navigation(item)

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
	var entry: Dictionary={"node":n,"kind":kind,"home":at,"goal":at,"wait":rng.randf_range(1,3),"sheltered":false,"house":null}
	villagers.append(entry)
	assign_home(entry)
	var cell:=nearest_cell(at)
	if cell==INVALID_CELL or not valid_ground(at):
		var home: Vector2=entry.home
		if valid_ground(home): n.global_position=home
	entry.goal=n.global_position

func house_members(h: Node2D) -> int:
	var count:=0
	for v in villagers+worker_nodes:
		if v.get("house")==h: count+=1
	return count

func home_door(h: Node2D) -> Vector2:
	var at:=h.global_position+Vector2(0,58)
	for offset in [Vector2(0,58),Vector2(0,85),Vector2(80,0),Vector2(-80,0),Vector2(0,-80)]:
		var point: Vector2=h.global_position+offset
		var cell:=nearest_cell(point)
		if cell!=INVALID_CELL and step_allowed(h.global_position,nav_world(cell)): return nav_world(cell)
	return at

func assign_home(entry: Dictionary,exclude: Node2D=null) -> void:
	var best: Node2D=null
	var score:=INF
	for h in buildings:
		if h==exclude or not is_instance_valid(h) or h.get_meta("kind","")!="house" or not h.get_meta("built",true) or h.get_meta("under_construction",false): continue
		var count:=house_members(h)
		if count>=20: continue
		var value: float=float(count)*100000.0+entry.node.global_position.distance_to(h.global_position)
		if value<score: best=h;score=value
	entry.house=best
	entry.home=home_door(best) if best!=null else NPC_HOUSE+Vector2(0,75)

func balance_homes() -> void:
	for v in villagers+worker_nodes:
		var previous:Vector2=v.home
		var h: Node2D=v.get("house")
		if not is_instance_valid(h) or h not in buildings or h.get_meta("under_construction",false):
			assign_home(v)
		else: v.home=home_door(h)
		if v in villagers and previous.distance_to(v.home)>40 and nav_initialized:
			v.home_transfer=true
			v.erase("roam_target")
	for h in buildings:
		if h.get_meta("kind","")!="house" or not h.get_meta("built",true) or h.get_meta("under_construction",false) or house_members(h)>0: continue
		for v in villagers+worker_nodes:
			var old: Node2D=v.get("house")
			if is_instance_valid(old) and house_members(old)>1:
				v.house=h;v.home=home_door(h);v.goal=v.home
				if v in villagers:
					v.home_transfer=true
					v.erase("roam_target")
				break

func local_walk_clear(start: Vector2, finish: Vector2) -> bool:
	if not valid_ground(start) or not valid_ground(finish): return false
	var steps:=maxi(1,ceili(start.distance_to(finish)/8.0))
	var last:=start
	for i in range(1,steps+1):
		var at:=start.lerp(finish,float(i)/steps)
		if not valid_ground(at) or not step_allowed(last,at): return false
		var a:=grid_cell(last)
		var b:=grid_cell(at)
		if a.x!=b.x and a.y!=b.y:
			if nav.is_point_solid(Vector2i(a.x,b.y)) or nav.is_point_solid(Vector2i(b.x,a.y)): return false
		last=at
	return true

func local_roam_target(start: Vector2, center: Vector2, radius: float, low: float=30.0, high: float=100.0) -> Vector2:
	# Select short visible ground segments, biased toward home at the edge.
	for i in range(8):
		var heading:=Vector2.from_angle(rng.randf()*TAU)
		if start.distance_to(center)>radius*0.65:
			heading=(center-start).normalized().rotated(rng.randf_range(-1.25,1.25))
		var point:=start+heading*rng.randf_range(low,high)
		if point.distance_to(center)>radius and point.distance_to(center)>=start.distance_to(center): continue
		if local_walk_clear(start,point): return point
	return start

func roam_civilian(entry: Dictionary,delta: float) -> void:
	var n:Node2D=entry.node
	var sp:AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	var home:Vector2=entry.home
	var at:Vector2=n.global_position
	# Household reassignment is a real destination task, unlike wandering.
	if entry.get("home_transfer",false):
		if walk_npc(n,home,48,delta): entry.home_transfer=false
		return
	# A building may be placed under a civilian. Escape to the closest legal
	# grid cell using a local step; no A* is requested for ordinary roaming.
	if not valid_ground(at):
		var retry:=maxf(0.0,float(entry.get("escape_retry",0.0))-delta)
		entry.escape_retry=retry
		var exit:Vector2=entry.get("escape_goal",Vector2.INF)
		if exit==Vector2.INF or not valid_ground(exit):
			if retry>0:
				if sp.animation!="idle": sp.play("idle")
				return
			var cell:=nearest_cell(at)
			if cell==INVALID_CELL:
				entry.escape_retry=0.8
				return
			exit=nav_world(cell)
			entry.escape_goal=exit
		var next:=at.move_toward(exit,48.0*delta)
		if step_allowed(at,next):
			n.global_position=next
			nav_local_walk_steps+=1
			if absf(next.x-at.x)>0.01: sp.flip_h=next.x<at.x
			if sp.animation!="walk": sp.play("walk")
		return
	entry.erase("escape_goal")
	var remaining:=float(entry.get("roam_wait",entry.get("wait",0.0)))
	var target:Vector2=entry.get("roam_target",at)
	if remaining>0:
		entry.roam_wait=maxf(0.0,remaining-delta)
		if sp.animation!="idle": sp.play("idle")
		return
	if at.distance_to(target)<3.0 or not local_walk_clear(at,at.move_toward(target,48.0*delta)):
		# Short walks near the household, with occasional exploration farther
		# away. Terrain is checked per step, never an A* route.
		entry.roam_wait=rng.randf_range(1.2,3.0)
		var radius:=300.0 if entry.kind=="VillagerChild" else 550.0
		entry.roam_target=local_roam_target(at,home,radius,42.0,128.0)
		if sp.animation!="idle": sp.play("idle")
		return
	var next:=at.move_toward(target,48.0*delta)
	n.global_position=next
	nav_local_walk_steps+=1
	if absf(next.x-at.x)>0.01: sp.flip_h=next.x<at.x
	if sp.animation!="walk": sp.play("walk")

func castle_door() -> Vector2:
	return castle.global_position+CASTLE_DOOR_OFFSET

func castle_approach() -> Vector2:
	return castle.global_position+CASTLE_APPROACH_OFFSET

func clear_walk(n: Node2D) -> void:
	for key in ["walk_path","walk_arrived","walk_goal","walk_revision","walk_retry","walk_endpoint"]:
		if n.has_meta(key): n.remove_meta(key)

func choose_work_point(n: Node2D, target: Vector2, footprint: Rect2i, prefer: Vector2, id: int=-1) -> Vector2:
	var plan:=choose_work_plan(n,target,footprint,prefer,id)
	n.set_meta("next_work_plan",plan)
	return plan.get("anchor",Vector2.INF)

func choose_work_plan(n: Node2D,target: Vector2,footprint: Rect2i,prefer: Vector2,id: int) -> Dictionary:
	var existing:Dictionary=n.get_meta("worker_contact",{})
	var origin:Vector2=existing.get("anchor",n.global_position)
	var source:=nearest_cell(origin)
	if source==INVALID_CELL: return {}
	var target_node:=instance_from_id(id) as Node2D if id>0 else null
	var rect:=collision_rect(target_node) if is_instance_valid(target_node) else Rect2(target-Vector2(18,12),Vector2(36,24))
	var sides:=rect.grow(WORKER_CONTACT_GAP)
	# Prefer side-on contact so the horizontal tool swing visibly meets the object.
	var contacts:Array[Vector2]=[Vector2(sides.position.x,rect.end.y-4.0),Vector2(sides.end.x,rect.end.y-4.0),
		Vector2(rect.position.x+rect.size.x*0.18,sides.end.y),Vector2(rect.end.x-rect.size.x*0.18,sides.end.y)]
	var candidates:Array=[]
	for margin in [1,2,3]:
		var ring:=footprint.grow(margin)
		for y in range(ring.position.y,ring.end.y):
			for x in range(ring.position.x,ring.end.x):
				var cell:=Vector2i(x,y)
				if x>ring.position.x and x<ring.end.x-1 and y>ring.position.y and y<ring.end.y-1: continue
				var anchor:=nav_world(cell)
				if not valid_ground(anchor) or static_components.get(cell,-1)!=static_components.get(source,-2): continue
				if elevation_type(anchor)!=elevation_type(target): continue
				var reserved:=false
				for other in worker_nodes:
					if other.node!=n and Vector2(other.get("work_point",Vector2.INF)).distance_to(anchor)<24:
						reserved=true;break
				if reserved: continue
				for ci in range(contacts.size()):
					var contact:Vector2=contacts[ci]
					var leg:=anchor.distance_to(contact)
					if leg>100: continue
					# Side contact before front approach; short safe legs and convenient routes first.
					var score:=leg*2.0+anchor.distance_to(prefer)*0.1+origin.distance_to(anchor)*0.08+(24.0 if ci>=2 else 0.0)
					candidates.append([score,anchor,cell,contact])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	var checked:=0
	for c in candidates:
		if checked>=20: break
		var anchor:Vector2=c[1]
		var contact:Vector2=c[3]
		# Reject neighbours and cliffs before spending an A* search.
		if not worker_contact_clear(anchor,contact,rect,id): continue
		checked+=1
		var path:=terrain_path(source,c[2])
		if path.is_empty(): continue
		if existing.is_empty():
			n.set_meta("walk_goal",anchor)
			n.set_meta("walk_path",path)
			n.set_meta("walk_revision",navigation_revision)
			n.set_meta("walk_retry",0.0)
			if n.has_meta("walk_arrived"): n.remove_meta("walk_arrived")
		return {"anchor":anchor,"contact":contact,"rect":rect,"id":id,"target":target,"revision":navigation_revision}
	return {}

func worker_contact_clear(start: Vector2,finish: Vector2,rect: Rect2,id: int) -> bool:
	if not step_allowed(start,finish): return false
	var allowed:Rect2i=nav_footprints.get(id,Rect2i())
	var inner:=rect.grow(WORKER_CONTACT_GAP-0.25)
	var steps:=maxi(1,ceili(start.distance_to(finish)/3.0))
	for i in range(steps+1):
		var at:=start.lerp(finish,float(i)/steps)
		if inner.has_point(at): return false
		var cell:=grid_cell(at)
		if not nav_base_walkable.has(cell): return false
		var blockers:=int(nav_block_counts.get(cell,0))
		if blockers>(1 if allowed.has_point(cell) else 0): return false
	return true

func worker_work_point(w: Dictionary, target: Vector2, footprint: Rect2i, prefer: Vector2, id: int) -> Vector2:
	var old:Vector2=w.get("work_point",Vector2.INF)
	var plan:Dictionary=w.get("work_plan",{})
	var changed:=int(w.get("work_id",-1))!=id or (old!=Vector2.INF and not valid_ground(old)) or (not plan.is_empty() and Vector2(plan.target).distance_to(target)>0.5)
	if not changed and not plan.is_empty() and int(plan.revision)!=navigation_revision:
		changed=not worker_contact_clear(plan.anchor,plan.contact,plan.rect,id)
		if not changed: plan.revision=navigation_revision
	if changed or (old==Vector2.INF and float(w.get("work_retry",0.0))<=0.0):
		w.work_id=id
		w.work_point=choose_work_point(w.node,target,footprint,prefer,id)
		w.work_plan=w.node.get_meta("next_work_plan",{})
		w.work_retry=1.0
	elif old==Vector2.INF:
		w.work_retry=float(w.get("work_retry",0.0))-get_physics_process_delta_time()
	return w.get("work_point",Vector2.INF)

func release_work_point(w: Dictionary) -> void:
	w.erase("work_id")
	w.erase("work_point")
	w.erase("work_retry")
	w.erase("work_plan")

func face_work(w: Dictionary, at: Vector2) -> void:
	var dx:float=at.x-w.node.global_position.x
	if absf(dx)>2: w.node.get_node("AnimatedSprite2D").flip_h=dx<0

func castle_threshold_step(n: Node2D, target: Vector2, delta: float, speed: float, sp: AnimatedSprite2D, anim: String) -> bool:
	# Only the short, authored gate corridor is special. No general obstacle
	# bypass: travel to the legal approach before crossing the castle footprint.
	var previous:=n.global_position
	n.global_position=previous.move_toward(target,speed*delta)
	if absf(target.x-previous.x)>1: sp.flip_h=target.x<previous.x
	if sp.animation!=anim or not sp.is_playing(): sp.play(anim)
	return n.global_position.distance_to(target)<0.05

func worker_tree_strike(w: Dictionary) -> void:
	if phase==Phase.WAVE or not w.node.visible: return
	var sp:AnimatedSprite2D=w.node.get_node("AnimatedSprite2D")
	if sp.frame!=2 or sp.animation not in ["Pawn_Interact Axe","Pawn_Interact Pickaxe"]: return
	var item:Dictionary=w.get("resource",{})
	if item.is_empty() or item.kind not in ["wood","gold","stone"] or not item.ready or not is_instance_valid(item.node): return
	if sp.animation!=("Pawn_Interact Axe" if item.kind=="wood" else "Pawn_Interact Pickaxe"): return
	var plan:Dictionary=w.get("work_plan",{})
	if plan.is_empty() or w.node.global_position.distance_to(Vector2(plan.contact))>3.0: return
	var visual:CanvasItem=item.node.get_node_or_null("AnimatedTreeSprite")
	if visual==null: visual=item.node.get_node_or_null("AnimatedTree")
	if visual==null: visual=item.node.get_node_or_null("AnimatedSprite2D")
	if visual==null: return
	var mat:=visual.material as ShaderMaterial
	if mat==null or mat.shader!=TREE_FLASH_SHADER:
		mat=ShaderMaterial.new()
		mat.shader=TREE_FLASH_SHADER
		visual.material=mat
	mat.set_shader_parameter("flash",1.0)
	var tw:Tween=visual.get_meta("strike_flash") if visual.has_meta("strike_flash") else null
	if tw!=null and tw.is_valid(): tw.kill()
	tw=create_tween()
	visual.set_meta("strike_flash",tw)
	tw.tween_method(func(value:float):mat.set_shader_parameter("flash",value),1.0,0.0,0.13)
	tw.finished.connect(func():
		if is_instance_valid(visual): visual.remove_meta("strike_flash"))
	play_world_sound("build",item.position,-20)
	var chips:=IMPACT.new()
	chips.position=item.position-Vector2(0,15)
	chips.direction=(w.node.position-item.position).normalized()
	add_child(chips)

func deliver_worker(w: Dictionary, delta: float) -> void:
	var n:Node2D=w.node
	var sp:AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	var state:String=w.get("delivery_state","approach")
	var k:String=w.get("carry_kind","wood")
	var anim:="Pawn_Run Wood" if k=="wood" else ("Pawn_Run Gold" if k in ["gold","stone"] else "Pawn_Run Meat")
	match state:
		"approach":
			# Storage may fill while the worker travels. Keep the load until
			# reaching the gate; do not discard or credit it outside.
			if not w.has("delivery_state"): clear_walk(n)
			w.delivery_state="approach"
			if worker_walk(w,castle_approach(),delta,anim) and n.global_position.distance_to(castle_approach())<2.0:
				w.delivery_state="enter"
				clear_walk(n)
		"enter":
			if castle_threshold_step(n,castle_door(),delta,125.0,sp,anim):
				n.hide()
				w.delivery_state="inside"
				w.inside_left=1.0
				var deposited:=deposit_resource(k,int(w.get("carry",0)))
				w.carry=int(w.get("carry",0))-deposited
				gathered+=deposited
				if deposited>0:
					play_world_sound("click",castle_door(),-23)
					fly_resource_icon(k,deposited)
					if w.get("manual_delivery",false):
						task_complete("Delivered %d %s" % [deposited,k])
						w.erase("manual_delivery")
		"inside":
			n.hide()
			w.inside_left=maxf(0.0,float(w.inside_left)-delta)
			if w.inside_left<=0.0001:
				w.delivery_state="exit"
				n.global_position=castle_door()
				n.show()
		"exit":
			if castle_threshold_step(n,castle_approach(),delta,125.0,sp,"Pawn_Run"):
				w.erase("delivery_state")
				w.erase("inside_left")
				clear_walk(n)
				if int(w.get("carry",0))>0:
					make_resource_drop(k,n.position,int(w.carry))
					w.carry=0
				sp.play("Pawn Idle")


func add_worker(at: Vector2, job: int) -> void:
	# Real worker pawns are separate from villagers; no civilian sprite swaps.
	var n:=WORKER_SCENE.instantiate() as Node2D
	n.position=at
	n.scale=Vector2.ONE*0.72
	n.name="Builder" if job==0 else "FarmWorker"
	objects.add_child(n)
	var sp: AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	sp.play("Pawn Idle")
	var entry: Dictionary={"node":n,"job":job,"home":at,"goal":at,"wait":0.0,"sheltered":false,"working":false,"house":null}
	worker_nodes.append(entry)
	sp.frame_changed.connect(func():worker_tree_strike(entry))
	assign_home(entry)
	if nav.region.size.x>0 and not valid_ground(n.global_position): n.global_position=entry.home


func move_workers(delta: float) -> void:
	for w in worker_nodes:
		var n: Node2D=w.node
		var sp: AnimatedSprite2D=n.get_node("AnimatedSprite2D")
		if w.has("delivery_state") and w.delivery_state in ["enter","inside","exit"]:
			if phase!=Phase.WAVE and w.has("build_job"):
				tick_construction(w.build_job,w,delta)
			deliver_worker(w,delta)
			continue
		if phase==Phase.WAVE:
			if w.has("build_job"): w.build_job.text.text="Paused • invasion"
			if worker_walk(w,w.home,delta,"Pawn_Run"): n.hide()
			continue
		n.show()
		if w.has("build_job"):
			var job: Dictionary=w.build_job
			var b: Node2D=job.node
			var point:=worker_work_point(w,b.global_position,building_nav_rect(b),b.global_position+Vector2(0,38),b.get_instance_id())
			var arrived:=point!=Vector2.INF and worker_walk(w,point,delta,"Pawn_Run Hammer","Pawn_Interact Hammer")
			if arrived:
				face_work(w,b.global_position)
				job.sound_clock-=delta
				if job.sound_clock<=0:
					play_world_sound("build",n.position,-18)
					job.sound_clock=1.2
					if job.kind=="demolish": emit_demolition_dust(b.global_position)
			# Build and upgrade countdowns run even during the builder's journey.
			# Demolition still requires the builder to reach the structure.
			if arrived or job.kind!="demolish":
				tick_construction(job,w,delta)
			continue
		if int(w.get("carry",0))>0:
			release_work_point(w)
			deliver_worker(w,delta)
			continue
		var manual:Dictionary=w.get("manual_target",{})
		if not manual.is_empty() and (not manual.ready or resource_room(manual.kind)<=0):
			manual.reserved=false
			w.erase("manual_target")
			manual={}
		if not manual.is_empty() and w.get("resource",{}).is_empty() and w.get("drop",{}).is_empty():
			if float(w.get("gather_retry",0.0))>0:
				w.gather_retry=maxf(0.0,float(w.gather_retry)-delta)
				sp.play("Pawn Idle")
				continue
			w.resource=manual
			manual.reserved=true
			release_work_point(w)
			w.wait=0.0
		var drop: Dictionary={}
		for d in drops:
			if not manual.is_empty() or not w.get("resource",{}).is_empty(): break
			if int(d.amount)>0 and not d.get("reserved",false) and resource_room(d.kind)>0:
				if drop.is_empty() or n.position.distance_to(d.position)<n.position.distance_to(drop.position): drop=d
		if w.has("drop") and not w.drop.is_empty():
			drop=w.drop
		if not drop.is_empty():
			w.drop=drop
			drop.reserved=true
			if worker_walk(w,drop.position,delta,"Pawn_Run"):
				w.carry=mini(resource_room(drop.kind),int(drop.amount))
				w.carry_kind=drop.kind
				drop.amount-=w.carry
				drop.reserved=false
				w.drop={}
				if drop.amount<=0:
					drop.node.queue_free()
					drops.erase(drop)
			continue
		var target: Dictionary=w.get("resource",{})
		w["gather_retry"]=maxf(0.0,float(w.get("gather_retry",0.0))-delta)
		if target.is_empty() or not target.get("ready",false):
			if w.gather_retry>0:
				sp.play("Pawn Idle")
				continue
			target=pick_worker_resource(w)
			w.gather_retry=0.6+float(w.job)*0.12 if target.is_empty() else 0.0
			w.resource=target
			release_work_point(w)
			w.wait=0.0
		if target.is_empty():
			release_work_point(w)
			sp.play("Pawn Idle")
			continue
		var kind: String=target.kind
		if kind in ["milk","wool","meat"] and target.get("farm",false):
			if sheep_nodes.is_empty() or herd_state in ["outbound","returning","gathering"]:
				target.reserved=false;w.resource={};continue
			var animal: Node2D=target.get("animal")
			if not is_instance_valid(animal) or animal not in sheep_nodes:
				animal=sheep_nodes[0]
				target.animal=animal
			target.position=animal.global_position
		var tool := "Axe" if kind=="wood" else ("Pickaxe" if kind in ["gold","stone"] else "Knife")
		var work_at:Vector2=target.position
		if not target.get("farm",false):
			work_at=worker_work_point(w,target.position,resource_nav_rect(target),target.position+Vector2(0,24),target.node.get_instance_id())
		if work_at==Vector2.INF:
			if w.get("manual_target",{})==target:
				w.erase("manual_target")
				notice("Worker could not reach the designated resource.")
			target.reserved=false
			w.failed_resource_cell=grid_cell(target.position)
			w.failed_resource_revision=navigation_revision
			w.resource={}
			release_work_point(w)
			w.gather_retry=0.7
			sp.play("Pawn Idle")
			continue
		if worker_walk(w,work_at,delta,"Pawn_Run "+tool,"Pawn_Interact "+tool):
			face_work(w,target.position)
			w.wait+=delta
			if w.wait>= (8.0 if kind=="wood" else 5.0):
				w.wait=0.0
				if kind in ["milk","wool"] and sheep_nodes.is_empty():
					target.reserved=false
					w.resource={}
					continue
				if kind=="meat":
					if sheep_nodes.size()<2:
						target.reserved=false
						w.resource={}
						continue
					var sheep: Node2D=sheep_nodes.pop_back()
					sheep.queue_free()
				var amount:=resource_yield(target)
				if kind=="wool" and herd_bonus: amount+=5
				make_resource_drop(kind,work_at-Vector2(24,16),amount)
				if not drops.is_empty():
					w.drop=drops.back()
					w.drop.reserved=true
				if w.get("manual_target",{})==target:
					w.erase("manual_target")
					w["manual_delivery"]=true
				requested_resources.erase(target)
				play_world_sound("build",n.position,-18)
				target["reserved"]=false
				if target.get("farm",false):
					target.ready=false
					target.regrow=25.0
				else:
					target.remaining=int(target.get("remaining",1))-1
					if target.remaining<=0:
						target.ready=false
						target.regrow=180.0 if kind=="wood" else -1.0
						emit_demolition_dust(target.position)
						target.node.hide()
						if target.has("collision"): target.collision.set_deferred("process_mode",Node.PROCESS_MODE_DISABLED)
						update_resource_navigation(target)
				w.resource={}
				release_work_point(w)


func worker_walk(w: Dictionary, goal: Vector2, delta: float, anim: String, arrived_anim: String="Pawn Idle") -> bool:
	var n: Node2D=w.node
	var sp: AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	var previous:=n.global_position
	var plan:Dictionary=w.get("work_plan",{})
	var working:bool=not plan.is_empty() and Vector2(plan.anchor).distance_to(goal)<0.1 and arrived_anim in ["Pawn_Interact Axe","Pawn_Interact Pickaxe","Pawn_Interact Hammer"]
	var dock:Dictionary=n.get_meta("worker_contact",{})
	var result:=0
	# The contact leg is intentionally separate from the A* route. Before
	# a different task, return along the same checked segment, not through the object.
	if not dock.is_empty():
		var external_move:=n.global_position.distance_to(Vector2(dock.anchor))>Vector2(dock.anchor).distance_to(dock.contact)+5.0 or (n.global_position.distance_to(dock.anchor)<0.1 and not working)
		if external_move:
			n.remove_meta("worker_contact")
			dock={}
			clear_walk(n)
		elif not working or int(dock.id)!=int(plan.id) or Vector2(dock.contact).distance_to(plan.contact)>0.1:
			if n.global_position.distance_to(Vector2(dock.anchor))>0.1:
				# The original contact segment remains safe unless a nearby object is placed.
				if worker_contact_clear(n.global_position,dock.anchor,dock.rect,dock.id):
					n.global_position=n.global_position.move_toward(dock.anchor,WORKER_RUN_SPEED*delta)
					var step:=n.global_position-previous
					if absf(step.x)>0.01: sp.flip_h=step.x<0
					if sp.animation!=anim or not sp.is_playing(): sp.play(anim)
					return false
				else:
					# A newly blocked escape must not tunnel through the obstruction.
					if sp.animation!="Pawn Idle": sp.play("Pawn Idle")
					return false
			n.remove_meta("worker_contact")
			dock={}
			clear_walk(n)
	if working and not dock.is_empty():
		n.global_position=n.global_position.move_toward(plan.contact,WORKER_RUN_SPEED*delta)
		result=2 if n.global_position.distance_to(Vector2(plan.contact))<0.05 else 1
	else:
		result=travel_node(n,goal,WORKER_RUN_SPEED,delta)
		if working and result==2:
			n.set_meta("worker_contact",plan.duplicate())
			n.global_position=n.global_position.move_toward(plan.contact,WORKER_RUN_SPEED*delta)
			result=2 if n.global_position.distance_to(Vector2(plan.contact))<0.05 else 1
	var v:=n.global_position-previous
	if absf(v.x)>0.01: sp.flip_h=v.x<0
	var desired: String=anim if result==1 else (arrived_anim if result==2 else "Pawn Idle")
	if working and result==2: face_work(w,plan.rect.get_center())
	if sp.animation!=desired or not sp.is_playing(): sp.play(desired)
	if result==0:
		w["stuck"]=float(w.get("stuck",0))+delta
		if w.stuck>3:
			n.remove_meta("walk_path")
			if not w.get("resource",{}).is_empty():
				w.failed_resource_cell=grid_cell(w.resource.position)
				w.failed_resource_revision=navigation_revision
				if w.get("manual_target",{})==w.resource: w.erase("manual_target")
				w.resource.reserved=false;w.resource={}
			if not w.get("drop",{}).is_empty(): w.drop.reserved=false;w.drop={}
			release_work_point(w)
			w.gather_retry=0.7
			w.stuck=0.0
	else: w.stuck=0.0
	return result==2

func same_terrain_region(from: Vector2,goal: Vector2) -> bool:
	var a:=nearest_cell(from)
	var b:=nearest_cell(goal)
	return a!=INVALID_CELL and b!=INVALID_CELL and static_components.get(a,-1)==static_components.get(b,-2)

func worker_resource_skipped(w: Dictionary,item: Dictionary) -> bool:
	return int(w.get("failed_resource_revision",-1))==navigation_revision and grid_cell(item.position)==w.get("failed_resource_cell",INVALID_CELL)

func pick_worker_resource(w: Dictionary) -> Dictionary:
	var n: Node2D=w.node
	var pref: String=w.get("preference",worker_preference)
	for item in requested_resources.duplicate():
		if not item.ready or resource_room(item.kind)<=0:
			requested_resources.erase(item)
			continue
		if (item.get("reserved",false) or worker_resource_skipped(w,item)): continue
		if same_terrain_region(n.global_position,item.position):
			item.reserved=true
			return item
	var a:=nearest_cell(n.position)
	if a==INVALID_CELL: return {}
	var candidates:Array=[]
	# Sort cheap distance checks before requesting any paths. The nearest
	# reachable eligible resource wins, as before, with far fewer A* calls.
	var available:=nearby_resources(n.position,1100)
	available.append_array(farm_resources)
	for item in available:
		if not item.ready or item.get("reserved",false) or resource_room(item.kind)<=0 or worker_resource_skipped(w,item): continue
		if item.kind=="stone" and castle_level<2: continue
		if item.kind in ["milk","wool","meat"] and herd_state in ["outbound","returning","gathering"]: continue
		if item.kind in ["milk","wool"] and sheep_nodes.is_empty(): continue
		if item.kind=="meat" and (sheep_nodes.size()<2 or pref!="meat"): continue
		if pref!="auto" and item.kind!=pref: continue
		var distance:float=n.position.distance_squared_to(item.position)
		if distance<=1100.0*1100.0: candidates.append([distance,item])
	candidates.sort_custom(func(x,y):return x[0]<y[0])
	if candidates.is_empty(): return {}
	var cursor:=int(w.get("resource_cursor",0))
	if str(w.get("resource_cursor_pref",""))!=pref or int(w.get("resource_cursor_revision",-1))!=navigation_revision:
		cursor=0
	w.resource_cursor_pref=pref
	w.resource_cursor_revision=navigation_revision
	for i in range(mini(6,candidates.size())):
		var candidate: Array=candidates[(cursor+i)%candidates.size()]
		var item:Dictionary=candidate[1]
		var b:=nearest_cell(item.position)
		if b!=INVALID_CELL and static_components.get(a,-1)==static_components.get(b,-2):
			item.reserved=true
			w.resource_cursor=0
			return item
	w.resource_cursor=(cursor+6)%candidates.size()
	return {}

func storage_destination(_from: Vector2) -> Vector2:
	# Warehouses expand capacity; the castle remains the delivery hub.
	return castle_approach()

func resource_room(k: String) -> int:
	match k:
		"gold": return storage-gold
		"wood": return storage-wood
		"stone": return storage-stone
		"wool": return storage-int(farm_stock.wool)
		_: return storage-food

func deposit_resource(k: String, count: int) -> int:
	var amount:=mini(count,maxi(0,resource_room(k)))
	match k:
		"gold": gold+=amount
		"wood": wood+=amount
		"stone": stone+=amount
		"wool": farm_stock.wool+=amount
		_:
			food+=amount
			farm_stock[k]+=amount
	return amount

func make_resource_drop(k: String, at: Vector2, amount: int) -> void:
	var marker:=Node2D.new()
	marker.position=at+Vector2(24,16)
	if not valid_ground(marker.position):
		var cell:=nearest_cell(at)
		if cell!=INVALID_CELL: marker.position=nav_world(cell)
	objects.add_child(marker)
	var icon:=Sprite2D.new()
	var icon_name: String={"wood":"Wood","gold":"Gold","stone":"Stone","wool":"Wool","milk":"Milk","meat":"Meat","wheat":"Wheat"}.get(k,"Food")
	var ext: String=".svg" if k in ["wool","milk","meat","wheat"] else ".png"
	icon.texture=load("res://assets/spritesheets/ui/icons/"+icon_name+ext)
	icon.scale=Vector2.ONE*0.36
	marker.add_child(icon)
	var label:=make_label(15)
	label.text=k+" ×"+str(amount)
	label.position=Vector2(-24,-28)
	marker.add_child(label)
	drops.append({"kind":k,"position":marker.position,"amount":amount,"node":marker,"reserved":false,"label":label})

func add_farm_sources() -> void:
	for k in ["wheat","milk","wool","meat"]:
		var item: Dictionary={"node":null,"kind":k,"position":FARM_POS+Vector2(90+resources.size()%3*32,90),"ready":true,"regrow":0.0,"farm":true}
		resources.append(item)
		if resource_index_ready: index_resource(item)

func walk_npc(n: Node2D, goal: Vector2, speed: float, delta: float) -> bool:
	var before:=n.global_position
	var sprite: AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	var result:=travel_node(n,goal,speed,delta)
	var v:=n.global_position-before
	if absf(v.x)>0.01: sprite.flip_h=v.x<0
	sprite.play("walk" if result==1 else "idle",1.65 if speed>120 else 1.0)
	return result==2

func royal_enter(n: Node2D, delta: float, is_hero: bool=false) -> bool:
	if not n.visible: return true
	var sprite:AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	var anim:="run" if is_hero else "walk"
	if not n.get_meta("at_castle_gate",false):
		var before:=n.global_position
		var arrived:=travel_node(n,castle_approach(),155.0,delta)
		if absf(n.global_position.x-before.x)>0.01: sprite.flip_h=n.global_position.x<before.x
		sprite.play(anim if arrived==1 else "idle")
		if arrived!=2 or n.global_position.distance_to(castle_approach())>=2.0: return false
		n.set_meta("at_castle_gate",true)
		clear_walk(n)
	if not castle_threshold_step(n,castle_door(),delta,115.0,sprite,anim): return false
	n.hide()
	if is_hero:
		hero.activity=false;hero.collision_layer=0;hero.collision_mask=0
	return true

func move_civilians(delta: float) -> void:
	if royals_entering:
		if royal_enter(king,delta) and royal_enter(princess,delta) and royal_enter(hero,delta,true):
			royals_entering=false;strategic_ready=true
			notice("Chief of the Guard: open Troops to assign your soldiers.")
	move_workers(delta)
	update_herd(delta)
	for entry in villagers:
		var n: Node2D=entry.node
		if phase==Phase.WAVE:
			if n==shepherd and herd_state=="returning": continue
			if entry.sheltered: continue
			if walk_npc(n,entry.home,145,delta): n.hide();entry.sheltered=true
			continue
		if entry.sheltered:
			entry.sheltered=false;n.show();entry.goal=entry.home;entry.wait=0.0
			entry.home_transfer=false
			entry.erase("roam_target")
		if n==shepherd and herd_state in ["gathering","outbound","grazing","returning"]: continue
		roam_civilian(entry,delta)

func choose_pasture() -> Vector2:
	var farm:=FARM_POS+Vector2(0,100)
	var assignments:=0
	for i in range(160):
		var point:=farm+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(230,640)
		if not valid_ground(point) or elevation_type(point)>=10 or point.distance_to(CASTLE_POS)<235: continue
		var open:=true
		for b in buildings:
			if b.global_position.distance_to(point)<155: open=false;break
		if not open: continue
		for offset in [Vector2(-48,0),Vector2(48,0),Vector2(0,-48),Vector2(0,48)]:
			if not valid_ground(point+offset) or not step_allowed(point,point+offset): open=false;break
		if not open: continue
		if not same_terrain_region(farm,point): continue
		assignments+=1
		if assignments>8: return Vector2.ZERO
		var path:=route_between(farm,point)
		if path.is_empty(): continue
		var length:=0.0
		for j in range(1,path.size()): length+=path[j-1].distance_to(path[j])
		if length<=1200.0: return point
	return Vector2.ZERO

func ensure_shepherd() -> void:
	if is_instance_valid(shepherd):
		for v in villagers:
			if v.node==shepherd: return
	shepherd=null
	for v in villagers:
		if v.kind!="VillagerChild":
			shepherd=v.node
			shepherd.set_meta("occupation","Shepherd")
			var tag:=shepherd.get_node_or_null("ShepherdLabel")
			if tag==null:
				tag=make_label(13,Color("fff1be"))
				tag.name="ShepherdLabel"
				tag.position=Vector2(-31,-60)
				tag.add_theme_color_override("font_outline_color",Color("222629"))
				tag.add_theme_constant_override("outline_size",4)
				tag.text="Shepherd"
				shepherd.add_child(tag)
			break

func update_herd(delta: float) -> void:
	ensure_shepherd()
	if is_instance_valid(shepherd):
		shepherd.get_node("ShepherdLabel").visible=herd_state!="farm"
	if sheep_nodes.is_empty(): return
	var farm:=FARM_POS+Vector2(0,100)
	if phase==Phase.WAVE or not is_instance_valid(shepherd):
		if herd_state!="farm": herd_state="returning"
	elif herd_state=="farm":
		herd_clock-=delta
		if herd_clock<=0:
			pasture=choose_pasture()
			if pasture!=Vector2.ZERO:
				herd_state="gathering";herd_clock=HERD_GRAZE_SECONDS
			else: herd_clock=10.0
	elif herd_state=="gathering":
		if walk_npc(shepherd,farm,48,delta): herd_state="outbound"
	elif herd_state=="grazing":
		herd_clock-=delta
		if herd_clock<=0: herd_bonus=true;herd_state="returning"
	var target:=pasture if herd_state in ["outbound","grazing"] else farm
	if herd_state=="outbound" or herd_state=="returning":
		var shepherd_arrived:=true
		if is_instance_valid(shepherd):
			shepherd_arrived=walk_npc(shepherd,target,44,delta)
		var flock_arrived:=true
		for i in sheep_nodes.size():
			var sheep: Node2D=sheep_nodes[i]
			var goal:=target+Vector2((i%3-1)*34,30+int(i/3)*28)
			if not valid_ground(goal) or elevation_type(goal)!=elevation_type(target): goal=target
			if not valid_ground(goal): 
				var cell:=nearest_cell(target)
				if cell!=INVALID_CELL: goal=nav_world(cell)
			sheep.call("set_herd_goal",goal)
			if sheep.global_position.distance_to(goal)>48: flock_arrived=false
		if flock_arrived and shepherd_arrived:
			for sheep in sheep_nodes: sheep.call("release_herd",sheep.global_position)
			if herd_state=="outbound": herd_state="grazing";herd_clock=HERD_GRAZE_SECONDS
			else: herd_state="farm";herd_clock=HERD_REST_SECONDS
	elif herd_state=="grazing" and is_instance_valid(shepherd):
		walk_npc(shepherd,pasture+Vector2(0,-15),35,delta)

func spawn_actor(scene: PackedScene, at: Vector2) -> Actor:
	var actor := scene.instantiate() as Actor
	actor.terrain_step=step_allowed
	actor.position = at
	objects.add_child(actor)
	actor.defeated.connect(on_defeat)
	actor.strike.connect(on_strike)
	actor.attack_started.connect(func(a):play_world_sound("bow" if a.ranged else "sword",a.position,-13))
	actor.footstep.connect(func(a):play_world_sound("step",a.position,-24))
	return actor

func spawn_enemy(scene: PackedScene, at: Vector2, active: bool=true) -> Actor:
	var actor := spawn_actor(scene,at)
	actor.activity = active
	enemies.append(actor)
	return actor

func _physics_process(delta: float) -> void:
	if phase == Phase.MENU or phase == Phase.VICTORY or phase == Phase.FAILED:
		return
	if cinematic or dialogue.visible or guide_overlay.visible or mission_overlay.visible or phase == Phase.TALK or phase == Phase.KING_TALK:
		return
	hero.update_timers(delta)
	for e in enemies.duplicate():
		if is_instance_valid(e): e.update_timers(delta)
	for t in troops.duplicate():
		if is_instance_valid(t): t.update_timers(delta)
	if hero.alive and not overview and not meeting_active:
		hero.blocking = Input.is_action_pressed("block")
		var dir:=Input.get_vector("move_left","move_right","move_up","move_down")
		if dir!=Vector2.ZERO and not step_allowed(hero.position,hero.position+dir*hero.speed*delta*1.5): dir=Vector2.ZERO
		hero.drive(dir)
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
			prepare_escort_route()
			reputation += 10
			notice("Princess rescued! Follow her to the kingdom.")
			show_dialogue([["Princess Elara","Thank you! Follow me to our kingdom.","princess",3]])
	elif phase == Phase.ESCORT:
		advance_princess_escort(delta)
		if escort_arrived and (meeting_active or hero.global_position.distance_to(king.global_position)<145):
			# Let the Commander walk to the opposite side of the princess before dialogue.
			meeting_active=true
			var hero_before:=hero.global_position
			var arrived:=travel_node(hero,meeting_hero_goal,110,delta)
			if arrived==1:
				hero.sprite.flip_h=hero.global_position.x<hero_before.x
				hero.play_anim("run")
				update_camera(delta)
				return
			if arrived==0 and hero.global_position.distance_to(king.global_position)<50:
				meeting_active=false
				notice("Stand a little away from the King.")
				return
			meeting_active=false
			# Keep a triangular meeting arrangement, facing the speaker.
			princess_sprite.flip_h=princess.global_position.x>king.global_position.x
			king.get_node("AnimatedSprite2D").flip_h=true
			hero.sprite.flip_h=hero.global_position.x>king.global_position.x
			princess_sprite.play("idle")
			phase = Phase.KING_TALK
			hero.drive(Vector2.ZERO)
			show_dialogue([
				["King Aldren","You saved my daughter. The kingdom owes you a great debt.","king"],
				["King Aldren","The goblins threaten our village. You are now Chief of the Guard.","king",2],
				["Commander","I will prepare our defences.","player",4]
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
	hud_refresh_clock-=delta
	if hud_refresh_clock<=0:
		hud_refresh_clock=0.1
		update_hud()

func enemy_ai(e: Actor) -> void:
	if e.get_meta("faction","")=="dragon":
		flying_enemy_ai(e);return
	if e.get_meta("airborne",false):
		flying_enemy_ai(e);return
	if e.has_meta("enemy_base_id"):
		enemy_base_guard_ai(e);return
	if e.get_meta("outpost_guard",false):
		if not is_instance_valid(outpost): return
		var target: Actor=null
		for t in troops:
			if is_instance_valid(t) and t.alive and t.position.distance_to(outpost.position)<320 and (target==null or t.position.distance_to(e.position)<target.position.distance_to(e.position)): target=t
		if target!=null:
			if e.position.distance_to(target.position)<=e.reach:
				e.drive(Vector2.ZERO);e.attack(target)
			else: navigate(e,target.position,e.reach*0.85)
		else: navigate(e,e.home,15)
		return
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
		navigate(e,RESCUE_POS,45)

func travel_troop_assignment(t: Actor, goal: Vector2) -> bool:
	if t.attack_left>0 or t.hurt_left>0 or t.knockback_left>0: return false
	var before:=t.global_position
	var delta:=get_physics_process_delta_time()
	var result:=travel_node(t,goal,t.speed*TROOP_TRAVEL_MULTIPLIER,delta)
	if result==0:
		var retry:=float(t.get_meta("assignment_retry",0.0))+delta
		t.set_meta("assignment_retry",retry)
		if retry>1.5:
			clear_walk(t)
			t.set_meta("assignment_retry",0.0)
	else: t.set_meta("assignment_retry",0.0)
	if absf(t.global_position.x-before.x)>0.01: t.sprite.flip_h=t.global_position.x<before.x
	t.play_anim("run" if result==1 else "idle")
	t.sprite.speed_scale=1.25 if result==1 else 1.0
	t.velocity=Vector2.ZERO
	if result==2 and t.global_position.distance_to(goal)>=3 and local_walk_clear(t.global_position,goal):
		t.global_position=t.global_position.move_toward(goal,t.speed*TROOP_TRAVEL_MULTIPLIER*delta)
		return false
	return result==2 and t.global_position.distance_to(goal)<3

func tower_capacity(tower: Node2D) -> int:
	if tower.get_meta("dragon_disabled",false): return 0
	return maxi(1,int(tower.get_meta("level",1)))

func tower_occupants(tower: Node2D) -> int:
	var total:=0
	for t in troops:
		if is_instance_valid(t) and t.alive and t.has_meta("tower") and t.get_meta("tower")==tower: total+=1
	return total


func troop_ai(t: Actor) -> void:
	var state: String=t.get_meta("assignment","camp")
	t.set_meta("slow_patrol",false)
	if state in ["climb","descend"]: return
	var role: String=t.get_meta("role","warrior")
	if phase==Phase.WAVE and state=="patrol" and t.morale<20.0:
		t.set_meta("assignment","return")
		t.order=t.home
		notice(t.unit_name+" retreated to camp.")
		return
	if state=="return":
		if travel_troop_assignment(t,t.home):
			t.set_meta("assignment","camp")
			t.order=t.home
			t.patrol_origin=patrol_point(t.home)
			t.set_meta("patrol_destination",t.patrol_origin)
			t.set_meta("patrol_wait",1.4)
			refresh_cards()
			notice(t.unit_name+" is back at camp.")
		return
	if state=="deploy":
		if travel_troop_assignment(t,t.order):
			if t.has_meta("tower") and is_instance_valid(t.get_meta("tower")) and not t.get_meta("tower").get_meta("dragon_disabled",false):
				climb_tower(t,t.get_meta("tower"))
			else:
				if t.has_meta("tower"): t.remove_meta("tower")
				t.set_meta("assignment","patrol")
				t.patrol_origin=patrol_point(t.order)
				t.set_meta("patrol_destination",t.patrol_origin)
				t.set_meta("patrol_wait",1.5)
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
		var tower:Node2D=t.get_meta("tower")
		if is_instance_valid(tower) and tower.get_meta("dragon_disabled",false):
			descend_tower(t)
			return
		var victim:=nearest_troop_enemy(t,t.reach+55)
		if victim!=null: t.attack(victim)
		return
	else:
		var target:=nearest_troop_enemy(t,270 if t.ranged else 165)
		if target!=null and target.position.distance_to(t.order)<350:
			var reach_bonus:=30.0 if t.ranged and elevation_type(t.position)>0 and elevation_type(t.position)<10 else 0.0
			if target.position.distance_to(t.position)<=t.reach+reach_bonus:
				t.drive(Vector2.ZERO)
				t.attack(target)
			else: navigate(t,target.position,t.reach*0.85)
			return
	if state in ["patrol","tower"]:
		var base:=nearby_enemy_base(t.global_position,185)
		if not base.is_empty():
			if t.global_position.distance_to(Vector2(base.node.position))<=t.reach+45:
				t.drive(Vector2.ZERO)
				t.attack(base.node)
			else: navigate(t,base.node.position,t.reach+32)
			return
	# Walk, pause, then walk again. Combat/deploy/recall remain responsive.
	t.set_meta("slow_patrol",true)
	var wait: float=t.get_meta("patrol_wait",0.0)
	if wait>0:
		t.set_meta("patrol_wait",maxf(0.0,wait-get_physics_process_delta_time()))
		t.drive(Vector2.ZERO)
		return
	var destination: Vector2=t.get_meta("patrol_destination",t.patrol_origin)
	var before:=t.global_position
	if not valid_ground(before):
		var escape:Vector2=t.get_meta("patrol_escape",Vector2.INF)
		if escape==Vector2.INF or not valid_ground(escape):
			var cell:=nearest_cell(before)
			if cell==INVALID_CELL:
				t.set_meta("patrol_wait",0.8)
				t.drive(Vector2.ZERO)
				return
			escape=nav_world(cell)
			t.set_meta("patrol_escape",escape)
		if step_allowed(before,escape): t.go_to(escape,2)
		else: t.drive(Vector2.ZERO)
		return
	if t.has_meta("patrol_escape"): t.remove_meta("patrol_escape")
	var step:=before.move_toward(destination,t.speed*0.46*get_physics_process_delta_time())
	if before.distance_to(destination)<10 or not local_walk_clear(before,step):
		t.set_meta("patrol_wait",rng.randf_range(1.3,2.8))
		t.set_meta("patrol_destination",local_roam_target(before,t.order,102.0,28.0,65.0))
		t.drive(Vector2.ZERO)
		return
	t.go_to(destination,7)
	if t.global_position.distance_squared_to(before)>0.001:
		nav_local_walk_steps+=1
		t.set_meta("patrol_stuck",0.0)
	else:
		var stuck:=float(t.get_meta("patrol_stuck",0.0))+get_physics_process_delta_time()
		t.set_meta("patrol_stuck",stuck)
		if stuck>=0.3:
			t.set_meta("patrol_wait",rng.randf_range(0.7,1.4))
			t.set_meta("patrol_destination",local_roam_target(before,t.order,102.0,28.0,65.0))
			t.set_meta("patrol_stuck",0.0)

func climb_tower(t: Actor,tower: Node2D) -> void:
	t.set_meta("assignment","climb")
	t.drive(Vector2.ZERO)
	t.set_meta("tower_exit",t.position)
	t.collision_mask=0
	t.collision_layer=0
	t.z_index=4
	var tw:=create_tween()
	var slot:=0
	for other in troops:
		if other==t: break
		if is_instance_valid(other) and other.alive and other.has_meta("tower") and other.get_meta("tower")==tower: slot+=1
	var offset:=Vector2((slot%3-1)*22 if tower_capacity(tower)>1 else 0,-11*(slot/3))
	tw.tween_property(t,"position",tower.position+Vector2(0,TOWER_PLATFORM_Y)+offset,0.45)
	await tw.finished
	if is_instance_valid(t) and t.alive:
		t.set_meta("assignment","tower")
		t.play_anim("idle")
		notice(t.unit_name+" is on the tower.")

func descend_tower(t: Actor) -> void:
	t.set_meta("assignment","descend")
	var tw:=create_tween()
	tw.tween_property(t,"position",t.get_meta("tower_exit"),0.5)
	await tw.finished
	if not is_instance_valid(t) or not t.alive: return
	t.z_index=0
	t.collision_mask=1
	t.collision_layer=2
	t.set_meta("assignment","return")
	t.order=t.home
	if t.has_meta("tower"): t.remove_meta("tower")


func patrol_point(center: Vector2) -> Vector2:
	for i in range(12):
		var point:=center+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(30,78)
		if valid_ground(point): return point
	return center

func rebuild_navigation() -> void:
	# Static land/elevation never changes in Chapter I. Initialize the base
	# once, then reconcile only changed dynamic obstacle footprints.
	if not nav_initialized:
		nav.region=Rect2i(-77,-155,318,200)
		nav.cell_size=Vector2(32,32)
		nav.offset=Vector2(16,16)
		nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		nav.update()
		for y in range(nav.region.position.y,nav.region.end.y):
			for x in range(nav.region.position.x,nav.region.end.x):
				var c:=Vector2i(x,y)
				var point:=nav_world(c)
				if is_land(point) and elevation_type(point)>=0:
					nav_base_walkable[c]=true
				else: nav.set_point_solid(c)
		nav_initialized=true
		nav_full_initializations+=1
	var desired: Dictionary={}
	for b in buildings:
		if is_instance_valid(b): desired[b.get_instance_id()]=building_nav_rect(b)
	if is_instance_valid(castle): desired[castle.get_instance_id()]=building_nav_rect(castle)
	for item in resources:
		if item.kind in ["wood","gold","stone"] and item.ready and is_instance_valid(item.node):
			desired[item.node.get_instance_id()]=resource_nav_rect(item)
	var updates: Dictionary={}
	for key in nav_footprints:
		if not desired.has(key): updates[key]=null
	for key in desired:
		if nav_footprints.get(key)!=desired[key]: updates[key]=desired[key]
	apply_nav_updates(updates)
	if not nav_graph_initialized: rebuild_elevation_graph()
	if not resource_index_ready: rebuild_resource_index()

func footprint_cells(rect: Rect2) -> Rect2i:
	var a:=grid_cell(rect.position)
	var b:=grid_cell(rect.end)
	return Rect2i(a,b-a+Vector2i.ONE).intersection(nav.region)

func building_nav_rect(n: Node2D) -> Rect2i:
	if n==castle: return footprint_cells(Rect2(CASTLE_POS-Vector2(140,65),Vector2(280,95)))
	if n.get_meta("kind","")=="fire_stand": return footprint_cells(Rect2(n.position-Vector2(18,18),Vector2(36,34)))
	return footprint_cells(Rect2(n.position-Vector2(48,45),Vector2(96,72)))

func resource_nav_rect(item: Dictionary) -> Rect2i:
	var rect:=Rect2(item.position-Vector2(26,28),Vector2(52,49))
	if is_instance_valid(item.node): rect=rect.merge(collision_rect(item.node).grow(WORKER_CONTACT_GAP))
	return footprint_cells(rect)

func add_footprint_counts(rect: Rect2i, amount: int, touched: Dictionary) -> void:
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var c:=Vector2i(x,y)
			var count:=int(nav_block_counts.get(c,0))+amount
			if count<=0: nav_block_counts.erase(c)
			else: nav_block_counts[c]=count
			touched[c]=true

func apply_nav_updates(updates: Dictionary) -> void:
	if updates.is_empty(): return
	var touched: Dictionary={}
	for key in updates:
		var next: Variant=updates[key]
		if nav_footprints.get(key)==next: continue
		if nav_footprints.has(key):
			add_footprint_counts(nav_footprints[key],-1,touched)
			nav_footprints.erase(key)
		if next is Rect2i:
			nav_footprints[key]=next
			add_footprint_counts(next,1,touched)
	if touched.is_empty(): return
	placement_revision+=1
	var changed: Dictionary={}
	for c in touched:
		var solid:=not nav_base_walkable.has(c) or nav_block_counts.has(c)
		if nav.is_point_solid(c)!=solid:
			nav.set_point_solid(c,solid)
			changed[c]=true
	if changed.is_empty(): return
	nav_cells_changed+=changed.size()
	navigation_revision+=1
	# Cached paths are lazily checked against new obstacle cells.
	if nav_graph_initialized:
		update_graph_local(changed)

func update_building_navigation(n: Node2D, active: bool=true) -> void:
	var updates: Dictionary={}
	updates[n.get_instance_id()]=building_nav_rect(n) if active else null
	apply_nav_updates(updates)

func update_resource_navigation(item: Dictionary) -> void:
	if item.kind not in ["wood","gold","stone"] or not is_instance_valid(item.node): return
	var updates: Dictionary={}
	updates[item.node.get_instance_id()]=resource_nav_rect(item) if item.ready else null
	apply_nav_updates(updates)

func update_graph_local(changed: Dictionary) -> void:
	# A disabled point handles straight neighbors. Only diagonals within one
	# cell of a change need connection edits to preserve no-corner-cutting.
	var affected: Dictionary={}
	for c in changed:
		if nav_base_walkable.has(c): elevation_graph.set_point_disabled(nav_id(c),nav.is_point_solid(c))
		for y in range(-1,2):
			for x in range(-1,2):
				var n:Vector2i=c+Vector2i(x,y)
				if nav_base_walkable.has(n): affected[n]=true
	for c in affected: sync_graph_diagonals(c)

func sync_graph_diagonals(c: Vector2i) -> void:
	var id:=nav_id(c)
	for n in nav_static_edges.get(c,[]):
		var d:Vector2i=n-c
		if d.x==0 or d.y==0: continue
		var to:=nav_id(n)
		var permitted:=not nav.is_point_solid(c+Vector2i(d.x,0)) and not nav.is_point_solid(c+Vector2i(0,d.y))
		var connected:=elevation_graph.are_points_connected(id,to,false)
		if permitted and not connected: elevation_graph.connect_points(id,to,false)
		elif not permitted and connected: elevation_graph.disconnect_points(id,to,false)

func resource_bucket(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x/RESOURCE_BUCKET_SIZE),floori(point.y/RESOURCE_BUCKET_SIZE))

func index_resource(item: Dictionary) -> void:
	if item.get("farm",false):
		farm_resources.append(item)
		return
	var key:=resource_bucket(item.position)
	if not resource_buckets.has(key): resource_buckets[key]=[]
	resource_buckets[key].append(item)

func rebuild_resource_index() -> void:
	resource_buckets.clear()
	farm_resources.clear()
	for item in resources: index_resource(item)
	resource_index_ready=true

func nearby_resources(point: Vector2, radius: float) -> Array:
	if not resource_index_ready: return resources
	var result:Array=[]
	var low:=resource_bucket(point-Vector2.ONE*radius)
	var high:=resource_bucket(point+Vector2.ONE*radius)
	for y in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var key:=Vector2i(x,y)
			if resource_buckets.has(key): result.append_array(resource_buckets[key])
	return result

func read_elevation() -> void:
	elevation_layers.assign([map_layout.get_node("Elevation"),map_layout.get_node("Elevation2")])
	elevation_cells.clear()
	for i in elevation_layers.size():
		var layer:=elevation_layers[i]
		for cell in layer.get_used_cells():
			var tile:=layer.get_cell_atlas_coords(cell)
			var key:=Vector2i(floori(layer.to_global(layer.map_to_local(cell)).x/16),floori(layer.to_global(layer.map_to_local(cell)).y/16))
			if tile.x>=20:
				elevation_cells[key]=-(i+1) if tile.y>=16 else i+1
			elif tile.y>=16 and tile.x<16:
				elevation_cells[key]=10+i+1

func elevation_type(p: Vector2) -> int:
	return int(elevation_cells.get(Vector2i(floori(p.x/16),floori(p.y/16)),0))

func elevation_link(a: int,b: int) -> bool:
	if a<0 or b<0: return false
	if a==b: return true
	if a>=10 and b>=10: return a==b
	if a>=10: return b==a-10 or b==a-11
	if b>=10: return a==b-10 or a==b-11
	return false

func step_allowed(from: Vector2,to: Vector2) -> bool:
	if not is_land(from) or not is_land(to): return false
	if floori(from.x/16)==floori(to.x/16) and floori(from.y/16)==floori(to.y/16):
		return elevation_type(from)>=0
	var segments:=maxi(1,ceili(from.distance_to(to)/4.0))
	var previous:=from
	for i in range(1,segments+1):
		var point:=from.lerp(to,float(i)/segments)
		var a:=elevation_type(previous)
		var b:=elevation_type(point)
		if not is_land(point) or not elevation_link(a,b): return false
		# At a raster corner, both cardinal neighbors must permit the change.
		if floori(previous.x/16)!=floori(point.x/16) and floori(previous.y/16)!=floori(point.y/16):
			var xside:=Vector2(point.x,previous.y)
			var yside:=Vector2(previous.x,point.y)
			if not is_land(xside) or not is_land(yside): return false
			if not elevation_link(a,elevation_type(xside)) or not elevation_link(elevation_type(xside),b): return false
			if not elevation_link(a,elevation_type(yside)) or not elevation_link(elevation_type(yside),b): return false
		previous=point
	return true

func sheep_step_allowed(from: Vector2,to: Vector2) -> bool:
	return step_allowed(from,to) and valid_ground(to)

func safe_sheep_spawn(point: Vector2) -> bool:
	if not valid_ground(point) or elevation_type(point) < 0:
		return false
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var foot: Vector2 = point + direction * 12.0
		if not sheep_step_allowed(point, foot):
			return false
	return true

func configure_sheep(sheep: Node2D) -> void:
	sheep.set("terrain_step", sheep_step_allowed)
	sheep.set("route_finder",route_between)
	sheep.set("navigation_version",func():return navigation_revision)
	var current := sheep.global_position
	if not safe_sheep_spawn(current):
		# Some original farm spawn points sit directly on painted cliff tiles.
		# Choose the closest stable standing point without changing the map.
		var center := Vector2(floori(current.x/16.0),floori(current.y/16.0))*16.0 + Vector2(8,8)
		var nearest := current
		var best := INF
		for y in range(-12,13):
			for x in range(-12,13):
				var candidate := center + Vector2(x,y)*16.0
				var distance := current.distance_squared_to(candidate)
				if distance < best and safe_sheep_spawn(candidate):
					best = distance
					nearest = candidate
		sheep.global_position = nearest
	sheep.set("home", sheep.global_position)
	sheep.call("rest")

func nav_id(c: Vector2i) -> int:
	return (c.y-nav.region.position.y)*nav.region.size.x+c.x-nav.region.position.x

func nav_world(c: Vector2i) -> Vector2:
	return Vector2(c)*32.0+Vector2(16,16)

func rebuild_elevation_graph() -> void:
	if nav_graph_initialized:
		# Compatibility for the rare explicit invalidation (e.g. external tools
		# or tests altering nav solids). Reuse cached terrain edge eligibility.
		for c in nav_base_walkable:
			elevation_graph.set_point_disabled(nav_id(c),nav.is_point_solid(c))
			sync_graph_diagonals(c)
		elevation_graph_dirty=false
		terrain_path_cache.clear()
		terrain_path_order.clear()
		return
	elevation_graph.clear()
	elevation_graph.reserve_space(nav_base_walkable.size())
	for c in nav_base_walkable:
		elevation_graph.add_point(nav_id(c),nav_world(c))
		elevation_graph.set_point_disabled(nav_id(c),nav.is_point_solid(c))
	for c in nav_base_walkable:
		var id:=nav_id(c)
		var entries:Array[Vector2i]=[]
		for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
			var n:Vector2i=c+d
			if not nav_base_walkable.has(n): continue
			if d.x!=0 and d.y!=0 and (not nav_base_walkable.has(c+Vector2i(d.x,0)) or not nav_base_walkable.has(c+Vector2i(0,d.y))): continue
			if not step_allowed(nav_world(c),nav_world(n)): continue
			entries.append(n)
			if d.x!=0 and d.y!=0 and (nav.is_point_solid(c+Vector2i(d.x,0)) or nav.is_point_solid(c+Vector2i(0,d.y))): continue
			elevation_graph.connect_points(id,nav_id(n),false)
		nav_static_edges[c]=entries
	# Determine immutable terrain regions once. Dynamic blockers can split a
	# region, but routes between separate original islands are always impossible.
	var component:=0
	for origin in nav_base_walkable:
		if static_components.has(origin): continue
		component+=1
		var queue: Array[Vector2i]=[origin]
		static_components[origin]=component
		var i:=0
		while i<queue.size():
			var c: Vector2i=queue[i]
			i+=1
			for adjacent in nav_static_edges.get(c,[]):
				if static_components.has(adjacent): continue
				static_components[adjacent]=component
				queue.append(adjacent)
	nav_graph_initialized=true
	nav_graph_builds+=1
	elevation_graph_dirty=false
	terrain_path_cache.clear()
	terrain_path_order.clear()

func is_cached_edge_open(a: Vector2i,b: Vector2i) -> bool:
	if a==b: return nav.region.has_point(a) and not nav.is_point_solid(a)
	if not nav.region.has_point(a) or not nav.region.has_point(b): return false
	if nav.is_point_solid(a) or nav.is_point_solid(b): return false
	if not nav_static_edges.get(a,[]).has(b): return false
	var d:=b-a
	return d.x==0 or d.y==0 or (not nav.is_point_solid(a+Vector2i(d.x,0)) and not nav.is_point_solid(a+Vector2i(0,d.y)))

func retained_path_valid(path: PackedVector2Array) -> bool:
	# Preserve unaffected routes after someone builds on the other side of town.
	if path.is_empty(): return false
	for i in path.size():
		var c:=grid_cell(path[i])
		if not nav.region.has_point(c) or nav.is_point_solid(c): return false
		if i>0 and not is_cached_edge_open(grid_cell(path[i-1]),c): return false
	return true

func terrain_path(a: Vector2i,b: Vector2i) -> PackedVector2Array:
	if not nav.region.has_point(a) or not nav.region.has_point(b): return PackedVector2Array()
	if nav.is_point_solid(a) or nav.is_point_solid(b): return PackedVector2Array()
	if elevation_graph_dirty: rebuild_elevation_graph()
	if static_components.get(a,-1)!=static_components.get(b,-2): return PackedVector2Array()
	var key:=Vector2i(nav_id(a),nav_id(b))
	if terrain_path_cache.has(key):
		var rec: Dictionary=terrain_path_cache[key]
		var saved: PackedVector2Array=rec.path
		if rec.revision==navigation_revision: return saved
		if not saved.is_empty() and retained_path_valid(saved):
			rec.revision=navigation_revision
			return saved
	nav_astar_searches+=1
	var path:=nav.get_point_path(a,b)
	if not path.is_empty() and not retained_path_valid(path):
		nav_astar_searches+=1
		path=elevation_graph.get_point_path(nav_id(a),nav_id(b))
	if not terrain_path_cache.has(key):
		if terrain_path_order.size()>=PATH_CACHE_LIMIT:
			terrain_path_cache.erase(terrain_path_order.pop_front())
		terrain_path_order.append(key)
	terrain_path_cache[key]={"revision":navigation_revision,"path":path}
	return path

func mark_blocked(rect: Rect2) -> void:
	var a:=grid_cell(rect.position)
	var b:=grid_cell(rect.end)
	for y in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var c:=Vector2i(x,y)
			if nav.region.has_point(c): nav.set_point_solid(c)


func grid_cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x/32.0),floori(point.y/32.0))

func valid_ground(point: Vector2) -> bool:
	var id:=grid_cell(point)
	return is_land(point) and elevation_type(point)>=0 and nav.region.has_point(id) and not nav.is_point_solid(id)

func nearest_cell(point: Vector2) -> Vector2i:
	var origin:=grid_cell(point)
	var best:=INVALID_CELL
	var distance:=INF
	# A snapped waypoint must be on the same walkable terrain as the feet.
	for r in range(0,7):
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				if r>0 and maxi(absi(x),absi(y))!=r: continue
				var c:=origin+Vector2i(x,y)
				if not nav.region.has_point(c) or nav.is_point_solid(c): continue
				var at:=nav_world(c)
				var d:=point.distance_squared_to(at)
				if d<distance and step_allowed(point,at):
					best=c
					distance=d
		if best!=INVALID_CELL: return best
	return INVALID_CELL

func route_between(from: Vector2,goal: Vector2) -> PackedVector2Array:
	nav_route_requests+=1
	var a:=nearest_cell(from)
	var b:=nearest_cell(goal)
	if a==INVALID_CELL or b==INVALID_CELL: return PackedVector2Array()
	var path:=terrain_path(a,b)
	if path.is_empty(): return path
	# Do not append a blocked goal, such as the center of a tree/building.
	if valid_ground(goal) and step_allowed(path[-1],goal): path.append(goal)
	return path

func travel_node(n: Node2D,goal: Vector2,speed: float,delta: float) -> int:
	# 0 = unreachable/replan, 1 = moving, 2 = at the nearest legal destination.
	var old: Vector2=n.get_meta("walk_goal",Vector2.INF)
	var new_target:=old.distance_to(goal)>16 or int(n.get_meta("walk_revision",-1))!=navigation_revision
	var retry:=maxf(0.0,float(n.get_meta("walk_retry",0.0))-delta)
	if new_target: retry=0.0
	n.set_meta("walk_retry",retry)
	if not new_target and retry>0: return 0
	if old.distance_to(goal)<=16 and int(n.get_meta("walk_revision",-1))!=navigation_revision:
		var saved:PackedVector2Array=n.get_meta("walk_path",PackedVector2Array())
		if retained_path_valid(saved) or (saved.is_empty() and n.has_meta("walk_arrived") and valid_ground(n.global_position)):
			n.set_meta("walk_revision",navigation_revision)
	if n.has_meta("walk_arrived") and n.global_position.distance_to(Vector2(n.get_meta("walk_endpoint",n.global_position)))>3:
		clear_walk(n)
		old=Vector2.INF
	if old.distance_to(goal)<=16 and int(n.get_meta("walk_revision",-1))==navigation_revision and n.has_meta("walk_arrived") and Vector2(n.get_meta("walk_arrived")).distance_to(goal)<=16: return 2
	if old.distance_to(goal)>16 or int(n.get_meta("walk_revision",-1))!=navigation_revision or not n.has_meta("walk_path"):
		n.remove_meta("walk_arrived")
		n.set_meta("walk_goal",goal)
		n.set_meta("walk_revision",navigation_revision)
		n.set_meta("walk_path",route_between(n.global_position,goal))
	var path: PackedVector2Array=n.get_meta("walk_path")
	if path.is_empty():
		n.set_meta("walk_retry",0.45)
		return 0
	var point:=path[0]
	var distance:=point.distance_to(n.global_position)
	if distance<=0.01:
		n.global_position=point
		path.remove_at(0)
		n.set_meta("walk_path",path)
		if path.is_empty():
			n.set_meta("walk_arrived",goal)
			n.set_meta("walk_endpoint",n.global_position)
			return 2
		point=path[0]
	var v:=point-n.global_position
	var next:=point if v.length()<=speed*delta else n.global_position.move_toward(point,speed*delta)
	if not step_allowed(n.global_position,next) or (valid_ground(n.global_position) and not valid_ground(next)):
		n.remove_meta("walk_path")
		if n.has_meta("walk_arrived"): n.remove_meta("walk_arrived")
		n.set_meta("walk_retry",0.3)
		return 0
	n.global_position=next
	return 1

func navigate(t: Actor, goal: Vector2, stop: float) -> void:
	if t.position.distance_to(goal)<=stop:
		t.drive(Vector2.ZERO)
		return
	var now:=Time.get_ticks_msec()
	var previous:Vector2=t.get_meta("route_goal",Vector2.INF)
	var path:PackedVector2Array=t.get_meta("route",PackedVector2Array())
	var changed:=previous.distance_to(goal)>40
	var rev_changed:=int(t.get_meta("route_revision",-1))!=navigation_revision
	if rev_changed and retained_path_valid(path) and not changed:
		t.set_meta("route_revision",navigation_revision)
		rev_changed=false
	# Close-range combat and movement to the last waypoint can use a direct
	# local segment. No need for a map-wide search.
	if t.position.distance_to(goal)<70 and local_walk_clear(t.position,goal):
		t.go_to(goal,stop)
		return
	if changed or rev_changed or not t.has_meta("route"):
		var a:=nearest_cell(t.position)
		var b:=nearest_cell(goal)
		path=terrain_path(a,b) if a!=INVALID_CELL and b!=INVALID_CELL else PackedVector2Array()
		t.set_meta("route_goal",goal)
		t.set_meta("route_revision",navigation_revision)
		t.set_meta("route_blocked",0.0)
		t.set_meta("route",path)
	while not path.is_empty() and path[0].distance_to(t.position)<3: path.remove_at(0)
	t.set_meta("route",path)
	if path.is_empty():
		t.drive(Vector2.ZERO)
		return
	var before:=t.global_position
	var next:=before.move_toward(path[0],t.speed*get_physics_process_delta_time())
	if step_allowed(before,next) and (not valid_ground(before) or local_walk_clear(before,next)):
		t.go_to(path[0],2)
		if t.global_position.distance_squared_to(before)>0.001:
			t.set_meta("route_blocked",0.0)
			return
	else: t.drive(Vector2.ZERO)
	if t.attack_left>0 or t.hurt_left>0 or t.knockback_left>0: return
	var blocked:=float(t.get_meta("route_blocked",0.0))+get_physics_process_delta_time()
	t.set_meta("route_blocked",blocked)
	if blocked>0.65 and now>=int(t.get_meta("route_recovery_after",0)):
		# A real collision invalidated the route. Permit a single delayed
		# replan for recovery rather than periodic polling.
		t.remove_meta("route")
		t.set_meta("route_recovery_after",now+1200)
		t.set_meta("route_blocked",0.0)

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
		if is_instance_valid(e) and e.alive and not e.get_meta("outpost_guard",false): count += 1
	return count

func on_strike(attacker: Actor, victim: Node2D) -> void:
	if not is_instance_valid(attacker) or not attacker.alive: return
	if attacker.team == "hero" and (not is_instance_valid(victim) or (victim is Actor and not victim.alive)):
		victim = nearest_enemy(attacker.global_position,attacker.reach)
	if not is_instance_valid(victim): return
	var distance := attacker.global_position.distance_to(victim.global_position)
	if victim == castle and phase == Phase.WAVE:
		if distance <= attacker.reach+92:
			castle_hp = maxi(1 if practice_active else 0,castle_hp-attacker.damage)
			if castle_hp == 0: finish(false,"The castle has fallen.")
		return
	if victim.has_meta("enemy_base_id") and attacker.team=="ally":
		var base:=base_by_id(int(victim.get_meta("enemy_base_id")))
		if not base.is_empty() and not base.captured and distance<=attacker.reach+60:
			base.hp=maxi(0,int(base.hp)-attacker.current_strike_damage())
			if base.hp==0: destroy_enemy_base(base,attacker)
		return
	if victim is Actor:
		var target := victim as Actor
		if target.get_meta("airborne",false) and not can_target_enemy(attacker,target): return
		var high_bonus:=30 if attacker.ranged and elevation_type(attacker.position)>0 and elevation_type(attacker.position)<10 else 0
		if target.alive and distance <= attacker.reach+24+high_bonus+(55 if attacker.get_meta("assignment","")=="tower" else 0):
			if attacker.get_meta("role","")=="monk":
				if target.team!="enemy": target.hp=mini(target.max_hp,target.hp+attacker.damage)
				return
			var hit_at:=target.global_position-Vector2(0,22)
			if target is DRAGON_BOSS: hit_at=target.visual_hit_point()
			if attacker.ranged:
				effects.append({"from":attacker.global_position-Vector2(0,25),"to":hit_at,"life":0.18})
			var hit_direction := (target.global_position-attacker.global_position).normalized()
			if hit_direction.is_zero_approx(): hit_direction=Vector2.LEFT if attacker.sprite.flip_h else Vector2.RIGHT
			spawn_impact(hit_at,hit_direction)
			target.take_damage(attacker.current_strike_damage(),hit_direction)
			if not target.alive:
				attacker.experience += 10
				attacker.kills+=1
				attacker.morale=minf(100,attacker.morale+8)
			if attacker.get_meta("role","") in ["axe","siege"]:
				var radius:=85.0 if attacker.get_meta("role","")=="axe" else 110.0
				for other in enemies:
					if is_instance_valid(other) and other!=target and other.alive and can_target_enemy(attacker,other) and other.position.distance_to(target.position)<radius:
						other.take_damage(maxi(1,attacker.damage/2),(other.position-target.position).normalized())

func spawn_impact(at: Vector2, direction: Vector2) -> void:
	play_world_sound("impact",at,-12)
	var burst := IMPACT.new()
	burst.position=at
	burst.direction=direction
	add_child(burst)

func on_defeat(actor: Actor) -> void:
	if actor.team == "hero":
		finish(false,"The Commander has fallen.")
	elif actor.team == "enemy":
		if actor is DRAGON_BOSS:
			gold=mini(storage,gold+150)
			reputation+=25
			task_complete("Volcanic Dragon defeated · major reward")
			notice("The dragon has fallen! Your soldiers defended the kingdom.")
		else:
			gold=mini(storage,gold+5)
			reputation+=1
	elif actor.team == "ally":
		reputation = maxi(0,reputation-2)
		for t in troops:
			if is_instance_valid(t) and t.alive and t.position.distance_to(actor.position)<180: t.morale=maxf(0,t.morale-15)
		if selected == actor: selected = null
		notice(actor.unit_name+" was defeated.")
	refresh_roster()

func update_kingdom(delta: float) -> void:
	update_dragon_burns(delta)
	update_outpost()
	update_enemy_bases(delta)
	update_messenger(delta)
	if practice_active and active_troops()==0:
		var backup:=recruit_actor("archer",castle_approach()+Vector2(64,32))
		assign_troop(backup,castle_approach()+Vector2(100,32))
		notice("Practice reinforcements arrived. Use the troop cards to defend.")
	heal_clock+=delta
	if heal_clock>=3.0:
		heal_clock=0.0
		for t in troops:
			if not is_instance_valid(t) or not t.alive: continue
			if phase==Phase.PREPARE:
				t.morale=minf(100.0,t.morale+5.0)
				if t.get_meta("assignment","")=="camp" and has_building("monastery") and food>0 and t.hp<t.max_hp:
					t.hp=mini(t.max_hp,t.hp+8)
					food-=1
	growth_clock += delta
	if growth_clock>=60.0:
		growth_clock=0.0
		if sheep_nodes.size()>=2 and sheep_nodes.size()<farm_count*6 and food>=25:
			var lamb:=place_scene(SHEEP,FARM_POS+Vector2(rng.randf_range(-65,65),95),0.75)
			sheep_nodes.append(lamb)
			food-=5
		if population()+active_troops()+recruit_queue.size()<houses*20 and food>=35 and reputation>=10:
			civilians+=1
			add_villager("VillagerMan" if civilians%2==0 else "VillagerWoman",NPC_HOUSE+Vector2(0,100)+Vector2(rng.randf_range(-50,50),rng.randf_range(-30,60)),48)
			food-=8
			notice("A new villager has joined the kingdom.")
	gold=clampi(gold,0,storage)
	wood=clampi(wood,0,storage)
	stone=clampi(stone,0,storage)
	food=clampi(food,0,storage)
	regrow_clock+=delta
	if regrow_clock>=0.2:
		var elapsed:=regrow_clock
		regrow_clock=0.0
		for item in resources:
			if not item.ready and item.regrow>=0:
				item.regrow -= elapsed
				if item.regrow <= 0:
					if item.get("farm",false):
						item.ready=true
					elif not occupied(item.position,200.0) and not worker_docks_intersect(resource_nav_rect(item)):
						item.ready = true
						item.remaining=1
						item.node.show()
						if item.has("collision"): item.collision.process_mode = Node.PROCESS_MODE_INHERIT
						update_resource_navigation(item)
					else:
						item.regrow = 5.0
	if not recruit_queue.is_empty() and has_building(TRAINS[recruit_queue[0]][2]):
		recruit_clock -= delta
		if recruit_clock <= 0:
			var choice: String = recruit_queue.pop_front()
			var node := recruit_actor(choice,TRAIN_CAMP+Vector2(rng.randf_range(-55,55),92))
			notice(node.unit_name+" is ready at camp.")
			task_complete(node.unit_name+" trained")
			play_ui_sound("train")
			recruit_clock = 3.0
	update_tutorial()
	if tutorial_step==6 and not practice_started and phase==Phase.PREPARE and not wave_preview and not map_overlay.visible:
		practice_countdown=maxf(0.0,practice_countdown-delta)
		if practice_countdown<=0: start_practice_invasion()
	for d in drops: d.label.text=d.kind+" ×"+str(d.amount)
	if phase == Phase.PREPARE and strategic_ready and tutorial_done and not wave_preview:
		countdown -= delta
		if countdown <= 0: start_wave()
	elif phase == Phase.WAVE and not wave_preview and live_enemies()==0:
		# Let the boss perform its full falling/defeat animation before victory.
		for e in enemies:
			if is_instance_valid(e) and not e.alive and e is DRAGON_BOSS: return
		if practice_active:
			finish_practice()
			return
		gold = mini(storage,gold+40+wave*10)
		wood = mini(storage,wood+20)
		food = mini(storage,food+25)
		reputation += 15
		for t in troops:
			if is_instance_valid(t) and t.alive:
				t.experience += 10
				t.battles_survived+=1
				t.damage += 2
				t.hp = mini(t.max_hp,t.hp+15)
		if wave >= WAVE_FACTIONS.size():
			finish(true,"The village is safe. Your guard held all four factions. The Red Kingdom, a level-five rival fortress, awaits in a future chapter.")
		else:
			phase = Phase.PREPARE
			countdown = 90.0
			task_complete("Invasion defeated · rewards received")
			notice("Wave cleared! Reward received. Survivors gained experience.")

func approach_spawn(desired: Vector2, from: Vector2) -> Vector2:
	# One assignment search; select safe land on the main island, never the sea.
	var origin:=nearest_cell(from)
	if origin==INVALID_CELL: return Vector2.INF
	var base:=grid_cell(desired)
	var candidates:Array=[]
	for radius in range(0,16):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(y))!=radius: continue
				var c:=base+Vector2i(x,y)
				var p:=nav_world(c)
				if valid_ground(p) and static_components.get(c,-1)==static_components.get(origin,-2):
					candidates.append(c)
		if candidates.size()>=6: break
	for c in candidates:
		if not terrain_path(origin,c).is_empty(): return nav_world(c)
	return Vector2.INF

func start_practice_invasion() -> void:
	if practice_started or tutorial_step!=6 or phase!=Phase.PREPARE or wave_preview: return
	practice_started=true
	practice_active=true
	wave_preview=true
	sync_island_visibility()
	wave_camera_locked=true
	active_wave_faction="goblin"
	wave_entry=approach_spawn(ENEMY_APPROACH["goblin"],castle_approach())
	if wave_entry==Vector2.INF:
		wave_entry=approach_spawn(CASTLE_POS+Vector2(-480,120),castle_approach())
	var island:Node2D=actual_islands["goblin"]
	var guards:Array=island_garrisons["goblin"]
	var origin:=island.global_position+Vector2(0,130)
	if not guards.is_empty(): origin=guards[0].actor.global_position
	var raiding:Array[Actor]=[]
	for i in range(5):
		var goblin:=spawn_enemy(GOBLIN,origin+Vector2(32*(i%3),38*(i/3)),false)
		goblin.set_meta("practice",true)
		goblin.max_hp=22
		goblin.hp=22
		goblin.damage=2
		goblin.speed=190.0
		goblin.collision_layer=0
		goblin.collision_mask=0
		raiding.append(goblin)
	var old_limits:=[camera.limit_left,camera.limit_top,camera.limit_right,camera.limit_bottom]
	wave_camera_return=camera_goal
	camera.limit_left=-100000;camera.limit_top=-100000
	camera.limit_right=100000;camera.limit_bottom=100000
	camera.position_smoothing_enabled=false
	notice("Scouts: five goblins are leaving their western island!")
	play_ui_sound("alarm")
	var preview:=create_tween()
	preview.tween_property(camera,"position",origin,1.4)
	preview.parallel().tween_property(camera,"zoom",Vector2.ONE*0.70,1.4)
	await preview.finished
	await get_tree().create_timer(1.8,false).timeout
	# A visible raiding barge traverses the strait; passengers are the same
	# five actors created at their base, not extra mainland spawns.
	var barge:=Node2D.new()
	barge.z_index=4
	add_child(barge)
	# Closest island coast on the eastern side.
	var coast:=island.global_position+Vector2(650,150)
	var terrain:TileMapLayer=island.get_node("Terrain")
	var best:=INF
	for cell in terrain.get_used_cells():
		var p:=terrain.to_global(terrain.map_to_local(cell))
		if terrain.get_cell_source_id(cell+Vector2i.RIGHT)==-1:
			var score:=p.distance_to(wave_entry)
			if score<best: best=score;coast=p
	barge.global_position=coast
	var hull:=Polygon2D.new()
	hull.color=Color("80502d")
	hull.polygon=PackedVector2Array([Vector2(-104,-41),Vector2(61,-41),Vector2(113,0),Vector2(61,41),Vector2(-104,41),Vector2(-123,0)])
	barge.add_child(hull)
	var deck:=Polygon2D.new()
	deck.color=Color("c9985a")
	deck.polygon=PackedVector2Array([Vector2(-90,-27),Vector2(57,-27),Vector2(90,0),Vector2(57,27),Vector2(-90,27)])
	barge.add_child(deck)
	# Move the raid to the embarkation point before sailing.
	var board:=create_tween().set_parallel()
	for i in range(raiding.size()):
		var e:=raiding[i]
		e.play_anim("run")
		board.tween_property(e,"global_position",coast+Vector2(-64+30*i,0),1.2)
	board.tween_property(camera,"position",coast,1.2)
	await board.finished
	for e in raiding: e.play_anim("idle");e.reparent(barge,true)
	var sail:=create_tween().set_parallel()
	sail.tween_property(barge,"global_position",wave_entry,3.5)
	sail.tween_property(camera,"position",wave_entry,3.5)
	await sail.finished
	for i in range(raiding.size()):
		var e:=raiding[i]
		e.reparent(objects,true)
		var spot:=approach_spawn(wave_entry+Vector2(32*(i%2),35*i),castle_approach())
		e.global_position=wave_entry if spot==Vector2.INF else spot
		e.home=e.global_position
		e.collision_layer=2
		e.collision_mask=1
	barge.queue_free()
	var back:=create_tween().set_parallel()
	back.tween_property(camera,"position",wave_camera_return,1.3)
	back.tween_property(camera,"zoom",Vector2.ONE*strategic_zoom,1.3)
	await back.finished
	camera.limit_left=old_limits[0];camera.limit_top=old_limits[1]
	camera.limit_right=old_limits[2];camera.limit_bottom=old_limits[3]
	camera.position_smoothing_enabled=true
	wave_camera_locked=false
	wave_preview=false
	sync_island_visibility()
	phase=Phase.WAVE
	for e in raiding: e.activity=true
	notice("Five goblins landed on the west coast. Defend your castle and patrols!")

func finish_practice() -> void:
	practice_active=false
	tutorial_done=true
	tutorial_step=7
	phase=Phase.PREPARE
	countdown=first_wave_delay
	castle_hp=castle_max
	gold=mini(storage,gold+60)
	wood=mini(storage,wood+60)
	reputation+=10
	for t in troops:
		if is_instance_valid(t) and t.alive:
			t.experience+=5
			t.hp=t.max_hp
	task_complete("Tutorial complete · Kingdom defended")
	notice("Practice complete! You have 10 minutes to prepare for the first real invasion.")

func spawn_faction_enemy(faction: String, point: Vector2, alternate: bool=false, active: bool=true) -> Actor:
	var scene:PackedScene=GOBLIN_ARCHER if faction=="goblin" and alternate else (GOBLIN if faction=="goblin" else (ORC if faction=="orc" else (ELF if faction=="elf" else DRAGON)))
	var e:=spawn_enemy(scene,point,active)
	e.set_meta("faction",faction)
	if faction=="dragon":
		if e is DRAGON_BOSS: e.configure(self)
		e.set_meta("airborne",true)
		e.collision_layer=0
		e.collision_mask=0
		e.terrain_step=Callable()
		e.z_index=6
	return e

func can_target_enemy(t: Actor, e: Actor) -> bool:
	return not e.get_meta("airborne",false) or t.get_meta("role","") in ["archer","siege"]

func nearest_troop_enemy(t: Actor, radius: float) -> Actor:
	var best:Actor=null
	var dist:=radius
	for enemy in enemies:
		if not is_instance_valid(enemy) or not enemy.alive or not enemy.activity or not can_target_enemy(t,enemy): continue
		var d:=enemy.global_position.distance_to(t.global_position)
		if d<dist: best=enemy;dist=d
	return best

func flying_enemy_ai(e: Actor) -> void:
	if e is DRAGON_BOSS:
		e.tick_boss(self,get_physics_process_delta_time())
		return
	var target:Node2D=castle
	var closest:=360.0
	for t in troops:
		if is_instance_valid(t) and t.alive and e.global_position.distance_to(t.global_position)<closest:
			closest=e.global_position.distance_to(t.global_position)
			target=t
	var goal:=target.global_position+(Vector2(0,65) if target==castle else Vector2.ZERO)
	if e.global_position.distance_to(goal)<=e.reach:
		e.velocity=Vector2.ZERO;e.attack(target)
	elif e.attack_left<=0 and e.hurt_left<=0:
		var before:=e.global_position
		e.global_position=before.move_toward(goal,e.speed*get_physics_process_delta_time())
		e.sprite.flip_h=e.global_position.x<before.x
		e.play_anim("run")

func start_wave() -> void:
	if not tutorial_done or phase!=Phase.PREPARE or wave_preview: return
	wave_preview=true
	wave_camera_locked=true
	wave+=1
	active_wave_faction=WAVE_FACTIONS[(wave-1)%WAVE_FACTIONS.size()]
	wave_entry=approach_spawn(ENEMY_APPROACH[active_wave_faction],castle_approach())
	if wave_entry==Vector2.INF:
		wave_entry=approach_spawn(CASTLE_POS+Vector2(-480,128),castle_approach())
	# One powerful raid boss replaces the two small generic flying enemies.
	var count:=2+wave*2 if active_wave_faction!="dragon" else 1
	for i in range(count):
		var at:=approach_spawn(wave_entry+Vector2(55*(i/3),64*(i%3)),castle_approach())
		spawn_faction_enemy(active_wave_faction,at if at!=Vector2.INF else wave_entry,i%3==1,false)
	wave_camera_return=camera_goal
	armed_card=""
	card_panel.hide()
	notice("Scouts: "+ENEMY_TITLES[active_wave_faction]+" invasion approaching!")
	play_ui_sound("alarm")
	var tw:=create_tween()
	tw.tween_property(camera,"position",wave_entry+Vector2(80,60),1.5)
	tw.parallel().tween_property(camera,"zoom",Vector2.ONE*1.35,1.5)
	camera.position_smoothing_enabled=false
	await tw.finished
	await get_tree().create_timer(2.5,false).timeout
	var back:=create_tween()
	back.tween_property(camera,"position",wave_camera_return,1.5)
	back.parallel().tween_property(camera,"zoom",Vector2.ONE*strategic_zoom,1.5)
	await back.finished
	camera.position_smoothing_enabled=true
	wave_camera_locked=false
	notice("Volcanic Dragon approaches! Spread archers and siege; melee strikes when grounded." if active_wave_faction=="dragon" else "Position your guards! "+active_wave_faction.capitalize()+" forces advance in 15 seconds.")
	await get_tree().create_timer(15.0,false).timeout
	wave_preview=false
	phase=Phase.WAVE
	for e in enemies:
		if is_instance_valid(e) and not e.get_meta("outpost_guard",false): e.activity=true
	if active_wave_faction!="dragon":
		create_enemy_base(active_wave_faction,wave_entry+Vector2(90,150))


func population() -> int:
	return workers+civilians

func has_building(kind: String) -> bool:
	for n in buildings:
		if is_instance_valid(n) and n.get_meta("kind","")==kind and n.get_meta("built",true) and not n.get_meta("under_construction",false) and not n.get_meta("dragon_disabled",false): return true
	return false

func train(kind: String) -> void:
	if phase != Phase.PREPARE and phase != Phase.WAVE: return
	if not TRAINS.has(kind): return
	if castle_level<int(TROOP_UNLOCK[kind]):
		notice("Requires Castle level "+str(TROOP_UNLOCK[kind]));return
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
		if villagers[i].node==shepherd and civilians>2: continue
		villagers[i].node.queue_free()
		villagers.remove_at(i)
		break
	balance_homes()
	if recruit_queue.is_empty(): recruit_clock=3.0
	recruit_queue.append(kind)
	trained_count+=1
	notice("Training "+kind+" from existing population.")

func release_guard() -> void:
	if not is_instance_valid(selected) or not selected.alive: return
	var t:=selected
	var state: String=t.get_meta("assignment","camp")
	if state in ["camp","return","climb","descend"]: return
	if state=="tower":
		descend_tower(t)
	else:
		if t.has_meta("tower"): t.remove_meta("tower")
		t.set_meta("assignment","return")
		t.order=t.home
		clear_walk(t)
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
	camera_goal=VILLAGE_VIEW
	strategic_ready=false
	var guard:=recruit_actor("warrior",TRAIN_CAMP+Vector2(0,90))
	assign_troop(guard,FARM_POS+Vector2(140,125))
	var archer:=recruit_actor("archer",TRAIN_CAMP+Vector2(50,90))
	assign_troop(archer,tower_nodes[0].global_position)
	add_farm_sources()
	refresh_roster()
	tutorial_intro_seen=false
	kingdom_intro=KINGDOM_CINEMATIC.new()
	add_child(kingdom_intro)
	kingdom_intro.start(self)

func recruit_actor(role: String, point: Vector2) -> Actor:
	if not valid_ground(point):
		var safe:=nearest_cell(point)
		if safe!=INVALID_CELL: point=nav_world(safe)
	var t:=spawn_actor(UNIT_SCENES[role],point)
	t.set_meta("role",role)
	t.set_meta("faction","blue")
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
		if b.get_meta("kind","")=="barracks" and b.get_meta("built",true): total+=20*int(b.get_meta("level",1))
	return mini(total,houses*20)

func camp_used() -> int:
	var total:=recruit_queue.size()
	for t in troops:
		if is_instance_valid(t) and t.alive: total+=t.rank
	return total

func available_troop(role: String, rank: int=1) -> Actor:
	for t in troops:
		if is_instance_valid(t) and t.alive and t.get_meta("assignment","")=="camp" and t.get_meta("role","")==role and t.rank==rank: return t
	return null

func assign_troop(t: Actor, point: Vector2) -> bool:
	if not is_instance_valid(t) or not t.alive or t.get_meta("assignment","")!="camp": return false
	if t.get_meta("role","")=="archer":
		for tower in tower_nodes:
			if not tower.get_meta("built",true) or tower.get_meta("under_construction",false): continue
			if point.distance_to(tower.position+Vector2(0,TOWER_PLATFORM_Y))<155:
				if tower_occupants(tower)>=tower_capacity(tower):
					notice("Tower full. Upgrade it for more archer slots.")
					return false
				t.set_meta("tower",tower)
				var entry:=nearest_cell(tower.position+Vector2(0,65))
				if entry==INVALID_CELL:
					t.remove_meta("tower");return false
				point=nav_world(entry)
				break
	var assigned_path:=route_between(t.global_position,point) if valid_ground(point) else PackedVector2Array()
	if assigned_path.is_empty():
		if t.has_meta("tower"): t.remove_meta("tower")
		notice("Choose clear land, not water or a building.")
		return false
	t.order=point
	t.set_meta("route",assigned_path)
	t.set_meta("route_goal",point)
	t.set_meta("route_revision",navigation_revision)
	clear_walk(t)
	t.set_meta("walk_goal",point)
	t.set_meta("walk_path",assigned_path)
	t.set_meta("walk_revision",navigation_revision)
	t.set_meta("assignment","deploy")
	t.set_meta("patrol_wait",0.0)
	t.patrol_flip=false
	refresh_cards()
	notice(t.unit_name+" is running to the assigned post.")
	return true


func worker_docks_intersect(rect: Rect2i) -> bool:
	for w in worker_nodes:
		var dock:Dictionary=w.node.get_meta("worker_contact",{})
		if dock.is_empty(): continue
		var anchor:Vector2=dock.anchor
		var contact:Vector2=dock.contact
		var steps:=maxi(1,ceili(anchor.distance_to(contact)/4.0))
		for i in range(steps+1):
			if rect.has_point(grid_cell(anchor.lerp(contact,float(i)/steps))): return true
	return false

func occupied(pos: Vector2, radius: float) -> bool:
	# Ignore hidden trees themselves; block new buildings and visible objects.
	for child in buildings:
		if is_instance_valid(child) and child.global_position.distance_to(pos)<radius: return true
	return false

func place_defense(pos: Vector2) -> void:
	if placing=="": return
	pos=pos.snapped(Vector2(32,32))
	if not can_place(pos,move_building):
		notice("Invalid placement: choose clear land.");return
	if is_instance_valid(move_building):
		var n:=move_building
		var offset:=pos-n.position
		obstacles.erase(n.position)
		n.position=pos
		obstacles.append(pos)
		if n.has_meta("collision"): n.get_meta("collision").position+=offset
		move_building=null
		placing=""
		relocated_count+=1
		update_building_navigation(n)
		balance_homes()
		notice("Building relocated.")
		task_complete("Building relocated")
		return
	if not SHOP.has(placing): return
	if free_builder().is_empty():
		notice("All workers busy constructing.");return
	if castle_level<int(BUILD_UNLOCK[placing]):
		notice("Upgrade your castle to unlock this building.");return
	var builder:=free_builder()
	if route_between(builder.node.global_position,pos+Vector2(0,65)).is_empty():
		notice("Choose a site with a reachable entrance and ramp.");return
	var item: Dictionary=SHOP[placing]
	if wood<item.wood or gold<item.gold or stone<item.stone:
		notice("Not enough resources for "+item.title+".");return
	wood-=item.wood
	gold-=item.gold
	stone-=item.stone
	var n:=register_building(placing,pos)
	n.set_meta("built",false)
	start_job(n,"build",float(BUILD_SECONDS[placing]))
	update_building_navigation(n)
	notice(item.title+" construction started.")
	placing=""

func can_place(pos: Vector2, ignore: Node2D=null) -> bool:
	if not BUILD_AREA.has_point(pos) or not is_land(pos) or pos.distance_to(CASTLE_POS)<170: return false
	for base in enemy_bases:
		if not base.captured and is_instance_valid(base.node) and pos.distance_to(base.node.global_position)<100+25*float(base.level): return false
	var elevation:=elevation_type(pos)
	if elevation<0 or elevation>=10: return false
	var small: bool=placing=="fire_stand" or (is_instance_valid(ignore) and ignore.get_meta("kind","")=="fire_stand")
	var margin:=Vector2(18,18) if small else Vector2(40,35)
	for offset in [Vector2(-margin.x,-margin.y),Vector2(margin.x,-margin.y),Vector2(-margin.x,margin.y),margin]:
		if not is_land(pos+offset) or elevation_type(pos+offset)!=elevation: return false
	for b in buildings:
		if b!=ignore:
			var other_small: bool=b.get_meta("kind","")=="fire_stand"
			var spacing:=48.0 if small and other_small else (85.0 if small or other_small else 115.0)
			if b.position.distance_to(pos)<spacing: return false
	for item in nearby_resources(pos,75):
		if not item.get("farm",false) and item.ready and pos.distance_squared_to(item.position)<75.0*75.0: return false
	# Do not close a worker's short contact corridor while they are inside it.
	var reserve:=Rect2(pos-Vector2(18,18),Vector2(36,34)) if small else Rect2(pos-Vector2(48,45),Vector2(96,72))
	if worker_docks_intersect(footprint_cells(reserve)): return false
	return true

func free_builder() -> Dictionary:
	if preferred_worker>=0 and preferred_worker<worker_nodes.size():
		var chosen:=worker_nodes[preferred_worker]
		if not chosen.has("build_job"): return chosen
		return {}
	var delivering:Dictionary={}
	var manual:Dictionary={}
	for w in worker_nodes:
		if w.has("build_job"): continue
		if not w.get("manual_target",{}).is_empty():
			if manual.is_empty(): manual=w
			continue
		if not w.has("delivery_state"): return w
		if delivering.is_empty(): delivering=w
	return delivering if not delivering.is_empty() else manual

func start_job(n: Node2D, kind: String, duration: float) -> void:
	var w:=free_builder()
	if w.is_empty(): return
	preferred_worker=-1
	if not w.get("manual_target",{}).is_empty(): w.manual_target.reserved=false
	w.erase("manual_target")
	if w.has("resource") and not w.resource.is_empty(): w.resource.reserved=false
	w.resource={}
	release_work_point(w)
	if w.has("drop") and not w.drop.is_empty(): w.drop.reserved=false
	w.drop={}
	n.set_meta("under_construction",true)
	var marker:=Node2D.new()
	marker.name="ConstructionMarker"
	n.add_child(marker)
	var scaffold:=Line2D.new()
	scaffold.width=5
	scaffold.default_color=Color("a78052")
	var half:=85.0 if n==castle else 48.0
	for v in [Vector2(-half,0),Vector2(-half,-65),Vector2(half,-65),Vector2(half,0)]: scaffold.add_point(v)
	marker.add_child(scaffold)
	var cross:=Line2D.new()
	cross.width=4
	cross.default_color=Color("d2ac73")
	cross.points=PackedVector2Array([Vector2(-half,0),Vector2(half,-65),Vector2(-half,-65),Vector2(half,0)])
	marker.add_child(cross)
	var text:=make_label(14,Color("fff0b4"))
	text.position=Vector2(-58,-95 if n!=castle else -145)
	text.add_theme_color_override("font_outline_color",Color("20251f"))
	text.add_theme_constant_override("outline_size",6)
	marker.add_child(text)
	var bar:=ProgressBar.new()
	bar.position=text.position+Vector2(0,20)
	bar.size=Vector2(120,12)
	bar.show_percentage=false
	bar.max_value=duration
	marker.add_child(bar)
	var job: Dictionary={"node":n,"kind":kind,"left":duration,"total":duration,"marker":marker,"text":text,"bar":bar,"sound_clock":0.0,"visual_clock":0.0}
	build_jobs.append(job)
	w.build_job=job
	update_job_visual(job)

func tick_construction(job: Dictionary, w: Dictionary, delta: float) -> void:
	job.left=maxf(0.0,float(job.left)-delta)
	job.visual_clock-=delta
	if job.visual_clock<=0 or job.left<=0:
		update_job_visual(job)
		job.visual_clock=0.1
	if job.left<=0: finish_job(job,w)

func update_job_visual(job: Dictionary) -> void:
	var n: Node2D=job.node
	var pct:=1.0-float(job.left)/float(job.total)
	var action: String="Break" if job.kind=="demolish" else ("Upgrade" if job.kind=="upgrade" else "Build")
	var label_text: String="%s %d%% · %ds" % [action,int(pct*100),ceili(job.left)]
	if job.text.text!=label_text: job.text.text=label_text
	job.bar.value=float(job.total)-float(job.left)
	var sp: Sprite2D=n.get_node_or_null("Sprite2D")
	if sp!=null:
		if job.kind=="demolish": sp.modulate=Color(1,0.85,0.68,1.0-0.82*pct)
		else: sp.modulate=Color(1,1,1,0.24+0.66*pct) if job.kind=="build" else Color(0.75+0.25*pct,0.75+0.25*pct,0.75+0.25*pct,1)

func finish_job(job: Dictionary, w: Dictionary) -> void:
	var n: Node2D=job.node
	n.set_meta("under_construction",false)
	n.set_meta("built",true)
	job.marker.queue_free()
	var sp: Sprite2D=n.get_node_or_null("Sprite2D")
	if sp!=null: sp.modulate=Color.WHITE
	build_jobs.erase(job)
	w.erase("build_job")
	release_work_point(w)
	clear_walk(w.node)
	task_complete(("Demolition" if job.kind=="demolish" else ("Upgrade" if job.kind=="upgrade" else "Construction"))+" complete · "+str(n.get_meta("kind","castle")).capitalize())
	if job.kind=="demolish":
		complete_demolition(n)
		refresh_cards()
		return
	if n==castle:
		complete_castle_upgrade()
	elif job.kind=="build":
		placed_count+=1
	else:
		var level:int=n.get_meta("level",1)+1
		n.set_meta("level",level)
		recolor_building(n,level)
		n.set_meta("dragon_hp",building_dragon_max(n))
		n.set_meta("dragon_disabled",false)
		update_dragon_building_tint(n)
	recount_buildings()
	balance_homes()
	refresh_cards()
	emit_demolition_dust(n.global_position)
	if selected_building==n and building_panel.visible: open_building(n)
	play_ui_sound("train")
	notice("Construction complete: "+str(n.get_meta("kind"))+".")

func recount_buildings() -> void:
	houses=0
	storage=300
	farm_count=0
	lumber_count=0
	quarry_count=0
	for b in buildings:
		if not b.get_meta("built",true): continue
		match b.get_meta("kind",""):
			"house": houses+=1
			"warehouse": storage+=150*int(b.get_meta("level",1))
			"farm": farm_count+=1
			"lumber": lumber_count+=1
			"quarry": quarry_count+=1

func building_safe_to_change(n: Node2D) -> bool:
	if phase==Phase.WAVE or n.get_meta("under_construction",false):
		notice("Wait for peace and construction completion.");return false
	for t in troops:
		if is_instance_valid(t) and t.alive and t.has_meta("tower") and t.get_meta("tower")==n:
			if t.get_meta("assignment","")=="tower": descend_tower(t)
			elif t.get_meta("assignment","")=="deploy":
				t.remove_meta("tower")
				t.set_meta("assignment","return")
				t.order=t.home
			notice("Recall the tower guard first, then try again.");return false
	if n.get_meta("kind","") in ["barracks","archery","farm"]:
		notice("Starting camp, range and farm are protected in Chapter I.");return false
	if n.get_meta("kind","")=="house" and (houses-1)*20<population()+active_troops():
		notice("Not enough remaining housing.");return false
	return true

func demolish_building(n: Node2D) -> void:
	if not is_instance_valid(n) or n==castle or not building_safe_to_change(n): return
	if free_builder().is_empty(): notice("All builders are busy.");return
	start_job(n,"demolish",maxf(8.0,float(BUILD_SECONDS[n.get_meta("kind")])*0.5))
	for v in villagers+worker_nodes:
		if v.get("house")==n:
			assign_home(v,n);v.goal=v.home
			if v in villagers: v.home_transfer=true
	building_panel.hide()
	notice("Builder is travelling to demolish the building.")

func emit_demolition_dust(at: Vector2) -> void:
	var dust:=DEMOLITION_DUST.new()
	add_child(dust)
	dust.global_position=at

func complete_demolition(n: Node2D) -> void:
	var kind: String=n.get_meta("kind")
	var cost: Dictionary=SHOP[kind]
	buildings.erase(n)
	tower_nodes.erase(n)
	obstacles.erase(n.position)
	if n.has_meta("collision"):
		var body: Node2D=n.get_meta("collision")
		body.process_mode=Node.PROCESS_MODE_DISABLED
		body.queue_free()
	emit_demolition_dust(n.global_position)
	n.hide()
	n.queue_free()
	recount_buildings()
	gold=mini(storage,gold+int(cost.gold)/2)
	wood=mini(storage,wood+int(cost.wood)/2)
	stone=mini(storage,stone+int(cost.stone)/2)
	building_panel.hide()
	update_building_navigation(n,false)
	balance_homes()
	notice("Demolition complete. Half base cost refunded.")

func harvest() -> void:
	var item:=resource_at(hero.global_position,90)
	if not item.is_empty(): open_resource(item)
	else: notice("Select a resource deposit in kingdom view to assign a worker.")

func resource_at(point: Vector2,radius: float=58) -> Dictionary:
	var best: Dictionary={}
	var distance:=radius
	for r in nearby_resources(point,radius+90.0):
		if r.get("farm",false) or not r.ready or not is_instance_valid(r.node): continue
		var aim: Vector2=r.position+Vector2(0,-25 if r.kind=="wood" else -8)
		var d:=point.distance_to(aim)
		if r.kind=="wood":
			d=minf(d,point.distance_to(Vector2(r.position)+Vector2(0,-85)))
		if d<distance: best=r;distance=d
	return best

func open_resource(item: Dictionary) -> void:
	selected_building=null
	for child in building_column.get_children():
		building_column.remove_child(child);child.queue_free()
	var title:=make_label(20,Color("f1c776"))
	title.text=str(item.kind).capitalize()+" deposit"
	building_column.add_child(title)
	var left:=make_label(15)
	left.text="%s • %d %s available\n%s" % [item.get("size_label","Medium"),resource_yield(item),item.kind,"Regrows after 180s if space is clear." if item.kind=="wood" else "Deposit disappears after mining."]
	left.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	building_column.add_child(left)
	var button:=make_button("Assign nearest worker",func():request_extraction(item);building_panel.hide())
	button.disabled=not item.ready or resource_room(item.kind)<=0
	building_column.add_child(button)
	for i in range(worker_nodes.size()):
		var b:=make_button("Assign Worker %d" % (i+1),func():request_extraction(item,i);building_panel.hide())
		b.disabled=button.disabled
		building_column.add_child(b)
	building_column.add_child(make_button("Close",func():building_panel.hide()))
	building_panel.show()

func open_sheep_resource(sheep: Node2D) -> void:
	selected_building=null
	for child in building_column.get_children():
		building_column.remove_child(child);child.queue_free()
	var label:=make_label(20,Color("f1c776"))
	label.text="Sheep • "+("grazing" if herd_state=="grazing" else "flock")
	building_column.add_child(label)
	for k in ["wool","milk"]:
		for item in resources:
			if item.kind!=k or not item.get("farm",false): continue
			var button:=make_button("Collect "+k,func():
				item.animal=sheep
				item.position=sheep.global_position
				request_extraction(item)
				building_panel.hide())
			button.disabled=not item.ready or herd_state in ["outbound","returning","gathering"] or resource_room(k)<=0
			button.icon=load("res://assets/spritesheets/ui/icons/"+k.capitalize()+".svg")
			button.expand_icon=true
			button.add_theme_constant_override("icon_max_width",26)
			building_column.add_child(button)
			break
	building_column.add_child(make_button("Close",func():building_panel.hide()))
	building_panel.show()

func request_extraction(item: Dictionary, worker_index: int=-1) -> void:
	if not item.ready or resource_room(item.kind)<=0:
		notice("Resource unavailable or storage full.");return
	var index:=worker_index
	if index<0:
		var best:=INF
		for i in range(worker_nodes.size()):
			var w:=worker_nodes[i]
			var score:float=w.node.global_position.distance_to(item.position)
			if w.has("build_job"): score+=10000.0
			if w.has("delivery_state") or int(w.get("carry",0))>0: score+=3000.0
			if not w.get("manual_target",{}).is_empty(): score+=12000.0
			if score<best: best=score;index=i
	if index<0 or index>=worker_nodes.size(): return
	var w:=worker_nodes[index]
	# Make the manual order exclusive even if another pawn was gathering it.
	for other in worker_nodes:
		if other==w: continue
		if other.get("resource",{})==item:
			other.resource={}
			release_work_point(other)
			clear_walk(other.node)
		if other.get("manual_target",{})==item: other.erase("manual_target")
	clear_worker_order(w)
	w.manual_target=item
	item.reserved=true
	if not w.has("build_job") and not w.has("delivery_state") and int(w.get("carry",0))==0:
		w.resource=item
		if not item.get("farm",false):
			var chosen:=worker_work_point(w,item.position,resource_nav_rect(item),item.position+Vector2(0,24),item.node.get_instance_id())
			if chosen==Vector2.INF:
				clear_worker_order(w)
				notice("No reachable working spot near this resource.");return
			w.work_id=item.node.get_instance_id()
			w.work_point=chosen
		w.wait=0.0
	notice("Worker %d assigned to %s. Manual order takes priority." % [index+1,item.kind])

func clear_worker_order(w: Dictionary) -> void:
	for key in ["resource","manual_target","drop"]:
		var item:Dictionary=w.get(key,{})
		if not item.is_empty(): item.reserved=false
		w.erase(key)
	w.erase("failed_resource_cell")
	w.erase("failed_resource_revision")
	w.gather_retry=0.0
	w.wait=0.0
	release_work_point(w)
	clear_walk(w.node)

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
	var center:=CAMERA_BOUNDS.get_center()
	return Vector2(clampf(point.x,minf(CAMERA_BOUNDS.position.x+half.x,center.x),maxf(CAMERA_BOUNDS.end.x-half.x,center.x)),clampf(point.y,minf(CAMERA_BOUNDS.position.y+half.y,center.y),maxf(CAMERA_BOUNDS.end.y-half.y,center.y)))

func zoom_map(factor: float) -> void:
	var old:=strategic_zoom
	strategic_zoom=clampf(strategic_zoom*factor,0.12,1.65)
	var cursor:=get_viewport().get_mouse_position()-get_viewport_rect().size/2
	camera_goal+=cursor*(1.0/old-1.0/strategic_zoom)
	camera_goal=clamp_camera(camera_goal,strategic_zoom)

func start_intro() -> void:
	if audio_enabled and not music_player.playing: music_player.play()
	menu.hide()
	phase=Phase.TALK
	intro_step=1
	camera.position_smoothing_enabled=false
	camera.zoom=Vector2.ONE*2.0
	camera.position=hero.position
	camera.reset_smoothing()
	hero.activity=false
	show_dialogue([["Commander","Where am I? Which kingdom is this?","player",1]])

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
	var line: Array=dialogue_lines[dialogue_index]
	dialogue.get_node("%SpeakerName").text=line[0]
	var label: RichTextLabel=dialogue.get_node("%DialogueText")
	label.text=line[1]
	label.visible_characters=0
	dialogue_clock=0
	dialogue_tick=0
	var role: String=line[2]
	var expr: int=line[3] if line.size()>3 else (1 if role=="princess" else 0)
	var portrait:=AtlasTexture.new()
	var heroes:=role in ["player","princess"]
	portrait.atlas=load("res://assets/spritesheets/ui/dialogue/"+("hero_expressions.png" if heroes else "royal_expressions.png"))
	var cols:=5 if heroes else 4
	var cell:=Vector2(portrait.atlas.get_width()/float(cols),portrait.atlas.get_height()/2.0)
	portrait.region=Rect2(Vector2(cell.x*clampi(expr,0,cols-1),cell.y if role in ["princess","goblin"] else 0.0),cell)
	dialogue.get_node("%Portrait").texture=portrait
	dialogue_pitch=float({"player":0.95,"king":0.7,"princess":1.3,"goblin":0.55}[role])


func advance_dialogue() -> void:
	if not dialogue.visible: return
	var label: RichTextLabel=dialogue.get_node("%DialogueText")
	if label.visible_characters<label.get_total_character_count() and label.visible_characters>=0:
		label.visible_characters=-1
		return
	dialogue_index+=1
	if dialogue_index<dialogue_lines.size():
		show_line()
		return
	dialogue.hide()
	if phase==Phase.TALK and intro_step==1:
		intro_step=2
		await pan_intro(RESCUE_POS)
		show_dialogue([["Princess Elara","Help me! Help me!","princess"],["Goblin","Khe khe khe!","goblin",2]])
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
	if is_instance_valid(recall_button): recall_button.disabled=not is_instance_valid(t) or t.get_meta("assignment","camp") in ["camp","return","climb","descend"]
	refresh_roster()


func deploy_formation(point: Vector2) -> void:
	var placed:=0
	# Positions are in world coordinates; vanguard faces the western goblin approach.
	for role in ["heavy","warrior","lancer","axe","archer","monk","siege","cavalry"]:
		var t:=available_troop(role,rank_filter)
		if t==null: continue
		var ranged: bool=role in ["archer","monk","siege"]
		var offset:=Vector2(55 if ranged else -55,((placed%3)-1)*55)
		var target:=point+offset
		if not valid_ground(target): continue
		if assign_troop(t,target): placed+=1
	formation_armed=false
	deployed_count+=placed
	notice("Formation deployed: %d soldiers. Vanguard west, support east." % placed)

func _unhandled_input(event: InputEvent) -> void:
	if kingdom_cinematic_active:
		if event is InputEventKey and event.keycode==KEY_P: return
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			kingdom_intro.finish()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if dialogue.visible and event.keycode==KEY_E:
			advance_dialogue()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_F3:
			perf_label.visible=not perf_label.visible
			perf_clock=0.0
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_F5:
			save_checkpoint()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_F1:
			open_guide()
			return
		if event.keycode==KEY_ESCAPE:
			guide_overlay.hide()
			mission_overlay.hide()
			map_overlay.hide()
			letter_panel.hide()
			move_building=null
			manual_pick_mode=""
			preferred_worker=-1
			formation_armed=false
			placing=""
			armed_card=""
			shop_overlay.hide()
			building_panel.hide()
			card_panel.hide()
		if event.keycode==KEY_E and not overview: harvest()
	if not overview or not strategic_ready or cinematic or dialogue.visible: return
	if wave_camera_locked or map_overlay.visible or guide_overlay.visible or mission_overlay.visible or letter_panel.visible: return
	if event is InputEventMagnifyGesture:
		zoom_map(event.factor)
	elif event is InputEventPanGesture:
		camera_goal+=event.delta*40/strategic_zoom
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom_map(1.10)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom_map(1.0/1.10)
		elif event.button_index==MOUSE_BUTTON_LEFT and not shop_overlay.visible:
			var pos:=get_global_mouse_position()
			if formation_armed:
				deploy_formation(pos)
				return
			if armed_card!="":
				deploy_card(pos)
				return
			if placing!="":
				place_defense(pos)
				return
			if manual_pick_mode=="extract":
				var chosen_resource:=resource_at(pos)
				if not chosen_resource.is_empty():
					request_extraction(chosen_resource,preferred_worker)
					manual_pick_mode="";preferred_worker=-1
				else: notice("Select a tree, gold or stone deposit.")
				return
			if manual_pick_mode=="collect":
				var nearest:Dictionary={}
				var distance:=65.0
				for d in drops:
					var dd:float=pos.distance_to(d.position)
					if dd<distance: nearest=d;distance=dd
				if not nearest.is_empty():
					assign_drop(nearest,preferred_worker)
					manual_pick_mode="";preferred_worker=-1
				else: notice("Select a visible resource pile.")
				return
			for i in range(worker_nodes.size()):
				if worker_nodes[i].node.visible and worker_nodes[i].node.global_position.distance_to(pos+Vector2(0,18))<27:
					open_worker(i)
					return
			for t in troops:
				if is_instance_valid(t) and t.alive:
					var visual:=t.position+Vector2(0,-18)
					if visual.distance_to(pos)<38:
						select_troop(t)
						return
			var enemy_base:=nearby_enemy_base(pos+Vector2(0,45),110)
			if not enemy_base.is_empty():
				open_enemy_base(enemy_base);return
			if castle.position.distance_to(pos+Vector2(0,100))<145:
				open_building(castle)
				return
			# Small decorations use their actual visible area before larger building hitboxes.
			for n in fire_stands:
				if is_instance_valid(n) and Rect2(n.global_position-Vector2(24,68),Vector2(48,75)).has_point(pos):
					open_building(n)
					return
			for n in buildings:
				if is_instance_valid(n) and n.get_meta("kind","")!="fire_stand" and n.global_position.distance_to(pos+Vector2(0,35))<75:
					open_building(n)
					return
			for sheep in sheep_nodes:
				if sheep.global_position.distance_to(pos+Vector2(0,8))<35:
					open_sheep_resource(sheep)
					return
			var resource:=resource_at(pos)
			if not resource.is_empty():
				open_resource(resource)
				return
			building_panel.hide()
			if is_instance_valid(selected): selected.selected=false
			selected=null
	elif event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_MIDDLE)!=0:
		camera_goal-=event.relative/strategic_zoom

func _input(event: InputEvent) -> void:
	if kingdom_cinematic_active:
		if event is InputEventKey and event.keycode==KEY_P: return
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			kingdom_intro.finish()
			get_viewport().set_input_as_handled()
		return
	if not card_held or armed_card=="": return
	if event is InputEventMouseMotion and event.position.distance_to(drag_start)>12:
		card_panel.hide()
		drag_ghost.show()
		drag_ghost.position=event.position+Vector2(12,12)
		drag_ghost.text="Deploy "+RANK_LABELS[armed_rank-1]+" "+ROLE_NAMES[armed_card]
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
	var t:=available_troop(armed_card,armed_rank)
	if t==null:
		notice("No trained "+ROLE_NAMES.get(armed_card,"troop")+" available.")
		armed_card=""
		return
	if assign_troop(t,pos):
		deployed_count+=1
		armed_card=""
		refresh_cards()


func toggle_view() -> void:
	notice("Kingdom command only after the rescue. Pan with pointer or middle mouse; pinch / wheel to zoom.")


func notice(message: String) -> void:
	hud_refresh_clock=0.0
	status=message
	status_time=4.0

func _process(delta: float) -> void:
	if kingdom_cinematic_active and is_instance_valid(kingdom_intro):
		kingdom_intro.advance(delta)
	if is_instance_valid(princess) and phase in [Phase.MENU,Phase.TALK,Phase.APPROACH,Phase.RESCUE]:
		intro_look_clock+=delta
		var step:=int(intro_look_clock/0.85)%4
		princess_sprite.flip_h=step<2
		princess_sprite.play("idle")
		princess.position.x=RESCUE_POS.x+sin(intro_look_clock*2.4)*4.0
	if dialogue.visible:
		var label: RichTextLabel=dialogue.get_node("%DialogueText")
		if label.visible_characters>=0 and label.visible_characters<label.get_total_character_count():
			dialogue_clock+=delta
			dialogue_tick+=delta
			label.visible_characters=mini(label.get_total_character_count(),int(dialogue_clock*38))
			if dialogue_tick>=0.11:
				dialogue_tick=0
				play_ui_sound("dialogue")
	status_time=maxf(0.0,status_time-delta)
	update_day_night(delta)
	animate_tree_sprites(delta)
	animate_shore_foam(delta)
	update_garrisons(delta)
	update_selection_range()
	for effect in effects.duplicate():
		effect.life-=delta
		if effect.life<=0: effects.erase(effect)
	# Only transient effects and tutorial markers belong to the effects node.
	# Never redraw the huge y-sorted world root while placing a building.
	var overlay_visible:=not effects.is_empty() or (is_instance_valid(raider) and raider.alive) or phase==Phase.APPROACH or (phase==Phase.ESCORT and not escort_arrived)
	if overlay_visible or world_overlay_was_visible: effect_overlay.queue_redraw()
	world_overlay_was_visible=overlay_visible
	update_placement_indicators(get_global_mouse_position())
	update_perf_monitor(delta)

func update_day_night(delta: float) -> void:
	if strategic_ready and phase in [Phase.PREPARE,Phase.WAVE] and not kingdom_cinematic_active:
		if day_cycle.advance(delta) and is_instance_valid(daylight_label):
			var label_text:String=day_cycle.clock_text()
			if daylight_label.text!=label_text: daylight_label.text=label_text
	fire_clock+=delta
	fire_update_clock+=delta
	if fire_update_clock<0.083: return
	fire_update_clock=0.0
	# Only the closest visible lights are active, even if the village fills with torches.
	var nearby: Array[Node2D]=[]
	var center: Vector2=camera.get_screen_center_position()
	var extent: Vector2=get_viewport_rect().size/(camera.zoom*2.0)+Vector2(180,180)
	var visible_area:=Rect2(center-extent,extent*2.0)
	for i in range(fire_stands.size()-1,-1,-1):
		var stand:=fire_stands[i]
		if not is_instance_valid(stand):
			fire_stands.remove_at(i)
		elif stand.is_visible_in_tree() and visible_area.has_point(stand.global_position):
			nearby.append(stand)
		else:
			stand.update_fire(day_cycle.darkness,fire_clock,false)
	nearby.sort_custom(func(a,b):return a.global_position.distance_squared_to(center)<b.global_position.distance_squared_to(center))
	for i in range(nearby.size()):
		nearby[i].update_fire(day_cycle.darkness,fire_clock,i<12)

func setup_world_overlays() -> void:
	effect_overlay=Node2D.new()
	effect_overlay.name="TransientEffects"
	effect_overlay.z_index=5
	effect_overlay.top_level=true
	add_child(effect_overlay)
	effect_overlay.draw.connect(draw_transient_effects)
	# White cached ring, modulated green/red or gold; no draw_arc in placement.
	var image:=Image.create(140,140,false,Image.FORMAT_RGBA8)
	image.fill(Color(1,1,1,0))
	for y in range(140):
		for x in range(140):
			var r:=Vector2(x+0.5-70,y+0.5-70).length()
			var opacity:=clampf(1.8-absf(r-65.0),0.0,1.0)
			if opacity>0: image.set_pixel(x,y,Color(1,1,1,opacity))
	var ring:=ImageTexture.create_from_image(image)
	placement_indicator=Sprite2D.new()
	placement_indicator.name="BuildingPlacementPreview"
	var grid_image:=Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var line:=x%32<2 or y%32<2 or x>125 or y>125
			grid_image.set_pixel(x,y,Color(1,1,1,0.77 if line else 0.13))
	placement_indicator.texture=ImageTexture.create_from_image(grid_image)
	selection_range=Sprite2D.new()
	selection_range.texture=ring
	selection_range.z_index=7
	selection_range.top_level=true
	selection_range.modulate=Color(1,0.8,0.37,0.65)
	selection_range.hide()
	add_child(selection_range)
	placement_indicator.z_index=8
	placement_indicator.top_level=true
	placement_indicator.hide()
	add_child(placement_indicator)
	deployment_indicator=Sprite2D.new()
	deployment_indicator.name="TroopDeploymentPreview"
	deployment_indicator.texture=ring
	deployment_indicator.scale=Vector2.ONE*(32.0/65.0)
	deployment_indicator.z_index=8
	deployment_indicator.top_level=true
	deployment_indicator.hide()
	add_child(deployment_indicator)

func update_placement_indicators(mouse: Vector2) -> void:
	if not is_instance_valid(placement_indicator): return
	var active:=overview and strategic_ready and not cinematic and not dialogue.visible and not shop_overlay.visible and not map_overlay.visible and not guide_overlay.visible and not mission_overlay.visible
	var building:=active and placing!=""
	if building:
		var pos:=mouse.snapped(Vector2(32,32))
		var ignore_id:=move_building.get_instance_id() if is_instance_valid(move_building) else -1
		if pos!=preview_cell or placement_revision!=preview_revision or ignore_id!=preview_ignore_id or placing!=placement_preview_kind:
			preview_cell=pos
			preview_revision=placement_revision
			preview_ignore_id=ignore_id
			placement_preview_kind=placing
			preview_valid=can_place(pos,move_building)
			placement_indicator.global_position=pos
			placement_indicator.modulate=Color("84dba1") if preview_valid else Color("eb7772")
		if not placement_indicator.visible: placement_indicator.show()
	else:
		if placement_indicator.visible: placement_indicator.hide()
		placement_preview_kind=""
	var deploying:=active and armed_card!="" and not building and not card_panel.visible
	if deploying:
		deployment_indicator.global_position=mouse
		deployment_indicator.modulate=Color("f4dd8b") if valid_ground(mouse) else Color("e67c7c")
		if not deployment_indicator.visible: deployment_indicator.show()
	elif deployment_indicator.visible: deployment_indicator.hide()

func draw_transient_effects() -> void:
	for effect in effects:
		effect_overlay.draw_line(effect.from,effect.to,Color("f5e4a3"),2.0,true)
	if is_instance_valid(raider) and raider.alive:
		effect_overlay.draw_arc(raider.global_position,30,0,TAU,32,Color("f05f45"),2.5,true)
	if phase==Phase.ESCORT and not escort_arrived:
		effect_overlay.draw_arc(princess.global_position,26,0,TAU,32,Color("f6d27a"),2.0,true)
	if phase==Phase.APPROACH:
		effect_overlay.draw_arc(RESCUE_POS,95,0,TAU,48,Color(1,0.78,0.34,0.75),3,true)

func setup_perf_monitor() -> void:
	perf_label=make_label(14,Color("fff1be"))
	perf_label.name="PerformanceMonitor"
	perf_label.position=Vector2(892,12)
	perf_label.add_theme_color_override("font_outline_color",Color("172128"))
	perf_label.add_theme_constant_override("outline_size",5)
	perf_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.get_child(0).add_child(perf_label)
	perf_label.hide()

func update_perf_monitor(delta: float) -> void:
	if not is_instance_valid(perf_label) or not perf_label.visible: return
	perf_clock-=delta
	if perf_clock>0: return
	perf_clock=0.5
	perf_label.text="FPS %d | CPU %.1f ms | Physics %.1f ms\nRoute requests %d | A* searches %d" % [Engine.get_frames_per_second(),Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0,nav_route_requests,nav_astar_searches]

func setup_audio() -> void:
	for key in ["alarm","bow","build","click","dialogue","impact","step","sword","train","dragon_roar","dragon_fire"]:
		var file: String="res://assets/audio/sfx/"+key+".wav"
		if ResourceLoader.exists(file): cached_sounds[key]=load(file)
	audio_world=Node2D.new()
	audio_world.name="AudioEffects"
	add_child(audio_world)
	music_player=AudioStreamPlayer.new()
	music_player.name="KingdomMusic"
	var stream: AudioStreamOggVorbis
	var path: String="res://assets/audio/music/kingdom_theme.ogg"
	if ResourceLoader.exists(path):
		stream=load(path).duplicate()
	else:
		stream=AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
	stream.loop=true
	music_player.stream=stream
	music_player.volume_db=-19
	add_child(music_player)

func play_world_sound(key: String,point: Vector2,db: float) -> void:
	if not audio_enabled or not is_instance_valid(audio_world) or audio_world.get_child_count()>14: return
	if is_instance_valid(camera) and point.distance_to(camera.get_screen_center_position())>1200: return
	var stream: AudioStream=cached_sounds.get(key)
	if stream==null: return
	var player:=AudioStreamPlayer2D.new()
	player.position=point
	player.stream=stream
	player.volume_db=db
	player.max_distance=1250
	player.pitch_scale=rng.randf_range(0.93,1.07)
	audio_world.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func play_ui_sound(key: String) -> void:
	if not audio_enabled or not is_instance_valid(audio_world): return
	var stream: AudioStream=cached_sounds.get(key)
	if stream==null: return
	var player:=AudioStreamPlayer.new()
	player.stream=stream
	player.volume_db=-17
	if key=="dialogue": player.pitch_scale=dialogue_pitch
	audio_world.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func toggle_audio() -> void:
	audio_enabled=not audio_enabled
	music_player.stream_paused=not audio_enabled
	if audio_enabled and not music_player.playing: music_player.play()
	audio_button.text="Audio on" if audio_enabled else "Audio off"
	if not audio_enabled:
		for n in audio_world.get_children(): n.queue_free()

func hud_icon(name: String,side: float=24) -> TextureRect:
	var icon:=TextureRect.new()
	icon.texture=load("res://assets/spritesheets/ui/icons/"+name+".png")
	icon.custom_minimum_size=Vector2.ONE*side
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return icon

func make_button(label: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text=label
	b.custom_minimum_size=Vector2(125,46)
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(func():play_ui_sound("click"))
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
	filter_shop("All")
	card_panel.hide()
	armed_card=""
	if not overview: toggle_view()
	building_panel.hide()
	for k in shop_items:
		shop_items[k].disabled=castle_level<int(BUILD_UNLOCK[k])
		shop_items[k].tooltip_text="Unlocks at Castle "+str(BUILD_UNLOCK[k])
	shop_overlay.show()

func open_building(n: Node2D) -> void:
	selected_building=n
	if is_instance_valid(selected): selected.selected=false
	selected=null
	for child in building_column.get_children():
		building_column.remove_child(child)
		child.queue_free()
	var kind: String=n.get_meta("kind","")
	bounce_building(n)
	var title:=make_label(20,Color("f1c776"))
	title.text=("Royal Castle" if n==castle else SHOP[kind].title)+" • Lv "+str(n.get_meta("level",1))
	building_column.add_child(title)
	if kind=="tower":
		var slots:=make_label(15)
		slots.text="Archers: %d / %d • +1 slot per upgrade" % [tower_occupants(n),tower_capacity(n)]
		building_column.add_child(slots)
	if kind=="house":
		var occupants:=make_label(15)
		occupants.text="Residents & workers: %d / 20" % house_members(n)
		building_column.add_child(occupants)
	if n.get_meta("under_construction",false):
		var working:=make_label(16)
		active_job_label=working
		working.text="Project in progress"
		working.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		building_column.add_child(working)
		for j in build_jobs:
			if j.node==n and j.kind!="demolish":
				building_column.add_child(make_button("Cancel work (50% refund)",func():cancel_build_job(j)))
				break
		building_column.add_child(make_button("Close",func():building_panel.hide()))
		building_panel.show()
		return
	var stats:=make_label(15)
	stats.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var lv:int=n.get_meta("level",1)
	if kind=="tower": stats.text="Capacity %d → %d archers" % [lv,lv+1]
	elif kind=="warehouse": stats.text="Storage +%d → +%d each" % [150*lv,150*(lv+1)]
	elif kind=="castle": stats.text="Durability %d → %d" % [castle_max,castle_max+150] if lv<5 else "Maximum castle level"
	elif kind in ["barracks","archery","monastery"]:
		training_queue_label=stats
		stats.text="Training queue: %d/4\n%s" % [recruit_queue.size(),", ".join(recruit_queue)]
	elif kind=="fire_stand": stats.text="Animated flame • illuminates nearby ground at dusk and night"
	else: stats.text="Level %d • Next level %d" % [lv,lv+1] if lv<castle_level else "Upgrade castle to unlock next level"
	building_column.add_child(stats)
	if n==castle:
		var info:=make_label(15)
		info.text="HP %d / %d" % [castle_hp,castle_max]
		building_column.add_child(info)
		if castle_level<5:
			var cost: Array=CASTLE_COST[castle_level]
			var btn:=make_button("Upgrade: %dg %dw %ds" % cost,request_castle_upgrade)
			btn.disabled=castle_upgrade_pending
			building_column.add_child(btn)
		var hire:=make_button("Recruit worker (35g / 20f)",hire_worker)
		hire.disabled=workers>=castle_level+1 or civilians<=1
		building_column.add_child(hire)
		var repair:=make_button("Repair castle (20w)",func():
			if phase!=Phase.WAVE and castle_hp<castle_max and wood>=20:
				wood-=20
				castle_hp=mini(castle_max,castle_hp+100)
				open_building(castle))
		building_column.add_child(repair)
		if castle_upgrade_pending:
			var progress:=make_label(14)
			progress.text="Upgrade in progress"
			building_column.add_child(progress)
	else:
		var durability:=make_label(15)
		durability.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		durability.text="Durability %d / %d%s" % [building_dragon_hp(n),building_dragon_max(n)," • damaged, repair required" if n.get_meta("dragon_disabled",false) else ""]
		building_column.add_child(durability)
		if building_dragon_hp(n)<building_dragon_max(n):
			building_column.add_child(make_button("Repair damage (20w)",func():repair_dragon_building(n)))
		for role in TRAINS:
			var cost: Array=TRAINS[role]
			if cost[2]==kind:
				var btn:=make_button("%s · %dg/%df" % [ROLE_NAMES[role],cost[0],cost[1]],func():train(role))
				btn.disabled=castle_level<int(TROOP_UNLOCK[role]) or n.get_meta("dragon_disabled",false)
				btn.tooltip_text="Castle level "+str(TROOP_UNLOCK[role])
				btn.icon=rank_portrait(role,1)
				btn.expand_icon=true
				btn.add_theme_constant_override("icon_max_width",30)
				building_column.add_child(btn)
		if kind in ["barracks","archery","monastery"]:
			building_column.add_child(make_button("Troop cards • deploy",func():building_panel.hide();card_panel.show();refresh_cards()))
		if kind!="fire_stand": building_column.add_child(make_button("Upgrade (50g / 40w)",func():upgrade_building(n)))
		building_column.add_child(make_button("Relocate",func():
			if building_safe_to_change(n):
				move_building=n
				placing="relocate"
				building_panel.hide()
				notice("Choose a new clear location.")))
		building_column.add_child(make_button("Demolish…",func():
			var confirm:=ConfirmationDialog.new()
			confirm.dialog_text="Assign a builder to demolish "+SHOP[kind].title+"? Half base cost refunded after completion."
			hud.add_child(confirm)
			confirm.confirmed.connect(func():demolish_building(n);confirm.queue_free())
			confirm.canceled.connect(confirm.queue_free)
			confirm.popup_centered()))
	building_column.add_child(make_button("Close",func():building_panel.hide()))
	building_panel.show()

func hire_worker() -> void:
	if phase==Phase.WAVE or workers>=castle_level+1 or civilians<=1 or gold<35 or food<20:
		notice("Worker needs available adult, gold, food and castle capacity.");return
	for i in range(villagers.size()-1,-1,-1):
		if villagers[i].node.name.begins_with("VillagerChild"): continue
		villagers[i].node.queue_free()
		villagers.remove_at(i)
		civilians-=1
		gold-=35
		food-=20
		workers+=1
		add_worker(CASTLE_POS+Vector2(80,110),1)
		balance_homes()
		open_building(castle)
		return

func request_castle_upgrade() -> void:
	if castle_upgrade_pending or castle_level>=5 or phase==Phase.WAVE: return
	if free_builder().is_empty():
		notice("No builder available.");return
	var cost: Array=CASTLE_COST[castle_level]
	if gold<cost[0] or wood<cost[1] or stone<cost[2]:
		notice("Not enough resources.");return
	gold-=cost[0]
	wood-=cost[1]
	stone-=cost[2]
	castle_upgrade_pending=true
	castle_upgrade_time=60.0+float(castle_level-1)*40.0
	start_job(castle,"upgrade",castle_upgrade_time)
	notice("Castle upgrade in progress. Builder assigned.")
	open_building(castle)

func complete_castle_upgrade() -> void:
	castle_level+=1
	castle_upgrade_pending=false
	castle.set_meta("level",castle_level)
	castle_max+=150
	castle_hp=castle_max
	reputation+=20
	recolor_building(castle,castle_level)
	notice("Castle level "+str(castle_level)+" — new construction and troops unlocked!")
	

func recolor_building(n: Node2D, level: int) -> void:
	var sprite: Sprite2D=n.get_node_or_null("Sprite2D")
	if sprite==null or sprite.texture==null: return
	var color: String=["blue","yellow","purple","black"][clampi(level-1,0,3)]
	var path:=sprite.texture.resource_path
	for old in ["blue","yellow","purple","black","red"]:
		if path.contains("/"+old+"/"):
			path=path.replace("/"+old+"/","/"+color+"/")
			break
	if ResourceLoader.exists(path): sprite.texture=load(path)

func upgrade_building(n: Node2D) -> void:
	if n.get_meta("kind","")=="fire_stand": return
	var level: int=n.get_meta("level",1)
	if phase==Phase.WAVE or level>=castle_level or gold<50 or wood<40 or n.get_meta("under_construction",false) or free_builder().is_empty():
		notice("Needs higher castle level, free builder, peace and sufficient supplies.");return
	for t in troops:
		if is_instance_valid(t) and t.alive and t.has_meta("tower") and t.get_meta("tower")==n:
			notice("Recall tower guard before upgrading.");return
	gold-=50
	wood-=40
	start_job(n,"upgrade",float(BUILD_SECONDS[n.get_meta("kind")])+10.0)
	notice("Upgrade in progress. Builder assigned.")
	open_building(n)


func layout_atlas_red_marker() -> void:
	if not is_instance_valid(atlas_map_image) or not is_instance_valid(atlas_red_hit): return
	var image_size:=Vector2(atlas_map_image.texture.get_size())
	var scale_factor:=minf(atlas_map_image.size.x/image_size.x,atlas_map_image.size.y/image_size.y)
	if scale_factor<=0.0: return
	var origin:=(atlas_map_image.size-image_size*scale_factor)*0.5
	atlas_red_hit.position=origin+Vector2(2846,112)*scale_factor
	atlas_red_hit.size=Vector2(720,348)*scale_factor
	atlas_red_marker.size=Vector2(138,26)
	atlas_red_marker.position=atlas_red_hit.position+Vector2((atlas_red_hit.size.x-atlas_red_marker.size.x)*0.5,atlas_red_hit.size.y+3)

func open_world_map() -> void:
	if is_instance_valid(red_scout): red_scout.hide()
	if is_instance_valid(scout_overlay): scout_overlay.hide()
	map_seen=true
	map_overlay.show()
	layout_atlas_red_marker.call_deferred()
	building_panel.hide()
	card_panel.hide()
	shop_overlay.hide()

func build_red_scout() -> void:
	red_scout=ColorRect.new()
	red_scout.name="RedKingdomScout"
	red_scout.color=Color("131e26")
	red_scout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_overlay.add_child(red_scout)
	var panel:=hud_panel(red_scout,Vector2(25,20),Vector2(1230,680))
	var col:=VBoxContainer.new()
	panel.add_child(col)
	var heading:=make_label(25,Color("f1c776"))
	heading.text="RED KINGDOM  •  LEVEL 5  •  Independent rival"
	col.add_child(heading)
	var desc:=make_label(16)
	desc.text="Scout report: 53 defenders • 19 civilians and royalty • 8 workers. Select a district to inspect it."
	col.add_child(desc)
	var container:=SubViewportContainer.new()
	container.custom_minimum_size=Vector2(1194,525)
	container.stretch=true
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.add_child(container)
	red_scout_view=SubViewport.new()
	red_scout_view.world_2d=World2D.new()
	red_scout_view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	red_scout_view.gui_disable_input=true
	red_scout_view.size=Vector2i(1194,525)
	container.add_child(red_scout_view)
	var sea:=Polygon2D.new()
	sea.color=Color("47aba9")
	sea.z_index=-20
	sea.polygon=PackedVector2Array([Vector2(-5000,-5000),Vector2(5000,-5000),Vector2(5000,5000),Vector2(-5000,5000)])
	red_scout_view.add_child(sea)
	red_scout_view.add_child(RED_KINGDOM_SCENE.instantiate())
	red_scout_camera=Camera2D.new()
	red_scout_camera.zoom=Vector2.ONE*0.30
	red_scout_view.add_child(red_scout_camera)
	var buttons:=HBoxContainer.new()
	buttons.alignment=BoxContainer.ALIGNMENT_CENTER
	col.add_child(buttons)
	buttons.add_child(make_button("Overview",func():set_red_scout_camera(Vector2.ZERO,0.30)))
	buttons.add_child(make_button("Royal castle",func():set_red_scout_camera(Vector2(0,-395),0.70)))
	buttons.add_child(make_button("West district",func():set_red_scout_camera(Vector2(-900,-120),0.60)))
	buttons.add_child(make_button("East district",func():set_red_scout_camera(Vector2(1050,110),0.60)))
	buttons.add_child(make_button("Elite army",func():set_red_scout_camera(Vector2(-410,420),0.60)))
	buttons.add_child(make_button("Return to atlas",func():red_scout.hide()))
	red_scout.visibility_changed.connect(func():
		var kingdom:=red_scout_view.get_node("RedKingdom")
		kingdom.process_mode=Node.PROCESS_MODE_INHERIT if red_scout.is_visible_in_tree() else Node.PROCESS_MODE_DISABLED)
	red_scout.hide()

func set_red_scout_camera(at: Vector2, zoom_value: float) -> void:
	red_scout_camera.position=at
	red_scout_camera.zoom=Vector2.ONE*zoom_value
	red_scout_camera.reset_smoothing()

func build_enemy_scout() -> void:
	scout_overlay=ColorRect.new()
	scout_overlay.color=Color("131e26")
	scout_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_overlay.add_child(scout_overlay)
	var panel:=hud_panel(scout_overlay,Vector2(25,20),Vector2(1230,680))
	var col:=VBoxContainer.new()
	panel.add_child(col)
	scout_title=make_label(25,Color("f1c776"))
	col.add_child(scout_title)
	var desc:=make_label(16)
	desc.text="Live scout view • Enemy garrison • Read-only reconnaissance"
	col.add_child(desc)
	var container:=SubViewportContainer.new()
	container.custom_minimum_size=Vector2(1194,525)
	container.stretch=true;container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.add_child(container)
	scout_view=SubViewport.new()
	scout_view.world_2d=get_viewport().world_2d
	scout_view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	scout_view.gui_disable_input=true
	scout_view.size=Vector2i(1194,525)
	container.add_child(scout_view)
	scout_camera=Camera2D.new();scout_camera.zoom=Vector2.ONE*0.33
	scout_view.add_child(scout_camera)
	var buttons:=HBoxContainer.new();col.add_child(buttons)
	buttons.add_child(make_button("Overview",func():scout_camera.position=scout_land.global_position;scout_camera.zoom=Vector2.ONE*0.33))
	buttons.add_child(make_button("Garrison",func():scout_camera.position=scout_land.global_position+Vector2(0,130);scout_camera.zoom=Vector2.ONE*0.70))
	buttons.add_child(make_button("Return to atlas",func():scout_overlay.hide()))
	scout_overlay.visibility_changed.connect(sync_island_visibility)
	scout_overlay.hide()

func open_enemy_scout(faction: String) -> void:
	if not actual_islands.has(faction): return
	red_scout.hide()
	scout_land=actual_islands[faction]
	scout_title.text=ENEMY_TITLES[faction]+(" • Volcanic Dragon" if faction=="dragon" else " • "+str(island_garrisons[faction].size())+" visible defenders")
	scout_camera.position=scout_land.global_position
	scout_camera.zoom=Vector2.ONE*0.33
	scout_camera.make_current()
	scout_overlay.show()
	scout_overlay.move_to_front()
	sync_island_visibility()

func open_red_scout() -> void:
	if is_instance_valid(scout_overlay): scout_overlay.hide()
	set_red_scout_camera(Vector2.ZERO,0.30)
	red_scout.show()

func update_tutorial() -> void:
	if tutorial_done or not strategic_ready or kingdom_cinematic_active or not tutorial_intro_seen: return
	var previous:=tutorial_step
	match tutorial_step:
		0:
			if gathered>=10:
				tutorial_step=1
				gold=mini(storage,gold+40)
				wood=mini(storage,wood+40)
		1:
			if placed_count>0:
				tutorial_step=2
				gold=mini(storage,gold+20)
		2:
			if relocated_count>0:
				tutorial_step=3
				food=mini(storage,food+30)
		3:
			if trained_count>0: tutorial_step=4
		4:
			if deployed_count>0: tutorial_step=5
		5:
			if map_seen:
				tutorial_step=6
				notice("Practice defense: five goblins are assembling in the west. Prepare your guards.")
	if previous!=tutorial_step: task_complete("Tutorial objective complete")

func tutorial_objective() -> String:
	return ["Workers: collect and deposit 10 resources.","Open Shop: build a house or tower.","Select a new building: relocate it.","Select Barracks: train a warrior.","Open Troops: deploy a trained card.","Open Map: inspect enemy islands.","Practice invasion arrives in %ds · position guards." % ceili(practice_countdown)][clampi(tutorial_step,0,6)]


func build_hud() -> void:
	hud=CanvasLayer.new()
	hud.layer=10
	add_child(hud)
	var root:=Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	task_toast=hud_panel(root,Vector2(325,12),Vector2(380,42))
	task_toast.mouse_filter=Control.MOUSE_FILTER_IGNORE
	task_toast_label=make_label(16,Color("b7ecbc"))
	task_toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	task_toast_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	task_toast.add_child(task_toast_label)
	task_toast.hide()
	build_dragon_hud(root)
	resource_panel=hud_panel(root,Vector2(15,15),Vector2(250,45))
	var res_col:=VBoxContainer.new()
	resource_panel.add_child(res_col)
	var title_row:=HBoxContainer.new()
	res_col.add_child(title_row)
	storage_icon=hud_icon("Storage",28)
	title_row.add_child(storage_icon)
	top_label=make_label(19,Color("f1c776"))
	title_row.add_child(top_label)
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
	worker_icon_row=HBoxContainer.new()
	res_col.add_child(worker_icon_row)
	worker_icon_row.add_child(hud_icon("Workers",22))
	population_label=make_label(13)
	worker_icon_row.add_child(population_label)
	farm_label=make_label(12)
	farm_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	res_col.add_child(farm_label)
	daylight_label=make_label(14,Color("f1c776"))
	daylight_label.text=day_cycle.clock_text()
	res_col.add_child(daylight_label)
	var upper:=hud_panel(root,Vector2(850,15),Vector2(415,74))
	objective_label=make_label(16)
	objective_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size=Vector2(365,48)
	var objective_col:=VBoxContainer.new()
	upper.add_child(objective_col)
	var timer_row:=HBoxContainer.new()
	objective_col.add_child(timer_row)
	timer_icon=hud_icon("Timer",28)
	timer_row.add_child(timer_icon)
	objective_label.custom_minimum_size=Vector2(325,44)
	timer_row.add_child(objective_label)
	reputation_row=HBoxContainer.new()
	objective_col.add_child(reputation_row)
	reputation_row.add_child(hud_icon("Reputation",24))
	reputation_label=make_label(15,Color("f1c776"))
	reputation_row.add_child(reputation_label)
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
		if selected.rank>=4:
			notice("This soldier is at maximum rank.");return
		if camp_used()+1>camp_capacity():
			notice("Not enough camp slots for the next rank.")
			return
		if selected.experience>=10 and gold>=25:
			selected.experience-=10;gold-=25;selected.damage+=5;selected.max_hp+=15;selected.hp=selected.max_hp
			selected.rank+=1
			var role: String=selected.get_meta("role","warrior")
			var color: String=RANK_LABELS[selected.rank-1].to_lower()
			if role in ["warrior","archer"]:
				var new_frames: SpriteFrames=load("res://data/troops/upgrade_frames/"+role+"_"+color+".tres")
				if new_frames!=null:
					selected.sprite.sprite_frames=new_frames
					selected.sprite.play("idle")
			if role not in ["warrior","archer"]:
				selected.sprite.modulate=RANK_COLORS[selected.rank-1].lightened(0.35)
			notice(selected.unit_name+" promoted to Rank "+str(selected.rank)+".")
			refresh_roster()
		else:notice("Upgrade needs 10 XP and 25 gold."))
	var map_button:=make_button("MAP",open_world_map)
	map_button.icon=preload("res://assets/spritesheets/ui/icons/Map.png")
	map_button.expand_icon=true
	map_button.add_theme_constant_override("icon_max_width",30)
	audio_button=make_button("Audio on",toggle_audio)
	letter_button=make_button("LETTERS",open_letters)
	letter_button.icon=ROYAL_LETTER
	letter_button.expand_icon=true
	letter_button.add_theme_constant_override("icon_max_width",26)
	var work_button:=make_button("Workers",open_workers)
	var guide_button:=make_button("GUIDE",open_guide)
	var mission_button:=make_button("TASKS",open_missions)
	for b in [shop_button,troop_icon,map_button,work_button,recall_button,reinforce_button,guide_button,mission_button,audio_button,letter_button]:
		b.custom_minimum_size=Vector2(109,46)
		b.add_theme_font_size_override("font_size",15)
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
	var building_scroll:=ScrollContainer.new()
	building_scroll.custom_minimum_size=Vector2(265,400)
	building_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	building_panel.add_child(building_scroll)
	building_column=VBoxContainer.new()
	building_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	building_scroll.add_child(building_column)
	building_panel.hide()
	soldier_panel=hud_panel(root,Vector2(1000,145),Vector2(265,230))
	var sc:=VBoxContainer.new()
	soldier_panel.add_child(sc)
	soldier_stats=make_label(16)
	soldier_stats.custom_minimum_size=Vector2(228,160)
	soldier_stats.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	sc.add_child(soldier_stats)
	sc.add_child(make_button("Close",func():
		if is_instance_valid(selected): selected.selected=false
		selected=null
		soldier_panel.hide()))
	soldier_panel.hide()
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
	var categories:=HBoxContainer.new()
	shop_col.add_child(categories)
	for category in ["All","Homes","Economy","Military","Decorations"]:
		categories.add_child(make_button(category,func():filter_shop(category)))
	var grid:=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	var shop_scroll:=ScrollContainer.new()
	shop_scroll.custom_minimum_size=Vector2(650,332)
	shop_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	shop_col.add_child(shop_scroll)
	shop_scroll.add_child(grid)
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
		shop_items[kind]=btn
	shop_col.add_child(make_button("Close shop",func():shop_overlay.hide()))
	shop_overlay.hide()
	map_overlay=ColorRect.new()
	map_overlay.color=Color("131e26")
	map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(map_overlay)
	var map_panel:=hud_panel(map_overlay,Vector2(25,20),Vector2(1230,680))
	var map_col:=VBoxContainer.new()
	map_panel.add_child(map_col)
	var map_title:=make_label(25,Color("f1c776"))
	map_title.text="World atlas — Islands of the realm"
	map_col.add_child(map_title)
	var map_row:=HBoxContainer.new()
	map_col.add_child(map_row)
	var map_canvas:=Control.new()
	map_canvas.name="AtlasMapCanvas"
	map_canvas.custom_minimum_size=Vector2(795,515)
	map_row.add_child(map_canvas)
	atlas_map_image=TextureRect.new()
	atlas_map_image.name="MapWithRedKingdom"
	atlas_map_image.texture=preload("res://assets/spritesheets/ui/WorldMap_AllKingdoms.png")
	atlas_map_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	atlas_map_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	atlas_map_image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_canvas.add_child(atlas_map_image)
	atlas_map_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The atlas uses a static rendering of all six islands. The Red Kingdom
	# still has its independent live scout scene, opened via this hotspot.
	atlas_red_hit=Button.new()
	atlas_red_hit.name="RedKingdomMapHit"
	atlas_red_hit.focus_mode=Control.FOCUS_NONE
	atlas_red_hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	atlas_red_hit.tooltip_text="Red Kingdom — Level 5. Click to scout."
	atlas_red_hit.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	var island_hover:=StyleBoxFlat.new()
	island_hover.bg_color=Color(1,0.75,0.35,0.10)
	island_hover.border_color=Color("efcf86")
	island_hover.set_border_width_all(2)
	island_hover.set_corner_radius_all(5)
	atlas_red_hit.add_theme_stylebox_override("hover",island_hover)
	atlas_red_hit.add_theme_stylebox_override("pressed",island_hover)
	atlas_red_hit.pressed.connect(open_red_scout)
	map_canvas.add_child(atlas_red_hit)
	atlas_red_marker=make_button("Red Kingdom · Lv 5",open_red_scout)
	atlas_red_marker.name="RedKingdomMapMarker"
	atlas_red_marker.custom_minimum_size=Vector2(130,25)
	atlas_red_marker.add_theme_font_size_override("font_size",12)
	atlas_red_marker.add_theme_color_override("font_color",Color("ffb8a8"))
	atlas_red_marker.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	map_canvas.add_child(atlas_red_marker)
	map_canvas.resized.connect(layout_atlas_red_marker)
	layout_atlas_red_marker.call_deferred()
	var lore:=make_label(16)
	lore.custom_minimum_size=Vector2(340,0)
	lore.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lore.text="Blue Kingdom — Your home\nChoose an island below to scout its garrison."
	var lore_col:=VBoxContainer.new()
	map_row.add_child(lore_col)
	lore_col.add_child(lore)
	var red_preview:=TextureRect.new()
	red_preview.texture=preload("res://assets/spritesheets/buildings/castle/red/Castle.png")
	red_preview.custom_minimum_size=Vector2(180,120)
	red_preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	red_preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	red_preview.custom_minimum_size=Vector2(140,70)
	lore_col.add_child(red_preview)
	for faction in ["goblin","orc","elf","dragon"]:
		lore_col.add_child(make_button("Scout "+ENEMY_TITLES[faction],func():open_enemy_scout(faction)))
	lore_col.add_child(make_button("Scout Red Kingdom",open_red_scout))
	map_col.add_child(make_button("Close atlas",func():map_overlay.hide()))
	map_overlay.hide()
	build_red_scout()
	build_enemy_scout()
	build_guide(root)
	build_missions(root)
	build_letters(root)
	menu=make_overlay(root,"KINGDOM SIEGE","Chapter I  •  The Forest Rescue","A traveler enters the forest, saves the princess, and earns command of the village guard.","BEGIN CHAPTER",func():
		start_intro())
	result_panel=make_overlay(root,"CHAPTER COMPLETE","","","Play again",func():get_tree().reload_current_scene())
	result_panel.hide()
	var start_guide:=make_button("HOW TO PLAY",open_guide)
	start_guide.position=Vector2(570,50)
	menu.add_child(start_guide)
	var resume:=make_button("CONTINUE CHECKPOINT",load_checkpoint)
	resume.position=Vector2(535,100)
	resume.disabled=not FileAccess.file_exists(SAVE_FILE)
	menu.add_child(resume)
	guide_overlay.move_to_front()
	mission_overlay.move_to_front()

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
	update_dragon_hud()
	var strategic := phase==Phase.PREPARE or phase==Phase.WAVE
	var objective := ""
	match phase:
		Phase.MENU: objective="Chapter I — The Forest Rescue"
		Phase.APPROACH: objective="Find the princess in the forest clearing."
		Phase.RESCUE: objective="Defeat the goblins  •  Remaining: "+str(live_enemies())
		Phase.ESCORT: objective="Approach King Aldren to continue." if escort_arrived else "Follow Princess Elara to the castle. She waits if you fall behind."
		Phase.PREPARE: objective=("Scouts sighted "+active_wave_faction+" forces — prepare your defense!") if wave_preview else "Next invasion %02d:%02d" % [ceili(countdown)/60,ceili(countdown)%60]
		Phase.WAVE: objective=("Practice • Goblins remaining %d/5" % live_enemies()) if practice_active else ("Defend the castle • %s %d/4 • Enemies %d" % [active_wave_faction.capitalize(),wave,live_enemies()])
		_:objective="Kingdom Siege"
	if strategic and not tutorial_done and phase==Phase.PREPARE: objective="Scouts: western raiders approaching" if wave_preview else tutorial_objective()
	top_label.text="Castle Lv "+str(castle_level) if strategic else "HP %d/%d" % [hero.hp,hero.max_hp]
	var amounts: Array[int]=[gold,wood,stone,food,population()]
	var caps: Array[int]=[storage,storage,storage,storage,houses*20]
	var names: Array[String]=["Gold","Wood","Stone","Food","Population"]
	for i in range(5):
		resource_labels[i].get_parent().visible=strategic
		resource_bars[i].visible=strategic
		resource_labels[i].text="%s  %d / %d" % [names[i],amounts[i],caps[i]]
		resource_bars[i].max_value=caps[i]
		resource_bars[i].value=amounts[i]
	resource_panel.size=Vector2(250,300 if strategic else 45)
	daylight_label.visible=strategic
	storage_icon.visible=strategic
	worker_icon_row.visible=strategic
	timer_icon.visible=strategic
	reputation_row.visible=strategic
	reputation_label.text="Reputation %d  •  Castle %d/%d" % [reputation,castle_hp,castle_max]
	population_label.text="Builders %d/%d free • Villagers %d • Troops %d" % [maxi(0,workers-build_jobs.size()),workers,civilians,active_troops()]
	if is_instance_valid(training_queue_label) and training_queue_label.is_inside_tree():
		training_queue_label.text="Training queue: %d/4 · %ds\n%s" % [recruit_queue.size(),ceili(recruit_clock) if not recruit_queue.is_empty() else 0,", ".join(recruit_queue)]
	if is_instance_valid(active_job_label) and active_job_label.is_inside_tree() and is_instance_valid(selected_building):
		for j in build_jobs:
			if j.node==selected_building: active_job_label.text="%s · %ds left (%d%%)" % [str(j.kind).capitalize(),ceili(j.left),int(100.0*(1.0-j.left/j.total))]
	farm_label.visible=strategic
	farm_label.text="Farm: %d wheat / %d milk / %d wool / %d meat · %s" % [farm_stock.wheat,farm_stock.milk,farm_stock.wool,farm_stock.meat,herd_state.capitalize()]
	objective_label.text=objective
	status_label.text=status if status_time>0 else ("%s  •  Lv %d  •  HP %d/%d  •  XP %d" % [selected.unit_name,selected.rank,selected.hp,selected.max_hp,selected.experience] if is_instance_valid(selected) and selected.alive else ("Queue: "+str(recruit_queue.size())+"  |  Troops: drag to deploy  •  Pan: edge / middle mouse  •  Zoom: pinch / wheel" if strategic else "Explore the forest clearing."))
	letter_button.text="MAIL (1)" if letter_pending else "LETTERS"
	bottom.visible=strategic and strategic_ready and (not wave_camera_locked or kingdom_cinematic_active)
	instructions.visible=not strategic
	instructions.text="WASD / arrows: move     Space: attack     Q: guard     E: dialogue     F1: Guide"
	recall_button.disabled=not is_instance_valid(selected) or not selected.alive or selected.get_meta("assignment","camp") in ["camp","return","climb","descend"]
	reinforce_button.disabled=not is_instance_valid(selected) or not selected.alive
	hud.get_child(0).get_node("RosterPanel").visible=false
	if not strategic:
		building_panel.hide()
		card_panel.hide()
	soldier_panel.visible=strategic and is_instance_valid(selected) and selected.alive and not building_panel.visible and not card_panel.visible
	if soldier_panel.visible:
		soldier_stats.text="%s · %s R%d\nHP %d/%d · Damage %d\nXP %d · Morale %d%%\nDefeats %d · Waves survived %d\nCamp space %d · Post: %s" % [selected.unit_name,ROLE_NAMES[selected.get_meta("role","warrior")],selected.rank,selected.hp,selected.max_hp,selected.damage,selected.experience,int(selected.morale),selected.kills,selected.battles_survived,selected.rank,selected.get_meta("assignment","camp")]
	if is_instance_valid(slot_display): slot_display.text="Training camp: %d / %d slots  •  Drag a card onto the map" % [camp_used(),camp_capacity()]

func build_guide(root: Control) -> void:
	guide_overlay=ColorRect.new()
	guide_overlay.color=Color("111c25")
	guide_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(guide_overlay)
	var panel:=hud_panel(guide_overlay,Vector2(160,55),Vector2(960,610))
	var col:=VBoxContainer.new()
	panel.add_child(col)
	var title:=make_label(27,Color("f1c776"))
	title.text="Field manual — How to play"
	col.add_child(title)
	var row:=HBoxContainer.new()
	col.add_child(row)
	var nav_col:=VBoxContainer.new()
	row.add_child(nav_col)
	guide_body=RichTextLabel.new()
	guide_body.custom_minimum_size=Vector2(680,475)
	guide_body.bbcode_enabled=true
	guide_body.add_theme_font_size_override("normal_font_size",19)
	row.add_child(guide_body)
	var pages: Dictionary={
		"Controls":"[b]Forest rescue[/b]\nWASD or arrows to move. Space attacks, Q guards. E or Continue reveals and advances dialogue. Follow Elara to the castle.\n\n[b]Kingdom view[/b]\nEdge pan or hold middle mouse and drag. Pinch or use mouse wheel to zoom. Use diagonal slopes to change elevation. Cliff walls are blocked both uphill and downhill, for all walking units. Click a building, soldier, tree, deposit or sheep. P pauses or resumes. F1 opens this guide. F5 saves a peaceful checkpoint (no pending jobs). Continue from the title menu.",
		"Tutorial":"Gather 10 units, construct a building, relocate it, train a soldier, deploy a rank-specific card, open the map. Then automatically face a practice invasion of five goblins. Position a patrol and archers first; after victory the ten-minute invasion timer begins.",
		"Resources":"Workers harvest and drop supplies, carry full loads to the castle doorway, stay inside one second and exit. Warehouses expand storage only. Click a tree, gold or stone deposit and assign a specific worker or nearest available worker. Click sheep to collect milk or wool. Workers button opens individual orders and priorities. Trees regrow in 180s if the land remains clear. Gold and stone deposits disappear when mined; visible sizes yield different quantities. Trees yield different amounts by size and regrow. Farm food shares storage; sheep produce wool and milk and reproduce with food. Wool is tracked separately. Shepherds gather the flock, lead them to grass, graze for 60 seconds, and return to the farm for 30 seconds. Grazing improves wool harvests.",
		"Buildings":"Use Shop and click clear green ground. One worker per project; construction and upgrade timers begin immediately. Builders choose nearby reachable perimeter tiles. Hover progress text above a building. Attacks pause jobs. Relocate finished buildings, upgrade to castle level, demolish by assigning a builder to dismantle the building; half base cost is refunded after work finishes. Houses list assigned inhabitants. Residents explore the kingdom and return home to shelter. Starter castle, camp, range and farm are protected from relocation/demolition. Buy Fire stands in Shop → Decorations. They animate after construction and illuminate the village at dusk and night. The four-minute day/night cycle pauses with the game.",
		"Troops":"Train with gold and food at a barracks or range. Requires an adult villager and free camp slots. Rank tabs split Blue R1, Yellow R2, Purple R3 and Black R4. Drag a card to assign a post; click a soldier and Recall to return to camp. Rank consumes that many camp slots. Archers may deploy onto finished towers, with one slot per tower level.",
		"Combat":"Defend the village from goblins (west), orcs (east), elves (north) and the Volcanic Dragon (south). The southern Volcanic Dragon is a boss: archers and siege can hit it in flight; melee can attack during its grounded phase. Orange circles and cones warn of fireballs, breath, dives and gusts. Fire patches burn for a few seconds. Spread your ranged guards; repair damaged buildings. Ground factions establish growing camps; select a camp to attack it and reclaim territory. Place heavy troops nearby, archers behind, guard farm and castle. Soldiers earn XP from victories and survival. Low-morale soldiers retreat. Use Rally formation on a rank tab to place a front line and ranged support. Injured camp soldiers recover with food when a monastery is operating. Workers shelter during raids.",
		"Castle & map":"Upgrade the castle to unlock troop types and construction. Level 2 unlocks quarry, warehouse and more workers. Higher levels unlock cavalry, axe warriors and siege troops. Red Kingdom is the final campaign rival (future chapter). Open Map and Scout Red Kingdom to inspect its independent level-five garrison. Red is never a player upgrade.",
		"Missions":"Tasks opens optional objectives and claimed rewards. The tutorial rewards are automatic. After four faction waves Chapter I ends. After the tutorial, scout a western goblin outpost via Tasks, deploy troops, defeat the guards and claim it. A one-time merchant trade helps if short of gold. Couriers deliver resource-for-troop offers to LETTERS. Accept or decline at your discretion."
	}
	for k in pages: nav_col.add_child(make_button(k,func():guide_body.text=pages[k]))
	guide_body.text=pages.Controls
	col.add_child(make_button("Close guide",func():guide_overlay.hide()))
	guide_overlay.hide()

func open_guide() -> void:
	guide_overlay.show()
	guide_overlay.move_to_front()

func build_missions(root: Control) -> void:
	mission_overlay=ColorRect.new()
	mission_overlay.color=Color("111c25")
	mission_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(mission_overlay)
	var panel:=hud_panel(mission_overlay,Vector2(225,55),Vector2(830,610))
	var col:=VBoxContainer.new()
	panel.add_child(col)
	var h:=make_label(26,Color("f1c776"))
	h.text="Kingdom tasks & council reports"
	col.add_child(h)
	mission_text=RichTextLabel.new()
	mission_text.bbcode_enabled=true
	mission_text.custom_minimum_size=Vector2(760,305)
	mission_text.add_theme_font_size_override("normal_font_size",19)
	col.add_child(mission_text)
	col.add_child(make_button("Claim completed rewards",claim_missions))
	var outpost_button:=make_button("Scout western outpost",start_outpost)
	col.add_child(outpost_button)
	col.add_child(make_button("Merchant: trade 30 wood for 45 gold",trade_merchant))
	col.add_child(make_button("Save peaceful checkpoint",save_checkpoint))
	col.add_child(make_button("Close",func():mission_overlay.hide()))
	mission_overlay.hide()

func mission_data() -> Array:
	return [
		["Supply stores", "Quartermaster: deliver 60 resources.",gathered>=60,60,40],
		["New quarters","Chief Builder: finish two buildings.",placed_count>=2,50,60],
		["Royal growth","King: reach Castle 2.",castle_level>=2,100,60],
		["Ready the guard","Scout: train three soldiers.",trained_count>=3,80,40],
		["Safe passage","Princess: deploy three troop cards.",deployed_count>=3,40,80]
	]

func open_missions() -> void:
	var out: String=""
	for m in mission_data():
		var state: String="Claimed" if mission_claimed.has(m[0]) else ("Ready to claim" if m[2] else "In progress")
		out+="[b]%s[/b] — %s\n%s | Reward %dg + %dw\n\n" % [m[0],state,m[1],m[3],m[4]]
	out+="[b]Western outpost[/b] — "+("Captured" if outpost_captured else ("Clear guards, deploy a soldier near the hut" if outpost_started else "Available after tutorial"))+"\n"
	out+="[b]Merchant[/b] — "+("Trade used" if merchant_used else "30 wood → 45 gold (one-time trade)")
	mission_text.text=out
	mission_overlay.show()
	mission_overlay.move_to_front()

func claim_missions() -> void:
	for m in mission_data():
		if m[2] and not mission_claimed.has(m[0]) and gold+int(m[3])<=storage and wood+int(m[4])<=storage:
			mission_claimed[m[0]]=true
			gold+=int(m[3])
			wood+=int(m[4])
			reputation+=5
			task_complete("Mission reward collected")
	open_missions()

func base_by_id(id: int) -> Dictionary:
	for base in enemy_bases:
		if base.id==id: return base
	return {}

func nearby_enemy_base(point: Vector2, radius: float) -> Dictionary:
	var result:Dictionary={}
	var best:=radius
	for base in enemy_bases:
		if base.captured or not is_instance_valid(base.node): continue
		var dist:float=point.distance_to(base.node.global_position)
		if dist<best: best=dist;result=base
	return result

func create_enemy_base(faction: String, desired: Vector2, parent_id: int=-1) -> Dictionary:
	if faction=="dragon": return {}
	var spot:=Vector2.INF
	var origin:=nearest_cell(castle_approach())
	if origin==INVALID_CELL: return {}
	# Choose a real clearing, rather than placing a hut on a tree or cliff.
	var candidates:Array[Vector2]=[]
	for y in range(-7,8):
		for x in range(-7,8):
			var at:=nav_world(grid_cell(desired)+Vector2i(x,y))
			if not valid_ground(at) or static_components.get(grid_cell(at),-1)!=static_components.get(origin,-2): continue
			if elevation_type(at)>=10 or at.distance_to(CASTLE_POS)<270 or not nearby_enemy_base(at,240).is_empty(): continue
			if occupied(at,110) or not nearby_resources(at,58).filter(func(item):return item.ready).is_empty(): continue
			var clear:=true
			for offset in [Vector2(-32,-24),Vector2(32,-24),Vector2(-32,20),Vector2(32,20)]:
				if not valid_ground(at+offset) or elevation_type(at+offset)!=elevation_type(at): clear=false;break
			if clear: candidates.append(at)
	candidates.sort_custom(func(x,y):return x.distance_squared_to(desired)<y.distance_squared_to(desired))
	for i in range(mini(8,candidates.size())):
		if not terrain_path(origin,grid_cell(candidates[i])).is_empty(): spot=candidates[i];break
	if spot==Vector2.INF: return {}
	var scene:PackedScene=preload("res://scenes/buildings/enemy/goblin_hut.tscn") if faction=="goblin" else (preload("res://scenes/buildings/enemy/orc_cave.tscn") if faction=="orc" else TREES[1])
	var n:=place_scene(scene,spot,0.78)
	base_serial+=1
	n.set_meta("enemy_base_id",base_serial)
	update_building_navigation(n)
	var marker:=Line2D.new()
	marker.closed=true
	marker.width=2.5
	marker.default_color=Color("e88c67")
	for i in range(40): marker.add_point(Vector2.from_angle(i*TAU/40)*108)
	n.add_child(marker)
	var label:=make_label(16,Color("f6d5a0"))
	label.position=Vector2(-78,-112)
	label.add_theme_constant_override("outline_size",5)
	label.add_theme_color_override("font_outline_color",Color("342820"))
	n.add_child(label)
	var base:Dictionary={"id":base_serial,"node":n,"faction":faction,"hp":90 if faction=="goblin" else 120,"max_hp":90 if faction=="goblin" else 120,"captured":false,"clock":65.0,"level":1,"label":label,"marker":marker,"parent":parent_id,"guards":[]}
	enemy_bases.append(base)
	update_base_label(base)
	for offset in [Vector2(-52,62),Vector2(52,62)]:
		var p:=approach_spawn(spot+offset,castle_approach())
		if p!=Vector2.INF:
			var e:=spawn_faction_enemy(faction,p)
			e.set_meta("enemy_base_id",base.id)
			e.set_meta("outpost_guard",true)
			e.home=p
			base.guards.append(e)
	notice(faction.capitalize()+" outpost established! Select its base to organize an attack.")
	return base

func update_base_label(base: Dictionary) -> void:
	var value:="%s camp Lv%d • %d HP" % [base.faction.capitalize(),base.level,base.hp]
	if base.label.text!=value: base.label.text=value

func enemy_base_guard_ai(e: Actor) -> void:
	var base:=base_by_id(int(e.get_meta("enemy_base_id")))
	if base.is_empty() or base.captured:
		e.drive(Vector2.ZERO);return
	var target:Actor=null
	var best:=230.0
	for t in troops:
		if is_instance_valid(t) and t.alive and t.global_position.distance_to(e.global_position)<best:
			var dist:=t.global_position.distance_to(base.node.global_position)
			if dist<360:
				best=e.global_position.distance_to(t.global_position);target=t
	if target!=null:
		if e.position.distance_to(target.position)<=e.reach:
			e.drive(Vector2.ZERO);e.attack(target)
		else: navigate(e,target.position,e.reach*0.8)
	elif e.position.distance_to(e.home)>18: navigate(e,e.home,10)
	else: e.drive(Vector2.ZERO)

func update_enemy_bases(delta: float) -> void:
	if not tutorial_done: return
	for base in enemy_bases.duplicate():
		if base.captured or not is_instance_valid(base.node): continue
		update_base_label(base)
		base.clock-=delta
		if base.clock>0: continue
		base.clock=65.0
		base.level=mini(4,int(base.level)+1)
		base.max_hp+=20
		base.hp=mini(int(base.max_hp),int(base.hp)+15)
		base.marker.scale=Vector2.ONE*(1.0+0.2*float(base.level-1))
		reputation=maxi(0,reputation-2)
		var living:=0
		for e in base.guards:
			if is_instance_valid(e) and e.alive: living+=1
		if living<3:
			var spot:=approach_spawn(base.node.position+Vector2(70,75),castle_approach())
			if spot!=Vector2.INF:
				var e:=spawn_faction_enemy(base.faction,spot,true)
				e.set_meta("enemy_base_id",base.id)
				e.set_meta("outpost_guard",true)
				base.guards.append(e)
		var count:=0
		for other in enemy_bases:
			if not other.captured and other.faction==base.faction: count+=1
		if count<3 and base.level>=2:
			var direction:Vector2=(CASTLE_POS-base.node.position).normalized()
			for offset in [direction*340,direction.rotated(0.65)*340,direction.rotated(-0.65)*340]:
				if not create_enemy_base(base.faction,base.node.position+offset,base.id).is_empty(): break
		notice(base.faction.capitalize()+" influence is expanding. Clear their outposts to protect your territory.")

func destroy_enemy_base(base: Dictionary, victor: Actor) -> void:
	if base.captured: return
	base.captured=true
	for e in base.guards:
		if is_instance_valid(e) and e.alive:
			e.alive=false
			e.queue_free()
	if is_instance_valid(victor):
		victor.experience+=25
	gold=mini(storage,gold+75)
	wood=mini(storage,wood+50)
	stone=mini(storage,stone+20)
	reputation+=12
	update_building_navigation(base.node,false)
	base.node.hide()
	base.node.queue_free()
	notice("Enemy camp cleared! +75 gold, +50 wood, +20 stone, +25 troop XP.")
	task_complete("Enemy camp cleared · reward and XP")
	refresh_roster()
	building_panel.hide()

func open_enemy_base(base: Dictionary) -> void:
	for child in building_column.get_children():
		building_column.remove_child(child);child.queue_free()
	selected_building=null
	var title:=make_label(19,Color("ffb985"))
	title.text=base.faction.capitalize()+" outpost Lv "+str(base.level)
	building_column.add_child(title)
	var info:=make_label(15)
	info.text="HP %d/%d • Expands in %ds
Reward: 75 gold / 50 wood / 20 stone
Deploy troops within reach to attack." % [base.hp,base.max_hp,ceili(base.clock)]
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	building_column.add_child(info)
	building_column.add_child(make_button("Attack • choose troop cards",func():
		camera_goal=base.node.global_position
		building_panel.hide()
		card_panel.show();refresh_cards()
		notice("Drop troops on clear land beside the camp. They attack its defenders and structure.")))
	building_column.add_child(make_button("Close",func():building_panel.hide()))
	building_panel.show()

func update_messenger(delta: float) -> void:
	if phase!=Phase.PREPARE or wave_preview or not strategic_ready or not tutorial_done or letter_pending or letter_index>=LETTER_OFFERS.size(): return
	if is_instance_valid(messenger):
		if walk_npc(messenger,castle_approach()+Vector2(45,12),145,delta):
			messenger.queue_free()
			messenger=null
			letter_pending=true
			notice("A royal courier delivered a letter. Open LETTERS to respond.")
		return
	letter_clock-=delta
	if letter_clock>0: return
	var spawn:=approach_spawn(CASTLE_POS+Vector2(-320,160),castle_approach())
	if spawn==Vector2.INF: letter_clock=8.0;return
	messenger=make_npc("VillagerMan",spawn,52)
	messenger.name="RoyalMessenger"
	var badge:=Sprite2D.new()
	badge.texture=ROYAL_LETTER
	badge.scale=Vector2.ONE*0.7
	badge.position=Vector2(0,-62)
	messenger.add_child(badge)
	var nameplate:=make_label(12,Color("fff0b4"))
	nameplate.text="Courier"
	nameplate.position=Vector2(-24,-88)
	messenger.add_child(nameplate)
	notice("A royal courier is approaching the castle.")

func open_letters() -> void:
	if not is_instance_valid(letter_panel): return
	if not letter_pending or letter_index>=LETTER_OFFERS.size():
		letter_text.text="No unread letters. Couriers visit after the defense tutorial."
		letter_accept.hide();letter_decline.hide()
	else:
		var offer:Dictionary=LETTER_OFFERS[letter_index]
		letter_text.text="Seal of "+offer.sender+"

“"+offer.text+"”

Offer: %d %s for %d %s.
Foreign recruits arrive at camp and do not consume local adult villagers." % [offer.cost,offer.resource,offer.count,ROLE_NAMES[offer.role]]
		letter_accept.show();letter_decline.show()
	letter_panel.show()
	letter_panel.move_to_front()

func accept_letter() -> void:
	if not letter_pending or letter_index>=LETTER_OFFERS.size() or phase!=Phase.PREPARE: return
	var offer:Dictionary=LETTER_OFFERS[letter_index]
	var funds:int=gold if offer.resource=="gold" else (wood if offer.resource=="wood" else food)
	if funds<offer.cost or camp_used()+int(offer.count)>camp_capacity() or population()+active_troops()+recruit_queue.size()+int(offer.count)>houses*20:
		notice("Not enough resources, population or training camp space.");return
	match offer.resource:
		"gold": gold-=int(offer.cost)
		"wood": wood-=int(offer.cost)
		"food": food-=int(offer.cost)
	for i in range(int(offer.count)):
		var soldier:=recruit_actor(offer.role,TRAIN_CAMP+Vector2(35*i,100))
		soldier.set_meta("origin_kingdom",offer.sender)
	reputation+=3
	notice("Agreement accepted. Allied troops joined your camp.")
	task_complete("Royal exchange complete")
	close_letter_offer()

func close_letter_offer() -> void:
	letter_pending=false
	letter_index+=1
	letter_clock=140.0
	letter_panel.hide()

func build_letters(root: Control) -> void:
	letter_panel=hud_panel(root,Vector2(365,130),Vector2(550,360))
	var col:=VBoxContainer.new()
	letter_panel.add_child(col)
	var heading:=make_label(25,Color("f1c776"))
	heading.text="Royal correspondence"
	col.add_child(heading)
	var seal:=TextureRect.new()
	seal.texture=ROYAL_LETTER;seal.custom_minimum_size=Vector2(48,48)
	seal.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(seal)
	letter_text=make_label(17)
	letter_text.custom_minimum_size=Vector2(485,180)
	letter_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(letter_text)
	letter_accept=make_button("Accept exchange",accept_letter)
	letter_decline=make_button("Decline offer",close_letter_offer)
	col.add_child(letter_accept);col.add_child(letter_decline)
	col.add_child(make_button("Close",func():letter_panel.hide()))
	letter_panel.hide()


func start_outpost() -> void:
	if not tutorial_done or phase!=Phase.PREPARE or wave_preview:
		notice("Complete the tutorial and wait for peaceful preparation.")
		return
	for base in enemy_bases:
		if not base.captured:
			mission_overlay.hide()
			camera_goal=base.node.position
			strategic_zoom=1.15
			open_enemy_base(base)
			return
	if outpost_captured: return
	if not outpost_started:
		var spot:=nav_world(nearest_cell(goblin_entry+Vector2(200,120)))
		if not valid_ground(spot): return
		outpost=place_scene(preload("res://scenes/buildings/enemy/goblin_hut.tscn"),spot,0.8)
		outpost_started=true
		outpost_label=make_label(18,Color("ffe1a0"))
		outpost_label.position=Vector2(-75,-110)
		outpost_label.text="Goblin outpost"
		outpost.add_child(outpost_label)
		for offset in [Vector2(-65,55),Vector2(65,65)]:
			var c:=nearest_cell(spot+offset)
			var e:=spawn_enemy(GOBLIN,nav_world(c))
			e.set_meta("outpost_guard",true)
			outpost_guards.append(e)
	mission_overlay.hide()
	camera_goal=outpost.position
	strategic_zoom=1.15
	notice("Deploy a guard squad and clear this outpost. Claim it by standing nearby.")

func update_outpost() -> void:
	if not outpost_started or outpost_captured or not is_instance_valid(outpost): return
	for e in outpost_guards:
		if is_instance_valid(e) and e.alive: return
	for t in troops:
		if is_instance_valid(t) and t.alive and t.position.distance_to(outpost.position)<115:
			outpost_captured=true
			outpost_label.text="Blue territory"
			outpost_label.modulate=Color("a5d4ff")
			outpost.modulate=Color("a6c9fa")
			gold=mini(storage,gold+100)
			wood=mini(storage,wood+80)
			reputation+=20
			notice("Outpost captured! +100 gold, +80 wood, +20 reputation.")
			break

func trade_merchant() -> void:
	if merchant_used or not tutorial_done or phase!=Phase.PREPARE or wood<30 or gold+45>storage: return
	wood-=30
	gold+=45
	merchant_used=true
	open_missions()

func save_checkpoint() -> void:
	if phase!=Phase.PREPARE or not strategic_ready or wave_preview or not build_jobs.is_empty() or not recruit_queue.is_empty() or (outpost_started and not outpost_captured) or enemy_bases.any(func(b):return not b.captured):
		notice("Save only in peace with no building, training or active outposts.")
		return
	var buildings_data: Array=[]
	for b in buildings:
		if b.get_meta("built",true):
			buildings_data.append({"kind":b.get_meta("kind"),"position":b.position,"level":b.get_meta("level",1),"original":str(b.name) if b.get_parent()==map_layout.get_node("Buildings") else "","dragon_hp":building_dragon_hp(b)})
	var troop_data: Array=[]
	for t in troops:
		if not is_instance_valid(t) or not t.alive: continue
		troop_data.append({"role":t.get_meta("role","warrior"),"name":t.unit_name,"rank":t.rank,"xp":t.experience,"hp":t.hp,"max_hp":t.max_hp,"damage":t.damage,"morale":t.morale,"kills":t.kills,"battles":t.battles_survived,"order":t.order,"assignment":t.get_meta("assignment","camp")})
	var resource_data: Array=[]
	for r in resources:
		resource_data.append({"ready":r.ready,"regrow":r.regrow,"remaining":r.get("remaining",1)})
	var drop_data: Array=[]
	for d in drops: drop_data.append({"kind":d.kind,"position":d.position,"amount":d.amount})
	for w in worker_nodes:
		if int(w.get("carry",0))>0: drop_data.append({"kind":w.carry_kind,"position":castle_approach() if w.has("delivery_state") else w.node.position,"amount":w.carry})
	var state: Dictionary={"format":1,"gold":gold,"wood":wood,"stone":stone,"food":food,"castle_level":castle_level,"castle_hp":castle_hp,"castle_max":castle_max,"reputation":reputation,"workers":workers,"civilians":civilians,"sheep_count":sheep_nodes.size(),"wave":wave,"countdown":countdown,"tutorial_step":tutorial_step,"tutorial_done":tutorial_done,"gathered":gathered,"placed":placed_count,"relocated":relocated_count,"trained":trained_count,"deployed":deployed_count,"map_seen":map_seen,"farm_stock":farm_stock,"missions":mission_claimed,"outpost_captured":outpost_captured,"merchant_used":merchant_used,"letter_index":letter_index,"letter_pending":letter_pending,"letter_clock":letter_clock,"buildings":buildings_data,"troops":troop_data,"resources":resource_data,"drops":drop_data}
	state["world_time"]=day_cycle.elapsed
	var f:=FileAccess.open(SAVE_FILE,FileAccess.WRITE)
	if f==null:
		notice("Could not save checkpoint.")
		return
	f.store_var(state)
	f.close()
	notice("Peaceful checkpoint saved.")
	if mission_overlay.visible:
		mission_text.text+="\n[b]Checkpoint saved.[/b]"

func load_checkpoint() -> void:
	if phase!=Phase.MENU: return
	var f:=FileAccess.open(SAVE_FILE,FileAccess.READ)
	if f==null: return
	var data: Variant=f.get_var(false)
	f.close()
	if not data is Dictionary or data.get("format",0)!=1: return
	day_cycle.set_elapsed(float(data.get("world_time",0.0)))
	daylight_label.text=day_cycle.clock_text()
	var originals: Dictionary={}
	for b in buildings: originals[str(b.name)]=b
	var kept: Array[Node2D]=[]
	for d in data.buildings:
		var b: Node2D=originals.get(d.original)
		if b==null: b=register_building(d.kind,d.position)
		else:
			var offset:Vector2=d.position-b.position
			if b.has_meta("collision"): b.get_meta("collision").position+=offset
			b.position=d.position
		b.set_meta("level",d.level)
		recolor_building(b,d.level)
		b.set_meta("dragon_hp",clampi(int(d.get("dragon_hp",building_dragon_max(b))),0,building_dragon_max(b)))
		b.set_meta("dragon_disabled",building_dragon_hp(b)<=0)
		update_dragon_building_tint(b)
		kept.append(b)
	for b in buildings.duplicate():
		if b in kept: continue
		buildings.erase(b)
		tower_nodes.erase(b)
		if b.has_meta("collision"):
			b.get_meta("collision").process_mode=Node.PROCESS_MODE_DISABLED
			b.get_meta("collision").queue_free()
		b.hide()
		b.queue_free()
	obstacles.clear()
	for b in buildings: obstacles.append(b.position)
	recount_buildings()
	gold=data.gold;wood=data.wood;stone=data.stone;food=data.food
	castle_level=data.castle_level;castle_hp=data.castle_hp;castle_max=data.castle_max
	castle.set_meta("level",castle_level)
	recolor_building(castle,castle_level)
	reputation=data.reputation;wave=data.wave;countdown=data.countdown
	worker_preference="auto"
	for w in worker_nodes: w.node.queue_free()
	worker_nodes.clear()
	workers=data.workers
	for i in range(workers): add_worker(CASTLE_POS+Vector2(70+i*14,110),0 if i==0 else 1)
	for v in villagers: v.node.queue_free()
	villagers.clear()
	civilians=data.civilians
	for i in range(civilians):
		add_villager("VillagerChild" if i==0 else ("VillagerMan" if i%2==0 else "VillagerWoman"),NPC_HOUSE+Vector2(i*15,95),35 if i==0 else 48)
	for sheep in sheep_nodes: sheep.queue_free()
	sheep_nodes.clear()
	for i in range(data.sheep_count):
		sheep_nodes.append(place_scene(SHEEP,FARM_POS+Vector2(70+(i%4)*35,100+(i/4)*35),0.75))
	add_farm_sources()
	for i in range(mini(resources.size(),data.resources.size())):
		var r:Dictionary=resources[i]
		var saved:Dictionary=data.resources[i]
		r.ready=saved.ready;r.regrow=saved.regrow;r.remaining=1 if r.ready else 0
		if is_instance_valid(r.node): r.node.visible=r.ready
		if r.has("collision"): r.collision.process_mode=Node.PROCESS_MODE_INHERIT if r.ready else Node.PROCESS_MODE_DISABLED
	for d in data.drops: make_resource_drop(d.kind,d.position-Vector2(24,16),d.amount)
	for e in enemies: e.queue_free()
	enemies.clear()
	hero.hide();hero.activity=false;hero.collision_layer=0;hero.collision_mask=0
	princess.hide();king.hide()
	phase=Phase.PREPARE
	overview=true;strategic_ready=true
	camera_goal=VILLAGE_VIEW;camera.position=camera_goal;camera.zoom=Vector2.ONE*strategic_zoom
	rebuild_navigation()
	balance_homes()
	for entry in villagers+worker_nodes:
		if not valid_ground(entry.node.global_position): entry.node.global_position=entry.home
	for d in data.troops:
		var t:=recruit_actor(d.role,TRAIN_CAMP+Vector2(rng.randf_range(-45,45),90))
		t.unit_name=d.name;t.rank=clampi(int(d.rank),1,RANK_LABELS.size());t.experience=d.xp;t.hp=d.hp;t.max_hp=d.max_hp;t.damage=d.damage;t.morale=d.morale;t.kills=d.kills;t.battles_survived=d.battles
		if t.rank>1:
			if d.role in ["warrior","archer"]:
				t.sprite.sprite_frames=load("res://data/troops/upgrade_frames/"+d.role+"_"+RANK_LABELS[t.rank-1].to_lower()+".tres")
				t.sprite.play("idle")
			else: t.sprite.modulate=RANK_COLORS[t.rank-1].lightened(0.35)
		if d.assignment in ["deploy","patrol","tower"]:
			var target:Vector2=d.order
			if d.assignment=="tower":
				for tower in tower_nodes:
					if tower.position.distance_to(target)<100: target=tower.position+Vector2(0,TOWER_PLATFORM_Y);break
			assign_troop(t,target)
	tutorial_intro_seen=true
	tutorial_step=data.tutorial_step;tutorial_done=data.tutorial_done;gathered=data.gathered
	placed_count=data.placed;relocated_count=data.relocated;trained_count=data.trained;deployed_count=data.deployed;map_seen=data.map_seen
	farm_stock=data.farm_stock;mission_claimed=data.missions
	outpost_captured=data.get("outpost_captured",false);merchant_used=data.get("merchant_used",false)
	letter_index=int(data.get("letter_index",0))
	letter_pending=bool(data.get("letter_pending",false))
	letter_clock=float(data.get("letter_clock",28.0))
	menu.hide()
	refresh_roster()
	notice("Checkpoint loaded. Workers and guards resume from camp.")
	if audio_enabled and not music_player.playing: music_player.play()

func build_cards(root: Control) -> void:
	card_panel=hud_panel(root,Vector2(150,353),Vector2(980,258))
	var column:=VBoxContainer.new()
	card_panel.add_child(column)
	slot_display=make_label(16,Color("f1c776"))
	column.add_child(slot_display)
	var ranks:=HBoxContainer.new()
	column.add_child(ranks)
	for r in range(1,5):
		var rb:=make_button(RANK_LABELS[r-1]+" R"+str(r),func():
			rank_filter=r
			armed_card=""
			refresh_cards())
		rb.modulate=RANK_COLORS[r-1].lightened(0.35)
		ranks.add_child(rb)
		rank_tabs.append(rb)
	ranks.add_child(make_button("Rally formation",func():
		formation_armed=true
		armed_card=""
		card_panel.hide()
		notice("Click a clear area for a "+RANK_LABELS[rank_filter-1]+" rank formation.")))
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
			if available_troop(role,rank_filter)!=null:
				armed_card=role
				armed_rank=rank_filter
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
	for i in rank_tabs.size():
		var count:=0
		for t in troops:
			if is_instance_valid(t) and t.alive and t.rank==i+1 and t.get_meta("assignment","")=="camp": count+=1
		rank_tabs[i].text="%s R%d (%d)" % [RANK_LABELS[i],i+1,count]
		rank_tabs[i].disabled=rank_filter==i+1
	for role in card_buttons:
		var count:=0
		for t in troops:
			if is_instance_valid(t) and t.alive and t.get_meta("role","")==role and t.rank==rank_filter and t.get_meta("assignment","")=="camp": count+=1
		var b: Button=card_buttons[role]
		b.text="%s\n%s R%d ×%d" % [ROLE_NAMES[role],RANK_LABELS[rank_filter-1],rank_filter,count]
		b.disabled=count==0
		b.modulate=Color.WHITE
		b.icon=rank_portrait(role,rank_filter)
		var hue: Color=RANK_COLORS[rank_filter-1]
		for state in ["normal","hover","pressed","disabled"]:
			var frame:=StyleBoxFlat.new()
			frame.bg_color=hue.darkened(0.68 if state=="normal" else (0.50 if state=="hover" else 0.80))
			frame.border_color=hue.lightened(0.32)
			frame.set_border_width_all(2)
			frame.set_corner_radius_all(8)
			b.add_theme_stylebox_override(state,frame)
		b.add_theme_color_override("font_disabled_color",Color("d1cdbd"))
		b.add_theme_color_override("icon_disabled_color",Color.WHITE)

func rank_portrait(role: String, rank: int) -> Texture2D:
	var key:=role+str(rank)
	if card_portraits.has(key): return card_portraits[key]
	var path: String=""
	var size:=192
	if role in ["warrior","archer","lancer","monk"]:
		var prefix: String="" if role=="monk" else role.capitalize()+"_"
		size=320 if role=="lancer" else 192
		path="res://assets/spritesheets/characters/"+role+"/"+RANK_LABELS[rank-1].to_lower()+"/"+prefix+"Idle.png"
	else:
		var names: Dictionary={"axe":"Axe_Warrior","heavy":"Armoured_Swordsman","cavalry":"Mounted_Knight","siege":"Siege_Cart"}
		size=256
		path="res://assets/spritesheets/characters/royal_blue/"+names[role]+"_Blue_Spritesheet_v2.png"
	var texture: Texture2D=load(path)
	var source:=texture.get_image()
	var image:=source.get_region(Rect2i(0,0,size,size))
	if rank>1 and role not in ["warrior","archer","lancer","monk"]:
		var hue: Color=RANK_COLORS[rank-1]
		for y in image.get_height():
			for x in image.get_width():
				var c:=image.get_pixel(x,y)
				if c.a>0 and c.b>c.r*1.18 and c.b>c.g*1.08 and c.b-minf(c.r,c.g)>0.10:
					var shade:=clampf(c.b,0.25,1.0)
					image.set_pixel(x,y,Color(hue.r*shade,hue.g*shade,hue.b*shade,c.a))
	var used:=image.get_used_rect()
	if used.has_area(): image=image.get_region(used)
	var result:=ImageTexture.create_from_image(image)
	card_portraits[key]=result
	return result


func finish(victory: bool, reason: String) -> void:
	phase=Phase.VICTORY if victory else Phase.FAILED
	var col:=result_panel.get_child(0).get_child(0)
	col.get_node("Heading").text="CHAPTER COMPLETE" if victory else "DEFENSE LOST"
	col.get_node("Subtitle").text="Reputation %d  •  Waves %d/3" % [reputation,wave]
	col.get_node("Body").text=reason
	result_panel.show()

# Individual worker command panel. Automatic workers never overwrite a manual order.
func open_workers() -> void:
	selected_building=null
	for child in building_column.get_children():
		building_column.remove_child(child);child.queue_free()
	var label:=make_label(20,Color("f1c776"))
	label.text="Worker assignments"
	building_column.add_child(label)
	for i in range(worker_nodes.size()):
		var w:=worker_nodes[i]
		var job_name:String="Building" if w.has("build_job") else ("Delivering" if w.has("delivery_state") or int(w.get("carry",0))>0 else ("Manual "+str(w.manual_target.kind) if not w.get("manual_target",{}).is_empty() else ("Gathering "+str(w.resource.kind) if not w.get("resource",{}).is_empty() else "Available")))
		building_column.add_child(make_button("Worker %d · %s" % [i+1,job_name],func():open_worker(i)))
	building_column.add_child(make_button("Close",func():building_panel.hide()))
	building_panel.show()

func open_worker(index: int) -> void:
	if index<0 or index>=worker_nodes.size(): return
	selected_building=null
	var w:=worker_nodes[index]
	for child in building_column.get_children():
		building_column.remove_child(child);child.queue_free()
	var label:=make_label(20,Color("f1c776"))
	label.text="Worker %d" % (index+1)
	building_column.add_child(label)
	var pref:=OptionButton.new()
	for kind in ["auto","wood","gold","stone","wheat","milk","wool","meat"]: pref.add_item(kind.capitalize())
	pref.select(maxi(0,["auto","wood","gold","stone","wheat","milk","wool","meat"].find(w.get("preference","auto"))))
	pref.item_selected.connect(func(i):
		w.preference=["auto","wood","gold","stone","wheat","milk","wool","meat"][i]
		if not w.has("build_job") and not w.has("delivery_state"): clear_worker_order(w))
	building_column.add_child(pref)
	building_column.add_child(make_button("Extract resource",func():
		preferred_worker=index;manual_pick_mode="extract";building_panel.hide();notice("Click a tree or mineral deposit.")))
	building_column.add_child(make_button("Collect dropped pile",func():
		preferred_worker=index;manual_pick_mode="collect";building_panel.hide();notice("Click a dropped resource pile.")))
	var build:=make_button("Assign next construction",func():
		preferred_worker=index;manual_pick_mode="";building_panel.hide();open_shop())
	build.disabled=w.has("build_job")
	building_column.add_child(build)
	var assign:=make_button("Assign upgrade / demolition",func():
		preferred_worker=index;manual_pick_mode="";building_panel.hide();notice("Select a building, then Upgrade or Demolish."))
	assign.disabled=w.has("build_job")
	building_column.add_child(assign)
	building_column.add_child(make_button("Return to automatic",func():
		if not w.has("build_job") and not w.has("delivery_state"): clear_worker_order(w)
		w.preference="auto";preferred_worker=-1;manual_pick_mode="";open_workers()))
	building_column.add_child(make_button("Back",open_workers))
	building_panel.show()

func assign_drop(drop: Dictionary,index: int) -> void:
	if index<0 or index>=worker_nodes.size(): return
	var w:=worker_nodes[index]
	if w.has("build_job") or w.has("delivery_state") or int(w.get("carry",0))>0:
		notice("Worker is busy. Try after delivery or construction.");return
	if resource_room(drop.kind)<=0:
		notice("Storage full.");return
	if route_between(w.node.global_position,drop.position).is_empty():
		notice("No safe route to the pile.");return
	for other in worker_nodes:
		if other.get("drop",{})==drop: other.erase("drop")
	clear_worker_order(w)
	w.drop=drop
	drop.reserved=true
	w.manual_delivery=true
	notice("Worker %d will collect %s." % [index+1,drop.kind])

func task_complete(message: String) -> void:
	if not is_instance_valid(task_toast): return
	if toast_tween!=null and toast_tween.is_valid(): toast_tween.kill()
	task_toast_label.text="✓  "+message
	task_toast.modulate.a=1.0
	task_toast.show()
	toast_tween=create_tween()
	toast_tween.tween_interval(2.7)
	toast_tween.tween_property(task_toast,"modulate:a",0.0,0.45)
	toast_tween.tween_callback(task_toast.hide)

func fly_resource_icon(kind: String, amount: int) -> void:
	if not overview or not is_instance_valid(hud) or kingdom_cinematic_active: return
	var point:=get_global_transform_with_canvas()*castle_door()
	if not get_viewport_rect().has_point(point): return
	var slot:=["gold","wood","stone"].find(kind)
	if slot<0: slot=3
	var icon:=hud_icon(["Gold","Wood","Stone","Food"][slot],28)
	var root:Control=hud.get_child(0)
	root.add_child(icon)
	icon.position=point
	icon.size=Vector2(28,28)
	icon.z_index=30
	var amount_label:=make_label(15,Color("f6df9a"))
	amount_label.text="+"+str(amount)
	amount_label.position=Vector2(20,-8)
	amount_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.add_child(amount_label)
	var target:Vector2=resource_labels[slot].global_position
	var tw:=create_tween()
	tw.tween_property(icon,"position",target,0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(icon,"modulate:a",0.2,0.65)
	tw.tween_callback(icon.queue_free)

func filter_shop(category: String) -> void:
	for kind in shop_items:
		shop_items[kind].visible=category=="All" or (category=="Homes" and kind=="house") or (category=="Economy" and kind in ["farm","warehouse","lumber","quarry"]) or (category=="Military" and kind in ["tower","barracks","archery","monastery"]) or (category=="Decorations" and kind=="fire_stand")

func bounce_building(n: Node2D) -> void:
	var sprite:Sprite2D=n.get_node_or_null("Sprite2D")
	if sprite==null: return
	if not sprite.has_meta("base_scale"): sprite.set_meta("base_scale",sprite.scale)
	var prior:Tween=sprite.get_meta("selection_tween") if sprite.has_meta("selection_tween") else null
	if prior!=null and prior.is_valid(): prior.kill()
	var base:Vector2=sprite.get_meta("base_scale")
	sprite.scale=base
	var tw:=create_tween()
	sprite.set_meta("selection_tween",tw)
	tw.tween_property(sprite,"scale",base*1.055,0.1)
	tw.tween_property(sprite,"scale",base,0.16)

func update_selection_range() -> void:
	if not is_instance_valid(selection_range): return
	var active:bool=is_instance_valid(selected_building) and building_panel.visible and selected_building.get_meta("kind","")=="tower" and not map_overlay.visible and not guide_overlay.visible
	selection_range.visible=active
	if active:
		selection_range.global_position=selected_building.global_position
		var radius:=190.0
		for troop in troops:
			if is_instance_valid(troop) and troop.has_meta("tower") and troop.get_meta("tower")==selected_building: radius=troop.reach
		selection_range.scale=Vector2.ONE*radius/65.0

func cancel_build_job(job: Dictionary) -> void:
	if job not in build_jobs or job.kind=="demolish": return
	var n:Node2D=job.node
	var cost:Array
	if job.kind=="build":
		var item:Dictionary=SHOP[n.get_meta("kind")]
		cost=[item.gold,item.wood,item.stone]
	elif n==castle: cost=CASTLE_COST[castle_level]
	else: cost=[50,40,0]
	for w in worker_nodes:
		if w.get("build_job",{})==job:
			w.erase("build_job")
			release_work_point(w)
			clear_walk(w.node)
	build_jobs.erase(job)
	job.marker.queue_free()
	n.set_meta("under_construction",false)
	if job.kind=="build":
		buildings.erase(n);tower_nodes.erase(n);obstacles.erase(n.position)
		update_building_navigation(n,false)
		if n.has_meta("collision"):
			n.get_meta("collision").queue_free()
		n.queue_free()
		selected_building=null
		building_panel.hide()
		recount_buildings()
		balance_homes()
	else:
		if n==castle: castle_upgrade_pending=false
		var sp:Sprite2D=n.get_node_or_null("Sprite2D")
		if sp!=null: sp.modulate=Color.WHITE
		open_building(n)
	gold=mini(storage,gold+int(cost[0])/2)
	wood=mini(storage,wood+int(cost[1])/2)
	stone=mini(storage,stone+int(cost[2])/2)
	notice("Construction cancelled. Half the cost refunded.")

# Persistent faction populations attached to the authored islands, not cloned by the scout UI.
func initialize_garrisons(islands: Node2D) -> void:
	for faction in FACTION_SCENES:
		var island:Node2D=islands.get_node(faction.capitalize()+"Island")
		actual_islands[faction]=island
		var terrain:TileMapLayer=island.get_node("Terrain")
		var road:TileMapLayer=island.get_node_or_null("NarrowRoad")
		var points:Array[Vector2]=[]
		var source:TileMapLayer=road if road!=null else terrain
		for cell in source.get_used_cells():
			var at:=source.map_to_local(cell)
			if Rect2(-650,-300,1300,850).has_point(at):
				var clear:=true
				for prop in island.get_node("Environment").get_children():
					if prop is Node2D and at.distance_to(prop.position)<70: clear=false;break
				if clear: points.append(at)
		if points.is_empty():
			for cell in terrain.get_used_cells():
				var at:=terrain.map_to_local(cell)
				if Rect2(-350,-50,700,400).has_point(at): points.append(at)
		points.sort_custom(func(a,b):return a.distance_squared_to(Vector2(0,130))<b.distance_squared_to(Vector2(0,130)))
		var scene:PackedScene=GOBLIN if faction=="goblin" else (ORC if faction=="orc" else (ELF if faction=="elf" else DRAGON))
		var count:=1 if faction=="dragon" else 8
		var guard_list:Array=[]
		for i in range(count):
			if points.is_empty(): break
			var guard:Actor=(GOBLIN_ARCHER if faction=="goblin" and i%3==2 else scene).instantiate()
			var home:Vector2=points[mini(i*maxi(1,points.size()/count),points.size()-1)]
			var goal:=home
			for offset in [Vector2(64,0),Vector2(-64,0),Vector2(0,64),Vector2(0,-64)]:
				if points.has(home+offset): goal=home+offset;break
			guard.position=home
			guard.activity=false;guard.collision_layer=0;guard.collision_mask=0
			island.add_child(guard)
			var entry: Dictionary={"actor":guard,"home":home,"goal":goal,"clock":float(i)*0.63}
			if faction=="dragon":
				guard.shadow.z_index=-3
				# Route begins and ends at a clear perch. Fit the whole ellipse on land.
				var radii:=Vector2(580,360)
				var center:=home-Vector2(radii.x,0)
				for attempt in range(10):
					var all_land:=true
					for sample in range(48):
						var angle:=TAU*float(sample)/48.0
						var at:=center+Vector2(cos(angle),sin(angle))*radii
						if terrain.get_cell_source_id(terrain.local_to_map(at))<0: all_land=false;break
					if all_land: break
					radii*=0.82
					center=home-Vector2(radii.x,0)
				entry["orbit_center"]=center
				entry["orbit_radii"]=radii
				entry["clock"]=5.0
				entry["flight_state"]=""
			guard_list.append(entry)
		island_garrisons[faction]=guard_list

func update_garrisons(delta: float) -> void:
	garrison_clock+=delta
	if garrison_clock<0.05: return
	var elapsed:=garrison_clock
	garrison_clock=0.0
	for faction in island_garrisons:
		for p in island_garrisons[faction]:
			var a:Actor=p.actor
			p.clock+=elapsed
			if a is DRAGON_BOSS:
				update_volcanic_patrol(a,p)
				continue
			var t:=fmod(float(p.clock),6.0)
			var blend:=clampf(t/2.0,0,1) if t<3.0 else 1.0-clampf((t-3.0)/2.0,0,1)
			a.position=Vector2(p.home).lerp(p.goal,blend)
			var moving:=t<2.0 or (t>=3.0 and t<5.0)
			a.sprite.flip_h=(Vector2(p.goal).x<Vector2(p.home).x)!=(t>=3.0 and t<5.0)
			a.play_anim("run" if moving and p.home!=p.goal else "idle")


func update_volcanic_patrol(a: Actor,p: Dictionary) -> void:
	var t:=fposmod(float(p.clock),32.0)
	var before:=a.position
	var height:=0.0
	var state:="ground"
	if t<4.0:
		a.position=p.home
	elif t<6.0:
		state="fly"
		a.position=p.home
		height=lerpf(0.0,170.0,smoothstep(4.0,6.0,t))
	elif t<28.0:
		state="fly"
		var angle:=TAU*(t-6.0)/22.0
		a.position=Vector2(p.orbit_center)+Vector2(cos(angle),sin(angle))*Vector2(p.orbit_radii)
		height=170.0+sin(angle*3.0)*12.0
	elif t<30.0:
		state="fly"
		a.position=p.home
		height=lerpf(170.0,0.0,smoothstep(28.0,30.0,t))
	else:
		a.position=p.home
	if a.position.distance_squared_to(before)>0.1:
		a.face(a.global_position+a.position-before)
	a.set_altitude(height)
	a.set_meta("airborne",height>1.0)
	a.z_index=6 if height>1.0 else 0
	a.play_anim(state)
	p.flight_state=state

func sync_island_visibility() -> void:
	var group:Node2D=map_layout.get_node("EnemyIslands")
	var showing:=kingdom_cinematic_active or (practice_active and wave_preview) or (is_instance_valid(scout_overlay) and scout_overlay.is_visible_in_tree())
	group.visible=showing
	group.process_mode=Node.PROCESS_MODE_INHERIT if showing else Node.PROCESS_MODE_DISABLED

func build_shore_foam() -> void:
	var texture:Texture2D=load("res://assets/spritesheets/terrain/Tileset/Water Foam.png")
	var shore:=Node2D.new()
	shore.name="AnimatedCoastFoam"
	shore.z_index=-9
	map_layout.add_child(shore)
	var points:Array[Vector2]=[]
	for c in land_cells:
		for direction in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			if land_cells.has(c+direction): continue
			var point:Vector2=Vector2(c*64)+Vector2(32,32)+Vector2(direction)*58.0
			if is_land(point): continue
			var spaced:=true
			for old in points:
				if old.distance_squared_to(point)<390.0*390.0: spaced=false;break
			if not spaced: continue
			points.append(point)
			var sprite:=Sprite2D.new()
			sprite.texture=texture
			sprite.hframes=16
			sprite.frame=points.size()%16
			sprite.position=point
			sprite.scale=Vector2.ONE*0.45
			sprite.modulate.a=0.55
			sprite.rotation=Vector2(direction).angle()+PI/2
			shore.add_child(sprite)
			shore_foam.append(sprite)
			if points.size()>=80: return

func animate_shore_foam(delta: float) -> void:
	shore_clock+=delta*8.0
	if shore_clock<1.0: return
	shore_clock-=floorf(shore_clock)
	shore_frame=(shore_frame+1)%16
	for i in range(shore_foam.size()):
		shore_foam[i].frame=(shore_frame+i*3)%16

# Dragon combat: all warning geometry, hit tests and burning zones share the
# same world positions. Damage is resolved only at telegraphed impact frames.
func dragon_landing_point(goal: Vector2,from: Vector2) -> Vector2:
	var origin:=nearest_cell(castle_approach())
	if origin==INVALID_CELL: return Vector2.INF
	var center:=grid_cell(goal)
	var candidates:Array[Vector2]=[]
	for radius in range(1,7):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(y))!=radius: continue
				var cell:=center+Vector2i(x,y)
				var at:=nav_world(cell)
				if not valid_ground(at) or elevation_type(at)>=10 or static_components.get(cell,-1)!=static_components.get(origin,-2): continue
				var safe:=true
				for offset in [Vector2(15,0),Vector2(-15,0),Vector2(0,15),Vector2(0,-15)]:
					if not valid_ground(at+offset) or not step_allowed(at,at+offset): safe=false;break
				if safe: candidates.append(at)
		if candidates.size()>=5: break
	candidates.sort_custom(func(a,b):return a.distance_to(goal)+a.distance_to(from)*0.08<b.distance_to(goal)+b.distance_to(from)*0.08)
	for i in range(mini(8,candidates.size())):
		if not terrain_path(origin,grid_cell(candidates[i])).is_empty(): return candidates[i]
	return Vector2.INF

func dragon_troop_point(t: Actor) -> Vector2:
	if t.get_meta("assignment","")=="tower" and t.has_meta("tower"):
		var tower:Node2D=t.get_meta("tower")
		if is_instance_valid(tower): return tower.global_position
	return t.global_position

func dragon_damage_troop(t: Actor,amount: int,center: Vector2,knockback: float) -> void:
	if not is_instance_valid(t) or not t.alive: return
	t.take_damage(amount)
	if not t.alive or knockback<=0 or t.get_meta("assignment","") in ["tower","climb","descend"]: return
	var direction:=(t.global_position-center).normalized()
	if direction.is_zero_approx(): direction=Vector2.RIGHT
	# Limit displacement to safe ground. No wing gust can throw a pawn off
	# an elevation wall or through a house.
	var distance:=knockback
	while distance>3.0 and not local_walk_clear(t.global_position,t.global_position+direction*distance):
		distance-=4.0
	if distance>3.0:
		t.knockback_left=0.24
		t.knockback_velocity=direction*distance/0.24
		t.attack_left=0
		clear_walk(t)

func dragon_area_hit(center: Vector2,radius:float,troop_damage:int,structure_damage:int,source:Node2D,knockback:float=0.0) -> void:
	if phase!=Phase.WAVE or not is_instance_valid(source) or not source.alive: return
	for t in troops.duplicate():
		if is_instance_valid(t) and t.alive and dragon_troop_point(t).distance_to(center)<=radius:
			dragon_damage_troop(t,troop_damage,center,knockback)
	if structure_damage<=0: return
	if center.distance_to(castle.global_position+Vector2(0,28))<=radius+65.0:
		dragon_damage_structure(castle,structure_damage)
	for b in buildings.duplicate():
		if is_instance_valid(b) and center.distance_to(b.global_position)<=radius+24.0:
			dragon_damage_structure(b,structure_damage)

func dragon_in_cone(point: Vector2,origin:Vector2,aim:Vector2,length:float,half_angle:float,extra:float=0.0) -> bool:
	var offset:=point-origin
	var forward:=offset.dot(aim)
	return forward>=-extra and forward<=length+extra and absf(offset.cross(aim))<=maxf(0.0,forward)*tan(half_angle)+extra

func dragon_cone_hit(origin:Vector2,aim:Vector2,length:float,half_angle:float,troop_damage:int,structure_damage:int,source:Node2D) -> void:
	if phase!=Phase.WAVE or not is_instance_valid(source) or not source.alive: return
	for t in troops.duplicate():
		if is_instance_valid(t) and t.alive and dragon_in_cone(dragon_troop_point(t),origin,aim,length,half_angle,8):
			dragon_damage_troop(t,troop_damage,origin,0.0)
	if dragon_in_cone(castle.global_position+Vector2(0,28),origin,aim,length,half_angle,60.0): dragon_damage_structure(castle,structure_damage)
	for b in buildings.duplicate():
		if is_instance_valid(b) and dragon_in_cone(b.global_position,origin,aim,length,half_angle,24.0):
			dragon_damage_structure(b,structure_damage)

func make_dragon_burn(at:Vector2,radius:float,damage:int,source:Node2D) -> void:
	if not is_land(at): return
	for old in dragon_burns:
		if is_instance_valid(old) and old.global_position.distance_to(at)<radius*0.6:
			old.remaining=maxf(old.remaining,4.5)
			return
	if dragon_burns.size()>=4:
		var oldest:Node2D=dragon_burns.pop_front()
		if is_instance_valid(oldest): oldest.queue_free()
	var fire:=DRAGON_BURN.new()
	add_child(fire)
	fire.setup(self,at,radius,damage,source)
	dragon_burns.append(fire)

func update_dragon_burns(delta:float) -> void:
	for fire in dragon_burns.duplicate():
		if not is_instance_valid(fire):
			dragon_burns.erase(fire)
		elif phase!=Phase.WAVE or not fire.advance(delta):
			dragon_burns.erase(fire)
			fire.queue_free()

func dragon_burst(at:Vector2,factor:float) -> void:
	var burst:=Sprite2D.new()
	burst.texture=DRAGON_EXPLOSION
	burst.hframes=8
	burst.position=at-Vector2(0,18)
	burst.scale=Vector2.ONE*factor
	burst.z_index=7
	add_child(burst)
	var tw:=create_tween()
	tw.tween_method(func(value:float):
		if is_instance_valid(burst): burst.frame=clampi(int(value),0,7),0.0,7.99,0.55)
	tw.tween_callback(burst.queue_free)
	play_world_sound("impact",at,-10)

func building_dragon_max(n:Node2D) -> int:
	return 130+int(n.get_meta("level",1))*45

func building_dragon_hp(n:Node2D) -> int:
	return int(n.get_meta("dragon_hp",building_dragon_max(n)))

func dragon_damage_structure(n:Node2D,amount:int) -> void:
	if amount<=0 or phase!=Phase.WAVE: return
	if n==castle:
		castle_hp=maxi(0,castle_hp-amount)
		if castle_hp==0: finish(false,"The Volcanic Dragon overwhelmed the castle.")
		return
	var previous:=building_dragon_hp(n)
	if previous<=0: return
	n.set_meta("dragon_hp",maxi(0,previous-amount))
	if building_dragon_hp(n)<=0:
		n.set_meta("dragon_disabled",true)
		notice(str(n.get_meta("kind","building")).capitalize()+" scorched — select it to repair.")
		refresh_cards()
	update_dragon_building_tint(n)

func update_dragon_building_tint(n:Node2D) -> void:
	var visual:Sprite2D=n.get_node_or_null("Sprite2D")
	if visual==null: return
	var ratio:=float(building_dragon_hp(n))/float(building_dragon_max(n))
	visual.self_modulate=Color(1,lerpf(0.45,1.0,ratio),lerpf(0.34,1.0,ratio)).darkened(0.29*(1.0-ratio))

func repair_dragon_building(n:Node2D) -> void:
	if not is_instance_valid(n) or building_dragon_hp(n)>=building_dragon_max(n) or wood<20:
		notice("Repair needs 20 wood and a damaged building.");return
	wood-=20
	n.set_meta("dragon_hp",mini(building_dragon_max(n),building_dragon_hp(n)+85))
	n.set_meta("dragon_disabled",false)
	update_dragon_building_tint(n)
	notice("Building repaired.")
	refresh_cards()
	if building_panel.visible: open_building(n)

func build_dragon_hud(root:Control) -> void:
	boss_panel=hud_panel(root,Vector2(375,62),Vector2(470,82))
	boss_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var column:=VBoxContainer.new()
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	boss_panel.add_child(column)
	boss_name=make_label(19,Color("ffd09a"))
	boss_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	boss_name.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(boss_name)
	boss_health=ProgressBar.new()
	boss_health.custom_minimum_size=Vector2(430,11)
	boss_health.show_percentage=false
	boss_health.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var fill:=StyleBoxFlat.new()
	fill.bg_color=Color("d65336")
	fill.set_corner_radius_all(3)
	boss_health.add_theme_stylebox_override("fill",fill)
	column.add_child(boss_health)
	boss_state=make_label(14,Color("f8e0c1"))
	boss_state.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	boss_state.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(boss_state)
	boss_panel.hide()

func update_dragon_hud() -> void:
	if not is_instance_valid(boss_panel): return
	var dragon:DRAGON_BOSS=null
	for e in enemies:
		if is_instance_valid(e) and e is DRAGON_BOSS and e.alive:
			dragon=e;break
	boss_panel.visible=is_instance_valid(dragon) and phase in [Phase.PREPARE,Phase.WAVE] and not map_overlay.visible
	if not boss_panel.visible: return
	boss_name.text="VOLCANIC DRAGON%s  %d/%d" % [" · ENRAGED" if dragon.enraged else "",dragon.hp,dragon.max_hp]
	boss_health.max_value=dragon.max_hp
	boss_health.value=dragon.hp
	boss_state.text=dragon.state_label()
