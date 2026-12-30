extends Node2D
@export_range(-60.0, 0.0, 0.5) var background_music_db: float = -3.0
@export_range(-60.0, 0.0, 0.5) var invasion_music_db: float = -3.0
@export_range(-40.0, 0.0, 0.5) var sound_effect_adjustment_db: float = 0.0
## Original world-map integration; no terrain is generated.
const TREE_FLASH_SHADER = preload("res://assets/shaders/hit_flash.gdshader")
const ROYAL_LETTER = preload("res://assets/spritesheets/ui/icons/RoyalLetter.png")
const CASTLE_DOOR_OFFSET := Vector2(-35,-23)
const CASTLE_APPROACH_OFFSET := Vector2(-35,64)
const WORKER_RUN_SPEED := 265.0
const TROOP_TRAVEL_MULTIPLIER := 1.85
# Combat movement uses a retained grid route, rather than following every tiny
# change in a moving target's position. Patrols are anchored to the spawn post.
const COMBAT_REPLAN_INTERVAL := 0.40
const COMBAT_TARGET_SHIFT := 44.0
const GUARD_ALERT_RADIUS := 185.0
const GUARD_LEASH_MARGIN := 55.0
const GUARD_HOME_STOP := 7.0
const FACTION_SCENES = {"goblin":preload("res://scenes/world/islands/goblin_island.tscn"),"orc":preload("res://scenes/world/islands/orc_island.tscn"),"elf":preload("res://scenes/world/islands/elf_island.tscn"),"dragon":preload("res://scenes/world/islands/dragon_island.tscn")}
const ENEMY_TITLES = {"goblin":"Goblin Island • West","orc":"Orc Mountains • East","elf":"Elf Forest • North","dragon":"Dragon Volcano • South"}
const ENEMY_APPROACH = {"goblin":Vector2(-1850,-2430),"orc":Vector2(4960,-2450),"elf":Vector2(2304,-4600),"dragon":Vector2(2304,-680)}
const WAVE_FACTIONS = ["goblin","orc","elf","dragon"]
var active_wave_faction := "goblin"
var wave_entry := Vector2.ZERO
var practice_countdown := 25.0
var practice_active := false
var pause_menu: CanvasLayer
var chapter_selector:CanvasLayer
var chapter_progress=preload("res://scripts/world/chapter_progress.gd").new()
var quick_start_button:Button
var chapter_entry:=0
var v64_autosave_clock:=0.0
var chapter_loading:=false
const CHAPTER_LOADING_SCREEN=preload("res://scenes/ui/chapter_loading.tscn")
const COMMANDER_TAB=preload("res://scenes/ui/commander_tab.tscn")
var restart_scheduled:=false
var modal_switching:=false
var placement_cancel:Button
# New campaign namespace: older development builds may have prepared saves
# for later chapters. Never use those to initialize the new campaign.
const CAMPAIGN_SAVE_PREFIX="user://kingdom_siege_campaign_v64"
const CHAPTER_REQUEST=CAMPAIGN_SAVE_PREFIX+"_request.save"
const ALLIED_RETRY_SECONDS:=60.0
var spy_branch:=false
var spy_revealed:=false
var task_dialogue:Control
var allied_declines:=0
var missing_warrior:Actor
var missing_warrior_stage:=0 # 0 no encounter, 1 waiting in north, 2 rescued/pending camp, 3 joined
var missing_warrior_position:=Vector2.ZERO

var task_toast: PanelContainer
var task_toast_label: Label
var toast_tween: Tween
var preferred_worker := -1
var manual_pick_mode := ""
var active_job_label: Label
var training_queue_label: Label
var training_space_bar: ProgressBar
var training_buttons: Dictionary = {}
const TROOP_SPACE = {"warrior":1,"archer":1,"lancer":2,"monk":2,"axe":3,"heavy":4,"cavalry":4,"siege":5}
var rooster_crow_count := 0
var farm_animals: Array[Node2D] = []
const FARM_KINDS = ["farm","hen_farm","cow_farm"]
const FARM_PRODUCT = {"wheat":"hen_farm","milk":"cow_farm","wool":"farm","meat":"farm","eggs":"hen_farm"}
const FARM_SHADOW_SHADER = preload("res://assets/shaders/animal_soft_shadow.gdshader")
var animal_shadow_materials: Dictionary = {}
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
var slime_essence: int = 0
var slime_spawn_clock := 0.0
var goblin_seed_clock := 0.0
@export var enemy_base_min_distance: float = 1500.0
@export var enemy_base_max_distance: float = 4600.0
@export var enemy_base_kingdom_buffer: float = 300.0
@export var enemy_base_spacing: float = 420.0
@export_range(5.0, 60.0, 1.0) var enemy_base_sector_degrees: float = 35.0
@export var enemy_base_direction_offsets: Dictionary = {"goblin": 0.0, "orc": 0.0, "elf": 0.0}

const GOBLIN_HOUSE_INTERVAL := 600.0
const GOBLIN_RAID_INTERVAL := 300.0
const GOBLIN_HOUSE_CAP := 6
const SLIME_CAP := 16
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
const LETTER_OFFERS = [{"sender":"Red Kingdom","text":"For just 10 gold coins, our allied kingdom will send five trained warriors to serve under your command.","resource":"gold","cost":10,"role":"warrior","count":5}]

const CAMPAIGN = preload("res://scripts/world/campaign.gd")
var campaign:Control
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
const PASSIVE_RESOURCES = {"gold_mine":"gold","lumber":"wood","quarry":"stone","farm":"food","hen_farm":"food","cow_farm":"food"}
const SHOP = {
 "gold_mine":{"scene":FARM,"title":"Gold Mine","gold":30,"wood":35,"stone":0,"desc":"Passive gold production"},
 "food_storage":{"scene":WAREHOUSE,"title":"Food Storage","gold":25,"wood":40,"stone":15,"desc":"+150 food capacity"},
 "fire_stand":{"scene":FIRE_STAND,"title":"Fire stand","gold":8,"wood":15,"stone":5,"desc":"Warm light at night"},
 "house":{"scene":HOUSE,"title":"House","gold":20,"wood":45,"stone":0,"desc":"+20 housing"},
 "tower":{"scene":TOWER,"title":"Tower","gold":35,"wood":55,"stone":15,"desc":"Deploy an archer onto the tower"},
 "barracks":{"scene":BARRACKS,"title":"Barracks","gold":45,"wood":60,"stone":20,"desc":"Warriors and lancers"},
 "archery":{"scene":ARCHERY,"title":"Archery range","gold":45,"wood":50,"stone":15,"desc":"Train archers"},
 "monastery":{"scene":MONASTERY,"title":"Monastery","gold":60,"wood":55,"stone":30,"desc":"Train healers"},
 "warehouse":{"scene":WAREHOUSE,"title":"Resource Warehouse","gold":25,"wood":50,"stone":20,"desc":"+150 each storage"},
 "farm":{"scene":FARM,"title":"Sheep Farm","gold":20,"wood":35,"stone":0,"desc":"Sheep • wool and meat"},
 "hen_farm":{"scene":FARM,"title":"Hen Farm","gold":20,"wood":35,"stone":0,"desc":"Hens • eggs and wheat"},
 "cow_farm":{"scene":FARM,"title":"Cow Farm","gold":20,"wood":35,"stone":0,"desc":"Cows • milk"},
 "lumber":{"scene":FARM,"title":"Woodcutter","gold":25,"wood":30,"stone":0,"desc":"Wood production"},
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
const BUILD_UNLOCK = {"gold_mine":1,"food_storage":2,"house":1,"tower":1,"barracks":1,"archery":1,"farm":1,"hen_farm":1,"cow_farm":1,"lumber":1,"warehouse":2,"quarry":2,"monastery":3,"fire_stand":1}
const TROOP_UNLOCK = {"warrior":1,"archer":1,"lancer":2,"monk":3,"axe":3,"heavy":4,"cavalry":3,"siege":4}
const CASTLE_COST = {1:[160,120,0],2:[240,180,90],3:[380,280,180],4:[550,400,280]}
const RESOURCE_YIELD = {"wood":20,"gold":25,"stone":20,"wheat":15,"milk":10,"wool":10,"meat":10,"eggs":10}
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
const BUILD_SECONDS = {"gold_mine":25.0,"food_storage":25.0,"house":15.0,"farm":20.0,"hen_farm":20.0,"cow_farm":20.0,"warehouse":25.0,"barracks":30.0,"archery":30.0,"tower":35.0,"lumber":20.0,"quarry":25.0,"monastery":30.0,"fire_stand":6.0}
var rank_filter := 1
var troop_portraits: Dictionary = {}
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
var farm_keepers:Dictionary={}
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
const VILLAGE_STORY=preload("res://scripts/ui/village_story.gd")
const STORY_SAVE_FILE=CAMPAIGN_SAVE_PREFIX+"_chapter_start.save"
const STORY_RETRY=CAMPAIGN_SAVE_PREFIX+"_retry.flag"
const RANK_TITLES=["Private","Corporal","Sergeant","Lieutenant"]
var village_story:CanvasLayer
var spell_stock:Dictionary={"Healing":0,"Flame":0,"Protection":0,"Haste":0}
const SAVE_FILE=CAMPAIGN_SAVE_PREFIX+"_checkpoint.save"
var build_jobs: Array[Dictionary]=[]
var guide_overlay: Control
var guide_body: RichTextLabel
var mission_overlay: Control
var mission_text: RichTextLabel
var mission_actions: VBoxContainer
var resource_warning: PanelContainer
var resource_warning_label: Label
var warning_tween: Tween
var flyover_dragon: Actor
var flyover_route: Curve2D
var flyover_guard: Actor
var flyover_animation := ""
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
var farm_stock := {"wheat":0,"milk":0,"wool":0,"meat":0,"eggs":0}
var dialogue_clock := 0.0
var dialogue_tick := 0.0
var dialogue_pitch := 1.0
var castle_upgrade_time := 0.0
var castle_upgrade_pending := false
var gather_preferences := ["wood","gold","stone","wheat","milk","wool","meat","eggs"]
var worker_preference := "auto"
var music_player: AudioStreamPlayer
var retaliation_pending := 0
var patrol_centers: Dictionary = {}
var battle_music: AudioStreamPlayer
var attack_warning: PanelContainer
var attack_warning_button: Button
var attack_target: Actor
var attack_scan_clock: float = 0.0
var attack_hold: float = 0.0
var shelter_night_signal := false
var shelter_attack_signal := false
var shelter_bell_count := 0 # Counts transitions, not frames; also useful in tests.
var herd_sheltering := false
var herd_day_rest := false
var herd_rest_clock := -1.0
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
const FIRST_WAVE_SECONDS = 180.0
@export var first_wave_delay: float = 180.0
var drag_start := Vector2.ZERO
var card_held := false
var intro_step := 0
var chapter_one_complete := false
var commander_house:Node2D
var commander_home_state:="out"
var commander_home_retry:=0.0
var commander_home_crossing:=false
var story_defense_active:=false
const DRAGON_PREPARATION_SECONDS:float=30.0
var dragon_test_countdown:float=-1.0
var dragon_test_active:=false
var dragon_story_boss:Actor
var dragon_battle_members:Dictionary={}
var dragon_return_active:=false
var task_tracker_summary:=""
var dragon_opening_active:=false
var chapter_seven_army_target:int=0
# Chapter II is a peaceful, untimed construction and army-building campaign.
const CHAPTER_TWO_TARGETS = {"warrior":10,"lancer":10,"archer":10,"monk":3,"cavalry":2,"heavy":1,"axe":2}
const CHAPTER_TWO_NAMES = {"warrior":"Warriors","lancer":"Lancers","archer":"Archers","monk":"Healers","cavalry":"Horse riders","heavy":"Armored knight","axe":"Axe warriors"}
var village_welcome_active:=false
var chapter_two_trade_done := false
var allied_arrival_pending:=false
var allied_arrived_count:=0
var chapter_two_trade_clue := ""
var chapter_two_trade_soldier := ""
var removal_dialog: ConfirmationDialog
var removal_target: Actor
var removal_via_commander := false
var chapter_transition_active := false
var chapter_two_thanks_pending:=false
var chapter_two_thanks_active:=false
var chapter_title_layer: CanvasLayer
var castle_room_layer: CanvasLayer
var castle_room: Node2D
var castle_cloud_layer: CanvasLayer
var castle_cloud: ColorRect
var chapter_one_finished := false
var escort_castle_dialogue_done := false
const CHAPTER_TITLE = preload("res://scripts/cutscenes/chapter_title.gd")
const CASTLE_INTERIOR = preload("res://scenes/cutscenes/castle_interior.tscn")
const CASTLE_CLOUD_SHADER = preload("res://scripts/cutscenes/castle_clouds.gdshader")
var cinematic := false
var wave_preview := false
var wave_camera_locked := false
var camera_goal := VILLAGE_VIEW
var strategic_zoom := 0.80
var rpg_zoom:=1.15
var nav := AStarGrid2D.new()
var elevation_cells: Dictionary={}
var elevation_graph:=AStar2D.new()
var elevation_graph_dirty:=true
var elevation_layers: Array[TileMapLayer]=[]

var worker_nodes: Array[Dictionary] = []
var recall_button: Button
var resources_collapsed := false
var rally_shape := 0
var raid_target_id := -1
# One report per attacking formation. Snapshots contain no nodes after a raid.
var active_raids: Dictionary = {}
var raid_report_queue: Array[Dictionary] = []
var raid_last_report: Dictionary = {}
var unlock_overlay:ColorRect
var raid_report_overlay: ColorRect
var southern_flights: Dictionary = {}
var southern_clock := 0.0
var saved_rallies: Dictionary = {}
var rally_slots: Dictionary = {}
var rally_editor: Window
var rally_role := "warrior"
var formation_attack_mode := false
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
var command_group: Array[Actor] = []
var command_mode := "move"
var selection_drag := false
var selection_start := Vector2.ZERO
var selection_box: ColorRect
var overview: bool = false
var wander_goal := Vector2.ZERO
var wander_timer: float = 0
var gold: int = 180
var wood: int = 160
var food: int = 100
var castle_hp: int = 350
var castle_max: int = 350
var reputation: int = 0
var houses: int = 1
var stone: int = 70
var storage: int = 300
var food_storage: int = 300
var economy_clock: float = 0.0
var upkeep_clock: float = 0.0
var workers: int = 2
var civilians: int = 5
var growth_clock: float = 0.0
var buildings: Array[Node2D] = []
var arrival_serial: int = 0
var decoration_clock: float = 0.0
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
var task_progress_bar:ProgressBar
var task_progress_count:Label
var task_summary_labels:Array[Label]=[]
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
	chapter_loading=is_instance_valid(get_tree().root.get_node_or_null("ChapterLoadingScreen"))
	chapter_progress.save_path=CAMPAIGN_SAVE_PREFIX+"_progress.save"
	chapter_progress.load_progress()
	chapter_progress.import_continue_checkpoint(SAVE_FILE)
	rng.seed = 1835
	setup_audio()
	static_collision_root=Node2D.new()
	static_collision_root.name="StaticWorldCollisions"
	static_collision_root.top_level=true
	# Physics-only collision nodes do not need to render.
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
	add_ground_shadow(princess)
	princess_sprite = princess.get_node("AnimatedSprite2D")
	ground_sprite_feet(princess_sprite,84.0)
	king = make_npc("King", CASTLE_POS + Vector2(4, 85), 65)
	# The king is inside the castle. Four ambushers wait for the rescue.
	king.global_position=castle_door()
	king.hide()
	var left_goblin:=spawn_enemy(GOBLIN, RESCUE_POS + Vector2(-72, 10), false)
	var right_goblin:=spawn_enemy(GOBLIN, RESCUE_POS + Vector2(72, 10), false)
	var third_goblin:=spawn_enemy(GOBLIN, RESCUE_POS + Vector2(22, 78), false)
	var forest_archer:=spawn_enemy(GOBLIN_ARCHER, RESCUE_POS + Vector2(0, -100), false)
	left_goblin.sprite.flip_h=false
	right_goblin.sprite.flip_h=true
	for ambusher in [left_goblin,right_goblin,third_goblin,forest_archer]:
		ambusher.damage=5
		ambusher.set_meta("opening_ambusher",true)
	dialogue.visible = false
	dialogue.get_node("%ContinueButton").text="Next"
	dialogue.get_node("%ContinueButton").pressed.connect(advance_dialogue)
	day_cycle=DAY_NIGHT.new()
	day_cycle.name="DayNightCycle"
	add_child(day_cycle)
	build_hud()
	campaign=CAMPAIGN.new()
	hud.get_child(0).add_child(campaign)
	campaign.setup(self)
	pause_menu=preload("res://scripts/ui/pause_menu.gd").new()
	add_child(pause_menu)
	pause_menu.setup(self)
	setup_world_overlays()
	setup_perf_monitor()
	tutorial_guide=KINGDOM_TUTORIAL.new()
	hud.get_child(0).add_child(tutorial_guide)
	tutorial_guide.setup(self)
	village_story=VILLAGE_STORY.new()
	add_child(village_story)
	village_story.setup(self)
	task_dialogue=preload("res://scripts/ui/task_dialogue.gd").new()
	hud.get_child(0).add_child(task_dialogue)
	task_dialogue.setup(self)
	chapter_selector=preload("res://scripts/ui/chapter_selector.gd").new()
	add_child(chapter_selector)
	chapter_selector.setup(self)
	setup_exclusive_panels()
	camera.limit_left = int(CAMERA_BOUNDS.position.x)
	camera.limit_top = int(CAMERA_BOUNDS.position.y)
	camera.limit_right = int(CAMERA_BOUNDS.end.x)
	camera.limit_bottom = int(CAMERA_BOUNDS.end.y)
	camera.make_current()
	camera.zoom=Vector2.ONE*2.0
	camera.position = hero.global_position
	camera.reset_smoothing()
	rebuild_navigation()
	# Third melee and ranged spawn may be in a blocked tile: use a reachable cell.
	for ambusher in enemies:
		if not valid_ground(ambusher.global_position):
			var safe:=nearest_cell(ambusher.global_position)
			if safe!=INVALID_CELL:
				ambusher.global_position=nav_world(safe)
				ambusher.home=ambusher.global_position
				ambusher.order=ambusher.home
	ensure_three_farms()
	balance_homes()
	for entry in villagers+worker_nodes:
		if not valid_ground(entry.node.global_position): entry.node.global_position=entry.home
	for sheep in sheep_nodes:
		configure_sheep(sheep)
	spawn_farm_animals()
	ensure_shepherd()
	ensure_farm_keepers()
	prepare_escort_route()
	update_hud()
	# The illustrated chapter list is the first interactive screen on launch.
	# A valid chapter launch/retry request closes it before entering gameplay.
	chapter_selector.open(false)
	if FileAccess.file_exists(CHAPTER_REQUEST):
		var request:=FileAccess.open(CHAPTER_REQUEST,FileAccess.READ)
		var data:Variant=request.get_var(false)
		request.close()
		DirAccess.remove_absolute(CHAPTER_REQUEST)
		if data is Dictionary:restore_selected_chapter.call_deferred(int(data.get("chapter",1)),bool(data.get("retry",false)))
	elif FileAccess.file_exists(STORY_RETRY):
		DirAccess.remove_absolute(STORY_RETRY)
		var legacy:=FileAccess.open(STORY_SAVE_FILE,FileAccess.READ)
		if legacy!=null:
			var retry_data:Variant=legacy.get_var(false);legacy.close()
			if retry_data is Dictionary and is_chapter_unlocked(mini(10,chapter_progress.completed_from_checkpoint(retry_data)+1)):
				load_checkpoint.call_deferred(STORY_SAVE_FILE)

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
	# Every grounded object participates in the same native Y-sort tree.
	# Different parent Z layers cannot sort individual children against one
	# another. Use zero all the way down to each foot/base pivot.
	y_sort_enabled=true
	map_layout.y_sort_enabled=true
	map_layout.z_index=0
	objects.y_sort_enabled=true
	objects.z_index=0
	for key in ["Buildings","Resources","Tree1"]:
		var group: Node2D=map_layout.get_node(key)
		group.z_index=0
		group.y_sort_enabled=true
	# Resource subgroup origins are organizational, not depth pivots.
	for group in map_layout.get_node("Resources").get_children():
		if group is Node2D:
			group.z_index=0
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
		if kind=="tower":
			tower_nodes.append(b)
			b.set_meta("tower_base_scale",b.scale)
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
			# Match newborn sheep, hens, cows and workers even for the three
			# animals authored in the map. Preserve their world transforms.
			sheep.reparent(objects,true)
			sheep_nodes.append(sheep)
	for c in ground.get_used_cells(): land_cells[c]=true
	build_shore_foam()
	build_shore_collision()
	add_villager("VillagerMan",Vector2(1840,-2410),48)
	add_villager("VillagerWoman",Vector2(2445,-2360),48)
	add_villager("VillagerChild",Vector2(2200,-2140),35)
	add_villager("VillagerWoman",NPC_HOUSE+Vector2(-65,95),48)
	add_villager("VillagerMan",NPC_HOUSE+Vector2(65,95),48)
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
	if kind in FARM_KINDS: add_farm_sign(n,kind)
	if kind=="tower":
		tower_nodes.append(n)
		n.set_meta("tower_base_scale",n.scale)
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
		ground_sprite_feet(sprite,114.0)
		n.add_child(sprite)
		objects.add_child(n)
		add_ground_shadow(n)
		sprite.play("idle")
		return n
	for anim in ["idle","walk"]:
		frames.add_animation(anim)
		# Villagers have two original idle frames followed by six walk frames.
		# Keep the two-frame fallback for older textures and other NPC types.
		var frame_count:=2
		if anim=="walk" and kind.begins_with("Villager") and texture!=null:
			frame_count=clampi(floori(float(texture.get_width())/192.0)-2,2,6)
		frames.set_animation_speed(anim,3.0 if anim=="idle" else (9.0 if frame_count==6 else 7.0))
		frames.set_animation_loop(anim,true)
		for i in range(frame_count):
			if texture!=null:
				var atlas:=AtlasTexture.new()
				atlas.atlas=texture
				atlas.region=Rect2((i+(2 if anim=="walk" else 0))*192,0,192,192)
				atlas.filter_clip=true
				frames.add_frame(anim,atlas,8.0 if anim=="idle" and i==0 else 1.0)
			else: frames.add_frame(anim,load("res://assets/spritesheets/characters/npcs/"+kind+".png"))
	sprite.sprite_frames=frames
	sprite.scale=Vector2.ONE*height/(160.0 if texture!=null else frames.get_frame_texture("idle",0).get_height())
	if texture!=null: ground_sprite_feet(sprite,84.0)
	else: sprite.position.y=-height*0.52
	n.add_child(sprite)
	objects.add_child(n)
	add_ground_shadow(n)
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

func door_threshold(h: Node2D) -> Vector2:
	if h==castle: return castle_door()
	var marker:=h.get_node_or_null("DoorThreshold") as Marker2D
	return marker.global_position if marker!=null else h.global_position+Vector2(0,8)

func home_door(h: Node2D) -> Vector2:
	# Navigation stops outside the footprint, then a separate short walking
	# animation takes the resident all the way to the actual doorway.
	if h==castle: return castle_approach()
	var threshold:=door_threshold(h)
	for gap in [82.0,98.0,114.0]:
		var at:=threshold+Vector2(0,gap)
		var cell:=nearest_cell(at)
		if cell!=INVALID_CELL and valid_ground(nav_world(cell)) and step_allowed(at,nav_world(cell)):
			return nav_world(cell)
	return threshold+Vector2(0,82)

func assign_home(entry: Dictionary,exclude: Node2D=null) -> void:
	var best: Node2D=null
	var score:=INF
	for h in buildings:
		if h==exclude or not is_instance_valid(h) or h.get_meta("commander_home",false) or h.get_meta("kind","")!="house" or not h.get_meta("built",true) or h.get_meta("under_construction",false): continue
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
		if not is_instance_valid(h) or h not in buildings or h.get_meta("commander_home",false) or h.get_meta("under_construction",false):
			assign_home(v)
		else: v.home=home_door(h)
		if v in villagers and previous.distance_to(v.home)>40 and nav_initialized:
			v.home_transfer=true
			v.erase("roam_target")
	for h in buildings:
		if h.get_meta("commander_home",false) or h.get_meta("kind","")!="house" or not h.get_meta("built",true) or h.get_meta("under_construction",false) or house_members(h)>0: continue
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

func current_camp_position() -> Vector2:
	for b in buildings:
		if is_instance_valid(b) and b.get_meta("kind","")=="barracks" and b.get_meta("built",true): return b.position
	return TRAIN_CAMP

func available_training_stations(role:String)->Array[Node2D]:
	var result:Array[Node2D]=[]
	var preferred:String=TRAINS.get(role,TRAINS["warrior"])[2]
	for kind in [preferred,"barracks"]:
		for b in buildings:
			if is_instance_valid(b) and not b.is_queued_for_deletion() and b.get_meta("kind","")==kind and b.get_meta("built",true) and not b.get_meta("under_construction",false) and not b.get_meta("dragon_disabled",false):
				result.append(b)
		if not result.is_empty():break
	return result

func station_near_home(t:Actor,stations:Array[Node2D])->Node2D:
	var best:Node2D=null
	var distance:=188.0
	if not valid_ground(t.home):return null
	for b in stations:
		var d:=b.global_position.distance_to(t.home)
		if d<distance:best=b;distance=d
	return best

func choose_training_post(role:String, fallback:Vector2, ignore:Actor=null)->Vector2:
	var stations:=available_training_stations(role)
	if stations.is_empty():return fallback
	var station:Node2D=null
	var best_load:=INF
	for b in stations:
		var count:=0
		for t in troops:
			if is_instance_valid(t) and t!=ignore and t.alive and t.home.distance_to(b.global_position)<225.0:count+=1
		if count<best_load:station=b;best_load=count
	if not is_instance_valid(station):return fallback
	var best:=fallback
	var best_score:=-INF
	# Spread recruits over several walkable spots in the front and sides of
	# the station, rather than piling everyone onto one barracks doorway.
	for radius in [82.0,116.0,154.0]:
		for i in range(12):
			var angle:=TAU*float(i)/12.0
			var point:Vector2=station.global_position+Vector2.from_angle(angle)*float(radius)
			if not valid_ground(point):continue
			var separation:=80.0
			for t in troops:
				if is_instance_valid(t) and t!=ignore and t.alive:separation=minf(separation,t.home.distance_to(point))
			var score:float=separation-float(radius)*0.12+sin(angle)*5.0
			if score>best_score:best=point;best_score=score
	return best

func redistribute_training_posts()->void:
	for t in troops:
		if not is_instance_valid(t) or not t.alive or t.has_meta("raid_session") or t.has_meta("raid_target"):continue
		var state:String=t.get_meta("assignment","camp")
		if state in ["allied_arrival","raid_return","climb","descend","tower"]:continue
		var role:String=t.get_meta("role","warrior")
		var stations:=available_training_stations(role)
		if stations.is_empty():continue
		var kind:String=stations[0].get_meta("kind","")
		if t.get_meta("station_kind","") == kind and is_instance_valid(station_near_home(t,stations)):continue
		var post:=choose_training_post(role,t.home,t)
		t.set_meta("station_kind",kind)
		if post.is_equal_approx(t.home):continue
		t.home=post
		if state in ["camp","return"]:
			t.order=post
			t.set_meta("assignment","return")
			clear_walk(t)

func farm_building(kind: String) -> Node2D:
	for b in buildings:
		if is_instance_valid(b) and not b.is_queued_for_deletion() and b.get_meta("kind","")==kind and b.get_meta("built",true): return b
	return null

func current_farm_building() -> Node2D:
	return farm_building("farm")

func current_farm_position() -> Vector2:
	var b:=current_farm_building()
	return b.global_position if is_instance_valid(b) else FARM_POS

func farm_animals_of(kind: String) -> Array[Node2D]:
	var result:Array[Node2D]=[]
	var herd:Array[Node2D]=sheep_nodes if kind=="farm" else farm_animals
	for a in herd:
		if not is_instance_valid(a) or a.is_queued_for_deletion(): continue
		if kind=="farm" or a.get_meta("farm_kind","")==kind: result.append(a)
	return result

func add_farm_sign(b: Node2D, kind: String) -> void:
	if b.has_node("FarmSign"):
		var old:=b.get_node("FarmSign")
		b.remove_child(old)
		old.queue_free()
	var label:=make_label(15,Color("e9ddd1") if kind=="farm" else (Color("ffc879") if kind=="hen_farm" else Color("c2e5dd")))
	label.name="FarmSign"
	label.text={"farm":"Sheep Farm","hen_farm":"Hen Farm","cow_farm":"Cow Farm"}[kind]
	label.position=Vector2(-62,-174)
	label.size=Vector2(124,26)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_outline_color",Color("293331"))
	label.add_theme_constant_override("outline_size",6)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.z_index=7
	b.add_child(label)

func find_farm_plot(preferred:Vector2) -> Vector2:
	var chosen:=Vector2.INF
	var old_placing:=placing
	placing="farm"
	# Try clear plots closest to the requested location. Keep a real reachable
	# yard for the starting livestock rather than generating a remote farm.
	for radius in range(0,18):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if radius>0 and maxi(absi(x),absi(y))!=radius: continue
				var point:=preferred.snapped(Vector2(32,32))+Vector2(x,y)*32.0
				if not can_place(point): continue
				if not safe_sheep_spawn(point+Vector2(48,105)): continue
				if route_between(castle_approach(),point+Vector2(48,105)).is_empty(): continue
				chosen=point
				break
			if chosen!=Vector2.INF: break
		if chosen!=Vector2.INF: break
	placing=old_placing
	return chosen

func ensure_three_farms() -> void:
	var sheep:=current_farm_building()
	var center:=sheep.global_position if is_instance_valid(sheep) else FARM_POS
	for info in [["farm",center],["hen_farm",center+Vector2(-272,215)],["cow_farm",center+Vector2(272,215)]]:
		var kind:String=info[0]
		var b:=farm_building(kind)
		if not is_instance_valid(b):
			var at:=find_farm_plot(info[1])
			if at==Vector2.INF: continue
			b=register_building(kind,at)
			b.name={"farm":"SheepFarm","hen_farm":"HenFarm","cow_farm":"CowFarm"}[kind]
			update_building_navigation(b)
		if not b.has_node("FarmSign"): add_farm_sign(b,kind)
	recount_buildings()

func castle_door() -> Vector2:
	return castle.global_position+CASTLE_DOOR_OFFSET

func castle_approach() -> Vector2:
	return castle.global_position+CASTLE_APPROACH_OFFSET

func clear_walk(n: Node2D) -> void:
	for key in ["walk_path","walk_arrived","walk_goal","walk_revision","walk_retry","walk_endpoint","combat_path","combat_goal","combat_revision","combat_repath"]:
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
					if is_instance_valid(village_story):village_story.report("first_delivery_"+k,"worker","Commander, the first delivery of "+k+" is safely stored.",1,true)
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
				w.erase("manual_delivery")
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
	add_ground_shadow(n)
	var sp: AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	# Pawn frames are 192 px wide/high; their stance is at row 128,
	# not at the center of the texture. The body stays on its path.
	ground_sprite_feet(sp,32.0)
	sp.play("Pawn Idle")
	var entry: Dictionary={"node":n,"job":job,"home":at,"goal":at,"wait":0.0,"sheltered":false,"working":false,"house":null}
	worker_nodes.append(entry)
	sp.frame_changed.connect(func():worker_tree_strike(entry))
	assign_home(entry)
	if nav.region.size.x>0 and not valid_ground(n.global_position): n.global_position=entry.home


func goblin_territory_at(point: Vector2) -> bool:
	for base in enemy_bases:
		if base.faction=="goblin" and not base.captured and is_instance_valid(base.node) and point.distance_squared_to(base.node.global_position)<230.0*230.0:
			return true
	return false

func update_manual_progress(w: Dictionary) -> void:
	var n: Node2D=w.node
	var item: Dictionary=w.get("manual_target",{})
	var label: Label=n.get_node_or_null("HarvestProgress")
	if item.is_empty():
		if is_instance_valid(label): label.hide()
		return
	if not is_instance_valid(label):
		label=make_label(18)
		label.name="HarvestProgress"
		label.position=Vector2(-70,-100)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		n.add_child(label)
	var duration: float=8.0 if item.kind=="wood" else 5.0
	var remaining: float=maxf(0.0,duration-float(w.get("manual_elapsed",0.0)))
	label.text="Harvest %ds" % ceili(remaining) if remaining>0.0 else "Awaiting worker"
	label.show()

# Only player-ordered work continues through a quiet night; a raid still
# sends workers to shelter. A completed order must not start automatic work.
func worker_manual_duty(w:Dictionary) -> bool:
	return w.has("build_job") or not w.get("manual_target",{}).is_empty() or w.get("manual_delivery",false)

func worker_should_shelter(w:Dictionary) -> bool:
	if not shelter_required(): return false
	if chapter_three_shelter_active() or phase==Phase.WAVE or wave_preview or attack_hold>0.0: return true
	return not worker_manual_duty(w)

func move_workers(delta: float) -> void:
	for w in worker_nodes:
		var n: Node2D=w.node
		var sp: AnimatedSprite2D=n.get_node("AnimatedSprite2D")
		var should_shelter:=worker_should_shelter(w)
		if not should_shelter and not w.get("manual_target",{}).is_empty():
			w.manual_elapsed=float(w.get("manual_elapsed",0.0))+delta
		update_manual_progress(w)
		if w.has("delivery_state") and w.delivery_state in ["enter","inside","exit"]:
			if not should_shelter and w.has("build_job"):
				tick_construction(w.build_job,w,delta)
			deliver_worker(w,delta)
			continue
		if should_shelter and w.has("build_job"): w.build_job.text.text="Paused • shelter"
		if update_resident_shelter(w,delta,true): continue
		n.show()
		if w.get("manual_delivery",false) and w.get("drop",{}).is_empty() and int(w.get("carry",0))<=0 and not w.has("delivery_state"):
			w.erase("manual_delivery")
			if worker_should_shelter(w): continue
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
			if worker_should_shelter(w): continue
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
		if not drop.is_empty() and manual.is_empty() and goblin_territory_at(drop.position):
			drop.reserved=false
			w.drop={}
			drop={}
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
		if target.get("farm",false):
			if not farm_product_available(target):
				target.reserved=false
				w.resource={}
				if w.get("manual_target",{})==target: w.erase("manual_target")
				continue
			if kind!="wheat":
				var animal:=farm_product_animal(target)
				if not is_instance_valid(animal): target.reserved=false;w.resource={};continue
				target.animal=animal
				target.position=animal.global_position
		var tool := "Axe" if kind=="wood" else ("Pickaxe" if kind in ["gold","stone"] else "Knife")
		var work_at:Vector2=target.position
		if target.get("farm",false) and kind!="wheat":
			# Gather beside the animal instead of standing on its sprite.
			var side:= -1.0 if n.global_position.x<target.position.x else 1.0
			for direction in [side,-side]:
				var stand:=Vector2(target.position)+Vector2(32.0*direction,12.0)
				if valid_ground(stand) and local_walk_clear(stand,target.position):
					work_at=stand
					break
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
			if w.get("manual_target",{})==target and kind in ["wood","gold","stone"]:
				w.wait=float(w.get("manual_elapsed",0.0))
			else:
				w.wait+=delta
			if w.wait>= (8.0 if kind=="wood" else 5.0):
				w.wait=0.0
				if target.get("farm",false) and not farm_product_available(target):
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


func worker_walk(w: Dictionary, goal: Vector2, delta: float, anim: String, arrived_anim: String="Pawn Idle", preserve_task: bool=false) -> bool:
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
			clear_walk(n)
			if preserve_task:
				w.stuck=0.0
				return false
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
		if not item.ready or resource_room(item.kind)<=0 or (item.get("farm",false) and not farm_product_available(item)):
			requested_resources.erase(item)
			continue
		if (item.get("reserved",false) or worker_resource_skipped(w,item)): continue
		if goblin_territory_at(item.position): continue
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
		if goblin_territory_at(item.position): continue
		if item.kind=="stone" and castle_level<2: continue
		if item.get("farm",false) and not farm_product_available(item): continue
		if item.kind=="meat" and pref!="meat": continue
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
		_: return food_storage-food

func deposit_resource(k: String, count: int) -> int:
	var amount:=mini(count,maxi(0,resource_room(k)))
	match k:
		"gold": gold+=amount
		"wood": wood+=amount
		"stone": stone+=amount
		"wool": farm_stock.wool+=amount
		_:
			food+=amount
			farm_stock[k]=int(farm_stock.get(k,0))+amount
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

func farm_product_available(item: Dictionary) -> bool:
	if not item.get("farm",false): return true
	var kind:String=item.get("farm_kind",FARM_PRODUCT.get(item.kind,"farm"))
	var b:=farm_building(kind)
	if not is_instance_valid(b) or b.get_meta("dragon_disabled",false): return false
	if item.kind=="wheat": return true
	if kind=="farm" and herd_state in ["outbound","returning","gathering","inside","leaving"]: return false
	var count:=0
	for a in farm_animals_of(kind):
		if a.visible and not a.get_meta("farm_gate",false): count+=1
	return count>=2 if item.kind=="meat" else count>0

func farm_product_animal(item: Dictionary) -> Node2D:
	var kind:String=item.get("farm_kind",FARM_PRODUCT.get(item.kind,"farm"))
	var chosen:Variant=item.get("animal")
	var animals:=farm_animals_of(kind)
	if is_instance_valid(chosen) and chosen in animals and chosen.visible and not chosen.get_meta("farm_gate",false): return chosen
	for a in animals:
		if a.visible and not a.get_meta("farm_gate",false): return a
	return null

func add_farm_sources() -> void:
	for k in ["wheat","milk","wool","meat","eggs"]:
		var farm_kind:String=FARM_PRODUCT[k]
		var b:=farm_building(farm_kind)
		if not is_instance_valid(b): continue
		var exists:=false
		for old in resources:
			if old.get("farm",false) and old.kind==k: exists=true;break
		if exists: continue
		var item:Dictionary={"node":null,"kind":k,"farm_kind":farm_kind,"position":home_door(b)+Vector2(0,32),"ready":true,"regrow":0.0,"farm":true}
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
	# The doorway is foreground only while the actors cross the final threshold.
	# This prevents the castle staircase sprite from covering their feet.
	n.z_index=castle.z_index+2
	if not castle_threshold_step(n,castle_door(),delta,115.0,sprite,anim): return false
	n.hide()
	n.z_index=0
	if is_hero:
		hero.activity=false;hero.collision_layer=0;hero.collision_mask=0
	return true

func chapter_three_shelter_active()->bool:
	return strategic_ready and tutorial_done and is_instance_valid(campaign) and ((castle_level>=4 and campaign.next_chapter==1 and not campaign.home_defense_done) or (campaign.next_chapter==3 and not campaign.orc_defense_done))

func shelter_required() -> bool:
	return strategic_ready and (chapter_three_shelter_active() or dragon_test_countdown>=0.0 or day_cycle.elapsed>=120.0 or phase==Phase.WAVE or wave_preview or attack_hold>0.0)

func chapter_three_shelter_population()->void:
	# This scene starts after the villagers have already gone home. Set the
	# same doorway/inside state used by the normal animated resident exit.
	# The first call is hidden by chapter loading; subsequent calls only
	# catch newly recruited residents, relocated houses or newborn animals.
	for entry in villagers+worker_nodes:
		var n:Node2D=entry.node
		if not is_instance_valid(n) or n.get_meta("story_missing",false):continue
		var house:Node2D=entry.get("house")
		if not is_instance_valid(house) or not house.get_meta("built",true):
			assign_home(entry);house=entry.get("house")
		if not is_instance_valid(house):house=castle
		if entry.get("door_inside",false) and entry.get("door_building")==house and not n.visible:continue
		for key in ["door_leg","door_exiting","visit_state","home_transfer","roam_target","delivery_state","inside_left"]:
			entry.erase(key)
		entry.door_building=house
		entry.door_approach=home_door(house)
		entry.door_threshold=door_threshold(house)
		entry.door_inside=true
		entry.sheltered=true
		entry.shelter_building=house
		entry.shelter_destination=entry.door_approach
		n.global_position=entry.door_threshold
		n.z_index=0;n.hide()
		clear_walk(n)
		if entry in worker_nodes:
			release_work_point(entry)
			var progress:Label=n.get_node_or_null("HarvestProgress")
			if is_instance_valid(progress):progress.hide()
			n.get_node("AnimatedSprite2D").play("Pawn Idle")
		else:n.get_node("AnimatedSprite2D").play("idle")
	# Animals remain in their respective barns, not loose outside in the raid.
	for kind in FARM_KINDS:
		var building:=farm_building(kind)
		if not is_instance_valid(building):continue
		for animal in farm_animals_of(kind):
			if animal.get_meta("farm_inside",false) and not animal.visible:continue
			if not animal.get_meta("farm_gate",false):
				animal.set_meta("farm_collision_layer",animal.collision_layer)
				animal.set_meta("farm_collision_mask",animal.collision_mask)
			animal.set_meta("farm_gate",true)
			animal.set_meta("farm_inside",true)
			animal.set("herd_sheltered",true)
			animal.set("herd_arrived",true)
			animal.set("velocity",Vector2.ZERO)
			animal.collision_layer=0;animal.collision_mask=0
			animal.global_position=door_threshold(building)
			animal.z_index=0;animal.hide()
			animal.set_physics_process(false)
	herd_sheltering=true
	herd_day_rest=false
	herd_rest_clock=-1.0
	herd_state="inside"


func shelter_destination(entry: Dictionary) -> Vector2:
	if entry.has("shelter_destination") and valid_ground(entry.shelter_destination):
		return entry.shelter_destination
	var n:Node2D=entry.node
	var h:Node2D=entry.get("house")
	var home:Vector2=entry.home
	if is_instance_valid(h) and valid_ground(home) and (n.global_position.distance_to(home)<3.0 or not route_between(n.global_position,home).is_empty()):
		entry.shelter_destination=home
		entry.shelter_building=h
		return home
	var fallback:=castle_approach()
	entry.shelter_destination=fallback
	entry.shelter_building=castle
	return fallback

func resident_door_busy(h: Node2D, entry: Dictionary) -> bool:
	for other in villagers+worker_nodes:
		if other.node==entry.node or other.get("door_building")!=h: continue
		if not other.get("door_inside",false) and (other.get("door_leg",false) or other.get("door_exiting",false)): return true
	return false

func resident_enter(entry: Dictionary, h: Node2D, approach: Vector2, delta: float, worker: bool=false) -> bool:
	var n:Node2D=entry.node
	if entry.get("door_inside",false): return true
	if not is_instance_valid(h): return false
	var sp:AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	if not entry.get("door_leg",false):
		if worker: worker_walk(entry,approach,delta,"Pawn_Run","Pawn Idle",true)
		else: walk_npc(n,approach,92.0,delta)
		if n.global_position.distance_to(approach)>2.0: return false
		if resident_door_busy(h,entry):
			sp.play("Pawn Idle" if worker else "idle")
			return false
		entry.door_leg=true
		entry.door_building=h
		entry.door_approach=approach
		entry.door_threshold=door_threshold(h)
		clear_walk(n)
		n.z_index=1
	if not castle_threshold_step(n,entry.door_threshold,delta,75.0,sp,"Pawn_Run" if worker else "walk"): return false
	n.hide()
	n.z_index=0
	entry.door_inside=true
	entry.door_leg=false
	return true

func resident_exit(entry: Dictionary, delta: float, worker: bool=false) -> bool:
	var n:Node2D=entry.node
	if not entry.get("door_inside",false) and not entry.get("door_leg",false) and not entry.get("door_exiting",false): return true
	if entry.get("door_inside",false):
		var h:Node2D=entry.get("door_building")
		if is_instance_valid(h):
			if resident_door_busy(h,entry): return false
			entry.door_threshold=door_threshold(h)
			entry.door_approach=home_door(h)
		n.global_position=entry.door_threshold
		n.z_index=1
		n.show()
		entry.door_inside=false
	entry.door_exiting=true
	var sp:AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	if not castle_threshold_step(n,entry.door_approach,delta,75.0,sp,"Pawn_Run" if worker else "walk"): return false
	n.z_index=0
	n.show()
	for key in ["door_inside","door_leg","door_exiting","door_building","door_approach","door_threshold"]:
		entry.erase(key)
	clear_walk(n)
	return true

func update_resident_shelter(entry: Dictionary,delta: float,worker: bool=false) -> bool:
	var must_shelter:=worker_should_shelter(entry) if worker else shelter_required()
	if must_shelter:
		if entry.get("door_exiting",false):
			resident_exit(entry,delta,worker)
			return true
		entry.erase("visit_state")
		entry.visit_clock=20.0
		if entry.get("door_inside",false):
			entry.sheltered=true
			return true
		var destination:=shelter_destination(entry)
		if resident_enter(entry,entry.get("shelter_building",castle),destination,delta,worker): entry.sheltered=true
		return true
	if entry.get("sheltered",false) or entry.has("shelter_destination") or (worker and (entry.get("door_inside",false) or entry.get("door_leg",false) or entry.get("door_exiting",false))):
		if not resident_exit(entry,delta,worker): return true
		entry.sheltered=false
		entry.erase("shelter_destination")
		entry.erase("shelter_building")
		entry.erase("roam_target")
		entry.home_transfer=false
		entry.goal=entry.node.global_position
		entry.wait=0.0
		clear_walk(entry.node)
		return true
	return false

func update_shelter_signals() -> void:
	var enabled:=strategic_ready and phase in [Phase.PREPARE,Phase.WAVE]
	var night:bool=enabled and day_cycle.elapsed>=120.0
	var attack:bool=enabled and (chapter_three_shelter_active() or phase==Phase.WAVE or wave_preview or attack_hold>0.0)
	var new_night:=night and not shelter_night_signal
	var new_attack:=attack and not shelter_attack_signal
	if new_night or new_attack:
		shelter_bell_count+=1
		play_ui_sound("bell" if cached_sounds.has("bell") else "alarm")
		notice("Warning bell! Civilians and sheep are returning to shelter." if new_attack else "Evening bell. Idle workers and villagers return home; assigned workers finish their work.")
	elif enabled and not night and not attack and (shelter_night_signal or shelter_attack_signal):
		notice("All clear. Villagers and workers resume their duties.")
	if enabled and shelter_night_signal and not night:
		rooster_crow_count+=1
		play_ui_sound("rooster")
	shelter_night_signal=night
	shelter_attack_signal=attack

func move_civilians(delta: float) -> void:
	if chapter_three_shelter_active():
		chapter_three_shelter_population()
		return
	if royals_entering:
		if royal_enter(king,delta) and royal_enter(princess,delta) and royal_enter(hero,delta,true):
			royals_entering=false;strategic_ready=true
			notice("Chief of the Guard: open Troops to assign your soldiers.")
	move_workers(delta)
	update_herd(delta)
	for entry in villagers:
		var n:Node2D=entry.node
		if n.get_meta("story_missing",false):continue
		if farm_keepers.values().has(n) and is_instance_valid(farm_building(str(n.get_meta("keeper_farm","")))):continue
		if n==shepherd and (herd_sheltering or herd_state in ["gathering","outbound","grazing","returning","leaving","inside"]): continue
		if update_resident_shelter(entry,delta): continue
		if n!=shepherd and update_house_visit(entry,delta): continue
		roam_civilian(entry,delta)

func update_house_visit(entry: Dictionary, delta: float) -> bool:
	var h:Node2D=entry.get("house")
	var state:String=entry.get("visit_state","")
	if state=="inside" or state=="exiting":
		entry.visit_clock=float(entry.get("visit_clock",0.0))-delta
		if entry.visit_clock<=0.0:
			entry.visit_state="exiting"
			if resident_exit(entry,delta):
				entry.erase("visit_state")
				entry.visit_clock=rng.randf_range(20.0,45.0)
				entry.erase("roam_target")
		return true
	if not is_instance_valid(h) or h not in buildings or not h.get_meta("built",true) or h.get_meta("under_construction",false):
		if entry.get("door_leg",false):
			if not resident_exit(entry,delta): return true
		entry.erase("visit_state")
		return false
	if state=="returning":
		entry.visit_timeout=float(entry.visit_timeout)-delta
		if resident_enter(entry,h,entry.home,delta):
			entry.visit_state="inside"
			entry.visit_clock=rng.randf_range(4.0,10.0)
		elif entry.visit_timeout<=0.0 and not entry.get("door_leg",false):
			entry.erase("visit_state")
			entry.visit_clock=20.0
			clear_walk(entry.node)
		return true
	if not entry.has("visit_clock"): entry.visit_clock=rng.randf_range(12.0,40.0)
	entry.visit_clock=float(entry.visit_clock)-delta
	if entry.visit_clock<=0.0:
		entry.visit_state="returning"
		entry.visit_timeout=35.0
		clear_walk(entry.node)
		return true
	return false

func choose_pasture() -> Vector2:
	var farm:=current_farm_position()+Vector2(0,100)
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
		if v.kind!="VillagerChild" and not farm_keepers.values().has(v.node) and not v.node.get_meta("story_missing",false):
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

func herd_resident() -> Dictionary:
	for v in villagers:
		if v.node==shepherd: return v
	return {}

func farm_entry(animal: Node2D, building: Node2D, approach: Vector2, delta: float) -> bool:
	if animal.get_meta("farm_inside",false): return true
	if not animal.get_meta("farm_gate",false):
		animal.call("set_shelter_goal",approach)
		if animal.global_position.distance_to(approach)>10.0: return false
		animal.set_meta("farm_gate",true)
		animal.set("herd_arrived",true)
		animal.set("velocity",Vector2.ZERO)
		animal.set_physics_process(false)
		animal.set_meta("farm_collision_layer",animal.collision_layer)
		animal.set_meta("farm_collision_mask",animal.collision_mask)
		animal.collision_layer=0
		animal.collision_mask=0
		animal.z_index=1
	if not castle_threshold_step(animal,door_threshold(building),delta,65.0,animal.get_node("AnimatedSprite2D"),"move"): return false
	animal.hide()
	animal.z_index=0
	animal.set_meta("farm_inside",true)
	if animal.has_meta("farm_relocation"): animal.remove_meta("farm_relocation")
	return true

func farm_exit(animal: Node2D, building: Node2D, approach: Vector2, delta: float) -> bool:
	if not animal.get_meta("farm_gate",false):
		if animal.get("herd_sheltered"): animal.call("release_herd",animal.global_position)
		return true
	if animal.get_meta("farm_inside",false):
		animal.global_position=door_threshold(building)
		animal.show()
		animal.z_index=1
		animal.remove_meta("farm_inside")
	if not castle_threshold_step(animal,approach,delta,65.0,animal.get_node("AnimatedSprite2D"),"move"): return false
	animal.z_index=0
	animal.collision_layer=int(animal.get_meta("farm_collision_layer",4))
	animal.collision_mask=int(animal.get_meta("farm_collision_mask",1))
	animal.remove_meta("farm_gate")
	animal.call("release_herd",animal.global_position)
	animal.set_physics_process(true)
	return true

func flock_enter(animals:Array[Node2D],building:Node2D,approach:Vector2,delta:float) -> bool:
	# Reserve the doorway for one animal for the entire approach, not only
	# once it touches the gate. Picking the nearest animal on each physics
	# tick caused similarly distant cows to swap lead/wait destinations
	# every tick (turning back and forth forever).
	var next_animal:=meta_node(building,"farm_entry_lead")
	if not is_instance_valid(next_animal) or next_animal not in animals or next_animal.get_meta("farm_inside",false):
		next_animal=null
		for a in animals:
			if a.get_meta("farm_gate",false) and not a.get_meta("farm_inside",false):
				next_animal=a
				break
		if next_animal==null:
			var best:=INF
			for a in animals:
				if a.get_meta("farm_inside",false): continue
				var distance:=a.global_position.distance_squared_to(approach)
				if distance<best:
					best=distance
					next_animal=a
		if is_instance_valid(next_animal):
			building.set_meta("farm_entry_lead",next_animal)
		elif building.has_meta("farm_entry_lead"):
			building.remove_meta("farm_entry_lead")
	var all_inside:=true
	for index in range(animals.size()):
		var a:Node2D=animals[index]
		if a.get_meta("farm_inside",false): continue
		if a==next_animal:
			if a.has_meta("farm_wait_goal"): a.remove_meta("farm_wait_goal")
			if not farm_entry(a,building,approach,delta): all_inside=false
			elif building.has_meta("farm_entry_lead"): building.remove_meta("farm_entry_lead")
		else:
			all_inside=false
			if not a.has_meta("farm_wait_goal"):
				var point:=approach+Vector2((index%4-1.5)*35.0,40.0+floori(index/4.0)*35.0)
				var cell:=nearest_cell(point)
				a.set_meta("farm_wait_goal",nav_world(cell) if cell!=INVALID_CELL else approach)
			a.call("set_shelter_goal",a.get_meta("farm_wait_goal"))
	return all_inside

func flock_exit(animals:Array[Node2D],building:Node2D,approach:Vector2,delta:float) -> bool:
	if building.has_meta("farm_entry_lead"): building.remove_meta("farm_entry_lead")
	for a in animals:
		if a.has_meta("farm_wait_goal"): a.remove_meta("farm_wait_goal")
		if a.get_meta("farm_gate",false):
			farm_exit(a,building,approach,delta)
			return false
		elif a.get("herd_sheltered") and not a.get_meta("farm_relocation",false): a.call("release_herd",a.global_position)
	return true

func ensure_farm_keepers()->void:
	for kind in ["hen_farm","cow_farm"]:
		var current:Node2D=farm_keepers.get(kind)
		if is_instance_valid(current) and not current.is_queued_for_deletion() and villagers.any(func(v):return v.node==current):
			continue
		farm_keepers.erase(kind)
		for v in villagers:
			var npc:Node2D=v.node
			if v.kind=="VillagerChild" or npc==shepherd or farm_keepers.values().has(npc) or npc.get_meta("story_missing",false):continue
			farm_keepers[kind]=npc
			var occupation:="Poultry keeper" if kind=="hen_farm" else "Cowherd"
			npc.set_meta("occupation",occupation)
			npc.set_meta("keeper_farm",kind)
			var tag:=make_label(13,Color("fff1be"))
			tag.name="FarmKeeperLabel"
			tag.text=occupation
			tag.position=Vector2(-42,-60)
			tag.add_theme_color_override("font_outline_color",Color("222629"))
			tag.add_theme_constant_override("outline_size",4)
			npc.add_child(tag)
			break

func farm_keeper_entry(kind:String)->Dictionary:
	var keeper:Node2D=farm_keepers.get(kind)
	if is_instance_valid(keeper):
		for v in villagers:
			if v.node==keeper:return v
	return {}

func patrol_farm_keeper(entry:Dictionary,approach:Vector2,delta:float)->void:
	var n:Node2D=entry.node
	if n.global_position.distance_to(approach)>140.0 or not valid_ground(n.global_position):
		walk_npc(n,approach,86.0,delta)
		return
	var sp:AnimatedSprite2D=n.get_node("AnimatedSprite2D")
	var wait:=maxf(0.0,float(entry.get("keeper_wait",0.0))-delta)
	entry.keeper_wait=wait
	if wait>0.0:
		sp.play("idle")
		return
	var target:Vector2=entry.get("keeper_goal",n.global_position)
	if n.global_position.distance_to(target)<3.0 or not local_walk_clear(n.global_position,n.global_position.move_toward(target,42.0*delta)):
		entry.keeper_goal=local_roam_target(n.global_position,approach,100,30,70)
		entry.keeper_wait=2.2
		sp.play("idle")
		return
	var before:=n.global_position
	n.global_position=before.move_toward(target,42.0*delta)
	if absf(n.global_position.x-before.x)>0.01:sp.flip_h=n.global_position.x<before.x
	sp.play("walk")

func update_other_farms(delta:float,danger:bool) -> void:
	for kind in ["hen_farm","cow_farm"]:
		var building:=farm_building(kind)
		if not is_instance_valid(building):continue
		var animals:=farm_animals_of(kind)
		var approach:=home_door(building)
		var keeper:=farm_keeper_entry(kind)
		if danger:
			var ready:=true
			if not keeper.is_empty():
				if keeper.get("door_exiting",false) or ((keeper.get("door_inside",false) or keeper.get("door_leg",false)) and keeper.get("door_building")!=building):
					ready=resident_exit(keeper,delta)
				elif not keeper.get("door_inside",false) and not keeper.get("door_leg",false):
					walk_npc(keeper.node,approach,105.0,delta)
			var all_inside:=flock_enter(animals,building,approach,delta)
			if ready and all_inside and not keeper.is_empty():
				if resident_enter(keeper,building,approach,delta):keeper.sheltered=true
		else:
			if not keeper.is_empty():
				if not resident_exit(keeper,delta):continue
				keeper.sheltered=false
				keeper.erase("visit_state")
				keeper.erase("shelter_destination")
				keeper.erase("shelter_building")
			if not flock_exit(animals,building,approach,delta):continue
			for a in animals:
				if a.get_meta("farm_relocation",false) and a.get("herd_arrived"):
					a.call("release_herd",a.global_position)
					a.remove_meta("farm_relocation")
			if not keeper.is_empty():patrol_farm_keeper(keeper,approach,delta)

func update_herd(delta: float) -> void:
	ensure_shepherd()
	ensure_farm_keepers()
	var danger:=shelter_required()
	update_other_farms(delta,danger)
	if is_instance_valid(campaign) and campaign.scripted_flock_active:return
	var building:=current_farm_building()
	if not is_instance_valid(building): return
	var farm:=current_farm_position()+Vector2(0,100)
	var approach:=home_door(building)
	var animals:=farm_animals_of("farm")
	var keeper:=herd_resident()
	if is_instance_valid(shepherd):
		shepherd.get_node("ShepherdLabel").visible=herd_state!="farm"
	if danger:
		herd_sheltering=true
		herd_day_rest=false
		herd_rest_clock=-1.0
	if danger or (herd_day_rest and herd_rest_clock!=0.0):
		herd_state="returning"
		var keeper_ready:=true
		if not keeper.is_empty():
			if keeper.get("door_exiting",false) or ((keeper.get("door_leg",false) or keeper.get("door_inside",false)) and keeper.get("door_building")!=building):
				keeper_ready=resident_exit(keeper,delta)
			elif not keeper.get("door_leg",false) and not keeper.get("door_inside",false):
				walk_npc(shepherd,approach,105.0,delta)
		if flock_enter(animals,building,approach,delta) and keeper_ready:
			if keeper.is_empty() or resident_enter(keeper,building,approach,delta):
				herd_state="inside"
				if not keeper.is_empty(): keeper.sheltered=true
				if herd_day_rest:
					if herd_rest_clock<0.0: herd_rest_clock=6.0
					herd_rest_clock=maxf(0.0,herd_rest_clock-delta)
		return
	if herd_sheltering:
		herd_state="leaving"
		if not keeper.is_empty() and not resident_exit(keeper,delta): return
		if not flock_exit(animals,building,approach,delta): return
		herd_sheltering=false
		herd_day_rest=false
		herd_rest_clock=-1.0
		herd_state="farm"
		herd_clock=2.5
		if not keeper.is_empty():
			keeper.sheltered=false
			keeper.erase("visit_state")
			keeper.erase("shelter_destination")
			keeper.erase("shelter_building")
			keeper.erase("roam_target")
		return
	if sheep_nodes.is_empty(): return
	for a in sheep_nodes:
		if a.get_meta("farm_relocation",false) and a.get("herd_arrived"):
			a.call("release_herd",a.global_position)
			a.remove_meta("farm_relocation")
	if not is_instance_valid(shepherd):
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
			else:
				herd_sheltering=true
				herd_day_rest=true
				herd_rest_clock=-1.0
				herd_state="returning"
	elif herd_state=="grazing" and is_instance_valid(shepherd):
		walk_npc(shepherd,pasture+Vector2(0,-15),35,delta)

func add_ground_shadow(n: Node2D) -> void:
	if n.has_node("GroundShadow") or n.has_node("Shadow"): return
	var shadow:=Polygon2D.new()
	shadow.name="GroundShadow"
	shadow.color=Color(0.08,0.07,0.06,0.28)
	shadow.z_index=-1
	var points:=PackedVector2Array()
	for i in range(24):
		var a:=TAU*float(i)/24.0
		points.append(Vector2(cos(a)*19.0,sin(a)*7.0))
	shadow.polygon=points
	n.add_child(shadow)

# Use a stable stance/ground-contact line measured from the idle artwork.
# Never sort by sprite centre, head, weapon tip or a changing animation AABB.
# Root coordinates, collision, navigation and door thresholds are untouched.
func ground_sprite_feet(sprite: AnimatedSprite2D, foot_from_center:float) -> void:
	sprite.position.y=-(foot_from_center+sprite.offset.y)*sprite.scale.y

func align_actor_feet(actor: Actor, scene: PackedScene) -> void:
	# The dragon has its own altitude and shadow controller. Do not modify it.
	if scene==DRAGON: return
	var foot:=0.0
	match scene:
		COMMANDER,WARRIOR: foot=36.0
		ARCHER: foot=33.0
		LANCER: foot=37.0
		MONK: foot=35.0
		GOBLIN: foot=81.5
		GOBLIN_ARCHER: foot=85.5
		ORC: foot=93.5
		ELF: foot=71.5
		SLIME: foot=88.5
		_:
			if scene==UNIT_SCENES.axe: foot=114.0
			elif scene in [UNIT_SCENES.heavy,UNIT_SCENES.cavalry,UNIT_SCENES.siege]: foot=113.0
	if foot>0.0: ground_sprite_feet(actor.sprite,foot)

# A royal companion is an expedition actor, not a recruit or a camp slot.
func configure_royal_expedition_king(actor:Actor)->void:
	var sheet:=preload("res://assets/spritesheets/characters/royal_blue/King_Blue_Spritesheet_v2.png")
	var frames:=SpriteFrames.new()
	frames.remove_animation("default")
	for row in range(3):
		var anim:String=["idle","run","attack"][row]
		frames.add_animation(anim)
		frames.set_animation_speed(anim,[6.0,10.0,9.0][row])
		frames.set_animation_loop(anim,anim!="attack")
		for i in range(6):
			var tile:=AtlasTexture.new()
			tile.atlas=sheet;tile.region=Rect2(i*256,row*256,256,256);tile.filter_clip=true
			frames.add_frame(anim,tile)
	actor.sprite.sprite_frames=frames
	actor.sprite.scale=Vector2.ONE*0.53
	ground_sprite_feet(actor.sprite,114.0)
	actor.unit_name="King Aldren"
	actor.max_hp=240;actor.hp=actor.max_hp
	actor.damage=22;actor.speed=175.0;actor.reach=60.0
	actor.attack_animation=&"attack";actor.attack_delay=0.33;actor.attack_duration=0.72
	actor.combo_enabled=false;actor.ranged=false
	actor.set_meta("role","king")
	actor.set_meta("royal_companion",true)
	actor.refresh_nameplate()
	actor.play_anim("idle")

func spawn_actor(scene: PackedScene, at: Vector2) -> Actor:
	var actor := scene.instantiate() as Actor
	actor.terrain_step=step_allowed
	actor.position = at
	objects.add_child(actor)
	align_actor_feet(actor,scene)
	if actor.unit_name not in ["Warrior","Archer","Lancer"] or actor.team!="ally": add_ground_shadow(actor)
	actor.defeated.connect(on_defeat)
	actor.strike.connect(on_strike)
	actor.attack_started.connect(func(a):play_world_sound("bow" if a.ranged else "sword",a.position,-13))
	actor.footstep.connect(func(a):play_world_sound("step",a.position,-24))
	return actor

func spawn_enemy(scene: PackedScene, at: Vector2, active: bool=true) -> Actor:
	var actor := spawn_actor(scene,at)
	actor.activity = active
	actor.collision_layer=0
	actor.collision_mask=0
	actor.terrain_step=enemy_ground_step
	actor.set_meta("raid_slot",enemies.size()%8)
	enemies.append(actor)
	return actor

func _physics_process(delta: float) -> void:
	if chapter_loading or phase in [Phase.MENU,Phase.VICTORY,Phase.FAILED]:return
	if chapter_transition_active or (is_instance_valid(campaign) and campaign.visible) or cinematic or dialogue.visible or guide_overlay.visible or mission_overlay.visible or phase in [Phase.TALK,Phase.KING_TALK]:
		if strategic_ready and phase in [Phase.PREPARE,Phase.WAVE]:tick_story_background(delta)
		return
	hero.update_timers(delta)
	for e in enemies.duplicate():
		if is_instance_valid(e): e.update_timers(delta)
	for t in troops.duplicate():
		if is_instance_valid(t):
			t.update_timers(delta)
			if strategic_ready and phase==Phase.PREPARE and t.alive:
				var service:float=float(t.get_meta("service_seconds",0.0))+delta
				if service>=240.0:
					service-=240.0
					t.experience+=5
					t.set_meta("service_days",int(t.get_meta("service_days",0))+1)
				t.set_meta("service_seconds",service)
	if hero.alive and hero.activity and not overview and not meeting_active:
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
		if live_enemies() == 0 and hero.attack_left<=0.0:
			hero.play_anim("idle")
			phase = Phase.ESCORT
			prepare_escort_route()
			reputation += 10
			notice("Princess rescued! Follow her to the kingdom.")
			show_dialogue([
				["Princess Elara","Thank you, soldier. You arrived just in time.","princess",3],
				["Soldier","Are you alright?","player",1],
				["Princess Elara","Yes. My name is Elara. I am the princess of this kingdom.","princess",0],
				["Soldier","Which kingdom is this?","player",1],
				["Princess Elara","The Blue Kingdom. Come with me. My father will be grateful for what you've done.","princess",0]
			])
	elif phase == Phase.ESCORT:
		advance_princess_escort(delta)
		if escort_arrived and (meeting_active or hero.global_position.distance_to(princess.global_position)<145):
			if not escort_castle_dialogue_done:
				escort_castle_dialogue_done=true
				hero.velocity=Vector2.ZERO
				hero.play_anim("idle")
				show_dialogue([
					["Princess Elara","We're almost there. You can see our castle from here.","princess",0],
					["Soldier","This kingdom seems peaceful.","player",0],
					["Princess Elara","It may look peaceful, but we have been facing many troubles lately.","princess",2],
					["Princess Elara","Come. My father is waiting inside the castle.","princess",0]
				])
				return
			if not meeting_active:
				meeting_active=true
				hero.velocity=Vector2.ZERO
				hero.blocking=false
				notice("Follow Elara inside the castle.")
			# Follow the authored gate corridor only after reaching its legal approach.
			# Princess enters first, then the commander; neither vanishes early.
			if royal_enter(princess,delta) and royal_enter(hero,delta,true):
				meeting_active=false
				phase=Phase.KING_TALK
				chapter_transition_active=true
				cinematic=true
				play_royal_audience.call_deferred()
			update_camera(delta)
			return
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.alive and e.activity:
			enemy_ai(e)
	update_arrival_groups(delta)
	for t in troops.duplicate():
		if is_instance_valid(t) and t.alive:
			troop_ai(t)
	if phase == Phase.PREPARE or phase == Phase.WAVE:
		update_kingdom(delta)
		move_civilians(delta)
		update_commander_home(delta)
	update_camera(delta)
	hud_refresh_clock-=delta
	if hud_refresh_clock<=0:
		hud_refresh_clock=0.1
		update_hud()

# Story UI locks player controls and camera, not the village simulation.
func tick_story_background(delta:float)->void:
	if not is_instance_valid(campaign) or not campaign.in_battle:hero.tick_recovery(delta)
	for t in troops.duplicate():
		if not is_instance_valid(t) or not t.alive:continue
		# Expedition soldiers and the commander are controlled by the procession.
		if is_instance_valid(campaign) and campaign.home_posts.has(t.get_instance_id()):
			if not campaign.in_battle:t.tick_recovery(delta)
			continue
		t.update_timers(delta)
		troop_ai(t)
	if phase==Phase.WAVE:
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.alive and e.activity:
				e.update_timers(delta)
				enemy_ai(e)
	update_arrival_groups(delta)
	update_kingdom(delta,true)
	move_civilians(delta)

func tick_story_visuals(delta:float)->void:
	if not strategic_ready or phase not in [Phase.PREPARE,Phase.WAVE]:return
	update_day_night(delta)
	update_shelter_signals()
	animate_tree_sprites(delta)
	animate_shore_foam(delta)
	update_garrisons(delta)

func enemy_ai(e: Actor) -> void:
	if e.get_meta("wild_slime",false):
		wild_slime_ai(e);return
	if e.get_meta("settlement_raider",false):
		settlement_raid_ai(e);return
	if e.get_meta("faction","")=="dragon":
		flying_enemy_ai(e);return
	if e.get_meta("airborne",false):
		flying_enemy_ai(e);return
	if e.has_meta("enemy_base_id"):
		enemy_base_guard_ai(e);return
	if e.get_meta("outpost_guard",false):
		if not is_instance_valid(outpost):
			e.drive(Vector2.ZERO)
			return
		defend_patrol_post(e, outpost.global_position, false)
		return
	# Rescue goblins and active invasion forces retain their special objectives.
	# Any other ground enemy stays with its own patrol post.
	if e!=raider and phase!=Phase.WAVE and phase!=Phase.RESCUE:
		defend_patrol_post(e,e.home,false)
		return
	if e == raider and is_instance_valid(raid_target) and raid_target.is_inside_tree() and raid_target.visible:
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
		if is_instance_valid(t) and t.alive and t.get_meta("assignment","camp") not in ["camp","return"] and t.global_position.distance_to(e.global_position)<420 and not t.has_meta("arrival_group"):
			if target == null or t.global_position.distance_to(e.global_position) < target.global_position.distance_to(e.global_position):
				target = t
	if target != null:
		if not e.ranged and target.get_meta("assignment","")=="tower" and target.has_meta("tower"):
			var tower: Node2D=target.get_meta("tower")
			if is_instance_valid(tower):
				if e.global_position.distance_to(tower.global_position)<=e.reach+55:
					e.drive(Vector2.ZERO);e.attack(tower)
				else: navigate(e,tower.global_position,e.reach+40)
				return
		var dist := e.global_position.distance_to(target.global_position)
		if dist <= e.reach:
			e.drive(Vector2.ZERO)
			e.attack(target)
		else:
			navigate(e,target.global_position,e.reach*0.88)
	elif phase == Phase.WAVE:
		if e.global_position.distance_to(CASTLE_POS) <= e.reach+90:
			e.drive(Vector2.ZERO)
			e.attack(castle)
		else:
			var slot:=int(e.get_meta("raid_slot",0))
			var offset:=Vector2(-105.0+70.0*float(slot%4),65.0+55.0*floori(float(slot)/4.0))
			navigate(e,CASTLE_POS+offset,18.0)
	else:
		navigate(e,e.home,GUARD_HOME_STOP)

func travel_troop_assignment(t: Actor, goal: Vector2) -> bool:
	if t.attack_left>0 or t.hurt_left>0 or t.knockback_left>0: return false
	var before:=t.global_position
	var delta:=get_physics_process_delta_time()
	var result:=travel_node(t,goal,t.speed*TROOP_TRAVEL_MULTIPLIER*(1.35 if float(t.get_meta("spell_haste",0))>0 else 1.0),delta)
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
	return result==2

func meta_node(owner: Object, key: StringName) -> Node2D:
	if not is_instance_valid(owner) or not owner.has_meta(key): return null
	var value: Variant=owner.get_meta(key)
	if typeof(value)!=TYPE_OBJECT or not is_instance_valid(value): return null
	return value as Node2D

func assigned_to_tower(unit: Actor, tower: Node2D) -> bool:
	return is_instance_valid(tower) and meta_node(unit,"tower")==tower

func tower_platform(tower: Node2D) -> Vector2:
	return tower.to_global(Vector2(0,TOWER_PLATFORM_Y))

func tower_slot_position(t: Actor,tower: Node2D) -> Vector2:
	var slot:=0
	for other in troops:
		if other==t: break
		if is_instance_valid(other) and other.alive and assigned_to_tower(other,tower): slot+=1
	var count:=tower_occupants(tower)
	var columns:=mini(3,maxi(1,count))
	var row:=floori(float(slot)/3.0)
	var row_count:=mini(columns,count-int(row)*3)
	return tower_platform(tower)+Vector2((float(slot%3)-float(row_count-1)*0.5)*36.0*tower.scale.x, -float(row)*24.0*tower.scale.y)

func refresh_tower_slots(tower: Node2D) -> void:
	for t in troops:
		if is_instance_valid(t) and t.alive and assigned_to_tower(t,tower) and t.get_meta("assignment","")=="tower":
			t.position=tower_slot_position(t,tower)

func tower_entry(tower: Node2D) -> Vector2:
	var cell:=nearest_cell(tower.position+Vector2(0,65))
	return tower.position+Vector2(0,65) if cell==INVALID_CELL else nav_world(cell)

func suspend_tower_guards(tower: Node2D) -> void:
	for t in troops:
		if not is_instance_valid(t) or not t.alive or not assigned_to_tower(t,tower): continue
		if t.get_meta("assignment","")=="tower":
			t.position=tower_entry(tower)
			t.z_index=0
			t.collision_mask=1
			t.collision_layer=2
		t.set_meta("assignment","tower_wait")
		t.order=tower_entry(tower)
		clear_walk(t)
		t.drive(Vector2.ZERO)

func resume_tower_guards(tower: Node2D) -> void:
	for t in troops:
		if is_instance_valid(t) and t.alive and assigned_to_tower(t,tower) and t.get_meta("assignment","")=="tower_wait":
			t.order=tower_entry(tower)
			clear_walk(t)
			t.set_meta("assignment","deploy")

func tower_guards_in_transition(tower: Node2D) -> bool:
	for t in troops:
		if is_instance_valid(t) and t.alive and assigned_to_tower(t,tower) and t.get_meta("assignment","") in ["climb","descend"]: return true
	return false

func tower_capacity(tower: Node2D) -> int:
	if tower.get_meta("dragon_disabled",false): return 0
	return maxi(1,int(tower.get_meta("level",1)))

func tower_occupants(tower: Node2D) -> int:
	var total:=0
	for t in troops:
		if is_instance_valid(t) and t.alive and assigned_to_tower(t,tower): total+=1
	return total


func troop_ai(t: Actor) -> void:
	var state: String=t.get_meta("assignment","camp")
	t.set_meta("slow_patrol",false)
	if t.has_meta("arrival_group"):
		if state!="deploy" or not t.has_meta("raid_target"):
			t.remove_meta("arrival_group")
		else:
			var base:=base_by_id(int(t.get_meta("raid_target")))
			if base.is_empty() or base.get("captured",false):
				if t.has_meta("raid_session"):
					finish_base_raid(int(t.get_meta("raid_session")),"Victory" if not base.is_empty() and base.get("captured",false) else "Raid cancelled")
				else: cancel_arrival_group(int(t.get_meta("arrival_group")))
				return
			if not t.get_meta("arrival_ready",false):
				t.set_meta("arrival_ready",travel_troop_assignment(t,t.order))
			else: t.drive(Vector2.ZERO)
			return
	if state=="allied_arrival":
		update_allied_arrival(t);return
	if state=="raid_return":
		update_raid_return(t)
		return
	if state in ["climb","descend"]: return
	if state=="tower_wait":
		if travel_troop_assignment(t,t.order): t.drive(Vector2.ZERO)
		return
	if state=="ore_pickup":
		var ore: Node2D=meta_node(t,"ore_target") as Node2D
		if not is_instance_valid(ore):
			finish_ore_assignment(t)
		elif travel_troop_assignment(t,nav_world(nearest_cell(ore.global_position))) :
			t.set_meta("carried_essence",int(ore.get_meta("amount",0)))
			ore.queue_free()
			t.remove_meta("ore_target")
			t.set_meta("assignment","slime_deliver")
			clear_walk(t)
		return
	if state=="slime_collect":
		var target: Actor=meta_node(t,"collection_target") as Actor
		if not is_instance_valid(target) or not target.alive:
			t.set_meta("assignment","slime_deliver" if t.has_meta("carried_essence") else "return")
		elif t.global_position.distance_to(target.global_position)<=t.reach:
			t.drive(Vector2.ZERO)
			t.attack(target)
		else: navigate(t,target.global_position,t.reach*0.85)
		return
	if state=="slime_deliver":
		if travel_troop_assignment(t,castle_approach()):
			slime_essence+=int(t.get_meta("carried_essence",0))
			t.remove_meta("carried_essence")
			finish_ore_assignment(t)
			notice("Green ore delivered to castle.")
		return
	if t.has_meta("command_enemy"):
		var target: Actor=meta_node(t,"command_enemy") as Actor
		if is_instance_valid(target) and target.alive:
			if t.global_position.distance_to(target.global_position)<=t.reach:
				t.drive(Vector2.ZERO)
				t.attack(target)
			else: navigate(t,target.global_position,t.reach*0.85)
			return
		t.remove_meta("command_enemy")
	var role: String=t.get_meta("role","warrior")
	if phase==Phase.WAVE and state=="patrol" and t.morale<20.0:
		if t.has_meta("raid_session"):
			withdraw_raid_unit(t)
			return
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

			notice(t.unit_name+" is back at camp.")
		return
	if state=="deploy" and t.has_meta("raid_target"):
		var raid_base := base_by_id(int(t.get_meta("raid_target")))
		if raid_base.is_empty() or raid_base.get("captured",false) or not is_instance_valid(raid_base.get("node")):
			if t.has_meta("raid_session"):
				finish_base_raid(int(t.get_meta("raid_session")),"Victory" if not raid_base.is_empty() and raid_base.get("captured",false) else "Raid cancelled")
			else:
				t.remove_meta("raid_target")
				t.set_meta("assignment","return")
				t.order=t.home
				clear_walk(t)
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
	if state=="patrol" and t.has_meta("raid_target"):
		var target_base:=base_by_id(int(t.get_meta("raid_target")))
		if target_base.is_empty() or target_base.get("captured",false) or not is_instance_valid(target_base.get("node")):
			if t.has_meta("raid_session"):
				finish_base_raid(int(t.get_meta("raid_session")),"Victory" if not target_base.is_empty() and target_base.get("captured",false) else "Raid cancelled")
			else:
				t.remove_meta("raid_target")
				t.set_meta("assignment","return")
				t.order=t.home
				clear_walk(t)
			return
		if role!="monk":
			var guard:=nearest_troop_enemy(t,180)
			if guard!=null:
				if t.position.distance_to(guard.position)<=t.reach:
					t.drive(Vector2.ZERO)
					t.attack(guard)
				else: navigate(t,guard.position,t.reach*0.85)
				return
			var goal: Vector2=target_base.node.global_position
			if t.global_position.distance_to(goal)<=t.reach+45:
				t.drive(Vector2.ZERO)
				t.attack(target_base.node)
			else: navigate(t,goal,t.reach+32)
			return
	if role=="monk":
		var injured: Actor=null
		for ally in troops + [hero]:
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
	if t.get_meta("rally_hold",false) and state=="patrol":
		if t.global_position.distance_to(t.order)>12: navigate(t,t.order,8)
		else: t.drive(Vector2.ZERO)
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
	t.set_meta("tower_exit",tower_entry(tower))
	t.collision_mask=0
	t.collision_layer=0
	t.z_index=4
	var tw:=create_tween()
	tw.tween_property(t,"position",tower_slot_position(t,tower),0.45)
	await tw.finished
	if is_instance_valid(t) and t.alive:
		t.set_meta("assignment","tower")
		refresh_tower_slots(tower)
		t.play_anim("idle")
		notice(t.unit_name+" is on the tower.")
		if t.get_meta("recall_after_climb",false):
			t.remove_meta("recall_after_climb")
			descend_tower(t)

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
	var previous_tower: Node2D=meta_node(t,"tower")
	if t.has_meta("tower"): t.remove_meta("tower")
	if is_instance_valid(previous_tower): refresh_tower_slots(previous_tower)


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
	var manual:=get_node_or_null("MapLayout/Elevation/NavigationObstacles")
	if manual!=null:
		for child in manual.get_children():
			if child is CollisionShape2D and not child.disabled and child.shape is RectangleShape2D:
				var bounds:=Rect2()
				var half:Vector2=child.shape.size*0.5
				for corner in [Vector2(-half.x,-half.y),Vector2(half.x,-half.y),Vector2(half.x,half.y),Vector2(-half.x,half.y)]:
					var point:Vector2=child.to_global(corner)
					if bounds==Rect2(): bounds=Rect2(point,Vector2.ZERO)
					else: bounds=bounds.expand(point)
				desired[child.get_instance_id()]=footprint_cells(bounds.grow(12.0))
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
	return footprint_cells(Rect2(n.position-Vector2(48,45),Vector2(96,72)).merge(collision_rect(n)).grow(12.0))

func resource_nav_rect(item: Dictionary) -> Rect2i:
	var rect:=Rect2(item.position-Vector2(26,28),Vector2(52,49))
	if is_instance_valid(item.node): rect=rect.merge(collision_rect(item.node).grow(WORKER_CONTACT_GAP))
	return footprint_cells(rect.grow(12.0))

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
	elevation_layers.clear()
	for layer_name in ["Elevation", "Elevation2"]:
		var terrain_layer := map_layout.get_node_or_null(layer_name) as TileMapLayer
		if terrain_layer != null: elevation_layers.append(terrain_layer)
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

	# Optional painted helper layers override the legacy atlas interpretation.
	# Slope/DropDown connect ground and elevation 1; suffix 2 connects 1 and 2.
	for helper_name in ["Slope", "Slope2", "DropDown", "DropDown2", "Cliff", "Blocked", "NavigationWater"]:
		var helper := map_layout.get_node_or_null(helper_name) as TileMapLayer
		if helper == null or helper.tile_set == null: continue
		var kind := -1
		if helper_name == "Slope": kind = 11
		elif helper_name == "Slope2": kind = 12
		elif helper_name == "DropDown": kind = 21
		elif helper_name == "DropDown2": kind = 22
		for cell in helper.get_used_cells():
			var center := helper.map_to_local(cell)
			var half := Vector2(helper.tile_set.tile_size) * 0.5
			var a := helper.to_global(center - half + Vector2(0.01, 0.01))
			var b := helper.to_global(center + half - Vector2(0.01, 0.01))
			for y in range(floori(minf(a.y,b.y)/16.0), floori(maxf(a.y,b.y)/16.0)+1):
				for x in range(floori(minf(a.x,b.x)/16.0), floori(maxf(a.x,b.x)/16.0)+1):
					elevation_cells[Vector2i(x,y)] = kind
		helper.hide()
		helper.collision_enabled = false
		helper.navigation_enabled = false

func elevation_type(p: Vector2) -> int:
	return int(elevation_cells.get(Vector2i(floori(p.x/16),floori(p.y/16)),0))

func elevation_link(a: int,b: int) -> bool:
	if a<0 or b<0: return false
	if a==b: return true
	# A drop is a directed transition: high -> drop -> low only.
	if a>=20: return b==a-21
	if b>=20: return a==b-20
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

func spawn_farm_animals() -> void:
	for a in farm_animals:
		if is_instance_valid(a): a.queue_free()
	farm_animals.clear()
	for i in range(5):
		var species:="Chicken" if i<3 else "Cow"
		var kind:="hen_farm" if i<3 else "cow_farm"
		var barn:=farm_building(kind)
		if not is_instance_valid(barn): continue
		var origin:=home_door(barn)+Vector2(0,35)
		var slot:=i if i<3 else i-3
		var a:=CharacterBody2D.new()
		a.name=species+str(slot+1)
		a.set_meta("farm_kind",kind)
		a.set_meta("animal_sex","cock" if i==0 else ("hen" if i<3 else "cow"))
		a.set_script(preload("res://scripts/resources/sheep.gd"))
		a.motion_mode=CharacterBody2D.MOTION_MODE_FLOATING
		a.collision_layer=0
		a.collision_mask=1
		a.set("wander_radius",110.0)
		a.set("walk_speed",26.0 if i<3 else 20.0)
		var sp:=AnimatedSprite2D.new()
		sp.name="AnimatedSprite2D"
		var frames:=SpriteFrames.new()
		frames.remove_animation("default")
		for clip in [["Idle","idle",6,6.0],["Walk","move",4,10.0],["Eat","graze",12,10.0]]:
			var texture:Texture2D=load("res://assets/spritesheets/resources/farm_animals/"+species+"_"+clip[0]+".png")
			frames.add_animation(clip[1])
			frames.set_animation_speed(clip[1],clip[3])
			for f in range(clip[2]):
				var atlas:=AtlasTexture.new()
				atlas.atlas=texture
				atlas.region=Rect2(128*f,0,128,128)
				frames.add_frame(clip[1],atlas)
		sp.sprite_frames=frames
		sp.scale=Vector2.ONE*(0.55 if i<3 else 0.85)
		# Foot contact rows in the 128 px sprites: hen 86, cow 92.
		ground_sprite_feet(sp,22.0 if i<3 else 28.0)
		a.add_child(sp)
		a.position=origin+Vector2((slot-1)*40,20+float(slot%2)*28)
		objects.add_child(a)
		configure_sheep(a)
		farm_animals.append(a)

func soften_animal_shadow(animal: Node2D) -> void:
	var species_kind:String=animal.get_meta("farm_kind","farm")
	var opaque:=species_kind!="farm"
	var key:="opaque" if opaque else "sheep"
	if not animal_shadow_materials.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=FARM_SHADOW_SHADER
		mat.set_shader_parameter("opaque_shadow",opaque)
		mat.set_shader_parameter("shadow_rgb",Vector3(32,42,56)/255.0 if opaque else Vector3(22,28,46)/255.0)
		mat.set_shader_parameter("shadow_strength",0.17 if opaque else 0.48)
		animal_shadow_materials[key]=mat
	var sprite:=animal.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite!=null: sprite.material=animal_shadow_materials[key]
	var extra:=animal.get_node_or_null("GroundShadow")
	if extra!=null:
		extra.hide()
		extra.queue_free()

# Keep grounded Y sorting AND prevent animals from lingering directly
# underneath a walking person's sprite. This is a short local step, not A*.
func animal_yield_step(animal:Node2D,delta:float) -> Vector2:
	var at:=animal.global_position
	if shelter_required() or not animal.visible or animal.get_meta("farm_gate",false): return at
	var kind:String=animal.get_meta("farm_kind","farm")
	var radii:=Vector2(45,32) if kind=="cow_farm" else (Vector2(28,23) if kind=="hen_farm" else Vector2(36,28))
	var closest:Node2D=null
	var nearest:=1.0
	for entry in villagers+worker_nodes:
		var person:Node2D=entry.node
		if not is_instance_valid(person) or not person.visible or person.z_index!=0: continue
		if (person==shepherd or farm_keepers.get(kind)==person) and animal.get("herd_active"): continue
		if entry.get("resource",{}).get("animal")==animal: continue
		var separation:Vector2=(at-person.global_position)/radii
		if separation.length_squared()<nearest:
			nearest=separation.length_squared()
			closest=person
	if closest==null: return at
	var away:=at-closest.global_position
	if away.length_squared()<0.01: away=Vector2.RIGHT if animal.get_instance_id()%2==0 else Vector2.LEFT
	# Sidestep rather than run through the person or a blocked tile.
	for angle in [0.0,0.45,-0.45,0.9,-0.9,1.4,-1.4]:
		var next:=at+away.normalized().rotated(float(angle))*minf(46.0*delta,5.0)
		if ((next-closest.global_position)/radii).length_squared()>nearest and sheep_step_allowed(at,next):
			return next
	return at

func configure_sheep(sheep: Node2D) -> void:
	var sprite:=sheep.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var kind:String=sheep.get_meta("farm_kind","farm")
	ground_sprite_feet(sprite,16.0 if kind=="farm" else (22.0 if kind=="hen_farm" else 28.0))
	soften_animal_shadow(sheep)
	sheep.set("terrain_step", sheep_step_allowed)
	sheep.set("people_yield",animal_yield_step)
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
			for d in [Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
				var adjacent: Vector2i = c+d
				if not nav_base_walkable.has(adjacent): continue
				if not nav_static_edges.get(c,[]).has(adjacent) and not nav_static_edges.get(adjacent,[]).has(c): continue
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
		# Route followers consume waypoints and may append an exact goal.
		# Never hand them the cached array itself: subsequent animals may
		# otherwise receive a route with its starting waypoints removed.
		if rec.revision==navigation_revision: return saved.duplicate()
		
	nav_astar_searches+=1
	var path:=nav.get_point_path(a,b)
	if path.is_empty() or not retained_path_valid(path):
		nav_astar_searches+=1
		path=elevation_graph.get_point_path(nav_id(a),nav_id(b))
	if not terrain_path_cache.has(key):
		if terrain_path_order.size()>=PATH_CACHE_LIMIT:
			terrain_path_cache.erase(terrain_path_order.pop_front())
		terrain_path_order.append(key)
	terrain_path_cache[key]={"revision":navigation_revision,"path":path.duplicate()}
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
	if path[-1].distance_to(goal)>0.01 and valid_ground(goal) and local_walk_clear(path[-1],goal): path.append(goal)
	return path

func travel_node(n: Node2D,goal: Vector2,speed: float,delta: float) -> int:
	# 0 = unreachable/replan, 1 = moving, 2 = at the nearest legal destination.
	# An actor already at its exact destination must not request an empty A* path.
	if n.global_position.distance_to(goal)<=0.01 and valid_ground(goal):
		n.set_meta("walk_goal",goal)
		n.set_meta("walk_revision",navigation_revision)
		n.set_meta("walk_arrived",goal)
		n.set_meta("walk_endpoint",n.global_position)
		n.set_meta("walk_path",PackedVector2Array())
		return 2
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
	while point.distance_to(n.global_position)<=0.01:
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
	if not step_allowed(n.global_position,next) or (valid_ground(n.global_position) and not local_walk_clear(n.global_position,next)):
		n.remove_meta("walk_path")
		if n.has_meta("walk_arrived"): n.remove_meta("walk_arrived")
		n.set_meta("walk_retry",0.3)
		return 0
	n.global_position=next
	return 1

func navigate(t: Actor, goal: Vector2, stop: float) -> void:
	if t.get_meta("airborne",false):
		t.go_to(goal,stop)
		return
	if not t.alive or not t.activity or t.attack_left>0 or t.hurt_left>0 or t.knockback_left>0: return
	var at:=t.global_position
	var delta:=get_physics_process_delta_time()
	if at.distance_to(goal)<=stop:
		t.drive(Vector2.ZERO)
		return
	# Approach the edge of attack range instead of walking into the target's
	# center. A clear direct segment avoids needless steps to grid-cell centers.
	var contact:=goal.move_toward(at,maxf(0.0,stop-2.0))
	if at.distance_to(contact)<=240.0 and local_walk_clear(at,contact):
		t.set_meta("combat_path",PackedVector2Array())
		t.set_meta("combat_goal",goal)
		t.set_meta("combat_revision",navigation_revision)
		t.set_meta("combat_repath",0.0)
		combat_move_step(t,contact,delta)
		return
	var path:PackedVector2Array=t.get_meta("combat_path",PackedVector2Array())
	var previous:Vector2=t.get_meta("combat_goal",Vector2.INF)
	var retry:=maxf(0.0,float(t.get_meta("combat_repath",0.0))-delta)
	var revision_changed:=int(t.get_meta("combat_revision",-1))!=navigation_revision
	if revision_changed and not retained_path_valid(path):
		path=PackedVector2Array()
		retry=0.0
	if (path.is_empty() or previous.distance_to(goal)>COMBAT_TARGET_SHIFT or revision_changed) and retry<=0.0:
		# Prefer a legal stand-off point; fall back to the goal's nearest
		# reachable cell when the stand-off point is obstructed.
		path=route_between(at,contact) if valid_ground(contact) else PackedVector2Array()
		if path.is_empty(): path=route_between(at,goal)
		t.set_meta("combat_goal",goal)
		t.set_meta("combat_revision",navigation_revision)
		retry=COMBAT_REPLAN_INTERVAL+float(t.get_instance_id()%7)*0.025
	# Discard the current-cell center whenever the next corner is reachable.
	# This prevents a moving target's refreshed path from pulling the unit back.
	while not path.is_empty() and at.distance_to(path[0])<=3.0: path.remove_at(0)
	while path.size()>1 and at.distance_to(path[1])<=100.0 and local_walk_clear(at,path[1]):
		path.remove_at(0)
	if path.is_empty():
		t.drive(Vector2.ZERO)
	elif not combat_move_step(t,path[0],delta):
		# Do not reverse immediately if a building or obstacle blocks this route.
		# Pause briefly, then calculate a fresh path.
		path=PackedVector2Array()
		retry=maxf(retry,COMBAT_REPLAN_INTERVAL)
	t.set_meta("combat_path",path)
	t.set_meta("combat_repath",retry)

func combat_move_step(t: Actor, point: Vector2, delta: float) -> bool:
	var at:=t.global_position
	var next:=at.move_toward(point,t.speed*delta)
	if not step_allowed(at,next) or (valid_ground(at) and not local_walk_clear(at,next)):
		t.drive(Vector2.ZERO)
		return false
	if next.distance_squared_to(at)<0.0001:
		t.drive(Vector2.ZERO)
		return false
	t.global_position=next
	if absf(next.x-at.x)>0.15: t.sprite.flip_h=next.x<at.x
	t.velocity=Vector2.ZERO
	t.sprite.speed_scale=1.0
	t.play_anim("run")
	return true

func enemy_ground_step(from: Vector2, to: Vector2) -> bool:
	return step_allowed(from,to) and (not valid_ground(from) or local_walk_clear(from,to))

func navigate_ground_enemy(t: Actor, goal: Vector2, stop: float) -> void:
	navigate(t,goal,stop)

func enemy_separation(t: Actor, direction: Vector2) -> Vector2:
	var at:=t.global_position
	var stride:=t.speed*get_physics_process_delta_time()
	var push:=Vector2.ZERO
	var neighbors:Array[Actor]=[]
	for other in enemies:
		if other==t or not is_instance_valid(other) or not other.alive or not other.activity or other.get_meta("airborne",false): continue
		var diff:=at-other.global_position
		var dist:=diff.length()
		if dist>=72.0: continue
		neighbors.append(other)
		if dist<0.1: diff=Vector2.RIGHT if t.get_instance_id()>other.get_instance_id() else Vector2.LEFT
		push+=diff.normalized()*maxf(0.0,1.0-dist/56.0)
	var preferred:Vector2=(direction+push.limit_length()*0.85).normalized()
	var best:=Vector2.ZERO
	var best_score:=-INF
	for angle in [0.0,0.35,-0.35,0.7,-0.7,1.15,-1.15,1.57,-1.57,2.3,-2.3,PI]:
		var trial:=preferred.rotated(float(angle))
		var next:=at+trial*stride
		if not enemy_ground_step(at,next): continue
		var score:=trial.dot(direction)*2.0+trial.dot(preferred)*0.5
		for other in neighbors:
			var old_dist:=at.distance_to(other.global_position)
			var new_dist:=next.distance_to(other.global_position)
			if new_dist<34.0:
				score-=maxf(0.0,old_dist-new_dist)*2.5
				if old_dist<34.0: score+=(new_dist-old_dist)*1.5
		if score>best_score:
			best_score=score
			best=trial
	# Soft costs, not hard rejection: a narrow passage cannot permanently deadlock.
	return best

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

func story_raiders_remaining()->int:
	var total:=0
	for e in enemies:
		if is_instance_valid(e) and e.alive and (e.get_meta("chapter_three_raider",false) or e.get_meta("chapter_five_raider",false)):total+=1
	return total

func live_enemies() -> int:
	var count := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive and not e.get_meta("outpost_guard",false) and not e.get_meta("wild_slime",false): count += 1
	return count

# The invading dragon attacks the nearest standing village structure.
# Every damaged structure must actually be struck by its flame cone.
func dragon_story_attack_goal(at:Vector2)->Vector2:
	if not dragon_test_active:return Vector2.INF
	var best:Vector2=castle.global_position+Vector2(0,28)
	var distance:float=at.distance_squared_to(best)
	for building in buildings:
		if not is_instance_valid(building) or building==castle or building.is_queued_for_deletion():continue
		if not building.get_meta("built",true) or building_dragon_hp(building)<=0:continue
		var nearby:float=at.distance_squared_to(building.global_position)
		if nearby<distance:
			distance=nearby
			best=building.global_position
	return best

func on_strike(attacker: Actor, victim: Node2D) -> void:
	if not is_instance_valid(attacker) or not attacker.alive: return
	if attacker.team == "hero" and (not is_instance_valid(victim) or (victim is Actor and not victim.alive)):
		victim = nearest_enemy(attacker.global_position,attacker.reach)
	if not is_instance_valid(victim): return
	var distance := attacker.global_position.distance_to(victim.global_position)
	if victim == castle and (phase == Phase.WAVE or attacker.get_meta("settlement_raider",false)):
		if distance <= attacker.reach+92:
			castle_hp = maxi(1 if practice_active else 0,castle_hp-attacker.damage)
			if castle_hp == 0: recover_defeat()
		return
	if attacker.team=="enemy" and not victim is Actor and victim.get_meta("kind","")=="tower":
		if distance<=attacker.reach+60:
			dragon_damage_structure(victim,attacker.current_strike_damage())
		return
	if not victim is Actor and victim.has_meta("enemy_base_id") and attacker.team in ["ally","hero"]:
		var base:=base_by_id(int(victim.get_meta("enemy_base_id")))
		if not base.is_empty() and not base.captured and distance<=attacker.reach+60:
			base.hp=maxi(0,int(base.hp)-attacker.current_strike_damage())
			if base.hp==0: destroy_enemy_base(base,attacker)
		return
	if victim is Actor:
		var target := victim as Actor
		if attacker==hero and target.team=="ally":
			if target.get_meta("confirmed_commander_removal",false) and distance<=attacker.reach+24:
				target.remove_meta("confirmed_commander_removal")
				var removed_name:=target.unit_name
				retire_troop(target,true)
				notice(removed_name+" removed from the army.")
			return
		if target.get_meta("airborne",false) and not can_target_enemy(attacker,target): return
		var high_bonus:=30 if attacker.ranged and elevation_type(attacker.position)>0 and elevation_type(attacker.position)<10 else 0
		# Dragon shots use their actual range, including normal tower and elevation bonuses.
		var strike_range:float=attacker.reach+high_bonus+(55 if attacker.get_meta("assignment","")=="tower" else 0)
		if not target is DRAGON_BOSS:strike_range+=24.0
		if target.alive and distance<=strike_range:
			if attacker.get_meta("role","")=="monk":
				for ally in troops + [hero]:
					if is_instance_valid(ally) and ally.alive and ally.hp<ally.max_hp and ally.global_position.distance_to(attacker.global_position)<=attacker.reach+24:
						ally.hp=mini(ally.max_hp,ally.hp+attacker.damage)
						var fx:=Sprite2D.new()
						fx.texture=preload("res://assets/spritesheets/characters/monk/blue/Heal_Effect.png")
						fx.hframes=11
						fx.position=Vector2(0,-31)
						fx.z_index=12
						ally.add_child(fx)
						var tw:=fx.create_tween()
						tw.tween_method(func(v:float): fx.frame=mini(10,int(v)),0.0,10.99,1.1)
						tw.tween_callback(fx.queue_free)
				return
			var hit_at:=target.global_position-Vector2(0,22)
			if target is DRAGON_BOSS: hit_at=target.visual_hit_point()
			if attacker.ranged:
				effects.append({"from":attacker.global_position-Vector2(0,25),"to":hit_at,"life":0.18})
			var hit_direction := (target.global_position-attacker.global_position).normalized()
			if hit_direction.is_zero_approx(): hit_direction=Vector2.LEFT if attacker.sprite.flip_h else Vector2.RIGHT
			spawn_impact(hit_at,hit_direction)
			if target.get_meta("wild_slime",false): target.set_meta("slime_aggressor",attacker)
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
	for angle in [0.0,PI/2,PI,PI*1.5]:
		var burst:=IMPACT.new()
		burst.position=actor.global_position-Vector2(0,22)
		burst.direction=Vector2.from_angle(angle)
		add_child(burst)
	if actor.team == "hero":
		finish(false,"The Commander has fallen.")
	elif actor.team == "enemy":
		if actor.get_meta("wild_slime",false):
			var essence:=rng.randi_range(5,15)
			var collector: Actor=meta_node(actor,"collector") as Actor
			if is_instance_valid(collector) and collector.alive and collector.get_meta("assignment","")=="slime_collect":
				create_green_ore(actor.global_position,essence,collector)
			else:
				var killer: Actor=meta_node(actor,"slime_aggressor") as Actor
				if not is_instance_valid(killer) or killer.team!="ally" or not killer.alive or not killer.get_meta("assignment","") in ["camp","patrol"] or killer.has_meta("raid_target"):
					killer=null
				create_green_ore(actor.global_position,essence,killer)
		elif actor is DRAGON_BOSS:
			gold=mini(storage,gold+150)
			reputation+=25
			task_complete("Volcanic Dragon defeated · major reward")
			notice("The dragon has fallen! Your soldiers defended the kingdom.")
		else:
			gold=mini(storage,gold+5)
			reputation+=1
	elif actor.team == "ally":
		record_raid_death(actor)
		reputation = maxi(0,reputation-2)
		for t in troops:
			if is_instance_valid(t) and t.alive and t.position.distance_to(actor.position)<180: t.morale=maxf(0,t.morale-15)
		if selected == actor: selected = null
		notice(actor.unit_name+" was defeated.")
	refresh_roster()

func update_kingdom(delta: float,background_only:bool=false) -> void:
	update_passive_economy(delta)
	update_building_decorations(delta)
	if not background_only:
		update_dragon_burns(delta)
		update_wild_slimes(delta)
		update_messenger(delta)
		if missing_warrior_stage==2:recruit_rescued_warrior()
	if practice_active and active_troops()==0:
		var backup:=recruit_actor("archer",castle_approach()+Vector2(64,32))
		assign_troop(backup,castle_approach()+Vector2(100,32))
		notice("Practice reinforcements arrived. Select soldiers and click clear ground to defend.")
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
	if growth_clock>=(12.0 if chapter_two_active() else 60.0):
		growth_clock=0.0
		if is_instance_valid(current_farm_building()) and sheep_nodes.size()>=2 and sheep_nodes.size()<6*int(current_farm_building().get_meta("level",1)) and food>=25:
			var lamb:=place_scene(SHEEP,current_farm_position()+Vector2(rng.randf_range(-65,65),95),0.75)
			sheep_nodes.append(lamb)
			configure_sheep(lamb)
			village_story.unique("shepherd","A new lamb was born! Our flock now has %d sheep."%sheep_nodes.size(),1)
			food-=5
		if villagers.size()<30 and population()+active_troops()+recruit_queue.size()<housing_capacity() and food>=35 and reputation>=10:
			civilians+=1
			add_villager("VillagerMan" if civilians%2==0 else "VillagerWoman",NPC_HOUSE+Vector2(0,100)+Vector2(rng.randf_range(-50,50),rng.randf_range(-30,60)),48)
			food-=8
			notice("A new villager has joined the kingdom.")
	gold=clampi(gold,0,storage)
	wood=clampi(wood,0,storage)
	stone=clampi(stone,0,storage)
	food=clampi(food,0,food_storage)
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
			var node := recruit_actor(choice,current_camp_position()+Vector2(rng.randf_range(-55,55),92),true)
			village_story.trained(node)
			notice(node.unit_name+" is ready at the "+str(TRAINS[choice][2])+".")
			task_complete(node.unit_name+" trained")
			play_ui_sound("trumpet" if cached_sounds.has("trumpet") else "train")
			recruit_clock = 3.0
	if background_only:return
	update_tutorial()
	if is_instance_valid(campaign):campaign.sync_tutorial()
	award_missions()
	if not chapter_two_active() and not tutorial_done and tutorial_step==6 and not practice_started and phase==Phase.PREPARE and not wave_preview and not map_overlay.visible:
		practice_countdown=maxf(0.0,practice_countdown-delta)
		if practice_countdown<=0: start_practice_invasion()
	for d in drops: d.label.text=d.kind+" ×"+str(d.amount)
	# Only authored story battles and the existing tutorial defense can start a wave.
	retaliation_pending=0
	if phase==Phase.WAVE and story_defense_active:
		if story_raiders_remaining()==0:
			story_defense_active=false
			phase=Phase.PREPARE
			attack_hold=0.0
			attack_target=null
			if is_instance_valid(campaign):campaign.complete_home_defense()
	elif phase == Phase.WAVE and not wave_preview and ((dragon_test_active and not is_instance_valid(dragon_story_boss)) or (not dragon_test_active and live_enemies()==0)):
		# Let the boss perform its full falling/defeat animation before victory.
		for e in enemies:
			if not dragon_test_active and is_instance_valid(e) and not e.alive and e is DRAGON_BOSS: return
		if practice_active:
			finish_practice()
			return
		gold = mini(storage,gold+40+wave*10)
		wood = mini(storage,wood+20)
		food = mini(food_storage,food+25)
		reputation += 15
		for t in troops:
			if is_instance_valid(t) and t.alive:
				t.experience += 10
				t.battles_survived+=1
				t.damage += 2
				t.hp = mini(t.max_hp,t.hp+15)
		phase = Phase.PREPARE
		if dragon_test_active:
			clear_dragon_reserves()
			for b in buildings:
				if not is_instance_valid(b):continue
				b.set_meta("passive_stock",0)
				var flame:=b.get_node_or_null("DragonDamageFire")
				if is_instance_valid(flame):flame.queue_free()
				update_dragon_building_tint(b)
			dragon_test_active=false
			set_story_music(false)
			task_complete("The Last Dragon defeated")
			chapter_transition_active=true
			dragon_return_active=true
			finish_dragon_victory.call_deferred()
			return
		task_complete("Invasion defeated · rewards received")
		notice("Defense complete! Reward received.")

func clear_dragon_reserves()->void:
	gold=0;wood=0;stone=0;food=0
	for kind in farm_stock.keys():farm_stock[kind]=0
	for b in buildings:
		if is_instance_valid(b):b.set_meta("passive_stock",0)

func finish_dragon_victory()->void:
	if not hero.visible or not valid_ground(hero.global_position):hero.global_position=castle_approach()
	hero.activity=false
	hero.velocity=Vector2.ZERO
	hero.show()
	clear_walk(hero)
	var report:Dictionary={"outcome":"Victory","faction":"dragon","level":1,"sent":dragon_battle_members.size(),"lost":[],"survived":[]}
	var returning:Array[Actor]=[]
	for member in dragon_battle_members.values():
		var unit:Actor=member.unit.get_ref()
		var row:Dictionary={"name":member.name,"role":member.role,"rank":member.rank,"post":"Patrol post" if member.state=="patrol" else "Camp"}
		if not is_instance_valid(unit) or not unit.alive:
			report.lost.append(row)
			continue
		row.rank=unit.rank
		report.survived.append(row)
		if not bool(member.get("marched",false)):continue
		unit.activity=true
		begin_raid_return(unit,member)
		returning.append(unit)
	notice("Dragon defeated. Surviving soldiers are returning to their posts.")
	var elapsed:float=0.0
	var hero_goal:Vector2=castle_approach()
	while elapsed<55.0:
		var dt:float=minf(get_process_delta_time(),0.05)
		elapsed+=dt
		var before:Vector2=hero.global_position
		var movement:int=travel_node(hero,hero_goal,hero.speed,dt)
		if movement==1:
			var dx:float=hero.global_position.x-before.x
			if absf(dx)>0.1:hero.sprite.flip_h=dx<0.0
			hero.play_anim("run")
		else:hero.play_anim("idle")
		camera.position=hero.global_position
		var pending:bool=false
		for unit in returning:
			if is_instance_valid(unit) and unit.alive and unit.get_meta("assignment","")=="raid_return":
				pending=true
				break
		if not pending and hero.global_position.distance_to(hero_goal)<=24.0:break
		await get_tree().process_frame
	# A blocked path must not stall the whole campaign. Recover only those
	# still returning to a valid old post or safe camp cell after the timeout.
	for unit in returning:
		if not is_instance_valid(unit) or not unit.alive or unit.get_meta("assignment","")!="raid_return":continue
		var restore:Dictionary=unit.get_meta("raid_restore",{})
		if not restore.is_empty():
			var safe:Vector2=raid_return_goal(unit,restore)
			if not valid_ground(safe):safe=approach_spawn(unit.home,castle_approach())
			if safe!=Vector2.INF and valid_ground(safe):
				unit.global_position=safe
				# Finish the normal return state, including its old patrol order.
				update_raid_return(unit)
		if unit.get_meta("assignment","")=="raid_return":
			unit.set_meta("assignment","return")
			unit.order=unit.home
			if unit.has_meta("raid_restore"):unit.remove_meta("raid_restore")
			clear_walk(unit)
	hero.global_position=hero_goal
	hero.play_anim("idle")
	clear_walk(hero)
	clear_dragon_reserves()
	raid_last_report=report
	hud.show()
	show_raid_report(report)
	while is_instance_valid(raid_report_overlay) and raid_report_overlay.visible:await get_tree().process_frame
	dragon_return_active=false
	dragon_battle_members.clear()
	dragon_story_boss=null
	await play_goblin_royal_audience(6)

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

var practice_camp: Node2D

func practice_camp_slots(center: Vector2) -> Array[Vector2]:
	var slots:Array[Vector2]=[]
	var origin:=nearest_cell(castle_approach())
	if origin==INVALID_CELL: return slots
	for ring in range(3,9):
		for j in range(16):
			var at:=nav_world(grid_cell(center+Vector2.from_angle(TAU*float(j)/16.0)*float(ring)*32.0))
			if not valid_ground(at) or occupied(at,75): continue
			var clear:=true
			for used in slots:
				if used.distance_to(at)<56: clear=false;break
			if not clear: continue
			for offset in [Vector2(16,0),Vector2(-16,0),Vector2(0,16),Vector2(0,-16)]:
				if not local_walk_clear(at,at+offset): clear=false;break
			if not clear or terrain_path(grid_cell(at),origin).is_empty(): continue
			slots.append(at)
			if slots.size()==5: return slots
	return slots

func start_practice_invasion() -> void:
	if chapter_two_active() or tutorial_done or practice_started or tutorial_step!=6 or phase!=Phase.PREPARE or wave_preview: return
	if not overview:set_player_view(true,false)
	var desired:Vector2=ENEMY_APPROACH["goblin"]
	var origin:=nearest_cell(castle_approach())
	if origin==INVALID_CELL: return
	var slots:Array[Vector2]=[]
	var center:=Vector2.INF
	for ring in range(0,22):
		for j in range(12):
			var at:=nav_world(grid_cell(desired+Vector2.from_angle(TAU*float(j)/12.0)*float(ring)*32.0))
			if not valid_ground(at) or occupied(at,150) or at.distance_to(CASTLE_POS)<300 or elevation_type(at)>=10: continue
			if not nearby_resources(at,90).filter(func(item):return item.ready).is_empty(): continue
			if not nearby_enemy_base(at,220).is_empty(): continue
			var clear:=true
			for offset in [Vector2(-48,-45),Vector2(48,-45),Vector2(-48,32),Vector2(48,32)]:
				if not local_walk_clear(at,at+offset): clear=false;break
			if not clear: continue
			var candidate:=place_scene(preload("res://scenes/buildings/enemy/goblin_hut.tscn"),at,0.9)
			update_building_navigation(candidate)
			slots=practice_camp_slots(at)
			if slots.size()==5:
				practice_camp=candidate;center=at;break
			update_building_navigation(candidate,false)
			candidate.queue_free()
		if center!=Vector2.INF: break
	if center==Vector2.INF:
		practice_countdown=5.0
		notice("Scouts are searching for a clear goblin camp site.")
		return
	practice_started=true
	practice_active=true
	wave_preview=true
	wave_camera_locked=true
	active_wave_faction="goblin"
	wave_entry=center
	var label:=make_label(18,Color("ffe1a0"))
	label.text="Goblin raid camp"
	label.position=Vector2(-85,-115)
	practice_camp.add_child(label)
	var raiding:Array[Actor]=[]
	for i in range(slots.size()):
		var goblin:=spawn_enemy(GOBLIN,slots[i],false)
		goblin.set_meta("practice",true)
		goblin.max_hp=22
		goblin.hp=22
		goblin.damage=2
		goblin.speed=85.0
		goblin.home=slots[i]
		raiding.append(goblin)
	wave_camera_return=camera_goal
	camera.position_smoothing_enabled=false
	notice("Scouts: a goblin camp has appeared inside the kingdom!")
	var preview:=create_tween().set_parallel()
	preview.tween_property(camera,"position",center,1.4)
	preview.tween_property(camera,"zoom",Vector2.ONE*1.15,1.4)
	await preview.finished
	await get_tree().create_timer(2.0,false).timeout
	var back:=create_tween().set_parallel()
	back.tween_property(camera,"position",wave_camera_return,1.3)
	back.tween_property(camera,"zoom",Vector2.ONE*strategic_zoom,1.3)
	await back.finished
	camera.position_smoothing_enabled=true
	wave_camera_locked=false
	wave_preview=false
	phase=Phase.WAVE
	for e in raiding:
		if is_instance_valid(e): e.activity=true
	notice("Five goblins are advancing from their camp. Defend the kingdom!")

func finish_practice() -> void:
	if is_instance_valid(practice_camp):
		update_building_navigation(practice_camp,false)
		practice_camp.queue_free()
		practice_camp=null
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
	if is_instance_valid(campaign):campaign.sync_tutorial()
	task_complete("Tutorial complete · Kingdom defended")
	notice("Practice complete! Open STORY to continue the campaign.")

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
		if enemy.get_meta("wild_slime",false) and meta_node(enemy,"slime_aggressor")!=t: continue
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

func housing_capacity() -> int:
	var total:=0
	for b in buildings:
		if is_instance_valid(b) and not b.get_meta("commander_home",false) and b.get_meta("kind","")=="house" and b.get_meta("built",true):
			total+=20+10*(int(b.get_meta("level",1))-1)
	return total

func building_limit(kind: String) -> int:
	return building_limit_at(kind,castle_level)

func building_limit_at(kind: String, level: int) -> int:
	var limits: Dictionary={"gold_mine":[1,2,3,4,5],"food_storage":[0,1,2,3,4],"house":[3,4,5,6,7],"barracks":[1,1,2,2,3],"archery":[1,1,2,2,3],"tower":[3,4,5,6,7],"farm":[1,1,1,1,1],"hen_farm":[1,1,1,1,1],"cow_farm":[1,1,1,1,1],"lumber":[1,2,2,3,3],"quarry":[0,1,2,3,4],"warehouse":[0,1,2,3,4],"monastery":[0,0,1,1,2],"fire_stand":[5,10,15,20,25]}
	return int(limits[kind][clampi(level-1,0,4)]) if limits.has(kind) else 999

func population() -> int:
	return workers+civilians

func has_building(kind: String) -> bool:
	for n in buildings:
		if is_instance_valid(n) and not n.get_meta("commander_home",false) and n.get_meta("kind","")==kind and n.get_meta("built",true) and not n.get_meta("under_construction",false) and not n.get_meta("dragon_disabled",false): return true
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
	var recruit_index:=-1
	for i in range(villagers.size()-1,-1,-1):
		var n:Node2D=villagers[i].node
		if villagers[i].kind!="VillagerChild" and n!=shepherd and not farm_keepers.values().has(n) and not n.get_meta("story_missing",false):
			recruit_index=i;break
	if recruit_index<0:
		notice("No available adult. Farm caretakers are working; wait for population growth.");return
	if active_troops()+recruit_queue.size()>=[10,25,40,60,80][clampi(castle_level-1,0,4)] or camp_used()+troop_space(kind)>camp_capacity():
		notice("Not enough army space: %d required, %d free." % [troop_space(kind),maxi(0,camp_capacity()-camp_used())]);return
	if recruit_queue.size()>=4:
		notice("Training queue is full.");return
	if gold<cost[0] or food<cost[1]:
		notice("Not enough gold or food.");return
	gold-=cost[0]
	food-=cost[1]
	civilians-=1
	villagers[recruit_index].node.queue_free()
	villagers.remove_at(recruit_index)
	balance_homes()
	if recruit_queue.is_empty(): recruit_clock=3.0
	recruit_queue.append(kind)
	trained_count+=1
	notice("Training "+kind+" from existing population.")

func recall_all() -> void:
	var count:=0
	for t in troops:
		if not is_instance_valid(t) or not t.alive: continue
		var state: String=t.get_meta("assignment","camp")
		if t.has_meta("raid_session"):
			withdraw_raid_unit(t)
			count+=1
			continue
		if state in ["camp","return","descend","raid_return","allied_arrival"]: continue
		if state=="climb":
			t.set_meta("recall_after_climb",true)
		elif state=="tower": descend_tower(t)
		else:
			if t.has_meta("tower"): t.remove_meta("tower")
			t.set_meta("assignment","return")
			t.order=t.home
			clear_walk(t)
		if t.has_meta("rally_hold"): t.remove_meta("rally_hold")
		if t.has_meta("raid_target"): t.remove_meta("raid_target")
		count+=1
	formation_armed=false

	formation_attack_mode=false

	notice("Recalling %d troops." % count)

func release_guard() -> void:
	if not is_instance_valid(selected) or not selected.alive: return
	var t:=selected
	var state: String=t.get_meta("assignment","camp")
	if t.has_meta("raid_session"):
		withdraw_raid_unit(t)
		return
	if state in ["camp","return","climb","descend","raid_return"]: return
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

	notice(t.unit_name+" returning to camp.")


func active_troops() -> int:
	var n := 0
	for t in troops:
		if is_instance_valid(t) and t.alive: n += 1
	return n

func begin_kingdom(skip_onboarding: bool=false, from_audience:bool=false) -> void:
	royals_entering=not skip_onboarding and not from_audience
	phase=Phase.PREPARE
	if not skip_onboarding and not chapter_two_trade_done and allied_declines==0:letter_pending=true
	hero.hp=hero.max_hp
	countdown=first_wave_delay
	overview=true
	camera_goal=VILLAGE_VIEW
	strategic_ready=skip_onboarding or from_audience
	var guard:=recruit_actor("warrior",current_camp_position()+Vector2(0,90))
	assign_troop(guard,current_farm_position()+Vector2(140,125))
	var archer:=recruit_actor("archer",current_camp_position()+Vector2(50,90))
	assign_troop(archer,tower_nodes[0].global_position)
	add_farm_sources()
	refresh_farm_food_icons()
	refresh_roster()
	if skip_onboarding:
		chapter_one_complete=true
		tutorial_intro_seen=true
		tutorial_done=true
		if is_instance_valid(campaign):campaign.sync_tutorial()
		tutorial_step=7
		practice_started=true
		practice_active=false
		practice_countdown=0.0
		wave_preview=false
		wave_camera_locked=false
		kingdom_cinematic_active=false
		royals_entering=false
		strategic_ready=true
		camera.position_smoothing_enabled=true
		camera.position=VILLAGE_VIEW
		camera.zoom=Vector2.ONE*strategic_zoom
		camera.reset_smoothing()
		camera.force_update_scroll()
		tutorial_guide.hide()
		notice("Welcome, Chief. Build, train, and scout enemy bases when ready.")
		update_hud()
		return
	tutorial_intro_seen=false
	if from_audience:
		update_hud()
		return
	kingdom_intro=KINGDOM_CINEMATIC.new()
	add_child(kingdom_intro)
	kingdom_intro.start(self)

func recruit_actor(role: String, point: Vector2, station_post:bool=false) -> Actor:
	if station_post:point=choose_training_post(role,point)
	if not valid_ground(point):
		var safe:=nearest_cell(point)
		if safe!=INVALID_CELL: point=nav_world(safe)
	var t:=spawn_actor(UNIT_SCENES[role],point)
	t.set_meta("role",role)
	t.set_meta("faction","blue")
	t.set_meta("assignment","camp")
	if station_post:
		var stations:=available_training_stations(role)
		if not stations.is_empty():t.set_meta("station_kind",stations[0].get_meta("kind",""))
	t.unit_name=NAMES[name_count%NAMES.size()]+" "+str(name_count+1)
	name_count+=1
	t.home=point
	t.order=point
	t.patrol_origin=patrol_point(point)
	t.patrol=true
	troops.append(t)
	if dragon_test_active:register_dragon_defender(t)
	refresh_roster()
	return t

func camp_capacity() -> int:
	var total:=0
	for b in buildings:
		if b.get_meta("kind","")=="barracks" and b.get_meta("built",true): total+=20*int(b.get_meta("level",1))
	return mini(total,housing_capacity())

func troop_space(role: String,rank: int=1) -> int:
	return int(TROOP_SPACE.get(role,1))+maxi(0,rank-1)

func camp_used() -> int:
	var total:=0
	for role in recruit_queue: total+=troop_space(role)
	for t in troops:
		if is_instance_valid(t) and t.alive: total+=troop_space(t.get_meta("role","warrior"),t.rank)
	return total

func training_status() -> String:
	return "Army space: %d / %d (%d free)\nTroops: %d / %d · Queue: %d/4 · %ds\n%s" % [camp_used(),camp_capacity(),maxi(0,camp_capacity()-camp_used()),active_troops()+recruit_queue.size(),[10,25,40,60,80][clampi(castle_level-1,0,4)],recruit_queue.size(),ceili(recruit_clock) if not recruit_queue.is_empty() else 0,", ".join(recruit_queue)]

func training_button_text(role:String) -> String:
	var cost:Array=TRAINS[role]
	var text:="%s · %d space\n%dg / %df"%[ROLE_NAMES[role],troop_space(role),cost[0],cost[1]]
	if chapter_two_active() and CHAPTER_TWO_TARGETS.has(role):
		text+="\nChapter II: %d/%d"%[chapter_two_troop_count(role),CHAPTER_TWO_TARGETS[role]]
	return text

func training_unavailable(role: String,building: Node2D) -> bool:
	return castle_level<int(TROOP_UNLOCK[role]) or building.get_meta("dragon_disabled",false) or camp_used()+troop_space(role)>camp_capacity() or recruit_queue.size()>=4 or civilians<=1 or active_troops()+recruit_queue.size()>=[10,25,40,60,80][clampi(castle_level-1,0,4)]

func available_troop(role: String, rank: int=1) -> Actor:
	for t in troops:
		if is_instance_valid(t) and t.alive and (t.get_meta("assignment","")=="camp" or (formation_attack_mode and t.get_meta("assignment","")=="patrol")) and t.get_meta("role","")==role and (rank==0 or t.rank==rank) and not t.has_meta("raid_target"): return t
	return null

func assign_troop(t: Actor, point: Vector2) -> bool:
	if not is_instance_valid(t) or not t.alive or t.has_meta("raid_session") or not (t.get_meta("assignment","")=="camp" or (formation_attack_mode and t.get_meta("assignment","")=="patrol")): return false
	if t.get_meta("role","")=="archer" and not formation_attack_mode:
		for tower in tower_nodes:
			if not tower.get_meta("built",true) or tower.get_meta("under_construction",false): continue
			if point.distance_to(tower_platform(tower))<155:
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
	if t.has_meta("rally_hold"): t.remove_meta("rally_hold")
	t.order=point
	t.set_meta("route",assigned_path)
	t.set_meta("route_goal",point)
	t.set_meta("route_revision",navigation_revision)
	clear_walk(t)
	t.set_meta("walk_goal",point)
	t.set_meta("walk_path",assigned_path)
	t.set_meta("walk_revision",navigation_revision)
	if formation_attack_mode and raid_target_id>=0:
		t.set_meta("raid_target",raid_target_id)
	t.set_meta("assignment","deploy")
	t.set_meta("patrol_wait",0.0)
	t.patrol_flip=false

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
	if SHOP.has(placing) and not can_afford_building(placing):
		var kind:=placing;cancel_placement();notice("Not enough resources for "+SHOP[kind].title+".");return
	pos=pos.snapped(Vector2(32,32))
	if not can_place(pos,move_building):
		notice("Choose flat land clear of trees, resources and other buildings.");return
	if is_instance_valid(move_building):
		var n:=move_building
		if not building_safe_to_change(n): return
		if tower_guards_in_transition(n):
			notice("Wait for archers to finish climbing or descending.");return
		var offset:=pos-n.position
		obstacles.erase(n.position)
		n.position=pos
		if n.get_meta("kind","")=="tower":
			for t in troops:
				if not is_instance_valid(t) or not t.alive or not assigned_to_tower(t,n): continue
				if t.get_meta("assignment","")=="tower":
					t.position+=offset
					t.set_meta("tower_exit",tower_entry(n))
				else:
					t.order=tower_entry(n)
					clear_walk(t)
		var moved_kind:String=n.get_meta("kind","")
		obstacles.append(pos)
		if n.has_meta("collision"): n.get_meta("collision").position+=offset
		move_building=null
		placing=""
		relocated_count+=1
		update_building_navigation(n)
		if moved_kind in ["barracks","archery","monastery"]:redistribute_training_posts()
		if moved_kind in FARM_KINDS:
			var yard:=home_door(n)+Vector2(0,35)
			var cell:=nearest_cell(yard)
			if cell!=INVALID_CELL: yard=nav_world(cell)
			for item in farm_resources:
				if item.get("farm_kind",FARM_PRODUCT.get(item.kind,"farm"))==moved_kind:
					item.position=yard
					item.erase("animal")
			for animal in farm_animals_of(moved_kind):
				animal.set("home",yard)
				animal.call("set_herd_goal",yard)
				animal.set_meta("farm_relocation",true)
			if moved_kind=="farm":
				herd_state="returning"
				herd_clock=0.0
		if n.get_meta("kind","")=="tower":
			for t in troops:
				if not is_instance_valid(t) or not t.alive or not assigned_to_tower(t,n): continue
				if t.get_meta("assignment","")=="tower": t.set_meta("tower_exit",tower_entry(n))
				else: t.order=tower_entry(n)
		balance_homes()
		notice("Building relocated.")
		task_complete("Building relocated")
		return
	if not SHOP.has(placing): return
	var existing:=0
	for b in buildings:
		if is_instance_valid(b) and not b.get_meta("commander_home",false) and b.get_meta("kind","")==placing: existing+=1
	if existing>=building_limit(placing):
		notice("Building limit reached for this castle level.");return
	if free_builder().is_empty():
		notice("All workers busy constructing.");return
	if castle_level<int(BUILD_UNLOCK[placing]):
		notice("Upgrade your castle to unlock this building.");return
	var item: Dictionary=SHOP[placing]
	if wood<item.wood or gold<item.gold or stone<item.stone:
		cancel_placement();notice("Not enough resources for "+item.title+".");return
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
	# Terrain, the actual footprint and local clearance are the only build
	# territory constraints. No kingdom rectangle, radius or arbitrary sector.
	if not is_land(pos): return false
	var kind:String=ignore.get_meta("kind","") if is_instance_valid(ignore) else placing
	var small:=kind=="fire_stand"
	var margin:=Vector2(18,18) if small else Vector2(40,35)
	var elevation:=elevation_type(pos)
	if elevation<0 or elevation>=10: return false
	# Sample the complete ground footprint at 16 px resolution (not only corners).
	for y in range(-int(margin.y),int(margin.y)+1,16):
		for x in range(-int(margin.x),int(margin.x)+1,16):
			var p:=pos+Vector2(x,y)
			if not is_land(p) or elevation_type(p)!=elevation: return false
	for offset in [Vector2(-margin.x,-margin.y),Vector2(margin.x,-margin.y),Vector2(-margin.x,margin.y),margin]:
		if not is_land(pos+offset) or elevation_type(pos+offset)!=elevation: return false
	var reserve:=Rect2(pos-Vector2(18,18),Vector2(36,34)) if small else Rect2(pos-Vector2(48,45),Vector2(96,72))
	# Castle clearance matches its wide real footprint, not a 170px circle.
	if is_instance_valid(castle) and reserve.grow(12.0).intersects(collision_rect(castle).grow(18.0)): return false
	for base in enemy_bases:
		if not base.captured and is_instance_valid(base.node) and pos.distance_to(base.node.global_position)<140+25*float(base.level): return false
	for b in buildings:
		if b==ignore or not is_instance_valid(b) or b.is_queued_for_deletion(): continue
		var other_small:bool=b.get_meta("kind","")=="fire_stand"
		var spacing:=48.0 if small and other_small else (85.0 if small or other_small else 115.0)
		if b.global_position.distance_to(pos)<spacing: return false
	for item in nearby_resources(pos,92):
		if not item.get("farm",false) and item.ready and pos.distance_squared_to(item.position)<75.0*75.0: return false
	# Keep the existing short worker contact corridor unobstructed.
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

		return
	if n==castle:
		complete_castle_upgrade()
	elif job.kind=="build":
		placed_count+=1
	else:
		var level:int=n.get_meta("level",1)+1
		n.set_meta("level",level)
		recolor_building(n,level)
		if n.get_meta("kind","")=="tower":
			var base_scale: Vector2=n.get_meta("tower_base_scale",n.scale)
			n.scale=base_scale*(1.0+0.12*float(level-1))
			resume_tower_guards(n)
		n.set_meta("dragon_hp",building_dragon_max(n))
		n.set_meta("dragon_disabled",false)
		update_dragon_building_tint(n)
	recount_buildings()
	balance_homes()
	if n.get_meta("kind","") in ["barracks","archery","monastery"]:redistribute_training_posts()
	if is_instance_valid(village_story):
		if n==castle:village_story.report("castle_level_%d"%castle_level,"king","The castle is now Level %d. Consult the unlock panel and expand our kingdom."%castle_level,1,true)
		else:village_story.completed(str(n.get_meta("kind","")),int(n.get_meta("level",1)),job.kind=="upgrade")

	emit_demolition_dust(n.global_position)
	if selected_building==n and building_panel.visible: open_building(n)
	play_ui_sound("train")
	notice("Construction complete: "+str(n.get_meta("kind"))+".")

func recount_buildings() -> void:
	houses=0
	storage=300
	food_storage=300
	farm_count=0
	lumber_count=0
	quarry_count=0
	for b in buildings:
		if not b.get_meta("built",true) or b.get_meta("commander_home",false): continue
		match b.get_meta("kind",""):
			"house": houses+=1
			"warehouse": storage+=150*int(b.get_meta("level",1))
			"food_storage": food_storage+=150*int(b.get_meta("level",1))
			"farm": farm_count+=1
			"lumber": lumber_count+=1
			"quarry": quarry_count+=1

func building_safe_to_change(n: Node2D, removing: bool=false) -> bool:
	if n.get_meta("commander_home",false):
		notice("The Commander’s private residence is reserved by the King.")
		return false
	for v in villagers+worker_nodes:
		if v.get("door_building")==n and (v.get("door_leg",false) or v.get("door_inside",false) or v.get("door_exiting",false)):
			notice("Wait until the residents have left the doorway and building.");return false
	var farm_kind:String=n.get_meta("kind","")
	if farm_kind in FARM_KINDS:
		if shelter_required() or (farm_kind=="farm" and herd_sheltering) or farm_animals_of(farm_kind).any(func(a):return a.get_meta("farm_gate",false)):
			notice("Wait until the animals have left their farm.");return false
	if phase==Phase.WAVE or n.get_meta("under_construction",false):
		notice("Wait for peace and construction completion.");return false
	if not removing and n.get_meta("kind","")=="tower":
		return not tower_guards_in_transition(n)
	for t in troops:
		if is_instance_valid(t) and t.alive and assigned_to_tower(t,n):
			if t.get_meta("assignment","")=="tower": descend_tower(t)
			elif t.get_meta("assignment","")=="deploy":
				t.remove_meta("tower")
				t.set_meta("assignment","return")
				t.order=t.home
			notice("Recall the tower guard first, then try again.");return false
	if removing and n.get_meta("kind","") in ["barracks","archery","farm","hen_farm","cow_farm"] and buildings.filter(func(b):return b.get_meta("kind","")==n.get_meta("kind","")).size()<=1:
		notice("Keep at least one essential building of this type.");return false
	if removing and n.get_meta("kind","")=="barracks" and camp_used()>camp_capacity()-20*int(n.get_meta("level",1)):
		notice("Not enough army space in the remaining barracks.");return false
	if removing and n.get_meta("kind","")=="house" and (houses-1)*20<population()+active_troops():
		notice("Not enough remaining housing.");return false
	return true

func demolish_building(n: Node2D) -> void:
	if not is_instance_valid(n) or n==castle or not building_safe_to_change(n,true): return
	if chapter_seven_reconstruction_active() and building_dragon_hp(n)<building_dragon_max(n):
		notice("Rebuild this damaged building before demolition.");return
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
	if kind in ["barracks","archery","monastery"]:redistribute_training_posts()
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
	open_livestock_resource(sheep,"farm")

func open_livestock_resource(animal:Node2D,kind:String) -> void:
	selected_building=null
	for child in building_column.get_children():
		building_column.remove_child(child);child.queue_free()
	var label:=make_label(20,Color("f1c776"))
	label.text={"farm":"Sheep","hen_farm":"Hen","cow_farm":"Cow"}.get(kind,"Animal")
	building_column.add_child(label)
	for item in farm_resources:
		if item.get("farm_kind",FARM_PRODUCT.get(item.kind,"farm"))!=kind or item.kind in ["wheat","meat"]: continue
		var button:=make_button("Collect "+str(item.kind),func():
			item.animal=animal
			item.position=animal.global_position
			request_extraction(item)
			building_panel.hide())
		button.disabled=not item.ready or not farm_product_available(item) or resource_room(item.kind)<=0
		var icon_name:String="Food.png" if item.kind=="eggs" else str(item.kind).capitalize()+".svg"
		button.icon=load("res://assets/spritesheets/ui/icons/"+icon_name)
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",26)
		building_column.add_child(button)
	building_column.add_child(make_button("Close",func():building_panel.hide()))
	building_panel.show()

func request_extraction(item: Dictionary, worker_index: int=-1) -> void:
	if not item.ready or resource_room(item.kind)<=0 or (item.get("farm",false) and not farm_product_available(item)):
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
	w.manual_elapsed=0.0
	item.reserved=true
	if not w.has("build_job") and not w.has("delivery_state") and int(w.get("carry",0))==0:
		w.resource=item
		if not item.get("farm",false) and not w.get("door_inside",false) and not w.get("door_leg",false) and not w.get("door_exiting",false):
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
	w.erase("manual_elapsed")
	if not w.has("delivery_state") and int(w.get("carry",0))<=0: w.erase("manual_delivery")
	w.erase("failed_resource_cell")
	w.erase("failed_resource_revision")
	w.gather_retry=0.0
	w.wait=0.0
	release_work_point(w)
	clear_walk(w.node)

func update_camera(delta: float) -> void:
	if cinematic or wave_camera_locked or chapter_loading: return
	if overview:
		# Keyboard-only manual pan: no cursor-edge, middle-drag or touchpad drift.
		var keyboard:=Vector2(
			float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		camera_goal+=keyboard.limit_length()*600*delta/strategic_zoom
		camera_goal=clamp_camera(camera_goal,strategic_zoom)
		camera.position_smoothing_enabled=false
		camera.position=camera_goal
		camera.zoom=Vector2.ONE*strategic_zoom
	else:
		camera.position=hero.global_position
		camera.zoom=Vector2.ONE*rpg_zoom

func clamp_camera(point: Vector2,z: float) -> Vector2:
	var half:=get_viewport_rect().size/(2*z)
	var center:=CAMERA_BOUNDS.get_center()
	return Vector2(clampf(point.x,minf(CAMERA_BOUNDS.position.x+half.x,center.x),maxf(CAMERA_BOUNDS.end.x-half.x,center.x)),clampf(point.y,minf(CAMERA_BOUNDS.position.y+half.y,center.y),maxf(CAMERA_BOUNDS.end.y-half.y,center.y)))

func zoom_map(factor: float,screen_point:Vector2=Vector2.INF) -> void:
	# Anchor the real terrain point beneath the wheel event, not a stale camera_goal.
	if screen_point==Vector2.INF:screen_point=get_viewport().get_mouse_position()
	camera.force_update_scroll()
	var canvas_before:=get_viewport().get_canvas_transform()
	var world_point:=canvas_before.affine_inverse()*screen_point
	var previous:=strategic_zoom
	strategic_zoom=clampf(previous*factor,0.12,1.65)
	if is_equal_approx(previous,strategic_zoom):return
	camera.position_smoothing_enabled=false
	camera.zoom=Vector2.ONE*strategic_zoom
	camera.position=clamp_camera(world_point-(screen_point-get_viewport_rect().size*0.5)/strategic_zoom,strategic_zoom)
	camera.reset_smoothing()
	camera.force_update_scroll()
	# Correct any remaining Camera2D anchor/viewport offset from the actual transform.
	var anchored:=get_viewport().get_canvas_transform().affine_inverse()*screen_point
	camera_goal=clamp_camera(camera.position+world_point-anchored,strategic_zoom)
	camera.position=camera_goal
	camera.force_update_scroll()

func skip_tutorial() -> void:
	# This is a new-game choice, not a way to cancel an ongoing enemy raid.
	if phase!=Phase.MENU: return
	if is_instance_valid(chapter_selector):chapter_selector.close()
	if audio_enabled and not music_player.playing: music_player.play()
	menu.hide()
	dialogue.hide()
	cinematic=false
	intro_step=0
	chapter_one_complete=true
	# Only the four scripted ambushers exist in the world-enemy list at the menu.
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.activity=false
			enemy.hide()
			enemy.queue_free()
	enemies.clear()
	for royal in [hero,king,princess]:
		royal.global_position=castle_door()
		royal.hide()
	hero.activity=false
	hero.collision_layer=0
	hero.collision_mask=0
	hero.velocity=Vector2.ZERO
	hero.play_anim("idle")
	# Preserve the reputation earned by rescuing Elara so population can grow.
	reputation=maxi(reputation,10)
	begin_kingdom(true)

func start_intro() -> void:
	if phase!=Phase.MENU: return
	if is_instance_valid(chapter_selector):chapter_selector.close()
	menu.hide()
	phase=Phase.TALK
	intro_step=1
	chapter_transition_active=true
	cinematic=true
	hud.hide()
	music_player.stop()
	camera.position_smoothing_enabled=false
	camera.zoom=Vector2.ONE*2.0
	camera.position=hero.position
	camera.reset_smoothing()
	hero.activity=false
	chapter_title_layer=CHAPTER_TITLE.new()
	add_child(chapter_title_layer)
	chapter_title_layer.start(audio_enabled)
	await chapter_title_layer.completed
	chapter_transition_active=false
	cinematic=false
	hud.show()
	if audio_enabled:
		music_player.volume_db=-60.0
		music_player.play()
		create_tween().tween_property(music_player,"volume_db",background_music_db,1.3)
	show_dialogue([
		["Soldier","Where am I?","player",1],
		["Soldier","Which kingdom is this? I don't recognize these lands.","player",1],
		["Soldier","I should look around. Perhaps someone nearby can help me.","player",0]
	])

func make_castle_cloud() -> void:
	if is_instance_valid(castle_cloud_layer):castle_cloud_layer.queue_free()
	castle_cloud_layer=CanvasLayer.new()
	castle_cloud_layer.layer=220
	castle_cloud_layer.process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(castle_cloud_layer)
	castle_cloud=ColorRect.new()
	castle_cloud_layer.add_child(castle_cloud)
	castle_cloud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	castle_cloud.color=Color.WHITE
	castle_cloud.mouse_filter=Control.MOUSE_FILTER_STOP
	var mat:=ShaderMaterial.new()
	mat.shader=CASTLE_CLOUD_SHADER
	mat.set_shader_parameter("cover",0.0)
	castle_cloud.material=mat
	var solid:=ColorRect.new()
	solid.name="OpaqueCover"
	solid.color=Color("e6eef2")
	solid.mouse_filter=Control.MOUSE_FILTER_IGNORE
	castle_cloud.add_child(solid)
	solid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	solid.modulate.a=0.0

func animate_castle_cloud(target:float, duration:float=1.05) -> void:
	if not is_instance_valid(castle_cloud):make_castle_cloud()
	castle_cloud_layer.show()
	var solid:ColorRect=castle_cloud.get_node("OpaqueCover")
	var mat:ShaderMaterial=castle_cloud.material
	var start:float=float(mat.get_shader_parameter("cover"))
	var t:=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_method(func(value:float):
		mat.set_shader_parameter("cover",value)
		solid.modulate.a=smoothstep(0.78,1.0,value),start,target,maxf(duration,0.85)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	mat.set_shader_parameter("cover",target)
	solid.modulate.a=1.0 if target>=0.999 else 0.0
	# Keep a genuinely opaque frame on screen before changing viewports.
	await get_tree().process_frame

func play_royal_audience() -> void:
	# Entry has finished in the actual overworld. The existing Kingdom Siege
	# title cinematic still runs here, before entering the isolated interior.
	hud.hide()
	king.hide()
	kingdom_intro=KINGDOM_CINEMATIC.new()
	add_child(kingdom_intro)
	kingdom_intro.start(self)
	await kingdom_intro.completed
	make_castle_cloud()
	await animate_castle_cloud(1.0)

	# Own World2D avoids the exterior camera, lighting and terrain. The main
	# kingdom stays in memory (no duplicated workers or buildings).
	castle_room_layer=CanvasLayer.new()
	castle_room_layer.layer=50
	add_child(castle_room_layer)
	var container:=SubViewportContainer.new()
	castle_room_layer.add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch=true
	container.mouse_filter=Control.MOUSE_FILTER_STOP
	container.focus_mode=Control.FOCUS_ALL
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	viewport.world_2d=World2D.new()
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.gui_disable_input=false
	container.add_child(viewport)
	castle_room=CASTLE_INTERIOR.instantiate()
	castle_room.preview_mode=false
	viewport.add_child(castle_room)
	if not audio_enabled:castle_room.get_node("DialogueAudio").volume_db=-80.0
	else:castle_room.get_node("DialogueAudio").volume_db=-20.0+sound_effect_adjustment_db
	container.grab_focus()
	# Both transitions are opaque for the swap; interior owns its reveal.
	castle_cloud_layer.hide()
	await castle_room.completed
	castle_cloud.material.set_shader_parameter("cover",1.0)
	castle_cloud_layer.show()
	castle_room_layer.hide()
	castle_room_layer.queue_free()

	# Chapter I is complete, but the player cannot appear outside until the
	# Chapter II title finishes, including its smooth audio fade.
	chapter_one_complete=true
	if audio_enabled and music_player.playing:
		var music_fade:=create_tween()
		music_fade.tween_property(music_player,"volume_db",-60.0,0.45)
		await music_fade.finished
	chapter_title_layer=CHAPTER_TITLE.new()
	add_child(chapter_title_layer)
	chapter_title_layer.start(audio_enabled,2)
	await chapter_title_layer.completed
	if audio_enabled:
		create_tween().tween_property(music_player,"volume_db",background_music_db,1.3)

	# Show the player stepping from the actual door before switching to strategy.
	overview=false
	hero.global_position=castle_door()
	hero.z_index=castle.z_index+2
	hero.show()
	hero.activity=false
	hero.collision_layer=0
	hero.collision_mask=0
	hero.sprite.play("idle")
	camera.make_current()
	camera.position_smoothing_enabled=false
	camera.position=hero.global_position
	camera.zoom=Vector2.ONE*2.0
	camera.reset_smoothing()
	camera.force_update_scroll()
	await animate_castle_cloud(0.0)
	castle_cloud_layer.queue_free()
	hero.sprite.play("run",0.75)
	var exit_tween:=create_tween()
	exit_tween.tween_property(hero,"global_position",castle_approach(),0.95)
	await exit_tween.finished
	hero.z_index=0
	hero.sprite.play("idle",1.0)
	hero.velocity=Vector2.ZERO
	if hero.has_meta("at_castle_gate"):hero.remove_meta("at_castle_gate")
	# Princess and king remain in the castle. Chapter I ends at the doorway.
	chapter_one_complete=true
	begin_kingdom(false,true)
	if ensure_commander_house():
		commander_home_state="returning"
		clear_walk(hero)
	camera.position_smoothing_enabled=false
	var zoom_out:=create_tween().set_parallel()
	zoom_out.tween_property(camera,"position",VILLAGE_VIEW,1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom_out.tween_property(camera,"zoom",Vector2.ONE*strategic_zoom,1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await zoom_out.finished
	camera.position_smoothing_enabled=true
	camera.reset_smoothing()
	camera_goal=VILLAGE_VIEW
	chapter_transition_active=false
	cinematic=false
	chapter_one_finished=true
	complete_story_chapter(1)
	hud.show()
	update_hud()
	task_complete("CHAPTER I COMPLETE · THE LOST PRINCESS")
	notice("CHAPTER II — BUILD THE KINGDOM. Open STORY for your objectives. No invasions; take your time.")
	start_village_welcome()

func start_village_welcome()->void:
	if village_welcome_active or village_story.seen.has("village_welcome"):return
	village_welcome_active=true
	show_dialogue([
		["Village woman","Are you our new Commander? The King told us you would help rebuild the kingdom.","woman",1],
		["Commander","Yes. King Aldren has entrusted me with your village. What do you need?","player",1],
		["Villager","Our homes and workshops need rebuilding. We have workers, but our supplies are limited.","man",2],
		["Village boy","Will you help us make the village beautiful again?","boy",3],
		["Commander","Of course. Let us speak to your officials and get to work.","player",1]
	])

func pan_intro(to: Vector2) -> void:
	cinematic=true
	var tw:=create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(camera,"position",to,1.6)
	await tw.finished
	cinematic=false


func face_dialogue_partner() -> void:
	if phase!=Phase.ESCORT or not is_instance_valid(princess) or not princess.visible or not hero.visible:return
	var difference:=hero.global_position.x-princess.global_position.x
	if absf(difference)>1.0:
		princess_sprite.flip_h=difference<0.0
		hero.sprite.flip_h=difference>0.0
	princess_sprite.play("idle")
	hero.play_anim("idle")

func show_dialogue(lines: Array) -> void:
	close_competing_panels(null)
	face_dialogue_partner()
	dialogue_lines=lines
	dialogue_index=0
	dialogue.visible=true
	show_line()

func show_line() -> void:
	face_dialogue_partner()
	var line: Array=dialogue_lines[dialogue_index]
	dialogue.get_node("%SpeakerName").text=line[0]
	var label: RichTextLabel=dialogue.get_node("%DialogueText")
	label.text=line[1]
	label.visible_characters=0
	dialogue_clock=0
	dialogue_tick=0
	var role: String=line[2]
	var expr: int=line[3] if line.size()>3 else (1 if role=="princess" else 0)
	if role in ["boy","man","woman","shepherd","worker","officer","scout","economy","resources","workers"]:
		dialogue.get_node("%Portrait").texture=VILLAGE_STORY.face(role,expr)
		dialogue_pitch=1.2 if role=="boy" else 0.95
		return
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
	if village_welcome_active:
		village_welcome_active=false
		for key in ["village_welcome","village_welcome_man","village_welcome_boy","village_welcome_commander"]:village_story.seen[key]=true
		return
	if phase==Phase.TALK and intro_step==1:
		intro_step=2
		await pan_intro(RESCUE_POS)
		show_dialogue([
			["Princess Elara","Someone! Please help me!","princess",1],
			["Goblin","There's nowhere left to run, Princess!","goblin",2]
		])
	elif phase==Phase.TALK and intro_step==2:
		intro_step=3
		await pan_intro(hero.position)
		camera.position_smoothing_enabled=true
		show_dialogue([["Soldier","Goblins? I need to help her!","player",4]])
	elif phase==Phase.TALK and intro_step==3:
		intro_step=4
		hero.activity=true
		phase=Phase.APPROACH
		notice("Follow the forest road east. Rescue the princess.")
	elif phase==Phase.KING_TALK:
		begin_kingdom()


func eligible_removal(t:Actor) -> bool:
	return phase==Phase.PREPARE and not cinematic and not wave_preview and is_instance_valid(t) and t.alive and troops.has(t) and t.get_meta("assignment","") in ["camp","patrol"] and not t.has_meta("raid_session") and not t.has_meta("raid_target")

func request_remove_soldier(t:Actor, by_commander:bool=false) -> void:
	if not eligible_removal(t):
		notice("Recall the soldier to camp or patrol before removing them.");return
	if by_commander and (overview or hero.global_position.distance_to(t.global_position)>hero.reach+12):
		notice("Move the Commander closer to an available soldier.");return
	removal_target=t
	removal_via_commander=by_commander
	removal_dialog.dialog_text="Remove "+t.unit_name+" from the army permanently? This reduces your troop count and gives no refund."
	removal_dialog.popup_centered()

func confirm_remove_soldier() -> void:
	var t:=removal_target
	removal_target=null
	if not eligible_removal(t):return
	if removal_via_commander:
		if overview or hero.global_position.distance_to(t.global_position)>hero.reach+12 or not hero.activity or hero.cooldown>0.0 or hero.attack_left>0.0:
			notice("Get close to the soldier and wait until the Commander is ready.");return
		t.set_meta("confirmed_commander_removal",true)
		hero.attack(t)
		# A missed swing cannot authorize an unrelated future strike.
		get_tree().create_timer(2.0).timeout.connect(func():
			if is_instance_valid(t) and t.has_meta("confirmed_commander_removal"):t.remove_meta("confirmed_commander_removal"))
	else:
		var removed_name:=t.unit_name
		retire_troop(t,true)
		notice(removed_name+" removed from the army.")

func request_nearby_soldier_removal() -> void:
	var nearest:Actor=null
	var best:=hero.reach+12.0
	for t in troops:
		if not eligible_removal(t):continue
		var distance:=hero.global_position.distance_to(t.global_position)
		if distance<best:best=distance;nearest=t
	if nearest==null:notice("Move closer to a camp or patrol soldier.");return
	request_remove_soldier(nearest,true)

func select_troop(t: Actor, additive: bool=false) -> void:
	if is_instance_valid(t) and t.get_meta("assignment","")=="allied_arrival":
		notice("This allied warrior is still marching to camp.");return
	if not additive:
		for unit in command_group:
			if is_instance_valid(unit): unit.selected=false
		command_group.clear()
	if is_instance_valid(t) and t.alive:
		if additive and command_group.has(t):
			command_group.erase(t)
			t.selected=false
		else:
			command_group.append(t)
			t.selected=true
	selected=command_group.back() if not command_group.is_empty() else null
	if is_instance_valid(building_panel): building_panel.hide()
	if not command_group.is_empty(): notice("Selected %d troops" % command_group.size())

func group_order(point: Vector2) -> void:
	var count:=0
	var columns:=ceili(sqrt(float(command_group.size())))
	for t in command_group:
		if not is_instance_valid(t) or not t.alive: continue
		if t.has_meta("raid_session") or t.get_meta("assignment", "") in ["tower","climb","descend","slime_collect","slime_deliver","raid_return","allied_arrival"]: continue
		var goal:=point+Vector2((count%columns-(columns-1)*0.5)*48, floori(float(count)/columns)*48)
		if not valid_ground(goal) or route_between(t.global_position,goal).is_empty(): continue
		for key in ["raid_target","tower","command_enemy"]:
			if t.has_meta(key): t.remove_meta(key)
		t.order=goal
		clear_walk(t)
		t.set_meta("assignment","deploy")
		t.set_meta("rally_hold",command_mode!="patrol")
		count+=1
	if count>0: deployed_count+=count
	notice("%s: %d troops assigned" % [command_mode.capitalize(),count])

func group_return() -> void:
	for t in command_group:
		if not is_instance_valid(t) or not t.alive: continue
		var state: String=t.get_meta("assignment","camp")
		if t.has_meta("raid_session"):
			withdraw_raid_unit(t)
			continue
		if state in ["slime_collect","slime_deliver","descend","raid_return","allied_arrival"]: continue
		if state=="climb": t.set_meta("recall_after_climb",true)
		elif state=="tower": descend_tower(t)
		else:
			for key in ["tower","raid_target","rally_hold","command_enemy"]:
				if t.has_meta(key): t.remove_meta(key)
			t.order=t.home
			clear_walk(t)
			t.set_meta("assignment","return")



func deploy_formation(point: Vector2) -> void:
	if not formation_available(rally_slots):
		formation_armed=false
		notice("Not enough available trained troops.")
		return
	formation_attack_mode=true
	var placed:=0
	if not rally_slots.is_empty():
		for cell in rally_slots:
			var t:=formation_unit(str(rally_slots[cell]))
			if t==null: continue
			var target:=point+formation_offset(cell)
			if assign_troop(t,target):
				t.set_meta("rally_hold",true)
				placed+=1
		formation_attack_mode=false
		formation_armed=false
		deployed_count+=placed
		return
	# Positions are in world coordinates; vanguard faces the western goblin approach.
	for role in ["heavy","warrior","lancer","axe","archer","monk","siege","cavalry"]:
		var t:=available_troop(role,rank_filter)
		if t==null: continue
		var ranged: bool=role in ["archer","monk","siege"]
		var offset:=Vector2(55 if ranged else -55,((placed%3)-1)*55)
		if rally_shape==0: offset=Vector2((placed%4-1.5)*48, floori(placed/4.0)*48)
		elif rally_shape==1: offset=Vector2((1 if placed%2==0 else -1)*ceili(placed/2.0)*34,ceili(placed/2.0)*42)
		elif rally_shape==2: offset=Vector2((placed%3-1)*48,(floori(placed/3.0)-1)*48)
		var target:=point+offset
		if not valid_ground(target): continue
		if assign_troop(t,target):
			t.set_meta("rally_hold",true)
			placed+=1
	formation_attack_mode=false
	formation_armed=false
	deployed_count+=placed
	notice("Formation deployed: %d soldiers. Vanguard west, support east." % placed)

func _unhandled_input(event: InputEvent) -> void:
	if chapter_loading:
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(chapter_selector) and chapter_selector.overlay.visible:
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(campaign) and campaign.visible:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			if campaign.in_battle: campaign.confirm_withdraw()
			else: campaign.close_journal()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(raid_report_overlay) and raid_report_overlay.visible:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: close_raid_report()
		get_viewport().set_input_as_handled()
		return
	if kingdom_cinematic_active:
		if event is InputEventKey and event.keycode==KEY_P: return
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			kingdom_intro.finish()
		get_viewport().set_input_as_handled()
		return
	if chapter_transition_active:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_TAB and strategic_ready and not dialogue.visible:
			toggle_view()
			get_viewport().set_input_as_handled()
			return
		if dialogue.visible and event.keycode==KEY_E:
			advance_dialogue()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_F3:
			perf_label.visible=not perf_label.visible
			perf_clock=0.0
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_F9 and not raid_last_report.is_empty():
			show_raid_report(raid_last_report)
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
			cancel_placement()
			select_troop(null)
			guide_overlay.hide()
			mission_overlay.hide()
			map_overlay.hide()
			letter_panel.hide()
			move_building=null
			manual_pick_mode=""
			preferred_worker=-1
			formation_armed=false
			placing=""

			shop_overlay.hide()
			building_panel.hide()

		if event.keycode==KEY_R and not overview and strategic_ready and not dialogue.visible:
			request_nearby_soldier_removal()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_E and not overview:
			if is_instance_valid(missing_warrior) and hero.global_position.distance_to(missing_warrior.global_position)<135:rescue_missing_warrior();return
			harvest()
	if not overview and not cinematic and not dialogue.visible:
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			rpg_zoom=clampf(rpg_zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12),0.45,2.3)
			camera.zoom=Vector2.ONE*rpg_zoom
			get_viewport().set_input_as_handled()
		elif event is InputEventMagnifyGesture:
			rpg_zoom=clampf(rpg_zoom*event.factor,0.45,2.3);camera.zoom=Vector2.ONE*rpg_zoom
		return
	if not overview or not strategic_ready or cinematic or dialogue.visible: return
	if wave_camera_locked or map_overlay.visible or guide_overlay.visible or mission_overlay.visible or letter_panel.visible: return
	if event is InputEventMagnifyGesture:
		zoom_map(event.factor,event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if placing!="":cancel_placement();return
			selection_start=event.position
			selection_drag=true
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom_map(1.10,event.position)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom_map(1.0/1.10,event.position)
		elif event.button_index==MOUSE_BUTTON_LEFT and not shop_overlay.visible:
			var pos:=get_global_mouse_position()
			if is_instance_valid(missing_warrior) and pos.distance_to(missing_warrior.global_position)<75:
				rescue_missing_warrior();return
			if formation_armed:
				deploy_formation(pos)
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
			if move_building==null and collect_passive_at(pos): return
			for i in range(worker_nodes.size()):
				if worker_nodes[i].node.visible and worker_nodes[i].node.global_position.distance_to(pos+Vector2(0,18))<27:
					open_worker(i)
					return
			for t in troops:
				if is_instance_valid(t) and t.alive:
					var visual:=t.position+Vector2(0,-18)
					if visual.distance_to(pos)<38:
						select_troop(t,event.shift_pressed)
						return
			for e in enemies:
				if is_instance_valid(e) and e.alive and e.get_meta("wild_slime",false) and e.global_position.distance_to(pos)<45:
					assign_slime_collection(e)
					return
			var enemy_base:=nearby_enemy_base(pos+Vector2(0,45),110)
			if not enemy_base.is_empty():
				open_enemy_base(enemy_base);return
			for v in villagers:
				var npc: Node2D=v.node
				if is_instance_valid(npc) and npc.global_position.distance_to(pos+Vector2(0,18))<35:
					var idx:=villagers.find(v)%4
					show_dialogue([[ ["Rowan","Mira","Thomas","Cedric"][idx], ["Our village grows with every new home.","The forest is full of mysteries.","The sheep need a safe place to graze.","Our guards keep the roads safe."][idx],"player"]])
					return
			if not command_group.is_empty():
				for tower in tower_nodes:
					if not is_instance_valid(tower) or pos.distance_to(tower_platform(tower))>=100: continue
					for t in command_group:
						if is_instance_valid(t) and t.alive and t.get_meta("role","")=="archer": assign_troop(t,pos)
					return
				for e in enemies:
					if is_instance_valid(e) and e.alive and e.global_position.distance_to(pos)<48:
						for t in command_group:
							if is_instance_valid(t) and t.alive and not t.has_meta("raid_session") and t.get_meta("assignment","") in ["camp","patrol","deploy","return"]:
								t.set_meta("command_enemy",e)
								t.set_meta("assignment","patrol")
								t.order=e.global_position
								clear_walk(t)
						return
				if valid_ground(pos):
					group_order(pos)
					return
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
			for animal in sheep_nodes+farm_animals:
				if is_instance_valid(animal) and animal.visible and animal.global_position.distance_to(pos+Vector2(0,8))<35:
					open_livestock_resource(animal,animal.get_meta("farm_kind","farm"))
					return
			var resource:=resource_at(pos)
			if not resource.is_empty():
				open_resource(resource)
				return
			building_panel.hide()
			select_troop(null)

func _input(event: InputEvent) -> void:
	if chapter_loading:return
	if is_instance_valid(raid_report_overlay) and raid_report_overlay.visible:
		selection_drag=false
		if is_instance_valid(selection_box): selection_box.hide()
		return
	if kingdom_cinematic_active:
		if event is InputEventKey and event.keycode==KEY_P: return
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			kingdom_intro.finish()
			get_viewport().set_input_as_handled()
		return
	if not overview or not strategic_ready or cinematic or dialogue.visible or shop_overlay.visible:
		selection_drag=false
		if is_instance_valid(selection_box): selection_box.hide()
		return
	if event is InputEventMouseMotion and selection_drag:
		var rect:=Rect2(selection_start,event.position-selection_start).abs()
		selection_box.position=rect.position
		selection_box.size=rect.size
		selection_box.show()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed and selection_drag:
		selection_drag=false
		selection_box.hide()
		var rect:=Rect2(selection_start,event.position-selection_start).abs()
		if not event.shift_pressed: select_troop(null)
		for t in troops:
			if is_instance_valid(t) and t.alive and rect.has_point(get_global_transform_with_canvas()*to_local(t.global_position+Vector2(0,-18))):
				if not command_group.has(t): select_troop(t,true)
		get_viewport().set_input_as_handled()

func configure_commander_house(n:Node2D) -> void:
	commander_house=n
	n.set_meta("commander_home",true)
	n.name="CommanderResidence"
	if not n.has_node("CommanderHomeSign"):
		var sign:=make_label(15,Color("ffe4a4"))
		sign.name="CommanderHomeSign"
		sign.text="Commander’s home"
		sign.position=Vector2(-72,-120)
		sign.mouse_filter=Control.MOUSE_FILTER_IGNORE
		n.add_child(sign)

func ensure_commander_house() -> bool:
	if is_instance_valid(commander_house):return true
	if not nav_initialized:return false
	var start:=castle_approach()
	# Search the legal land around the palace in expanding rings, prioritizing
	# nearest reachable sites. The private home never displaces a resource.
	for ring in range(5,23):
		for i in range(20):
			var point:Vector2=(castle.global_position+Vector2.from_angle(TAU*float(i)/20.0)*float(ring)*32.0).snapped(Vector2(32,32))
			if not can_place(point) or elevation_type(point)!=elevation_type(start):continue
			var front:=point+Vector2(0,100)
			var cell:=nearest_cell(front)
			if cell==INVALID_CELL:continue
			var approach:=nav_world(cell)
			if not valid_ground(approach) or route_between(start,approach).is_empty():continue
			var house:=register_building("house",point)
			configure_commander_house(house)
			update_building_navigation(house)
			recount_buildings()
			return true
	return false

func set_commander_movement(active:bool)->void:
	hero.activity=active
	hero.collision_layer=2 if active else 0
	hero.collision_mask=1 if active else 0
	hero.velocity=Vector2.ZERO
	hero.blocking=false

func request_commander_departure()->void:
	if not is_instance_valid(commander_house):return
	if commander_home_state in ["inside","entering"]:
		if commander_home_state=="inside":hero.global_position=door_threshold(commander_house)
		hero.show()
		hero.z_index=commander_house.z_index+2
		commander_home_state="leaving"
		set_commander_movement(false)
	else:
		clear_walk(hero)
		commander_home_state="out"
		hero.z_index=0
		hero.show()
		set_commander_movement(true)

func update_commander_home(delta:float)->void:
	if not is_instance_valid(commander_house) or not chapter_one_complete or chapter_transition_active or cinematic or not hero.alive:return
	var approach:=home_door(commander_house)
	var threshold:=door_threshold(commander_house)
	if commander_home_state=="leaving":
		hero.show()
		if castle_threshold_step(hero,approach,delta,115.0,hero.sprite,"run"):
			hero.z_index=0
			clear_walk(hero)
			commander_home_state="returning" if overview else "out"
			set_commander_movement(not overview)
			hero.play_anim("idle")
		return
	if not overview:return
	if commander_home_state=="inside":return
	if commander_home_state=="out":commander_home_state="returning";clear_walk(hero)
	if commander_home_state=="returning":
		set_commander_movement(false)
		hero.show()
		var before:=hero.global_position
		var result:=travel_node(hero,approach,155.0,delta)
		if absf(hero.global_position.x-before.x)>0.05:hero.sprite.flip_h=hero.global_position.x<before.x
		hero.play_anim("run" if result==1 else "idle")
		if result==2 and hero.global_position.distance_to(approach)<3.0:
			commander_home_state="entering"
			clear_walk(hero)
		else:return
	if commander_home_state=="entering":
		hero.z_index=commander_house.z_index+2
		if castle_threshold_step(hero,threshold,delta,100.0,hero.sprite,"run"):
			hero.hide()
			hero.z_index=0
			hero.play_anim("idle")
			commander_home_state="inside"
			clear_walk(hero)
			set_commander_movement(false)

func toggle_view() -> void:
	set_player_view(not overview)

func set_player_view(kingdom_view:bool, announce:bool=true) -> void:
	if not kingdom_view and is_instance_valid(campaign) and tutorial_done and (campaign.next_chapter==1 or (campaign.next_chapter==3 and not campaign.orc_defense_done)) and not campaign.in_battle:
		notice("The commander will come out to lead the expedition when you launch the attack.")
		return
	if not chapter_one_complete and not tutorial_done:
		notice("Complete the forest rescue and royal audience first.");return
	if not strategic_ready or chapter_transition_active or cinematic or wave_camera_locked or dialogue.visible or phase not in [Phase.PREPARE,Phase.WAVE]:
		return
	if overview==kingdom_view:return
	select_troop(null)
	shop_overlay.hide()
	building_panel.hide()
	move_building=null
	placing=""
	formation_armed=false
	manual_pick_mode=""
	hero.velocity=Vector2.ZERO
	hero.blocking=false
	overview=kingdom_view
	if kingdom_view:
		hero.activity=false
		hero.collision_layer=0
		hero.collision_mask=0
		hero.play_anim("idle")
		if is_instance_valid(commander_house) and commander_home_state!="inside" and commander_home_state!="leaving":
			commander_home_state="returning" if commander_home_state!="entering" else "entering"
			clear_walk(hero)
		camera_goal=clamp_camera(hero.global_position,strategic_zoom)
		if announce:notice("Kingdom view · manage buildings, workers and troops. Tab for RPG mode.")
	else:
		if is_instance_valid(commander_house):
			request_commander_departure()
		else:
			if not hero.visible or not valid_ground(hero.global_position):
				hero.global_position=castle_approach()
			hero.show()
			set_commander_movement(true)
		if announce:notice("RPG mode · WASD to move, Space to attack, Q to guard. Tab for Kingdom view.")
	camera.position_smoothing_enabled=true
	update_camera(0.0)
	update_hud()


func notice(message: String) -> void:
	hud_refresh_clock=0.0
	status=message
	status_time=4.0
	if is_instance_valid(village_story) and strategic_ready:
		village_story.command_feedback(message)
		if village_story.warning(message):return
	if message.to_lower().contains("not enough") or message.to_lower().contains("insufficient"):
		show_resource_warning(message)

func show_resource_warning(message: String) -> void:
	if is_instance_valid(village_story) and strategic_ready and village_story.warning(message):return
	if not is_instance_valid(resource_warning) or major_panel_open() or dialogue.visible: return
	if warning_tween!=null and warning_tween.is_valid(): warning_tween.kill()
	resource_warning_label.text="NOT ENOUGH RESOURCES\n"+message
	resource_warning.modulate.a=1.0
	resource_warning.show()
	resource_warning.move_to_front()
	warning_tween=create_tween()
	warning_tween.tween_interval(2.5)
	warning_tween.tween_property(resource_warning,"modulate:a",0.0,0.4)
	warning_tween.tween_callback(resource_warning.hide)

func _process(delta: float) -> void:
	if chapter_loading:return
	v64_autosave_clock+=delta
	if v64_autosave_clock>=20.0:
		v64_autosave_clock=0.0
		if phase==Phase.PREPARE and strategic_ready and not cinematic and not chapter_transition_active and not dialogue.visible and not major_panel_open():
			if not campaign.in_battle and not campaign.travelling and active_raids.is_empty() and build_jobs.is_empty() and recruit_queue.is_empty() and not wave_preview and attack_hold<=0.0 and not (outpost_started and not outpost_captured):
				save_checkpoint(SAVE_FILE,true)
	if dragon_test_countdown>=0.0 and not get_tree().paused:
		update_dragon_preparation(delta)
	if is_instance_valid(placement_cancel):
		placement_cancel.visible=placing!="" and not major_panel_open() and overview and not dialogue.visible
	if SHOP.has(placing) and not can_afford_building(placing):
		var kind:=placing
		cancel_placement();notice("Not enough resources for "+SHOP[kind].title+". Placement cancelled.")
	if not chapter_loading and not chapter_transition_active and phase==Phase.PREPARE and strategic_ready and not cinematic:
		ensure_chapter_checkpoint()
	if is_instance_valid(campaign) and campaign.visible:
		tick_story_visuals(delta)
		return
	# Also recover a pending chapter title if the player dismissed the last
	# victory report via the pause menu instead of its Continue button.
	if phase==Phase.PREPARE and tutorial_done and strategic_ready and not cinematic and not chapter_transition_active and not dialogue.visible and not major_panel_open() and is_instance_valid(campaign):
		if campaign.next_chapter>=1 and campaign.next_chapter<campaign.Story.CHAPTERS.size() and (campaign.next_chapter!=1 or castle_level>=4) and (not campaign.intro_seen.has(campaign.next_chapter+2) or (campaign.next_chapter==1 and not campaign.home_defense_done and not campaign.goblin_warning_done and not campaign.goblin_defense_started) or (campaign.next_chapter==3 and not campaign.orc_defense_done and not campaign.orc_warning_done and not campaign.orc_defense_started) or (campaign.next_chapter==4 and not dragon_opening_active and dragon_test_countdown<0.0 and not dragon_test_active) or (campaign.next_chapter==7 and not campaign.chapter_nine_briefed and campaign.chapter_nine_briefing_blocker().is_empty()) or (campaign.next_chapter==8 and not campaign.seen_epilogue and not campaign.chapter_ten_choice.is_empty())) and not campaign.travelling and not campaign.in_battle and (campaign.next_chapter not in [1,3] or (build_jobs.is_empty() and recruit_queue.is_empty())):
			play_current_chapter_entry()
			return
	if kingdom_cinematic_active and is_instance_valid(kingdom_intro):
		kingdom_intro.advance(delta)
	if chapter_transition_active:
		tick_story_visuals(delta)
		return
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
	update_attack_alert(delta)
	update_shelter_signals()
	animate_tree_sprites(delta)
	animate_shore_foam(delta)
	update_garrisons(delta)
	update_kingdom_flyover(delta)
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

func set_expedition_daylight(night:bool)->void:
	# Utility for previews and tests. Story/expedition flow never rewinds the home clock.
	day_cycle.set_elapsed(DAY_NIGHT.EXPEDITION_NIGHT_SECONDS if night else DAY_NIGHT.EXPEDITION_MORNING_SECONDS)
	if is_instance_valid(daylight_label):daylight_label.text=day_cycle.clock_text()
	fire_update_clock=0.083
	update_world_fire(0.0)

func animate_expedition_torches(delta:float)->void:
	# The regular world tick advances the clock; this refreshes walking-scene torches.
	update_world_fire(delta)

func update_day_night(delta: float) -> void:
	if strategic_ready and phase in [Phase.PREPARE,Phase.WAVE] and not kingdom_cinematic_active:
		if day_cycle.advance(delta) and is_instance_valid(daylight_label):
			var label_text:String=day_cycle.clock_text()
			if daylight_label.text!=label_text: daylight_label.text=label_text
	update_world_fire(delta)

func update_world_fire(delta:float)->void:
	fire_clock+=delta
	fire_update_clock+=delta
	if fire_update_clock<0.083: return
	fire_update_clock=0.0
	# Do not cap the number of working torches. Godot culls invisible lights.
	for i in range(fire_stands.size()-1,-1,-1):
		var stand:=fire_stands[i]
		if not is_instance_valid(stand) or stand.is_queued_for_deletion():
			fire_stands.remove_at(i)
		else:
			stand.update_fire(day_cycle.darkness,fire_clock,stand.is_visible_in_tree())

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
	var deploying:=active and formation_armed and not building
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
		var entrance:=castle_approach()
		effect_overlay.draw_circle(entrance,26,Color(1,0.83,0.26,0.25))
		effect_overlay.draw_arc(entrance,30,0,TAU,40,Color("f9ce67"),4.0,true)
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
	load_audio_preferences()
	for key in ["alarm","bow","build","click","dialogue","impact","step","sword","train","dragon_roar","dragon_fire","trumpet","bell","rooster"]:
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
	music_player.volume_db=background_music_db
	add_child(music_player)
	battle_music=AudioStreamPlayer.new()
	battle_music.stream=load("res://assets/audio/music/battle_theme.ogg")
	battle_music.stream.loop=true
	battle_music.volume_db=-60.0
	add_child(battle_music)

func play_world_sound(key: String,point: Vector2,db: float) -> void:
	if not audio_enabled or not is_instance_valid(audio_world) or audio_world.get_child_count()>14: return
	if is_instance_valid(camera) and point.distance_to(camera.get_screen_center_position())>1200: return
	var stream: AudioStream=cached_sounds.get(key)
	if stream==null: return
	var player:=AudioStreamPlayer2D.new()
	player.position=point
	player.stream=stream
	player.volume_db=db+sound_effect_adjustment_db+(-10.0 if key in ["bell","trumpet","rooster"] else 0.0)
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
	player.volume_db=({"rooster":-21.0,"bell":-18.0,"trumpet":-19.0}.get(key,-17.0))+sound_effect_adjustment_db
	if key=="dialogue": player.pitch_scale=dialogue_pitch
	audio_world.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func toggle_audio() -> void:
	audio_enabled=not audio_enabled
	music_player.stream_paused=not audio_enabled
	battle_music.stream_paused=not audio_enabled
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

func add_task_summary(parent:Control,width:float=300.0)->Label:
	var summary:=make_label(13,Color("f1c776"))
	summary.name="CurrentTaskTracker"
	summary.custom_minimum_size=Vector2(width,32)
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	summary.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(summary)
	task_summary_labels.append(summary)
	if is_instance_valid(task_dialogue):
		summary.text=task_dialogue.tracker_text()
	return summary

func task_header(parent:VBoxContainer,title:Label,width:float=300.0)->void:
	var header:=HBoxContainer.new()
	parent.add_child(header)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	add_task_summary(header,width)

func update_task_tracker(summary:String,done:int,total:int)->void:
	task_tracker_summary=summary
	if is_instance_valid(objective_label) and not summary.is_empty() and objective_label.text!=summary:
		objective_label.text=summary
	if is_instance_valid(task_progress_bar):
		task_progress_bar.visible=total>0
		task_progress_bar.max_value=maxi(1,total)
		task_progress_bar.value=done
		task_progress_count.visible=total>0
		task_progress_count.text="%d/%d"%[done,total]
	for i in range(task_summary_labels.size()-1,-1,-1):
		var target:=task_summary_labels[i]
		if not is_instance_valid(target):
			task_summary_labels.remove_at(i)
		else:
			target.text=summary
			target.visible=not summary.is_empty()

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

var shop_portraits: Dictionary = {}

func shop_building_portrait(kind: String) -> Texture2D:
	if shop_portraits.has(kind): return shop_portraits[kind]
	var instance: Node2D=SHOP[kind].scene.instantiate()
	var sprite:=instance.get_node_or_null("Sprite2D") as Sprite2D
	var result: Texture2D=null
	if sprite!=null and sprite.texture!=null:
		var img:=sprite.texture.get_image()
		if img!=null and not img.is_empty():
			if img.is_compressed(): img.decompress()
			var used:=img.get_used_rect()
			if used.has_area():
				img=img.get_region(used)
				var factor:=minf(72.0/img.get_width(),72.0/img.get_height())
				img.resize(maxi(1,roundi(img.get_width()*factor)),maxi(1,roundi(img.get_height()*factor)),Image.INTERPOLATE_NEAREST)
				var tile:=Image.create(76,76,false,Image.FORMAT_RGBA8)
				img.convert(Image.FORMAT_RGBA8)
				tile.blit_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),(Vector2i(76,76)-img.get_size())/2)
				result=ImageTexture.create_from_image(tile)
	instance.free()
	shop_portraits[kind]=result
	return result

func open_shop() -> void:
	cancel_placement(false)
	filter_shop("All")


	if not overview: toggle_view()
	building_panel.hide()
	for k in shop_items:
		var count:=0
		for b in buildings:
			if is_instance_valid(b) and not b.get_meta("commander_home",false) and b.get_meta("kind","")==k: count+=1
		var cap:=building_limit(k)
		var locked: bool=castle_level<int(BUILD_UNLOCK[k])
		var item: Dictionary=SHOP[k]
		var hint: String=""
		if locked: hint="Unlocks at Castle "+str(BUILD_UNLOCK[k])
		elif count>=cap:
			hint="Maximum reached"
			for lv in range(castle_level+1,6):
				if building_limit_at(k,lv)>cap:
					hint="More at Castle "+str(lv)
					break
		if not locked and count<cap and castle_level>1 and building_limit_at(k,castle_level)>building_limit_at(k,castle_level-1):
			hint="NEW • "+str(mini(cap-count,cap-building_limit_at(k,castle_level-1)))+" additional slots"
		shop_items[k].disabled=locked or count>=cap
		shop_items[k].text="%s  %d/%d\n%dg  %dw  %ds\n%s" % [item.title,count,cap,item.gold,item.wood,item.stone,hint if not hint.is_empty() else item.desc]
		shop_items[k].tooltip_text=hint
		if chapter_two_active() and int(BUILD_UNLOCK[k])<=4 and not has_building(k):
			shop_items[k].text+="\nCHAPTER II TARGET"
			shop_items[k].custom_minimum_size.y=178
		else:shop_items[k].custom_minimum_size.y=158
	shop_overlay.show()

func open_building(n: Node2D) -> void:
	selected_building=n
	training_queue_label=null
	training_space_bar=null
	training_buttons.clear()
	select_troop(null)
	for child in building_column.get_children():
		building_column.remove_child(child)
		child.queue_free()
	var kind: String=n.get_meta("kind","")
	if n.get_meta("commander_home",false):
		var home_title:=make_label(20,Color("f1c776"))
		home_title.text="Commander’s residence"
		building_column.add_child(home_title)
		var home_info:=make_label(15)
		home_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		home_info.text="Private home granted by King Aldren. The Commander rests here in Kingdom mode and walks out when RPG mode is requested."
		building_column.add_child(home_info)
		building_column.add_child(make_button("Call Commander · RPG (Tab)",func():building_panel.hide();set_player_view(false)))
		building_column.add_child(make_button("Close",func():building_panel.hide()))
		building_panel.show()
		return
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
	if kind in FARM_KINDS:
		var labels:Dictionary={"farm":"Sheep • wool and meat","hen_farm":"Hens • eggs and wheat","cow_farm":"Cows • milk"}
		var animals:=farm_animals_of(kind)
		stats.text="%s\nAnimals: %d • Inside: %d\nFood harvest: %d/%d" % [labels[kind],animals.size(),animals.filter(func(a):return a.get_meta("farm_inside",false)).size(),int(n.get_meta("passive_stock",0)),60*lv]
		building_column.add_child(make_button("Collect all farm food",func():collect_passive_group("food");open_building(n)))
		for item in farm_resources:
			if item.get("farm_kind",FARM_PRODUCT.get(item.kind,"farm"))!=kind: continue
			if item.kind=="meat": continue
			var button:=make_button("Collect "+str(item.kind),func():request_extraction(item);building_panel.hide())
			button.disabled=not item.ready or not farm_product_available(item) or resource_room(item.kind)<=0
			building_column.add_child(button)
	elif kind=="tower": stats.text="Capacity %d → %d archers" % [lv,lv+1]
	elif kind=="food_storage": stats.text="Food capacity +%d → +%d" % [150*lv,150*(lv+1)]
	elif PASSIVE_RESOURCES.has(kind):
		stats.text="Produces %d/min • Stored %d/%d" % [12*lv*(5 if chapter_two_active() else 1),int(n.get_meta("passive_stock",0)),60*lv]
		building_column.add_child(make_button("Collect all "+str(PASSIVE_RESOURCES[kind]),func():collect_passive(n);open_building(n)))
	elif kind=="warehouse": stats.text="Storage +%d → +%d each" % [150*lv,150*(lv+1)]
	elif kind=="castle": stats.text="Durability %d → %d" % [castle_max,castle_max+150] if lv<5 else "Maximum castle level"
	elif kind in ["barracks","archery","monastery"]:
		training_queue_label=stats
		stats.text=training_status()
		training_space_bar=ProgressBar.new()
		training_space_bar.show_percentage=false
		training_space_bar.custom_minimum_size.y=14
		training_space_bar.max_value=maxi(1,camp_capacity())
		training_space_bar.value=camp_used()
		building_column.add_child(training_space_bar)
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
		var hire:=make_button("Buy worker (100g / 50w)",hire_worker)
		hire.disabled=workers>=worker_limit() or population()>=housing_capacity()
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
			building_column.add_child(make_button("Rebuild (20 wood)" if chapter_seven_reconstruction_active() else "Repair damage (20w)",func():repair_dragon_building(n)))
		for role in TRAINS:
			var cost: Array=TRAINS[role]
			if cost[2]==kind:
				var btn:=make_button(training_button_text(role),func():train(role))
				btn.add_theme_font_size_override("font_size",14)
				btn.disabled=training_unavailable(role,n)
				btn.tooltip_text="Castle level %d • %d army space" % [TROOP_UNLOCK[role],troop_space(role)]
				training_buttons[role]=btn
				btn.icon=rank_portrait(role,1)
				btn.expand_icon=true
				btn.add_theme_constant_override("icon_max_width",48)
				btn.custom_minimum_size.y=58
				building_column.add_child(btn)
		if kind in ["barracks","archery","monastery"]:
			building_column.add_child(make_button("Army formations",func():building_panel.hide();open_rally_editor()))
		if kind=="monastery":
			for spell in spell_stock:
				var craft:=make_button("Craft %s (2 essence) · %d ready"%[spell,spell_stock[spell]],func():craft_spell(spell);open_building(n))
				craft.disabled=slime_essence<2
				building_column.add_child(craft)
				var use:=make_button("Cast "+spell,func():cast_spell(spell);open_building(n))
				use.disabled=int(spell_stock[spell])<=0
				building_column.add_child(use)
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

func worker_limit() -> int:
	return [3,4,5,6,8][clampi(castle_level-1,0,4)]

func hire_worker() -> void:
	if food<=0:
		notice("Food required to recruit workers.");return
	if not strategic_ready or phase not in [Phase.PREPARE,Phase.WAVE]: return
	if workers>=worker_limit() or population()>=housing_capacity():
		notice("Worker or housing capacity reached.");return
	if gold<100 or wood<50:
		notice("Not enough gold or wood to buy worker.");return
	gold-=100
	wood-=50
	workers+=1
	add_worker(CASTLE_POS+Vector2(80+workers*8,110),0)
	balance_homes()
	notice("Worker recruited.")
	if shop_overlay.visible: shop_overlay.hide()
	open_workers()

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
	show_castle_unlocks()
	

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
	if gold<50 or wood<40:
		notice("Not enough gold or wood for upgrade.");return
	if phase==Phase.WAVE or level>=castle_level or gold<50 or wood<40 or n.get_meta("under_construction",false) or free_builder().is_empty():
		notice("Needs higher castle level, free builder, peace and sufficient supplies.");return
	if tower_guards_in_transition(n):
		notice("Wait for archers to finish climbing or descending.");return
	if n.get_meta("kind","")=="tower": suspend_tower_guards(n)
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
	if is_instance_valid(atlas_red_marker) and is_instance_valid(campaign):
		var captured:bool=campaign.next_chapter>=8
		atlas_red_marker.text="Blue territory" if captured else "Red Kingdom · Lv 5"
		atlas_red_marker.add_theme_color_override("font_color",Color("a2d9ff") if captured else Color("ffb8a8"))
		atlas_red_hit.tooltip_text="Former Red Kingdom · United under Blue" if captured else "Red Kingdom — Level 5. Click to scout."
	map_overlay.show()
	layout_atlas_red_marker.call_deferred()
	building_panel.hide()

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
	heading.name="RedScoutHeading"
	heading.text="RED KINGDOM  •  LEVEL 5  •  Independent rival"
	task_header(col,heading)
	var desc:=make_label(16)
	desc.name="RedScoutDescription"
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
	buttons.add_child(make_button("Story expedition",func():if is_instance_valid(campaign):campaign.open_journal()))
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
	task_header(col,scout_title)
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
	buttons.add_child(make_button("Story expedition",func():if is_instance_valid(campaign):campaign.open_journal()))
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
	var captured:bool=is_instance_valid(campaign) and campaign.next_chapter>=8
	var kingdom:Node2D=red_scout_view.get_node("RedKingdom")
	kingdom.set_united(captured)
	var heading:=red_scout.find_child("RedScoutHeading",true,false) as Label
	var desc:=red_scout.find_child("RedScoutDescription",true,false) as Label
	if is_instance_valid(heading):heading.text="FORMER RED KINGDOM · BLUE TERRITORY" if captured else "RED KINGDOM  •  LEVEL 5  •  Independent rival"
	if is_instance_valid(desc):desc.text="United under King Aldren. Blue banners fly above the former Red capital." if captured else "Scout report: 53 defenders • 19 civilians and royalty • 8 workers. Select a district to inspect it."
	red_scout.show()

func chapter_two_active() -> bool:
	return chapter_one_complete and not tutorial_done and phase==Phase.PREPARE

func chapter_two_building_kinds() -> Array[String]:
	var kinds:Array[String]=[]
	for kind in SHOP:
		if int(BUILD_UNLOCK.get(kind,99))<=4:kinds.append(kind)
	return kinds

func chapter_two_buildings_done() -> int:
	var total:=0
	for kind in chapter_two_building_kinds():
		if has_building(kind):total+=1
	return total

func chapter_two_troop_count(role:String) -> int:
	var total:=0
	for t in troops:
		if is_instance_valid(t) and t.alive and t.get_meta("role","")==role and t.get_meta("assignment","")!="allied_arrival":total+=1
	return total

func chapter_two_army_progress() -> int:
	var total:=0
	for role in CHAPTER_TWO_TARGETS:
		total+=mini(chapter_two_troop_count(role),int(CHAPTER_TWO_TARGETS[role]))
	return total

func chapter_two_base_ready() -> bool:
	return castle_level>=4 and chapter_two_buildings_done()==chapter_two_building_kinds().size() and chapter_two_army_progress()==38

func chapter_two_requirements_met() -> bool:
	return chapter_two_base_ready() and chapter_two_trade_done

func chapter_two_next_missing_building() -> String:
	for kind in chapter_two_building_kinds():
		if int(BUILD_UNLOCK[kind])<=castle_level and not has_building(kind):return kind
	return ""

func chapter_two_checklist() -> String:
	var lines:Array[String]=[]
	lines.append("[b]ROYAL OBJECTIVES · No time limit[/b]")
	lines.append(chapter_two_check_line(castle_level>=4,"Castle level %d / 4"%mini(castle_level,4)))
	lines.append("\n[b]Buildings · %d / %d completed (one of each)[/b]"%[chapter_two_buildings_done(),chapter_two_building_kinds().size()])
	for kind in chapter_two_building_kinds():
		var text:String=SHOP[kind].title
		if int(BUILD_UNLOCK[kind])>castle_level:text+=" (Castle Lv %d)"%int(BUILD_UNLOCK[kind])
		lines.append(chapter_two_check_line(has_building(kind),text))
	lines.append("\n[b]Army · %d / 38 living troops[/b]"%chapter_two_army_progress())
	for role in CHAPTER_TWO_TARGETS:
		var count:=chapter_two_troop_count(role)
		lines.append(chapter_two_check_line(count>=int(CHAPTER_TWO_TARGETS[role]),"%s  %d / %d"%[CHAPTER_TWO_NAMES[role],count,CHAPTER_TWO_TARGETS[role]]))
	lines.append("Army space: %d / %d · Target requires at least 64"%[camp_used(),camp_capacity()])
	lines.append("\n"+chapter_two_check_line(chapter_two_trade_done,"Allied recruitment: pay 10 gold for five warriors, or complete the northern rescue at chapter end"))
	if chapter_two_trade_done:lines.append("[color=#e6c477]Sealed note: "+chapter_two_trade_clue+"[/color]")
	return "\n".join(lines)

func chapter_two_check_line(done:bool, text:String) -> String:
	return "[color=#b9e1b3]✓ "+text+"[/color]" if done else "[color=#e4d8c0]○ "+text+"[/color]"

func update_tutorial() -> void:
	if chapter_two_active():
		if strategic_ready and chapter_two_requirements_met() and build_jobs.is_empty() and recruit_queue.is_empty():
			tutorial_done=true
			tutorial_step=7
			tutorial_intro_seen=true
			practice_started=true
			practice_active=false
			practice_countdown=0.0
			chapter_two_thanks_pending=true
			notice("Chapter II complete! Our village leaders have requested a meeting.")
			# Checkpoint retains the exchange clue and the newly unlocked chapter.
			if is_instance_valid(campaign):campaign.sync_tutorial()
			complete_story_chapter(2)
			call_deferred("play_current_chapter_entry")
		return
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
				food=mini(food_storage,food+30)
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
	if chapter_two_active():
		return "Castle %d/4 · Buildings %d/%d · Army %d/38 · Exchange %s | STORY"%[mini(castle_level,4),chapter_two_buildings_done(),chapter_two_building_kinds().size(),chapter_two_army_progress(),"✓" if chapter_two_trade_done else "○"]
	return ["Workers: collect and deposit 10 resources.","Open Shop: build a house or tower.","Select a new building: relocate it.","Select Barracks: train a warrior.","Select a trained soldier and click clear ground.","Open Map: inspect enemy islands.","Practice invasion arrives in %ds · position guards." % ceili(practice_countdown)][clampi(tutorial_step,0,6)]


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
	resource_warning=hud_panel(root,Vector2(390,100),Vector2(500,76))
	var red_style:=style_panel()
	red_style.bg_color=Color("702323")
	red_style.border_color=Color("ff7777")
	resource_warning.add_theme_stylebox_override("panel",red_style)
	resource_warning.z_index=90
	resource_warning.mouse_filter=Control.MOUSE_FILTER_IGNORE
	resource_warning_label=make_label(18,Color("ffffff"))
	resource_warning_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	resource_warning_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	resource_warning.add_child(resource_warning_label)
	resource_warning.hide()
	attack_warning=hud_panel(root,Vector2(390,8),Vector2(500,52))
	attack_warning.add_theme_stylebox_override("panel",red_style.duplicate())
	attack_warning.z_index=95
	attack_warning_button=make_button("WARNING — KINGDOM UNDER ATTACK",locate_attack)
	attack_warning.add_child(attack_warning_button)
	attack_warning.hide()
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
	var collapse:=Button.new()
	collapse.text="▼"
	title_row.add_child(collapse)
	collapse.pressed.connect(func():
		resources_collapsed=not resources_collapsed
		collapse.text="▶" if resources_collapsed else "▼"
		for child in res_col.get_children():
			if child!=title_row: child.visible=not resources_collapsed
		top_label.visible=not resources_collapsed
		storage_icon.visible=not resources_collapsed
		resource_panel.size.y=45 if resources_collapsed else 280)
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
	task_progress_bar=ProgressBar.new()
	task_progress_bar.name="ChapterTaskProgress"
	task_progress_bar.custom_minimum_size=Vector2(60,9)
	task_progress_bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	task_progress_bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	task_progress_bar.show_percentage=false
	var task_fill:=StyleBoxFlat.new()
	task_fill.bg_color=Color("d8ae63");task_fill.set_corner_radius_all(3)
	var task_bg:=StyleBoxFlat.new()
	task_bg.bg_color=Color("34454a");task_bg.set_corner_radius_all(3)
	task_progress_bar.add_theme_stylebox_override("fill",task_fill)
	task_progress_bar.add_theme_stylebox_override("background",task_bg)
	reputation_row.add_child(task_progress_bar)
	task_progress_count=make_label(12,Color("f1c776"))
	task_progress_count.custom_minimum_size.x=38
	reputation_row.add_child(task_progress_count)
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

		formation_attack_mode=false
		open_rally_editor())
	troop_icon.icon=preload("res://assets/spritesheets/ui/icons/Defense.png")
	troop_icon.expand_icon=true
	troop_icon.add_theme_constant_override("icon_max_width",30)
	recall_button=make_button("Recall",group_return)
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
			apply_rank_visual(selected)
			village_story.promoted(selected)
			notice(selected.unit_name+" promoted to "+RANK_TITLES[selected.rank-1]+".")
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
	var story_button:=make_button("STORY",func():if is_instance_valid(campaign):campaign.open_journal())
	view_button=COMMANDER_TAB.instantiate()
	view_button.pressed.connect(func():play_ui_sound("click"))
	view_button.pressed.connect(toggle_view)
	root.add_child(view_button)
	view_button.hide()
	for b in [shop_button,troop_icon,map_button,work_button,recall_button,reinforce_button,guide_button,mission_button,story_button,audio_button,letter_button]:
		b.custom_minimum_size=Vector2(101,46)
		b.add_theme_font_size_override("font_size",14)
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
	for mode in ["move","defend","patrol","attack"]:
		sc.add_child(make_button(mode.capitalize(),func():
			command_mode=mode
			notice(mode.capitalize()+": click a destination or enemy.")))
	sc.add_child(make_button("Return group",group_return))
	sc.add_child(make_button("Remove soldier",func():request_remove_soldier(selected)))
	removal_dialog=ConfirmationDialog.new()
	removal_dialog.title="Confirm soldier removal"
	removal_dialog.ok_button_text="Remove"
	removal_dialog.confirmed.connect(confirm_remove_soldier)
	root.add_child(removal_dialog)
	selection_box=ColorRect.new()
	selection_box.color=Color(0.35,0.8,1.0,0.22)
	selection_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(selection_box)
	selection_box.hide()
	sc.add_child(make_button("Close",func():
		select_troop(null)
		soldier_panel.hide()))
	soldier_panel.hide()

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
		var btn:=make_button(text,func():select_building_for_placement(kind))
		btn.custom_minimum_size=Vector2(205,158)
		btn.icon=shop_building_portrait(kind)
		btn.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		btn.expand_icon=false
		btn.add_theme_constant_override("icon_max_width",76)
		btn.add_theme_font_size_override("font_size",14)
		btn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(btn)
		shop_items[kind]=btn
	shop_col.add_child(make_button("Buy worker (100g / 50w)",hire_worker))
	shop_col.add_child(make_button("Deselect / Close shop",func():cancel_placement();shop_overlay.hide()))
	placement_cancel=make_button("Cancel placement (Esc)",cancel_placement)
	root.add_child(placement_cancel)
	placement_cancel.position=Vector2(520,570)
	placement_cancel.custom_minimum_size=Vector2(240,40)
	placement_cancel.hide()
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
	task_header(map_col,map_title)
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
	menu=make_overlay(root,"KINGDOM SIEGE","The Broken Crown","Choose from ten chapters or continue your saved campaign.","CHOOSE CHAPTER",func():
		chapter_selector.open(false))
	var new_game_column: VBoxContainer=menu.get_child(0).get_child(0)
	quick_start_button=make_button("QUICK START",func():
		if is_chapter_unlocked(3):skip_tutorial())
	quick_start_button.name="SkipTutorialButton"
	new_game_column.add_child(quick_start_button)
	refresh_quick_start()
	result_panel=make_overlay(root,"CHAPTER COMPLETE","","","Play again",func():request_chapter_change(current_chapter_number(),true))
	var result_task_panel:=hud_panel(result_panel,Vector2(850,15),Vector2(415,74))
	add_task_summary(result_task_panel,365)
	result_task_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	result_panel.hide()
	var start_guide:=make_button("HOW TO PLAY",open_guide)
	start_guide.position=Vector2(570,50)
	menu.add_child(start_guide)
	var resume:=make_button("CONTINUE CHECKPOINT",request_checkpoint_load)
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


func update_hud() -> void:
	if not is_instance_valid(top_label):return
	update_dragon_hud()
	var strategic := phase==Phase.PREPARE or phase==Phase.WAVE
	var objective := ""
	match phase:
		Phase.MENU: objective="Chapter I — The Lost Princess"
		Phase.APPROACH: objective="Find the princess in the forest clearing."
		Phase.RESCUE: objective="Defeat the goblins  •  Remaining: "+str(live_enemies())
		Phase.ESCORT: objective="Follow Elara inside the castle." if escort_arrived else "Follow Princess Elara to the castle. She waits if you fall behind."
		Phase.PREPARE: objective=("Scouts sighted "+active_wave_faction+" forces — prepare your defense!") if wave_preview else "Manage your kingdom · Open STORY"
		Phase.WAVE: objective=("Practice • Goblins remaining %d/5" % live_enemies()) if practice_active else ("Defend the castle • %s %d/4 • Enemies %d" % [active_wave_faction.capitalize(),wave,live_enemies()])
		_:objective="Kingdom Siege"
	if story_defense_active:objective=("Chapter V · Defend the east · Orcs remaining %d/5" if active_wave_faction=="orc" else "Chapter III · Defend the west · Goblins remaining %d/5")%story_raiders_remaining()
	if strategic and not tutorial_done and phase==Phase.PREPARE: objective="II · Build the Kingdom — "+tutorial_objective() if chapter_two_active() else ("Scouts: western raiders approaching" if wave_preview else "II · Build the Kingdom — "+tutorial_objective())
	top_label.text="Castle Lv "+str(castle_level)+" • Essence "+str(slime_essence) if strategic and overview else "HP %d/%d" % [hero.hp,hero.max_hp]
	var amounts: Array[int]=[gold,wood,stone,food,population()]
	var caps: Array[int]=[storage,storage,storage,food_storage,housing_capacity()]
	var names: Array[String]=["Gold","Wood","Stone","Food","Population"]
	for i in range(5):
		resource_labels[i].get_parent().visible=strategic and not resources_collapsed
		resource_bars[i].visible=strategic and not resources_collapsed
		resource_labels[i].text="%s  %d / %d" % [names[i],amounts[i],caps[i]]
		resource_bars[i].max_value=caps[i]
		resource_bars[i].value=amounts[i]
	resource_panel.size=Vector2(45,45) if resources_collapsed else Vector2(250,300 if strategic else 45)
	top_label.visible=not resources_collapsed
	daylight_label.visible=strategic and not resources_collapsed
	storage_icon.visible=strategic and not resources_collapsed
	worker_icon_row.visible=strategic and not resources_collapsed
	timer_icon.visible=strategic and not resources_collapsed
	reputation_row.visible=true
	reputation_row.get_child(0).visible=strategic and not resources_collapsed
	reputation_label.visible=strategic and not resources_collapsed
	reputation_label.text="Reputation %d  •  Castle %d/%d" % [reputation,castle_hp,castle_max]
	population_label.text="Builders %d/%d free • Villagers %d • Troops %d" % [maxi(0,workers-build_jobs.size()),workers,civilians,active_troops()]
	if is_instance_valid(training_queue_label) and training_queue_label.is_inside_tree():
		training_queue_label.text=training_status()
		if is_instance_valid(training_space_bar):
			training_space_bar.max_value=maxi(1,camp_capacity())
			training_space_bar.value=camp_used()
		if is_instance_valid(selected_building):
			for role in training_buttons:
				if is_instance_valid(training_buttons[role]):
					training_buttons[role].disabled=training_unavailable(role,selected_building)
					var label_text:=training_button_text(role)
					if training_buttons[role].text!=label_text:training_buttons[role].text=label_text
	if is_instance_valid(active_job_label) and active_job_label.is_inside_tree() and is_instance_valid(selected_building):
		for j in build_jobs:
			if j.node==selected_building: active_job_label.text="%s · %ds left (%d%%)" % [str(j.kind).capitalize(),ceili(j.left),int(100.0*(1.0-j.left/j.total))]
	farm_label.visible=strategic and not resources_collapsed
	var birds:=farm_animals_of("hen_farm")
	var cocks:=birds.filter(func(a):return a.get_meta("animal_sex","hen")=="cock").size()
	farm_label.text="Farms: %d sheep · %d hens · %d cock · %d cows\nWheat %d · Milk %d · Wool %d · Eggs %d · Meat %d" % [sheep_nodes.size(),birds.size()-cocks,cocks,farm_animals_of("cow_farm").size(),farm_stock.wheat,farm_stock.milk,farm_stock.wool,farm_stock.eggs,farm_stock.meat]
	objective_label.visible=true
	if strategic and tutorial_done and phase==Phase.PREPARE and not wave_preview and is_instance_valid(campaign):objective=campaign.objective()+"  |  Open STORY"
	if is_instance_valid(task_dialogue) and task_dialogue.owns_task_ui() and not task_dialogue.tracking.is_empty():
		objective=task_dialogue.tracker_text()
	if dragon_test_countdown>=0.0:objective="VI · Prepare the village · %ds" % ceili(dragon_test_countdown)
	elif dragon_test_active:objective="VI · The Last Dragon · Defend the kingdom"
	if chapter_seven_reconstruction_active():
		var remaining:=chapter_seven_damaged_count()
		if remaining>0:
			objective="VII · Rebuild damaged buildings · %d remaining" % remaining
		elif not chapter_seven_military_ready():
			objective="VII · Army %d/%d · Promoted to Corporal+ %d/%d" % [active_troops(),chapter_seven_army_goal(),mini(chapter_seven_ranked_count(),chapter_seven_rank_goal()),chapter_seven_rank_goal()]
		elif not chapter_seven_resources_ready():
			objective="VII · "+chapter_seven_resource_progress()
		else:
			objective="VII · Kingdom restored · Open STORY"
	var displayed_objective:String=task_tracker_summary if not task_tracker_summary.is_empty() else objective
	if objective_label.text!=displayed_objective:objective_label.text=displayed_objective
	status_label.text=status if status_time>0 else ("%s  •  Lv %d  •  HP %d/%d  •  XP %d" % [selected.unit_name,selected.rank,selected.hp,selected.max_hp,selected.experience] if is_instance_valid(selected) and selected.alive else ("Queue: "+str(recruit_queue.size())+"  |  Troops: drag to deploy  •  Pan: WASD  •  Zoom: pinch / wheel" if strategic else "Explore the forest clearing."))
	letter_button.text="MAIL (1)" if letter_pending else "LETTERS"
	bottom.visible=strategic and overview and strategic_ready and (not wave_camera_locked or kingdom_cinematic_active)
	view_button.visible=strategic and strategic_ready and not chapter_transition_active and not wave_camera_locked and not dialogue.visible and not (tutorial_done and is_instance_valid(campaign) and (campaign.next_chapter==1 or (campaign.next_chapter==3 and not campaign.orc_defense_done)))
	view_button.text=("Call Commander (Tab)" if is_instance_valid(commander_house) and commander_home_state=="inside" else "RPG (Tab)") if overview else "Kingdom (Tab)"
	instructions.visible=not strategic or not overview
	instructions.text="WASD / arrows: move     Space: attack     Q: guard     E: dialogue     Tab: view" + ("     R: remove nearby soldier" if strategic and not overview else "")
	recall_button.disabled=not is_instance_valid(selected) or not selected.alive or selected.get_meta("assignment","camp") in ["camp","return","climb","descend","raid_return"]
	reinforce_button.disabled=not is_instance_valid(selected) or not selected.alive
	hud.get_child(0).get_node("RosterPanel").visible=false
	if not strategic:
		building_panel.hide()

	soldier_panel.visible=strategic and is_instance_valid(selected) and selected.alive and not dialogue.visible and not major_panel_open(soldier_panel)
	if soldier_panel.visible:
		soldier_stats.text="%s · %s %s\nHP %d/%d · Damage %d\nXP %d · Morale %d%% · Service %d days\nDefeats %d · Waves survived %d\nCamp space %d · Post: %s" % [selected.unit_name,ROLE_NAMES[selected.get_meta("role","warrior")],RANK_TITLES[selected.rank-1],selected.hp,selected.max_hp,selected.damage,selected.experience,int(selected.morale),int(selected.get_meta("service_days",0)),selected.kills,selected.battles_survived,troop_space(selected.get_meta("role","warrior"),selected.rank),selected.get_meta("assignment","camp")]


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
	task_header(col,title,265)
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
		"Controls":"[b]Forest rescue[/b]\nWASD or arrows to move. Space attacks, Q guards. E or Continue reveals and advances dialogue. Follow Elara to the castle. On leaving the castle, the game switches to Kingdom view. Tab or the RPG / Kingdom button switches control after Chapter I.\n\n[b]Kingdom view[/b]\nUse WASD to pan. Pinch or use mouse wheel to zoom towards the mouse pointer. Use diagonal slopes to change elevation. Cliff walls are blocked both uphill and downhill, for all walking units. Click a building, soldier, tree, deposit or sheep. P pauses or resumes. F1 opens this guide. F5 saves a peaceful checkpoint (no pending jobs). Continue from the title menu.",
		"Tutorial":"Gather 10 units, construct a building, relocate it, train a soldier, select and deploy a trained soldier, open the map. Then automatically face a practice invasion of five goblins. Position a patrol and archers first. After the tutorial, battles follow the story.",
		"Resources":"Workers harvest and drop supplies, carry full loads to the castle doorway, stay inside one second and exit. Warehouses expand storage only. Click a tree, gold or stone deposit and assign a specific worker or nearest available worker. Tap a floating gold, wood, stone or food icon to collect every ready building of the same type. Click cows to collect milk, hens to collect eggs, and sheep to collect wool. Workers button opens individual orders and priorities. Trees regrow in 180s if the land remains clear. Gold and stone deposits disappear when mined; visible sizes yield different quantities. Trees yield different amounts by size and regrow. Food has separate storage; sheep produce wool, cows produce milk, and hens provide eggs. Sheep reproduce with food. Wool is tracked separately. Shepherds gather the flock, lead them to grass, graze for 60 seconds, and return to the farm for 30 seconds. A poultry keeper and cowherd tend the other two farms; they walk into the farm after their animals at night.",
		"Buildings":"Use Shop and click clear green ground. One worker per project; construction and upgrade timers begin immediately. Builders choose nearby reachable perimeter tiles. Hover progress text above a building. Attacks pause jobs. Relocate finished buildings, upgrade to castle level, demolish by assigning a builder to dismantle the building; half base cost is refunded after work finishes. Houses list assigned inhabitants. Residents explore the kingdom and return home to shelter. Starter buildings can be relocated; the castle and last essential buildings cannot be demolished. Buy Fire stands in Shop → Decorations. They animate after construction and illuminate the village at dusk and night. The four-minute day/night cycle pauses with the game.",
		"Troops":"Train with gold and food at a barracks or range. Requires an adult villager and free camp slots. Click a soldier to select, Shift-click to add soldiers, then click clear ground to assign a post. Use Return to recall selected troops. Rank consumes that many camp slots. Archers may deploy onto finished towers, with one slot per tower level.",
		"Combat":"Defend the village from goblins (west), orcs (east), elves (north) and the Volcanic Dragon (south). The southern Volcanic Dragon is a boss: archers and siege can hit it in flight; melee can attack during its grounded phase. Orange cones warn of the dragon’s fire breath. Fire patches burn for a few seconds. Spread your ranged guards; repair damaged buildings. Enemy bases and invasions are part of the scripted campaign; open STORY to undertake expeditions. Place heavy troops nearby, archers behind, guard farm and castle. Soldiers earn XP from victories and survival. Low-morale soldiers retreat. Use Army formations in the castle menu to place a front line and ranged support. Injured camp soldiers recover with food when a monastery is operating. Workers shelter during raids.",
		"Castle & map":"Upgrade the castle to unlock troop types and construction. Level 2 unlocks quarry, warehouse and more workers. Higher levels unlock cavalry, axe warriors and siege troops. Red Kingdom is the final campaign rival. Open STORY for the island expeditions; reach Castle Level 5 to attack its capital. Map reconnaissance remains available. Red is never a player upgrade.",
		"Missions":"Tasks opens optional objectives and claimed rewards. The tutorial rewards are automatic. Chapter I ends after leaving the castle. Chapter II is peaceful: reach Castle Level 4, construct every required building type, build the target army, and complete the royal exchange. Open STORY for the checklist. In RPG, R near a camp or patrol soldier opens the confirmed removal command. After Chapter II, follow the scripted expedition objectives in STORY. A one-time merchant trade helps if short of gold. Couriers deliver resource-for-troop offers to LETTERS. Accept or decline at your discretion."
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
	task_header(col,h,245)
	mission_text=RichTextLabel.new()
	mission_text.bbcode_enabled=true
	mission_text.custom_minimum_size=Vector2(760,70)
	mission_text.add_theme_font_size_override("normal_font_size",19)
	col.add_child(mission_text)
	var actions_scroll:=ScrollContainer.new()
	actions_scroll.custom_minimum_size=Vector2(760,240)
	actions_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	actions_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(actions_scroll)
	mission_actions=VBoxContainer.new()
	mission_actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions_scroll.add_child(mission_actions)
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
		["Safe passage","Princess: deploy three troops.",deployed_count>=3,40,80]
	]

func open_missions() -> void:
	award_missions()
	for child in mission_actions.get_children():
		mission_actions.remove_child(child)
		child.queue_free()
	if chapter_two_active():
		var target:=make_label(17,Color("f1c776"))
		target.text="CHAPTER II · BUILD THE KINGDOM\n"+tutorial_objective()
		target.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		mission_actions.add_child(target)
		var links:=HBoxContainer.new()
		mission_actions.add_child(links)
		links.add_child(make_button("Full Chapter II checklist",func():mission_overlay.hide();campaign.open_journal()))
		links.add_child(make_button("Royal exchange",func():mission_overlay.hide();open_letters()))
	for m in mission_data():
		var row:=HBoxContainer.new()
		mission_actions.add_child(row)
		var label:=make_label(15)
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label.text="%s • %s | +%dg +%dw" % [m[0],"Completed" if mission_claimed.has(m[0]) else ("Reward waiting for storage" if m[2] else m[1]),m[3],m[4]]
		row.add_child(label)
		var button:=make_button("Do it",guide_mission.bind(str(m[0])))
		button.disabled=mission_claimed.has(m[0])
		row.add_child(button)
	mission_text.text="[b]Peaceful building chapter[/b] · Chapter III unlocks after all required objectives." if chapter_two_active() else "[b]Story campaign[/b] — Open STORY for the next chapter.\n[b]Merchant[/b] — "+("Trade used" if merchant_used else "30 wood → 45 gold")
	mission_overlay.show()
	mission_overlay.move_to_front()

func guide_mission(title: String) -> void:
	mission_overlay.hide()
	match title:
		"Supply stores":
			open_workers()
			notice("Choose a worker, then select a resource to collect and deliver.")
		"New quarters":
			open_shop()
			notice("Choose a building in Shop, then click clear land. Finish two buildings.")
		"Royal growth":
			camera_goal=castle.global_position
			open_building(castle)
			notice("Click Upgrade on the castle and wait for completion.")
		"Ready the guard":
			for b in buildings:
				if b.get_meta("kind","")=="barracks":
					camera_goal=b.global_position
					open_building(b)
					break
			notice("Select Warrior in the barracks. Train three soldiers.")
		"Safe passage":

			notice("Select a soldier, then click clear ground. Move three soldiers.")

func award_missions() -> void:
	for m in mission_data():
		if m[2] and not mission_claimed.has(m[0]) and gold+int(m[3])<=storage and wood+int(m[4])<=storage:
			mission_claimed[m[0]]=true
			gold+=int(m[3])
			wood+=int(m[4])
			reputation+=5
			task_complete("TASK COMPLETED • %s • +%dg +%dw" % [m[0],m[3],m[4]])

func claim_missions() -> void:
	award_missions()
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

func enemy_base_heading(faction: String) -> Vector2:
	var target: Vector2 = ENEMY_APPROACH.get(faction, CASTLE_POS)
	if actual_islands.has(faction) and is_instance_valid(actual_islands[faction]):
		target = actual_islands[faction].global_position
	return (target-CASTLE_POS).normalized().rotated(deg_to_rad(float(enemy_base_direction_offsets.get(faction,0.0))))

func enemy_base_region_contains(faction: String, point: Vector2) -> bool:
	var offset := point-CASTLE_POS
	var distance := offset.length()
	if distance < enemy_base_min_distance or distance > enemy_base_max_distance: return false
	if BUILD_AREA.grow(enemy_base_kingdom_buffer).has_point(point): return false
	for b in buildings:
		if is_instance_valid(b) and b.global_position.distance_to(point)<enemy_base_kingdom_buffer+120.0: return false
	return offset.normalized().dot(enemy_base_heading(faction)) >= cos(deg_to_rad(enemy_base_sector_degrees))

func update_base_label(base: Dictionary) -> void:
	var value:="%s camp Lv%d • %d HP" % [base.faction.capitalize(),base.level,base.hp]
	if base.faction=="goblin": value="Goblin house • %d/%d • %d HP" % [base.guards.filter(func(e):return is_instance_valid(e) and e.alive).size(),GOBLIN_HOUSE_CAP,base.hp]
	if base.label.text!=value: base.label.text=value

func enemy_base_guard_ai(e: Actor) -> void:
	var base:=base_by_id(int(e.get_meta("enemy_base_id")))
	if base.is_empty() or base.get("captured",false) or not is_instance_valid(base.get("node")):
		e.drive(Vector2.ZERO)
		return
	defend_patrol_post(e,base.node.global_position,base.faction=="goblin")

func guard_target_point(e: Actor,target: Node2D) -> Vector2:
	# Ground melee units attack the tower at its feet, not its elevated archer.
	if not e.ranged and target is Actor and target.get_meta("assignment","")=="tower":
		var tower:=meta_node(target,"tower")
		if is_instance_valid(tower): return tower.global_position
	return target.global_position

func guard_target_allowed(e: Actor,target: Node2D,center: Vector2,radius: float) -> bool:
	if not is_instance_valid(target) or not target.visible: return false
	if target is Actor:
		if not target.alive or target.has_meta("arrival_group"): return false
	var at:=guard_target_point(e,target)
	# Both tests use fixed patrol centers, never the guard's moving position.
	return at.distance_to(e.home)<=radius and at.distance_to(center)<=maxf(245.0,radius+70.0)

func return_guard_to_post(e: Actor) -> bool:
	if not valid_ground(e.home):
		var cell:=nearest_cell(e.home)
		if cell!=INVALID_CELL: e.home=nav_world(cell)
	if e.global_position.distance_to(e.home)<=GUARD_HOME_STOP:
		e.drive(Vector2.ZERO)
		e.set_meta("guard_returning",false)
		return true
	navigate(e,e.home,GUARD_HOME_STOP)
	return false

func defend_patrol_post(e: Actor,center: Vector2,allow_workers: bool) -> void:
	var acquire:=maxf(GUARD_ALERT_RADIUS,e.reach+25.0)
	var leash:=acquire+GUARD_LEASH_MARGIN
	if e.get_meta("guard_returning",false):
		return_guard_to_post(e)
		return
	var target:=meta_node(e,"guard_target")
	if e.global_position.distance_to(e.home)>leash or (e.has_meta("guard_target") and not guard_target_allowed(e,target,center,leash)):
		# Disengage once, then finish the return before selecting a new target.
		if e.has_meta("guard_target"): e.remove_meta("guard_target")
		clear_walk(e)
		e.set_meta("guard_returning",true)
		return_guard_to_post(e)
		return
	if not is_instance_valid(target):
		var best:=INF
		for t in troops:
			if not is_instance_valid(t) or not guard_target_allowed(e,t,center,acquire): continue
			var d:=e.global_position.distance_squared_to(guard_target_point(e,t))
			if d<best:
				target=t;best=d
		if hero.visible and hero.alive and hero.activity and not overview and guard_target_allowed(e,hero,center,acquire):
			var d:=e.global_position.distance_squared_to(hero.global_position)
			if d<best:
				target=hero;best=d
		if allow_workers and not is_instance_valid(target):
			for w in worker_nodes:
				var pawn:Node2D=w.node
				if w.has("build_job") or not guard_target_allowed(e,pawn,center,minf(acquire,230.0)): continue
				var d:=e.global_position.distance_squared_to(pawn.global_position)
				if d<best: target=pawn;best=d
		if is_instance_valid(target):
			e.set_meta("guard_target",target)
			clear_walk(e)
	if not is_instance_valid(target):
		return_guard_to_post(e)
		return
	var aim:=guard_target_point(e,target)
	var tower:Node2D=null
	if not e.ranged and target is Actor and target.get_meta("assignment","")=="tower":
		tower=meta_node(target,"tower")
	var reach:=e.reach+(55.0 if is_instance_valid(tower) else 0.0)
	if e.global_position.distance_to(aim)<=reach:
		e.drive(Vector2.ZERO)
		if target is Actor:
			e.attack(tower if is_instance_valid(tower) else target)
		elif allow_workers:
			for w in worker_nodes.duplicate():
				if w.node!=target: continue
				clear_worker_order(w)
				worker_nodes.erase(w)
				workers=maxi(0,workers-1)
				target.queue_free()
				notice("A worker was lost in goblin territory.")
				break
	else:
		navigate(e,aim,reach*0.88)

func destroy_enemy_base(base: Dictionary, victor: Actor) -> void:
	if base.captured: return
	base.captured=true
	# Navigation is released below before the return paths are chosen.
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
	for raid_id in active_raids.keys():
		if int(active_raids[raid_id].base_id)==int(base.id): finish_base_raid(int(raid_id),"Victory")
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
	var attack_button:=make_button("Deploy formation / Attack",func(): open_attack_formations(base))
	attack_button.disabled=raid_for_base(int(base.id))>=0
	building_column.add_child(attack_button)
	if attack_button.disabled:
		var busy:=make_label(15)
		busy.text="A raid is already underway here."
		building_column.add_child(busy)
	if not raid_last_report.is_empty():
		building_column.add_child(make_button("Last raid report",func():show_raid_report(raid_last_report)))
	building_column.add_child(make_button("Cancel",func():building_panel.hide()))
	building_panel.show()

func update_messenger(delta:float)->void:
	if allied_arrival_pending:
		finish_allied_arrival()
		return
	if phase!=Phase.PREPARE or wave_preview or not strategic_ready or chapter_two_trade_done or not chapter_two_active():return
	if missing_warrior_stage==2:
		recruit_rescued_warrior()
		return
	if missing_warrior_stage==1:
		if not is_instance_valid(missing_warrior):spawn_missing_warrior()
		return
	if chapter_two_base_ready():
		spawn_missing_warrior()
		return
	if letter_pending:return
	if day_cycle.elapsed>=150.0:return
	if is_instance_valid(messenger):
		if walk_npc(messenger,castle_approach()+Vector2(45,12),145,delta):
			messenger.queue_free();messenger=null;letter_pending=true
			notice("A royal courier delivered the allied warrior offer. Open LETTERS to respond.")
		return
	letter_clock-=delta
	if letter_clock>0:return
	var spawn:=approach_spawn(CASTLE_POS+Vector2(-320,160),castle_approach())
	if spawn==Vector2.INF:letter_pending=true;return
	messenger=make_npc("VillagerMan",spawn,52)
	messenger.name="RoyalMessenger"
	var badge:=Sprite2D.new()
	badge.texture=ROYAL_LETTER;badge.scale=Vector2.ONE*0.7;badge.position=Vector2(0,-62)
	messenger.add_child(badge)
func chapter_two_exchange_warrior() -> Actor:
	for t in troops:
		if is_instance_valid(t) and t.alive and t.get_meta("role","")=="warrior" and t.get_meta("assignment","") in ["camp","patrol"] and not t.has_meta("raid_session") and not t.has_meta("raid_target"):return t
	return null

func retire_troop(t:Actor, show_burst:bool=false) -> void:
	if not is_instance_valid(t) or not t.alive or not troops.has(t):return
	if show_burst:
		for angle in [0.0,PI*0.5,PI,PI*1.5]:
			var burst:=IMPACT.new()
			burst.position=t.global_position-Vector2(0,22)
			burst.direction=Vector2.from_angle(angle)
			add_child(burst)
	command_group.erase(t)
	if selected==t:selected=null
	troops.erase(t)
	t.alive=false
	t.activity=false
	t.hide()
	t.queue_free()
	refresh_roster()

func allied_room(count:int)->bool:
	return camp_used()+count<=camp_capacity() and population()+active_troops()+recruit_queue.size()+count<=housing_capacity()

func allied_arrival_plan()->Array[Dictionary]:
	var plan:Array[Dictionary]=[]
	var camp:=current_camp_position()
	for i in range(5):
		var target_cell:=nearest_cell(camp+Vector2((i-2)*38,100+(i%2)*28))
		if target_cell==INVALID_CELL:return []
		var target:=nav_world(target_cell)
		var origin:=Vector2.INF
		for offset in [Vector2(0,-1150),Vector2(-220,-900),Vector2(300,-720),Vector2(0,-500)]:
			var trial:=approach_spawn(CASTLE_POS+offset+Vector2((i-2)*46,(i%2)*32),target)
			if trial!=Vector2.INF and trial.y<CASTLE_POS.y-150 and not route_between(trial,target).is_empty():
				origin=trial;break
		if origin==Vector2.INF:return []
		plan.append({"spawn":origin,"home":target})
	return plan

func complete_chapter_two_exchange()->bool:
	if phase!=Phase.PREPARE or chapter_two_trade_done or allied_arrival_pending or not letter_pending or missing_warrior_stage!=0:return false
	if gold<10:
		notice("Not enough gold. Five allied warriors cost 10 gold.");return false
	if not allied_room(5):
		notice("Not enough army or housing space for five allied warriors.");return false
	var plan:=allied_arrival_plan()
	if plan.size()!=5:
		notice("The northern road is blocked. Clear a path from the north to the camp.");return false
	gold-=10
	allied_arrived_count=0
	allied_arrival_pending=true
	letter_pending=false;letter_index=1
	spy_branch=false
	chapter_two_trade_clue="A broken crown, three seals, and a message: Trust the seal, not the banner."
	for i in range(5):
		var soldier:=recruit_actor("warrior",plan[i].spawn)
		soldier.set_meta("origin_kingdom","Red Kingdom")
		soldier.set_meta("assignment","allied_arrival")
		soldier.home=plan[i].home
		soldier.order=soldier.home
		soldier.patrol=false
		clear_walk(soldier)
		if i==0:chapter_two_trade_soldier=soldier.unit_name
	refresh_roster()
	village_story.report("exchange_departed","scout","The Red Kingdom warriors are approaching from the north. They will march to our barracks.",1,true)
	notice("Paid 10 gold. Five allied warriors are marching from the north.")
	return true

func update_allied_arrival(t:Actor)->void:
	if travel_troop_assignment(t,t.home):
		t.set_meta("assignment","camp")
		t.patrol=true
		t.order=t.home
		t.patrol_origin=patrol_point(t.home)
		t.set_meta("patrol_destination",t.patrol_origin)
		t.set_meta("patrol_wait",1.4)
		allied_arrived_count+=1
		refresh_roster()

func finish_allied_arrival()->void:
	if not allied_arrival_pending:return
	if troops.any(func(t):return is_instance_valid(t) and t.alive and t.get_meta("assignment","")=="allied_arrival"):return
	allied_arrival_pending=false
	chapter_two_trade_done=true
	reputation+=3
	village_story.report("exchange_complete","officer","Commander, %d allied warriors have reached our camp from the north. The exchange is complete."%allied_arrived_count,1,true)
	task_complete("Allied warriors arrived")
	notice("Allied recruitment complete: %d warriors reached camp."%allied_arrived_count)

func open_letters()->void:
	if not is_instance_valid(letter_panel):return
	letter_accept.text="Pay 10 gold · Recruit 5 warriors"
	letter_decline.text="Decline offer"
	if allied_arrival_pending:
		letter_text.text="ALLIED REINFORCEMENTS EN ROUTE\nPaid 10 gold. Warriors are marching from the northern road. Arrived: %d / 5."%allied_arrived_count
		letter_accept.hide();letter_decline.hide()
	elif chapter_two_trade_done:
		letter_text.text="ALLIED CORRESPONDENCE COMPLETE\n"+("The missing warrior has been helped." if missing_warrior_stage>=2 else "%d allied warriors have joined the kingdom. Paid: 10 gold."% (allied_arrived_count if allied_arrived_count>0 else 5))+"\n\nSealed note: "+chapter_two_trade_clue
		letter_accept.hide();letter_decline.hide()
	elif missing_warrior_stage==2:
		letter_text.text="RECOVERY REPORT\nThe rescued warrior is recovering. Make room for one warrior in your camp and housing."
		letter_accept.hide();letter_decline.hide()
	elif missing_warrior_stage==1:
		letter_text.text="SCOUT REPORT\nA warrior was found unconscious north of the kingdom. Select the warrior on the map or approach and press E."
		letter_accept.hide();letter_decline.hide()
	elif letter_pending:
		letter_text.text="Seal of Red Kingdom\n\nFor 10 gold coins, our allied kingdom offers five trained warriors. They come to your camp. You keep all of your existing soldiers.\n\nDeclined offers: %d"%allied_declines
		letter_accept.show();letter_decline.show()
	else:
		letter_text.text="No unread correspondence. The allied kingdom may contact us again after one minute."
		letter_accept.hide();letter_decline.hide()
	letter_panel.show();letter_panel.move_to_front()

func accept_letter()->void:
	if complete_chapter_two_exchange():open_letters()

func close_letter_offer()->void:
	if not letter_pending or chapter_two_trade_done:return
	letter_pending=false
	allied_declines+=1
	letter_clock=ALLIED_RETRY_SECONDS
	letter_panel.hide()
	notice("The allied offer was declined. Another courier may visit in one minute.")

func spawn_missing_warrior()->void:
	if chapter_two_trade_done or is_instance_valid(missing_warrior) or missing_warrior_stage>=2:return
	var first_discovery:=missing_warrior_stage==0
	var spot:=missing_warrior_position
	if missing_warrior_stage!=1 or spot==Vector2.ZERO:
		spot=Vector2.INF
		for offset in [Vector2(0,-1150),Vector2(-220,-900),Vector2(300,-720),Vector2(0,-500)]:
			var trial:=approach_spawn(CASTLE_POS+offset,castle_approach())
			if trial!=Vector2.INF and trial.y<CASTLE_POS.y-150:
				spot=trial;break
	if spot==Vector2.INF:return
	missing_warrior_position=spot;missing_warrior_stage=1
	letter_pending=false
	if is_instance_valid(messenger):messenger.queue_free();messenger=null
	missing_warrior=spawn_actor(WARRIOR,spot)
	missing_warrior.activity=false;missing_warrior.collision_layer=0;missing_warrior.collision_mask=0
	missing_warrior.unit_name="Unknown warrior"
	missing_warrior.sprite.rotation=PI/2.0
	missing_warrior.sprite.play("idle");missing_warrior.sprite.pause()
	var mark:=make_label(16,Color("fff0b4"));mark.text="!  Unknown warrior";mark.position=Vector2(-52,-58)
	missing_warrior.add_child(mark)
	if first_discovery:
		village_story.report("missing_ally","scout","Commander, we found an unconscious warrior north of our kingdom. His banner is missing. Please investigate.",2,true)
		notice("Scout report: unknown warrior to the north. Select him or approach and press E.")
		if not dialogue.visible and not major_panel_open():
			show_dialogue([["Scout","Commander, an unknown warrior has been found unconscious north of the kingdom. We could not identify his banner.","scout",2],["Commander","Show me where he is. We must help him.","player",1]])

func rescue_missing_warrior()->void:
	if missing_warrior_stage!=1 or not is_instance_valid(missing_warrior):return
	missing_warrior.queue_free();missing_warrior=null
	missing_warrior_stage=2
	spy_branch=true;spy_revealed=false
	letter_pending=false;letter_index=1
	chapter_two_trade_clue="A folded dispatch with three seals and the words: Trust the seal, not the banner."
	show_dialogue([["Scout","Commander, he is alive. There is no visible banner or name on his equipment.","scout",2],["Commander","Bring him safely to the village. Let him recover.","player",1],["Unknown warrior","Thank you, Commander. I lost my company on the northern road. I have a folded dispatch and would like to serve your kingdom.","man",1]])

func recruit_rescued_warrior()->void:
	if missing_warrior_stage!=2 or dialogue.visible or not allied_room(1):return
	var soldier:=recruit_actor("warrior",current_camp_position()+Vector2(20,100),true)
	soldier.set_meta("origin_kingdom","Unknown")
	chapter_two_trade_soldier=soldier.unit_name
	missing_warrior_stage=3
	chapter_two_trade_done=true
	task_complete("Unknown warrior rescued")
	village_story.report("rescued_ally_joined","officer","The rescued warrior has recovered and joined our army.",1,true)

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


func trade_merchant() -> void:
	if merchant_used or not tutorial_done or phase!=Phase.PREPARE or wood<30 or gold+45>storage: return
	wood-=30
	gold+=45
	merchant_used=true
	open_missions()

func save_checkpoint(path:String=SAVE_FILE, quiet:bool=false) -> bool:
	if is_instance_valid(campaign) and (campaign.in_battle or campaign.travelling):
		notice("Finish the expedition before saving.");return false
	if not active_raids.is_empty() or troops.any(func(t):return is_instance_valid(t) and t.alive and t.get_meta("assignment","")=="raid_return"):
		notice("Wait for the army to return before saving.")
		return false
	if phase!=Phase.PREPARE or not strategic_ready or wave_preview or attack_hold>0.0 or not build_jobs.is_empty() or not recruit_queue.is_empty() or (outpost_started and not outpost_captured):
		notice("Save only in peace with no building, training or active western outpost battle.")
		return false
	var buildings_data: Array=[]
	for b in buildings:
		if b.get_meta("built",true):
			buildings_data.append({"kind":b.get_meta("kind"),"position":b.position,"level":b.get_meta("level",1),"original":str(b.name) if b.get_parent()==map_layout.get_node("Buildings") else "","dragon_hp":building_dragon_hp(b),"passive_stock":b.get_meta("passive_stock",0),"commander_home":b.get_meta("commander_home",false)})
	var troop_data: Array=[]
	for t in troops:
		if not is_instance_valid(t) or not t.alive: continue
		troop_data.append({"role":t.get_meta("role","warrior"),"name":t.unit_name,"rank":t.rank,"xp":t.experience,"hp":t.hp,"max_hp":t.max_hp,"damage":t.damage,"morale":t.morale,"kills":t.kills,"battles":t.battles_survived,"service_days":t.get_meta("service_days",0),"service_seconds":t.get_meta("service_seconds",0),"position":t.global_position,"home":t.home,"order":t.order,"origin_kingdom":t.get_meta("origin_kingdom",""),"station_kind":t.get_meta("station_kind",""),"assignment":t.get_meta("assignment","camp")})
	var resource_data: Array=[]
	for r in resources:
		resource_data.append({"ready":r.ready,"regrow":r.regrow,"remaining":r.get("remaining",1)})
	var drop_data: Array=[]
	for d in drops: drop_data.append({"kind":d.kind,"position":d.position,"amount":d.amount})
	for w in worker_nodes:
		if int(w.get("carry",0))>0: drop_data.append({"kind":w.carry_kind,"position":castle_approach() if w.has("delivery_state") else w.node.position,"amount":w.carry})
	var state: Dictionary={"format":1,"gold":gold,"wood":wood,"stone":stone,"food":food,"castle_level":castle_level,"castle_hp":castle_hp,"castle_max":castle_max,"reputation":reputation,"workers":workers,"civilians":civilians,"sheep_count":sheep_nodes.size(),"wave":wave,"countdown":countdown,"tutorial_step":tutorial_step,"tutorial_done":tutorial_done,"gathered":gathered,"placed":placed_count,"relocated":relocated_count,"trained":trained_count,"deployed":deployed_count,"map_seen":map_seen,"farm_stock":farm_stock,"missions":mission_claimed,"outpost_captured":outpost_captured,"merchant_used":merchant_used,"letter_index":letter_index,"letter_pending":letter_pending,"letter_clock":letter_clock,"buildings":buildings_data,"troops":troop_data,"resources":resource_data,"drops":drop_data}
	state["village_story"]=village_story.serialize()
	state["slime_essence"]=slime_essence
	state["spell_stock"]=spell_stock.duplicate()
	state["chapter_one_complete"]=chapter_one_complete or tutorial_done
	chapter_progress.persist()
	state["story_progress_completed"]=chapter_progress.highest_completed
	state["allied_declines"]=allied_declines
	state["spy_branch"]=spy_branch
	state["spy_revealed"]=spy_revealed
	state["task_dialogue"]=task_dialogue.serialize()
	state["missing_warrior_stage"]=missing_warrior_stage
	state["missing_warrior_position"]=missing_warrior_position
	state["chapter_two_trade_done"]=chapter_two_trade_done
	state["allied_arrival_pending"]=allied_arrival_pending
	state["allied_arrived_count"]=allied_arrived_count
	state["tutorial_intro_seen"]=tutorial_intro_seen
	state["farm_keepers_version"]=1
	state["chapter_two_trade_clue"]=chapter_two_trade_clue
	state["chapter_two_trade_soldier"]=chapter_two_trade_soldier
	state["next_soldier_name"]=name_count
	state["commander_home_state"]=commander_home_state
	state["chapter_two_thanks_pending"]=chapter_two_thanks_pending
	state["chapter_seven_army_target"]=chapter_seven_army_target
	state["hero_position"]=hero.global_position
	state["hero_hp"]=hero.hp
	state["hero_visible"]=hero.visible
	state["world_time"]=day_cycle.elapsed
	state["saved_rallies"]=saved_rallies
	# Discard legacy procedurally spawned camps and queued retaliations.
	state["base_records"]=[]
	state["goblin_seed_clock"]=0.0
	state["retaliation_pending"]=0
	if is_instance_valid(campaign):state["campaign"]=campaign.serialize()
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f==null:
		notice("Could not save checkpoint.")
		return false
	f.store_var(state)
	f.close()
	if path==SAVE_FILE:
		var chapter_file:=FileAccess.open(chapter_save_path(current_chapter_number()),FileAccess.WRITE)
		if chapter_file!=null:
			chapter_file.store_var(state)
			chapter_file.close()
	if not quiet:notice("Peaceful checkpoint saved.")
	if mission_overlay.visible and not quiet:
		mission_text.text+="\n[b]Checkpoint saved.[/b]"
	return true

func load_checkpoint(path:String=SAVE_FILE) -> void:
	if phase!=Phase.MENU: return
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null: return
	var data: Variant=f.get_var(false)
	f.close()
	if not data is Dictionary or data.get("format",0)!=1: return
	if is_instance_valid(chapter_selector):chapter_selector.close()
	if data.has("story_progress_completed"):chapter_progress.merge_completed(int(data.story_progress_completed))
	saved_rallies=data.get("saved_rallies",{}).duplicate(true)
	slime_essence=int(data.get("slime_essence",0))
	spell_stock=data.get("spell_stock",spell_stock).duplicate()
	village_story.restore(data.get("village_story",{}))
	day_cycle.set_elapsed(float(data.get("world_time",0.0)))
	daylight_label.text=day_cycle.clock_text()
	var originals: Dictionary={}
	for b in buildings: originals[str(b.name)]=b
	var kept: Array[Node2D]=[]
	var seen_farms:Dictionary={}
	var declared_farms:Dictionary={}
	for d in data.buildings:
		if str(d.kind) in FARM_KINDS: declared_farms[str(d.kind)]=true
	for d in data.buildings:
		var kind:String=d.kind
		if not SHOP.has(kind): continue # Ignore removed building types in older checkpoints.
		if kind in FARM_KINDS and seen_farms.has(kind):
			kind="food_storage"
			for alternative in FARM_KINDS:
				if not seen_farms.has(alternative) and not declared_farms.has(alternative):
					kind=alternative
					break
		if kind in FARM_KINDS: seen_farms[kind]=true
		var b: Node2D=originals.get(d.original)
		if b==null: b=register_building(kind,d.position)
		else:
			var offset:Vector2=d.position-b.position
			if b.has_meta("collision"): b.get_meta("collision").position+=offset
			b.position=d.position
			b.set_meta("kind",kind)
		b.set_meta("level",d.level)
		b.set_meta("passive_stock",int(d.get("passive_stock",0)))
		if bool(d.get("commander_home",false)):configure_commander_house(b)
		recolor_building(b,d.level)
		if d.kind=="tower":
			var base_scale: Vector2=b.get_meta("tower_base_scale",b.scale)
			b.scale=base_scale*(1.0+0.12*float(d.level-1))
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
	civilians=int(data.civilians)
	if int(data.get("farm_keepers_version",0))==0:civilians=maxi(civilians,5)
	for i in range(civilians):
		add_villager("VillagerChild" if i==0 else ("VillagerMan" if i%2==0 else "VillagerWoman"),NPC_HOUSE+Vector2(i*15,95),35 if i==0 else 48)
	for sheep in sheep_nodes: sheep.queue_free()
	sheep_nodes.clear()
	for i in range(data.sheep_count):
		sheep_nodes.append(place_scene(SHEEP,current_farm_position()+Vector2(70+(i%4)*35,100+(i/4)*35),0.75))
	for i in range(mini(resources.size(),data.resources.size())):
		var r:Dictionary=resources[i]
		var saved:Dictionary=data.resources[i]
		r.ready=saved.ready;r.regrow=saved.regrow;r.remaining=1 if r.ready else 0
		if is_instance_valid(r.node): r.node.visible=r.ready
		if r.has("collision"): r.collision.process_mode=Node.PROCESS_MODE_INHERIT if r.ready else Node.PROCESS_MODE_DISABLED
	for d in data.drops: make_resource_drop(d.kind,d.position-Vector2(24,16),d.amount)
	for e in enemies:
		if is_instance_valid(e):e.queue_free()
	enemies.clear()
	for base in enemy_bases:
		if is_instance_valid(base.node):
			update_building_navigation(base.node,false)
			base.node.hide()
			base.node.queue_free()
	enemy_bases.clear()
	if is_instance_valid(outpost):
		outpost.hide()
		outpost.queue_free()
	outpost=null;outpost_started=false;outpost_guards.clear()
	hero.hide();hero.activity=false;hero.collision_layer=0;hero.collision_mask=0
	hero.global_position=data.get("hero_position",castle_approach())
	hero.hp=clampi(int(data.get("hero_hp",hero.max_hp)),1,hero.max_hp)
	if data.get("hero_visible",false):hero.show()
	princess.hide();king.hide()
	chapter_one_complete=bool(data.get("chapter_one_complete",true))
	chapter_two_trade_done=bool(data.get("chapter_two_trade_done",false))
	allied_arrival_pending=bool(data.get("allied_arrival_pending",false))
	allied_arrived_count=int(data.get("allied_arrived_count",0))
	chapter_two_trade_clue=str(data.get("chapter_two_trade_clue",""))
	chapter_two_trade_soldier=str(data.get("chapter_two_trade_soldier",""))
	chapter_two_thanks_pending=bool(data.get("chapter_two_thanks_pending",false))
	phase=Phase.PREPARE
	overview=true;strategic_ready=true
	camera_goal=VILLAGE_VIEW;camera.position=camera_goal;camera.zoom=Vector2.ONE*strategic_zoom
	rebuild_navigation()
	if is_instance_valid(commander_house):
		var saved_home:String=str(data.get("commander_home_state","returning"))
		if saved_home=="inside":
			hero.global_position=door_threshold(commander_house)
			hero.hide()
			commander_home_state="inside"
		else:
			if not valid_ground(hero.global_position):hero.global_position=home_door(commander_house)
			hero.show()
			commander_home_state="returning"
			clear_walk(hero)
	elif chapter_one_complete and bool(data.get("hero_visible",false)) and ensure_commander_house():
		commander_home_state="returning"
	ensure_three_farms()
	add_farm_sources()
	# Restore the farm regrowth records in their original saved order too.
	for i in range(mini(resources.size(),data.resources.size())):
		if resources[i].get("farm",false):
			resources[i].ready=data.resources[i].ready
			resources[i].regrow=data.resources[i].regrow
	balance_homes()
	for entry in villagers+worker_nodes:
		if not valid_ground(entry.node.global_position): entry.node.global_position=entry.home
	for sheep in sheep_nodes: configure_sheep(sheep)
	shepherd=null
	farm_keepers.clear()
	herd_sheltering=false
	herd_day_rest=false
	herd_rest_clock=-1.0
	herd_state="farm"
	spawn_farm_animals()
	ensure_shepherd()
	ensure_farm_keepers()
	# Old saves may contain random camps and raids. Do not recreate them.
	goblin_seed_clock=0.0
	retaliation_pending=0
	for d in data.troops:
		var t:=recruit_actor(d.role,current_camp_position()+Vector2(rng.randf_range(-45,45),90))
		t.unit_name=d.name;t.rank=clampi(int(d.rank),1,RANK_LABELS.size());t.experience=d.xp;t.hp=d.hp;t.max_hp=d.max_hp;t.damage=d.damage;t.morale=d.morale;t.kills=d.kills;t.battles_survived=d.battles
		t.set_meta("service_days",int(d.get("service_days",0)))
		t.set_meta("service_seconds",float(d.get("service_seconds",0)))
		if t.rank>1:apply_rank_visual(t)
		if d.has("position") and valid_ground(d.position):t.global_position=d.position
		if d.has("home") and valid_ground(d.home):
			t.home=d.home;t.order=t.home;t.patrol_origin=t.home
		t.set_meta("station_kind",d.get("station_kind",""))
		if not str(d.get("origin_kingdom","")).is_empty():t.set_meta("origin_kingdom",d.origin_kingdom)
		if d.assignment=="allied_arrival":
			t.home=d.get("home",t.home);t.order=t.home;t.patrol=false
			t.set_meta("assignment","allied_arrival");clear_walk(t)
		elif d.assignment=="return":
			t.set_meta("assignment","return");t.order=t.home;clear_walk(t)
		elif d.assignment in ["deploy","patrol","tower"]:
			var target:Vector2=d.order
			if d.assignment=="tower":
				for tower in tower_nodes:
					if tower.position.distance_to(target)<100: target=tower_platform(tower);break
			assign_troop(t,target)
	redistribute_training_posts()
	# Preserve unique numbered names after departed/dismissed troops and reloads.
	name_count=maxi(name_count,int(data.get("next_soldier_name",0)))
	for t in troops:
		if is_instance_valid(t):
			var suffix:String=t.unit_name.get_slice(" ",t.unit_name.get_slice_count(" ")-1)
			if suffix.is_valid_int():name_count=maxi(name_count,int(suffix))
	tutorial_intro_seen=bool(data.get("tutorial_intro_seen",true))
	tutorial_step=data.tutorial_step;tutorial_done=data.tutorial_done;gathered=data.gathered
	placed_count=data.placed;relocated_count=data.relocated;trained_count=data.trained;deployed_count=data.deployed;map_seen=data.map_seen
	farm_stock=data.farm_stock
	farm_stock["eggs"]=int(farm_stock.get("eggs",0))
	mission_claimed=data.missions
	if is_instance_valid(campaign):
		campaign.restore(data.get("campaign",{}))
		chapter_seven_army_target=int(data.get("chapter_seven_army_target",maxi(8,active_troops()) if campaign.next_chapter==5 else 0))
		if chapter_three_shelter_active():chapter_three_shelter_population()
	outpost_captured=data.get("outpost_captured",false);merchant_used=data.get("merchant_used",false)
	letter_index=int(data.get("letter_index",0))
	letter_pending=bool(data.get("letter_pending",false))
	letter_clock=float(data.get("letter_clock",28.0))
	allied_declines=int(data.get("allied_declines",0))
	missing_warrior_stage=int(data.get("missing_warrior_stage",0))
	spy_branch=bool(data.get("spy_branch",missing_warrior_stage>=2))
	if missing_warrior_stage==2:chapter_two_trade_done=false
	spy_revealed=bool(data.get("spy_revealed",false))
	task_dialogue.restore(data.get("task_dialogue",{}))
	missing_warrior_position=data.get("missing_warrior_position",Vector2.ZERO)
	if missing_warrior_stage==1:spawn_missing_warrior()
	if not chapter_two_trade_done and not allied_arrival_pending and allied_declines==0 and chapter_two_active() and missing_warrior_stage==0:letter_pending=true
	menu.hide()
	if FileAccess.file_exists(chapter_save_path(current_chapter_number())):chapter_entry=current_chapter_number()
	refresh_roster()
	notice("Checkpoint loaded. Workers and guards resume from camp.")
	refresh_farm_food_icons()
	if path==SAVE_FILE and chapter_two_active() and not tutorial_intro_seen and not village_story.seen.has("village_welcome"):
		start_village_welcome.call_deferred()
	if audio_enabled and not music_player.playing: music_player.play()

func rank_portrait(role: String, rank: int) -> Texture2D:
	var key:=role+str(rank)
	if troop_portraits.has(key): return troop_portraits[key]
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
	troop_portraits[key]=result
	return result


func finish(victory: bool, reason: String) -> void:
	if not victory:
		schedule_chapter_retry(reason);return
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
	label.text="Worker assignments %d/%d" % [workers,worker_limit()]
	building_column.add_child(make_button("Buy worker (100g / 50w)",hire_worker))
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
	for kind in ["auto","wood","gold","stone","wheat","milk","wool","meat","eggs"]: pref.add_item(kind.capitalize())
	pref.select(maxi(0,["auto","wood","gold","stone","wheat","milk","wool","meat","eggs"].find(w.get("preference","auto"))))
	pref.item_selected.connect(func(i):
		w.preference=["auto","wood","gold","stone","wheat","milk","wool","meat","eggs"][i]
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
	var start:Vector2=w.home if w.get("door_inside",false) or w.get("door_leg",false) else w.node.global_position
	if route_between(start,drop.position).is_empty():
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

func fly_resource_icon(kind: String, amount: int, origin: Vector2 = Vector2.INF) -> void:
	if not overview or not is_instance_valid(hud) or kingdom_cinematic_active: return
	var point:=get_global_transform_with_canvas()*(castle_door() if origin==Vector2.INF else origin)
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
		shop_items[kind].visible=category=="All" or (category=="Homes" and kind=="house") or (category=="Economy" and kind in ["farm","hen_farm","cow_farm","warehouse","lumber","quarry","gold_mine","food_storage"]) or (category=="Military" and kind in ["tower","barracks","archery","monastery"]) or (category=="Decorations" and kind=="fire_stand")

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
	if not active and is_instance_valid(selected) and selected.alive and not map_overlay.visible and not guide_overlay.visible:
		selection_range.visible=true
		selection_range.global_position=selected.global_position
		selection_range.scale=Vector2.ONE*selected.reach/65.0
		return
	selection_range.visible=active
	if active:
		selection_range.global_position=selected_building.global_position
		var radius:=190.0
		for troop in troops:
			if is_instance_valid(troop) and assigned_to_tower(troop,selected_building): radius=troop.reach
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
		if n.get_meta("kind","")=="tower": resume_tower_guards(n)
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
			var guard_scene:PackedScene=GOBLIN_ARCHER if faction=="goblin" and i%3==2 else scene
			var guard:Actor=guard_scene.instantiate()
			var home:Vector2=points[mini(i*maxi(1,points.size()/count),points.size()-1)]
			var goal:=home
			for offset in [Vector2(64,0),Vector2(-64,0),Vector2(0,64),Vector2(0,-64)]:
				if points.has(home+offset): goal=home+offset;break
			guard.position=home
			guard.activity=false;guard.collision_layer=0;guard.collision_mask=0
			island.add_child(guard)
			align_actor_feet(guard,guard_scene)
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

func dragon_in_cone(point: Vector2,origin:Vector2,aim:Vector2,length:float,half_angle:float,extra:float=0.0) -> bool:
	var offset:=point-origin
	var forward:=offset.dot(aim)
	return forward>=-extra and forward<=length+extra and absf(offset.cross(aim))<=maxf(0.0,forward)*tan(half_angle)+extra

func dragon_cone_hit(origin:Vector2,aim:Vector2,length:float,half_angle:float,troop_damage:int,structure_damage:int,source:Node2D) -> void:
	if phase!=Phase.WAVE or not is_instance_valid(source) or not source.alive: return
	for t in troops.duplicate():
		if is_instance_valid(t) and t.alive and dragon_in_cone(dragon_troop_point(t),origin,aim,length,half_angle,8):
			dragon_damage_troop(t,troop_damage,origin,0.0)
	if dragon_in_cone(castle.global_position+Vector2(0,28),origin,aim,length,half_angle): dragon_damage_structure(castle,structure_damage)
	for b in buildings.duplicate():
		if is_instance_valid(b) and b!=castle and dragon_in_cone(b.global_position,origin,aim,length,half_angle):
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
	if amount<=0: return
	if n==castle:
		castle_hp=maxi(0,castle_hp-amount)
		if castle_hp==0: recover_defeat()
		return
	var previous:=building_dragon_hp(n)
	if previous<=0: return
	var next_hp:int=maxi(0,previous-amount)
	n.set_meta("dragon_hp",next_hp)
	if dragon_test_active and n.get_node_or_null("DragonDamageFire")==null:
		var flame:=Sprite2D.new()
		flame.name="DragonDamageFire"
		flame.texture=preload("res://assets/spritesheets/effects/Fire_02.png")
		flame.hframes=10
		flame.position=Vector2(0,-45)
		flame.z_index=12
		n.add_child(flame)
		var anim:=flame.create_tween().set_loops()
		anim.tween_method(func(v:float):flame.frame=mini(9,int(v)),0.0,9.99,0.8)
	if building_dragon_hp(n)<=0 and n.get_meta("kind","")=="tower" and not dragon_test_active:
		for guard in troops:
			if is_instance_valid(guard) and guard.alive and assigned_to_tower(guard,n):
				descend_tower(guard)
		buildings.erase(n)
		tower_nodes.erase(n)
		obstacles.erase(n.position)
		if n.has_meta("collision"):
			var body:Node2D=n.get_meta("collision")
			body.process_mode=Node.PROCESS_MODE_DISABLED
			body.queue_free()
		update_building_navigation(n,false)
		emit_demolition_dust(n.global_position)
		n.hide()
		n.queue_free()
		recount_buildings()
		return
	if building_dragon_hp(n)<=0:
		n.set_meta("dragon_disabled",true)
		notice(str(n.get_meta("kind","building")).capitalize()+" scorched — select it to repair.")

	update_dragon_building_tint(n)

func update_dragon_building_tint(n:Node2D) -> void:
	var damaged:bool=building_dragon_hp(n)<building_dragon_max(n)
	var sign_label:=n.get_node_or_null("DragonRepairSign") as Label
	if damaged and sign_label==null:
		sign_label=Label.new()
		sign_label.name="DragonRepairSign"
		sign_label.position=Vector2(-62,-100)
		sign_label.z_index=18
		sign_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sign_label.add_theme_color_override("font_color",Color("ffd080"))
		sign_label.add_theme_color_override("font_outline_color",Color.BLACK)
		sign_label.add_theme_constant_override("outline_size",5)
		n.add_child(sign_label)
	if is_instance_valid(sign_label):
		sign_label.visible=damaged
		sign_label.text="REBUILD" if building_dragon_hp(n)<=0 else "REPAIR %d%%" % roundi(100.0*building_dragon_hp(n)/building_dragon_max(n))
	if n.get_meta("kind","")=="tower":
		var bar:=n.get_node_or_null("TowerHP") as ProgressBar
		if bar==null:
			bar=ProgressBar.new()
			bar.name="TowerHP"
			bar.show_percentage=false
			bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
			bar.z_index=15
			var background:=StyleBoxFlat.new()
			background.bg_color=Color("302b35")
			background.border_color=Color("191b22")
			background.set_border_width_all(1)
			var fill:=StyleBoxFlat.new()
			fill.bg_color=Color("8bc66f")
			bar.add_theme_stylebox_override("background",background)
			bar.add_theme_stylebox_override("fill",fill)
			n.add_child(bar)
		bar.position=Vector2(-35,-216-24*floori(float(maxi(0,tower_capacity(n)-1))/3.0))
		bar.size=Vector2(70,7)
		bar.max_value=building_dragon_max(n)
		bar.value=building_dragon_hp(n)
		bar.visible=building_dragon_hp(n)<building_dragon_max(n)
	var visual:Sprite2D=n.get_node_or_null("Sprite2D")
	if visual==null: return
	var ratio:=float(building_dragon_hp(n))/float(building_dragon_max(n))
	visual.self_modulate=Color(1,lerpf(0.45,1.0,ratio),lerpf(0.34,1.0,ratio)).darkened(0.29*(1.0-ratio))

func chapter_seven_reconstruction_active()->bool:
	return tutorial_done and is_instance_valid(campaign) and campaign.next_chapter==5 and not chapter_transition_active

func chapter_seven_army_goal()->int:
	return chapter_seven_army_target if chapter_seven_army_target>0 else 8

func chapter_seven_rank_goal()->int:
	return mini(5,chapter_seven_army_goal())

func chapter_seven_ranked_count()->int:
	var count:=0
	for t in troops:
		if is_instance_valid(t) and t.alive and t.rank>=2:
			count+=1
	return count

func chapter_seven_military_ready()->bool:
	return active_troops()>=chapter_seven_army_goal() and chapter_seven_ranked_count()>=chapter_seven_rank_goal() and recruit_queue.is_empty()

const CHAPTER_SEVEN_RESOURCE_GOALS:= {"gold":150,"wood":150,"stone":125,"food":125}

func chapter_seven_resources_ready()->bool:
	return gold>=CHAPTER_SEVEN_RESOURCE_GOALS.gold and wood>=CHAPTER_SEVEN_RESOURCE_GOALS.wood and stone>=CHAPTER_SEVEN_RESOURCE_GOALS.stone and food>=CHAPTER_SEVEN_RESOURCE_GOALS.food

func chapter_seven_resource_progress()->String:
	return "Gold %d/%d · Wood %d/%d · Stone %d/%d · Food %d/%d" % [gold,CHAPTER_SEVEN_RESOURCE_GOALS.gold,wood,CHAPTER_SEVEN_RESOURCE_GOALS.wood,stone,CHAPTER_SEVEN_RESOURCE_GOALS.stone,food,CHAPTER_SEVEN_RESOURCE_GOALS.food]

func chapter_seven_damaged_count()->int:
	var remaining:=0
	for b in buildings:
		if is_instance_valid(b) and not b.is_queued_for_deletion() and b!=castle and b.get_meta("built",true) and building_dragon_hp(b)<building_dragon_max(b):
			remaining+=1
	return remaining

func repair_dragon_building(n:Node2D) -> void:
	if not is_instance_valid(n) or building_dragon_hp(n)>=building_dragon_max(n) or wood<20:
		notice("Repair needs 20 wood and a damaged building.");return
	wood-=20
	var rebuilding:=chapter_seven_reconstruction_active()
	n.set_meta("dragon_hp",building_dragon_max(n) if rebuilding else mini(building_dragon_max(n),building_dragon_hp(n)+85))
	n.set_meta("dragon_disabled",false)
	update_dragon_building_tint(n)
	var fire:=n.get_node_or_null("DragonDamageFire")
	if is_instance_valid(fire):fire.queue_free()
	if rebuilding:
		recount_buildings()
		balance_homes()
		if chapter_seven_damaged_count()==0:task_complete("Chapter VII: Building reconstruction complete")
		else:notice("Building restored. %d remaining." % chapter_seven_damaged_count())
	else:notice("Building repaired.")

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
	if dragon_test_countdown>=0.0:
		boss_panel.show()
		boss_name.text="DRAGON ARRIVES IN %02d s" % ceili(dragon_test_countdown)
		boss_health.max_value=DRAGON_PREPARATION_SECONDS
		boss_health.value=dragon_test_countdown
		boss_state.text="Prepare your defenses"
		return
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


func update_kingdom_flyover(delta: float) -> void:
	if dragon_opening_active or dragon_test_active or dragon_test_countdown>=0.0 or (is_instance_valid(campaign) and campaign.next_chapter>=4):
		for flight in southern_flights.values():
			if is_instance_valid(flight):flight.queue_free()
		southern_flights.clear()
		return
	if chapter_two_active():return
	if not strategic_ready or not actual_islands.has("dragon"): return
	southern_clock+=delta
	var home: Vector2=actual_islands["dragon"].global_position
	var colors: Array[Color]=[Color(1.0,0.45,0.40),Color(1.0,0.93,0.35),Color(0.45,0.75,1.0)]
	for i in range(3):
		var period: float=[240.0,360.0,480.0][i]
		var duration: float=[30.0,37.5,45.0][i]
		var elapsed: float=fposmod(southern_clock+period-20.0-float(i)*35.0,period)
		if elapsed>=duration:
			if southern_flights.has(i):
				var old: Actor=southern_flights[i]
				if is_instance_valid(old): old.queue_free()
				southern_flights.erase(i)
			patrol_centers.erase(i)
			continue
		if not southern_flights.has(i):
			var dragon: Actor=DRAGON.instantiate() as Actor
			dragon.activity=false
			add_child(dragon)
			dragon.collision_layer=0
			dragon.collision_mask=0
			dragon.z_index=20
			dragon.sprite.scale*=1.8
			dragon.sprite.modulate=colors[i]
			southern_flights[i]=dragon
			patrol_centers[i]=Vector2(
	rng.randf_range(500.0, 4500.0),
	rng.randf_range(-900.0, 800.0)
)
		var dragon: Actor=southern_flights[i]
		var progress:=clampf((elapsed-2.0)/(duration-4.0),0.0,1.0)
		var center: Vector2=patrol_centers[i]
		var angle:=progress*TAU
		var at:=home.lerp(center+Vector2(cos(angle)*650.0,sin(angle)*350.0),sin(progress*PI))
		at=at.clamp(CAMERA_BOUNDS.position,CAMERA_BOUNDS.end)
		var direction:=at-dragon.global_position
		dragon.global_position=at
		if direction.length()>0.1: dragon.face(at+direction)
		var height:=480.0*minf(smoothstep(0.0,2.0,elapsed),1.0-smoothstep(duration-2.0,duration,elapsed))
		dragon.set_altitude(height)
		dragon.play_anim("takeoff" if elapsed<0.8 else ("ground" if elapsed>duration-1.0 else "fly"))


func settlement_roam(e: Actor, center: Vector2, radius: float) -> void:
	if e.attack_left>0 or e.hurt_left>0 or e.knockback_left>0: return
	var delta:=get_physics_process_delta_time()
	if e.global_position.distance_to(center)>radius+8.0:
		navigate(e,center,GUARD_HOME_STOP)
		return
	var wait:=float(e.get_meta("settlement_wait",0.0))
	if wait>0:
		e.set_meta("settlement_wait",maxf(0.0,wait-delta))
		e.drive(Vector2.ZERO)
		return
	var at:=e.global_position
	var goal:Vector2=e.get_meta("settlement_goal",at)
	if at.distance_to(goal)<8 or goal.distance_to(center)>radius or not local_walk_clear(at,at.move_toward(goal,e.speed*delta)):
		e.set_meta("settlement_goal",local_roam_target(at,center,radius,35,95))
		e.set_meta("settlement_wait",rng.randf_range(0.8,2.2))
		e.drive(Vector2.ZERO)
		return
	combat_move_step(e,goal,delta)

func settlement_raid_ai(e: Actor) -> void:
	var target:Actor=null
	var best:=300.0
	for t in troops:
		if is_instance_valid(t) and t.alive and not t.has_meta("arrival_group") and e.global_position.distance_to(t.global_position)<best:
			best=e.global_position.distance_to(t.global_position)
			target=t
	if target!=null:
		if best<=e.reach: e.drive(Vector2.ZERO);e.attack(target)
		else: navigate(e,target.global_position,e.reach*0.85)
		return
	if e.global_position.distance_to(castle.global_position)<=e.reach+90:
		e.drive(Vector2.ZERO);e.attack(castle)
	else:
		var slot:=int(e.get_meta("raid_slot",0))
		navigate(e,castle_approach()+Vector2((slot-2)*38,45),12)

func update_wild_slimes(delta: float) -> void:
	if not tutorial_done: return
	slime_spawn_clock-=delta
	if slime_spawn_clock>0: return
	var count:=0
	for e in enemies:
		if is_instance_valid(e) and e.alive and e.get_meta("wild_slime",false): count+=1
	if count>=SLIME_CAP:
		slime_spawn_clock=15.0
		return
	slime_spawn_clock=2.0 if count<8 else rng.randf_range(8.0,15.0)
	var origin:=nearest_cell(castle_approach())
	if origin==INVALID_CELL: return
	for attempt in range(30):
		var point:=CASTLE_POS+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(850,4600)
		if not valid_ground(point) or static_components.get(grid_cell(point),-1)!=static_components.get(origin,-2): continue
		if occupied(point,240) or nearby_resources(point,180).filter(func(r):return r.kind=="wood" and r.ready).is_empty(): continue
		var slime:=spawn_enemy(SLIME,point)
		slime.set_meta("wild_slime",true)
		slime.set_meta("outpost_guard",true)
		slime.home=point
		break

func wild_slime_ai(e: Actor) -> void:
	var aggressor:Actor=meta_node(e,"slime_aggressor") as Actor
	if e.get_meta("guard_returning",false):
		if return_guard_to_post(e):
			e.set_meta("settlement_goal",e.home)
			e.set_meta("settlement_wait",1.5)
		return
	if is_instance_valid(aggressor) and aggressor.alive and aggressor.global_position.distance_to(e.home)<=210.0 and e.global_position.distance_to(e.home)<=235.0:
		if e.global_position.distance_to(aggressor.global_position)<=e.reach:
			e.drive(Vector2.ZERO);e.attack(aggressor)
		else: navigate(e,aggressor.global_position,e.reach*0.88)
		return
	if e.has_meta("slime_aggressor"):
		e.remove_meta("slime_aggressor")
		clear_walk(e)
		e.set_meta("guard_returning",true)
		return_guard_to_post(e)
		return
	settlement_roam(e,e.home,180.0)

func update_attack_alert(delta: float) -> void:
	if not is_instance_valid(attack_warning) or not is_instance_valid(battle_music): return
	attack_scan_clock-=delta
	attack_hold=maxf(0.0,attack_hold-delta)
	if attack_scan_clock<=0.0:
		attack_scan_clock=0.25
		attack_target=null
		if strategic_ready and phase in [Phase.PREPARE,Phase.WAVE]:
			for e in enemies:
				if not is_instance_valid(e) or not e.alive or not e.activity or e.get_meta("wild_slime",false): continue
				if e.get_meta("settlement_raider",false) or (phase==Phase.WAVE and not e.get_meta("outpost_guard",false) and not e.has_meta("enemy_base_id")):
					attack_target=e
					break
		if is_instance_valid(attack_target): attack_hold=3.0
	var active:=attack_hold>0.0 and strategic_ready and phase in [Phase.PREPARE,Phase.WAVE]
	attack_warning.visible=active and not story_defense_active
	attack_warning_button.disabled=not is_instance_valid(attack_target)
	var music_active:bool=active or (is_instance_valid(campaign) and campaign.goblin_defense_started and not campaign.home_defense_done)
	if music_active and audio_enabled and not battle_music.playing: battle_music.play()
	battle_music.volume_db=move_toward(battle_music.volume_db,invasion_music_db if music_active else -60.0,delta*maxf(1.0,absf(invasion_music_db+60.0)/2.0))
	music_player.volume_db=move_toward(music_player.volume_db,-60.0 if music_active else background_music_db,delta*maxf(1.0,absf(background_music_db+60.0)/2.0))
	if not music_active and battle_music.playing and battle_music.volume_db<=-59.0: battle_music.stop()

func locate_attack() -> void:
	if not is_instance_valid(attack_target) or not attack_target.alive: return
	if not overview: toggle_view()
	camera_goal=clamp_camera(attack_target.global_position,strategic_zoom)


func formation_offset(cell: Variant) -> Vector2:
	if cell is Vector2: return cell
	return Vector2((int(cell)%8-3.5)*48,(floori(int(cell)/8.0)-2)*48)

func formation_inventory() -> Dictionary:
	var result: Dictionary = {}
	for t in troops:
		if not is_instance_valid(t) or not t.alive or t.has_meta("raid_target"): continue
		if t.get_meta("assignment", "") not in ["camp", "patrol"]: continue
		var key := "%s:%d" % [t.get_meta("role", "warrior"), t.rank]
		result[key] = int(result.get(key, 0)) + 1
	return result

func formation_unit(key: String) -> Actor:
	var parts := key.split(":")
	return available_troop(parts[0], int(parts[1]) if parts.size()>1 else 0)

func formation_available(layout: Dictionary) -> bool:
	var stock := formation_inventory()
	for value in layout.values():
		var key := str(value)
		if not key.contains(":"):
			var found := ""
			for candidate in stock:
				if str(candidate).begins_with(key+":") and int(stock[candidate])>0:
					found = candidate
					break
			key = found
		if int(stock.get(key,0))<=0: return false
		stock[key] -= 1
	return true

func open_rally_editor() -> void:
	if is_instance_valid(rally_editor): rally_editor.queue_free()
	rally_editor=Window.new()
	rally_editor.title="Army formation workshop"
	var rescue:bool=is_instance_valid(campaign) and campaign.uses_march() and not campaign.formation_prepared and (campaign.pre_departure_formation or (campaign.in_battle and is_instance_valid(campaign.field)))
	var formation_units:Array=(campaign.selected_units() if campaign.pre_departure_formation else campaign.field.troops) if rescue else []
	rally_editor.size=Vector2i(900,660) if rescue else Vector2i(900,680)
	add_child(rally_editor)
	rally_editor.close_requested.connect(func(): rally_editor.hide())
	var col:=VBoxContainer.new()
	rally_editor.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var help:Label
	if rescue:
		help=make_label(15,Color("f1c776"))
		help.text="Arrange EVERY expedition soldier. Drag to move, right-click to remove, and click to add. Put melee troops in front and support in back. Save when all soldiers are placed."
		help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		col.add_child(help)
	var naming:=LineEdit.new()
	naming.placeholder_text="Formation name"
	if rescue:naming.text=str(campaign.Story.CHAPTERS[campaign.next_chapter].place).get_slice(" · ",0)+" Formation"
	col.add_child(naming)
	var presets:=OptionButton.new()
	presets.add_item("Load saved formation")
	for key in saved_rallies: presets.add_item(str(key))
	col.add_child(presets)
	var roles:=OptionButton.new()
	var inventory := formation_inventory()
	var initial_layout:Dictionary={}
	if rescue:
		inventory.clear()
		var i:=0
		for unit in formation_units:
			var key:="%s:%d"%[unit.get_meta("role","warrior"),unit.rank]
			inventory[key]=int(inventory.get(key,0))+1
			initial_layout[Vector2((i%5-2)*52,floori(float(i)/5.0)*52-52)]=key
			i+=1
	for key in inventory: roles.add_item(str(key))
	col.add_child(roles)
	var editor = preload("res://scripts/ui/free_formation.gd").new()
	editor.scenes=UNIT_SCENES
	editor.inventory=inventory
	editor.role=roles.get_item_text(0) if roles.item_count>0 else ""
	editor.terrain=ground
	editor.limit=15 if rescue else [8,12,20,30,40][clampi(castle_level-1,0,4)]
	col.add_child(editor)
	editor.size_flags_vertical=Control.SIZE_EXPAND_FILL
	editor.load_layout(initial_layout if rescue else rally_slots)
	roles.item_selected.connect(func(index): editor.role=roles.get_item_text(index))
	presets.item_selected.connect(func(index):
		if index==0: return
		naming.text=presets.get_item_text(index)
		editor.load_layout(saved_rallies[naming.text]))
	var tools:=HBoxContainer.new()
	col.add_child(tools)
	tools.add_child(make_button("Rotate left",func(): editor.rotate_layout(-PI/4)))
	tools.add_child(make_button("Rotate right",func(): editor.rotate_layout(PI/4)))
	tools.add_child(make_button("Clear",func(): editor.load_layout({})))
	tools.add_child(make_button("Save formation",func():
		var key:=naming.text.strip_edges()
		if key.is_empty() or editor.get_layout().is_empty(): return
		if rescue and editor.get_layout().size()!=formation_units.size():
			naming.tooltip_text="All %d soldiers must have unique slots before saving."%formation_units.size()
			help.text="Place all %d soldiers in separate positions before saving."%formation_units.size()
			return
		if not saved_rallies.has(key): presets.add_item(key)
		rally_slots=editor.get_layout()
		saved_rallies[key]=rally_slots.duplicate(true)
		if rescue:
			rally_editor.hide()
			campaign.on_rescue_formation_saved.call_deferred()))

	rally_editor.popup_centered()

func recover_defeat()->void:
	schedule_chapter_retry("The kingdom's defense failed.")


func assign_slime_collection(target: Actor) -> void:
	if is_instance_valid(meta_node(target,"collector")): return
	var collector: Actor=null
	for t in troops:
		if is_instance_valid(t) and t.alive and t.get_meta("role","")!="monk" and t.get_meta("assignment","") in ["camp","patrol"] and not t.has_meta("raid_target") and not t.has_meta("arrival_group"):
			if collector==null or t.global_position.distance_to(target.global_position)<collector.global_position.distance_to(target.global_position): collector=t
	if collector==null:
		notice("No available soldier for collection.")
		return
	if route_between(collector.global_position,target.global_position).is_empty():
		notice("Slime is unreachable.")
		return
	target.set_meta("collector",collector)
	collector.set_meta("ore_previous_state",collector.get_meta("assignment","camp"))
	collector.set_meta("ore_previous_order",collector.order)
	if collector.has_meta("command_enemy"): collector.remove_meta("command_enemy")
	collector.set_meta("collection_target",target)
	collector.set_meta("assignment","slime_collect")
	clear_walk(collector)
	notice(collector.unit_name+" assigned to slime collection.")

func open_attack_formations(base: Dictionary) -> void:
	for child in building_column.get_children():
		building_column.remove_child(child)
		child.queue_free()
	var heading := make_label(19)
	heading.text = "Choose an army formation"
	building_column.add_child(heading)
	building_column.add_child(make_button("Available army",func(): launch_base_formation(base, {})))
	for key in saved_rallies:
		var layout: Dictionary = saved_rallies[key].duplicate()
		building_column.add_child(make_button(str(key),func(): launch_base_formation(base, layout)))
	building_column.add_child(make_button("Cancel",func():building_panel.hide()))

func launch_base_formation(base: Dictionary, layout: Dictionary) -> void:
	if raid_for_base(int(base.id))>=0:
		notice("This enemy base already has an active raid.")
		return
	if not formation_available(layout):
		notice("Formation requires more available trained troops.")
		return
	if base.get("captured",false) or not is_instance_valid(base.get("node")): return
	var goal: Vector2 = base.node.global_position
	var origin: Vector2 = castle_approach()
	var direction: Vector2 = (goal-origin).normalized()
	if direction.is_zero_approx(): direction = Vector2.RIGHT
	var best_cost: float = INF
	var scout: Actor = null
	for candidate in troops:
		if is_instance_valid(candidate) and candidate.alive and candidate.get_meta("assignment", "") in ["camp", "patrol"] and not candidate.has_meta("raid_target"):
			scout = candidate
			break
	if scout == null:
		notice("No available troops.")
		return
	for i in range(8):
		var facing := Vector2.RIGHT.rotated(float(i)*TAU/8.0)
		var entry := nearest_cell(goal-facing*260.0)
		if entry == INVALID_CELL: continue
		var path := route_between(scout.global_position,nav_world(entry))
		if path.is_empty(): continue
		var cost: float = 0.0
		var previous: Vector2 = scout.global_position
		for point in path:
			cost += previous.distance_to(point)
			previous = point
		if cost < best_cost:
			best_cost = cost
			direction = facing
	if best_cost == INF:
		notice("No reachable approach to this base.")
		return
	var lateral := direction.orthogonal()
	var limit: int = [8,12,20,30,40][clampi(castle_level-1,0,4)]
	var count := 0
	arrival_serial += 1
	var session_id:=arrival_serial
	var raid:Dictionary={"id":session_id,"base_id":int(base.id),"faction":str(base.faction),"level":int(base.get("level",1)),"participants":{}}
	formation_attack_mode = true
	raid_target_id = int(base.id)
	var roles: Array = layout.values()
	var offsets: Array = layout.keys()
	var slot_index := -1
	if roles.is_empty():
		for unit in troops:
			if is_instance_valid(unit) and unit.alive and unit.get_meta("assignment", "") in ["camp","patrol"]:
				roles.append(unit.get_meta("role","warrior"))
	for role in roles:
		slot_index += 1
		if count >= limit: break
		var unit := formation_unit(str(role))
		if unit == null: continue
		var desired := goal-direction*(180.0+floori(count/5.0)*48.0)+lateral*((count%5)-2)*48.0
		if slot_index < offsets.size():
			var offset := formation_offset(offsets[slot_index])
			desired = goal-direction*260.0+direction*offset.x+lateral*offset.y
		var cell := nearest_cell(desired)
		if cell == INVALID_CELL: continue
		var participant:=snapshot_raid_unit(unit)
		if assign_troop(unit,nav_world(cell)):
			count+=1
			raid.participants[unit.get_instance_id()]=participant
			unit.set_meta("raid_session",session_id)
			unit.set_meta("arrival_group",session_id)
			unit.set_meta("arrival_ready",false)
			unit.set_meta("arrival_elapsed",0.0)
	formation_attack_mode = false
	raid_target_id = -1
	if count>0: active_raids[session_id]=raid
	deployed_count += count
	building_panel.hide()
	notice("Army deployed: %d soldiers." % count if count>0 else "No available troops or reachable approach.")



func raid_for_base(base_id: int) -> int:
	for key in active_raids:
		if int(active_raids[key].base_id)==base_id: return int(key)
	return -1

func snapshot_raid_unit(t: Actor) -> Dictionary:
	var state:String=t.get_meta("assignment","camp")
	return {"unit":weakref(t),"name":t.unit_name,"role":str(t.get_meta("role","warrior")),"rank":t.rank,"state":state,"order":t.order,"patrol_origin":t.patrol_origin,"hold":bool(t.get_meta("rally_hold",false)),"status":"active"}

func raid_membership(t: Actor) -> Dictionary:
	var id:=int(t.get_meta("raid_session",-1))
	if not active_raids.has(id): return {}
	return active_raids[id].participants.get(t.get_instance_id(),{})

func record_raid_death(t: Actor) -> void:
	var id:=int(t.get_meta("raid_session",-1))
	var member:=raid_membership(t)
	if member.is_empty(): return
	member.status="lost"
	member.rank=t.rank
	t.remove_meta("raid_session")
	check_raid_exhausted(id)

func check_raid_exhausted(id: int) -> void:
	if not active_raids.has(id): return
	var withdrew:=false
	for member in active_raids[id].participants.values():
		if member.status=="active":
			var unit:Actor=member.unit.get_ref()
			if is_instance_valid(unit) and unit.alive: return
			member.status="lost"
		elif member.status=="withdrew": withdrew=true
	finish_base_raid(id,"Raid withdrawn" if withdrew else "Raid failed")

func clear_raid_orders(t: Actor) -> void:
	for key in ["raid_session","raid_target","arrival_group","arrival_ready","arrival_elapsed","command_enemy","rally_hold","patrol_destination","patrol_wait","patrol_stuck","assignment_retry"]:
		if t.has_meta(key): t.remove_meta(key)
	clear_walk(t)
	t.drive(Vector2.ZERO)

func begin_raid_return(t: Actor, member: Dictionary) -> void:
	clear_raid_orders(t)
	var restore:Dictionary={"state":member.state,"order":member.order,"origin":member.patrol_origin,"hold":member.hold,"revision":-1}
	t.set_meta("raid_restore",restore)
	t.set_meta("assignment","raid_return")
	t.order=Vector2(member.order) if member.state=="patrol" else t.home

func raid_return_goal(t: Actor, restore: Dictionary) -> Vector2:
	var desired:Vector2=restore.order if restore.state=="patrol" else t.home
	var target:=desired
	if not valid_ground(target):
		var cell:=nearest_cell(target)
		target=nav_world(cell) if cell!=INVALID_CELL else Vector2.INF
	if target!=Vector2.INF and (t.global_position.distance_to(target)<3.0 or not route_between(t.global_position,target).is_empty()):
		return target
	# If construction made the old post inaccessible, use the current camp.
	restore.state="camp"
	restore.hold=false
	var cell:=nearest_cell(t.home)
	return nav_world(cell) if cell!=INVALID_CELL else t.home

func update_raid_return(t: Actor) -> void:
	var restore:Dictionary=t.get_meta("raid_restore",{})
	if restore.is_empty():
		t.set_meta("assignment","return")
		t.order=t.home
		return
	if int(restore.revision)!=navigation_revision or (restore.state=="camp" and Vector2(restore.get("home",Vector2.INF)).distance_to(t.home)>2.0):
		restore.goal=raid_return_goal(t,restore)
		restore.revision=navigation_revision
		restore.home=t.home
		t.order=restore.goal
		clear_walk(t)
	var goal:Vector2=restore.goal
	if not travel_troop_assignment(t,goal): return
	if t.global_position.distance_to(goal)>12.0:
		# A dynamic blockage cannot count as an arrival. Re-resolve the route.
		restore.revision=-1
		return
	var old_state:String=restore.state
	t.set_meta("assignment",old_state)
	t.order=goal
	var origin:Vector2=restore.origin
	t.patrol_origin=origin if old_state=="patrol" and valid_ground(origin) and origin.distance_to(goal)<150 else goal
	t.set_meta("patrol_destination",t.patrol_origin)
	t.set_meta("patrol_wait",1.4)
	if restore.hold and old_state=="patrol": t.set_meta("rally_hold",true)
	t.remove_meta("raid_restore")
	clear_walk(t)
	notice(t.unit_name+" returned to "+("the original post." if old_state=="patrol" else "camp."))

func withdraw_raid_unit(t: Actor) -> void:
	var id:=int(t.get_meta("raid_session",-1))
	var member:=raid_membership(t)
	if member.is_empty(): return
	member.status="withdrew"
	begin_raid_return(t,member)
	check_raid_exhausted(id)

func finish_base_raid(id: int, outcome: String) -> void:
	if not active_raids.has(id): return
	var raid:Dictionary=active_raids[id]
	active_raids.erase(id)
	var report:Dictionary={"outcome":outcome,"faction":raid.faction,"level":raid.level,"sent":raid.participants.size(),"lost":[],"survived":[]}
	for member in raid.participants.values():
		var unit:Actor=member.unit.get_ref()
		var row:Dictionary={"name":member.name,"role":member.role,"rank":member.rank,"post":"Patrol post" if member.state=="patrol" else "Camp","withdrew":member.status=="withdrew"}
		if member.status=="lost" or not is_instance_valid(unit) or not unit.alive:
			report.lost.append(row)
			continue
		row.rank=unit.rank
		report.survived.append(row)
		if member.status=="active": begin_raid_return(unit,member)
	raid_last_report=report
	raid_report_queue.append(report)
	if not is_instance_valid(raid_report_overlay): show_next_raid_report()

func show_next_raid_report() -> void:
	if not raid_report_queue.is_empty(): show_raid_report(raid_report_queue.pop_front())

func close_raid_report() -> void:
	if is_instance_valid(raid_report_overlay):
		raid_report_overlay.hide()
		raid_report_overlay.queue_free()
	raid_report_overlay=null
	show_next_raid_report()

func show_raid_report(report: Dictionary) -> void:
	if not is_instance_valid(hud): return
	if is_instance_valid(raid_report_overlay): raid_report_overlay.queue_free()
	selection_drag=false
	if is_instance_valid(selection_box): selection_box.hide()
	var root:Control=hud.get_child(0)
	close_competing_panels(null)
	raid_report_overlay=ColorRect.new()
	raid_report_overlay.name="RaidResults"
	raid_report_overlay.color=Color(0.035,0.055,0.075,0.83)
	raid_report_overlay.z_index=150
	raid_report_overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	root.add_child(raid_report_overlay)
	raid_report_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	raid_report_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	panel.custom_minimum_size=Vector2(710,0)
	panel.add_theme_stylebox_override("panel",style_panel())
	center.add_child(panel)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",10)
	panel.add_child(col)
	var title:=make_label(30,Color("f1c776"))
	title.text=str(report.outcome)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	task_header(col,title,260)
	var subtitle:=make_label(17)
	subtitle.text="The Last Dragon · Defense report" if report.faction=="dragon" else "%s outpost · Level %d" % [str(report.faction).capitalize(),report.level]
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(subtitle)
	var totals:=HBoxContainer.new()
	totals.add_theme_constant_override("separation",12)
	col.add_child(totals)
	for item in [["Deployed",report.sent,Color("fff1d0")],["Survived",report.survived.size(),Color("9bddaa")],["Lost",report.lost.size(),Color("f0a19a")]]:
		var box:=VBoxContainer.new()
		box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		totals.add_child(box)
		var number:=make_label(27,item[2])
		number.text=str(item[1])
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(number)
		var caption:=make_label(14)
		caption.text=item[0]
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(caption)
	if report.outcome=="Victory" and report.faction!="dragon":
		var loot:=make_label(16,Color("f1c776"))
		loot.text="Reward: +75 gold    +50 wood    +20 stone"
		loot.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(loot)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(670,300)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var lists:=HBoxContainer.new()
	lists.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	lists.add_theme_constant_override("separation",16)
	scroll.add_child(lists)
	for section in [["Troops lost",report.lost,Color("f0a19a")],["Surviving troops",report.survived,Color("9bddaa")]]:
		var list:=VBoxContainer.new()
		list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		list.custom_minimum_size.x=315
		lists.add_child(list)
		var title_label:=make_label(19,section[2])
		title_label.text=section[0]
		list.add_child(title_label)
		if section[1].is_empty():
			var empty:=make_label(16)
			empty.text="None"
			list.add_child(empty)
		for data in section[1]:
			var line:=HBoxContainer.new()
			line.custom_minimum_size.y=56
			list.add_child(line)
			var portrait:=TextureRect.new()
			portrait.texture=rank_portrait(data.role,clampi(int(data.rank),1,RANK_LABELS.size()))
			portrait.custom_minimum_size=Vector2(54,54)
			portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			if section[0]=="Troops lost": portrait.modulate=Color(0.7,0.7,0.7)
			line.add_child(portrait)
			var detail:=make_label(15)
			detail.text="%s · R%d\n%s" % [data.name,data.rank,ROLE_NAMES.get(data.role,str(data.role).capitalize())]
			if section[0]=="Surviving troops": detail.text+=" · "+str(data.post)
			detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			line.add_child(detail)
	var footer:=make_label(15,Color("c1cebf"))
	footer.text="Surviving raiders return to their camp or assigned guard post automatically." if not report.survived.is_empty() else "No troops survived this raid."
	footer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	footer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(footer)
	col.add_child(make_button("Continue (F9 to review later)",close_raid_report))

func passive_ready(n:Node2D)->bool:
	return is_instance_valid(n) and PASSIVE_RESOURCES.has(n.get_meta("kind","")) and n.get_meta("built",true) and not n.get_meta("under_construction",false) and not n.get_meta("dragon_disabled",false)

func passive_icon(n: Node2D) -> Sprite2D:
	var icon:=n.get_node_or_null("PassiveCollectIcon") as Sprite2D
	if icon==null:
		icon=Sprite2D.new()
		icon.name="PassiveCollectIcon"
		var kind:String=PASSIVE_RESOURCES[n.get_meta("kind")]
		icon.texture=load("res://assets/spritesheets/ui/icons/"+kind.capitalize()+".png")
		icon.scale=Vector2.ONE*0.8
		var height:float=-222.0 if kind=="food" else -155.0
		icon.position=Vector2(0,height)
		icon.z_index=15
		n.add_child(icon)
		var tween:=icon.create_tween().set_loops()
		tween.tween_property(icon,"position:y",height-8.0,0.65).set_trans(Tween.TRANS_SINE)
		tween.tween_property(icon,"position:y",height,0.65).set_trans(Tween.TRANS_SINE)
	return icon

func refresh_farm_food_icons()->void:
	for kind in FARM_KINDS:
		var b:=farm_building(kind)
		if not passive_ready(b):continue
		var icon:=passive_icon(b)
		icon.show()
		icon.modulate=Color.WHITE if int(b.get_meta("passive_stock",0))>0 else Color(0.62,0.62,0.62,0.75)

func update_passive_economy(delta: float) -> void:
	if not tutorial_done and not chapter_two_active():return
	economy_clock+=delta
	upkeep_clock+=delta
	if upkeep_clock>=60.0:
		upkeep_clock-=60.0
		var cost:=ceili(float(population())/4.0)
		food=maxi(0,food-cost)
		if food==0:notice("Food depleted. Gather food to support population growth.")
	if economy_clock<5.0:return
	economy_clock-=5.0
	for n in buildings:
		if not is_instance_valid(n) or not PASSIVE_RESOURCES.has(n.get_meta("kind","")):continue
		var ready:=passive_ready(n)
		var lv:int=n.get_meta("level",1)
		var stock:int=n.get_meta("passive_stock",0)
		var kind:String=n.get_meta("kind","")
		if ready:
			# Farms generate a modest independent food harvest in daylight;
			# manual milk, egg, wool and wheat work orders still function.
			var amount:=lv*(5 if chapter_two_active() else 1)
			if kind in FARM_KINDS:
				amount=lv if not shelter_required() and farm_animals_of(kind).size()>0 else 0
			stock=mini(60*lv,stock+amount)
			n.set_meta("passive_stock",stock)
		if ready and kind in FARM_KINDS:
			var food_icon:=passive_icon(n)
			food_icon.show()
			food_icon.modulate=Color.WHITE if stock>0 else Color(0.62,0.62,0.62,0.75)
		elif ready and stock>0:passive_icon(n).show()
		else:
			var icon:=n.get_node_or_null("PassiveCollectIcon") as Sprite2D
			if icon!=null:icon.hide()

func collect_passive_amount(n:Node2D)->int:
	if not passive_ready(n):return 0
	var kind:String=PASSIVE_RESOURCES[n.get_meta("kind")]
	var stock:int=n.get_meta("passive_stock",0)
	if stock<=0:return 0
	var icon:=passive_icon(n)
	var amount:=mini(stock,maxi(0,resource_room(kind)))
	if amount<=0:
		icon.show()
		icon.modulate=Color(1.4,1.25,0.65)
		icon.create_tween().tween_property(icon,"modulate",Color.WHITE,0.35)
		return 0
	if kind=="food":food+=amount
	else:deposit_resource(kind,amount)
	n.set_meta("passive_stock",stock-amount)
	gathered+=amount
	# The fly animation from each selected producer gives simultaneous
	# feedback even when that producer's storage becomes empty.
	fly_resource_icon(kind,amount,icon.global_position)
	icon.visible=kind=="food" or stock>amount
	if icon.visible:
		icon.modulate=Color(1.4,1.25,0.65)
		icon.create_tween().tween_property(icon,"modulate",Color.WHITE if stock>amount else Color(0.62,0.62,0.62,0.75),0.35)
	return amount

func collect_passive_group(kind:String)->int:
	var total:=0
	var producers:=0
	for n in buildings:
		if not passive_ready(n) or PASSIVE_RESOURCES.get(n.get_meta("kind",""),"")!=kind:continue
		if int(n.get_meta("passive_stock",0))<=0:continue
		var amount:=collect_passive_amount(n)
		if amount>0:total+=amount;producers+=1
	if total>0:
		play_ui_sound("click")
		notice("Collected %d %s from %d building%s."%[total,kind,producers,"s" if producers!=1 else ""])
	else:notice("Storage full." if resource_room(kind)<=0 else "No harvest ready yet.")
	return total

func collect_passive(n:Node2D)->void:
	if passive_ready(n):collect_passive_group(PASSIVE_RESOURCES[n.get_meta("kind")])

func collect_passive_at(pos:Vector2)->bool:
	var nearest:Node2D=null
	var distance:=maxf(34.0,18.0/maxf(0.15,camera.zoom.x))
	for n in buildings:
		if not passive_ready(n):continue
		var icon:=n.get_node_or_null("PassiveCollectIcon") as Sprite2D
		if icon==null or not icon.visible:continue
		var d:=icon.global_position.distance_to(pos)
		if d<distance:distance=d;nearest=n
	if nearest==null:return false
	collect_passive(nearest)
	return true


func cancel_arrival_group(group: int) -> void:
	if active_raids.has(group):
		finish_base_raid(group,"Raid cancelled")
		notice("Formation could not assemble. Returning to original posts.")
		return
	for unit in troops:
		if not is_instance_valid(unit) or int(unit.get_meta("arrival_group",-1))!=group: continue
		unit.remove_meta("arrival_group")
		if unit.has_meta("raid_target"): unit.remove_meta("raid_target")
		unit.set_meta("assignment","return")
		unit.order=unit.home
		clear_walk(unit)
	notice("Formation cancelled. Soldiers returning to camp.")

func update_arrival_groups(delta: float) -> void:
	var groups: Dictionary={}
	for unit in troops:
		if not is_instance_valid(unit) or not unit.alive or not unit.has_meta("arrival_group"): continue
		if unit.get_meta("assignment","")!="deploy" or not unit.has_meta("raid_target"):
			unit.remove_meta("arrival_group")
			continue
		var group: int=int(unit.get_meta("arrival_group"))
		if not groups.has(group): groups[group]=[]
		groups[group].append(unit)
	for group in groups:
		var ready: bool=true
		var expired: bool=false
		for unit in groups[group]:
			var elapsed: float=float(unit.get_meta("arrival_elapsed",0.0))+delta
			unit.set_meta("arrival_elapsed",elapsed)
			if elapsed>90.0: expired=true
			if not unit.get_meta("arrival_ready",false): ready=false
		if ready:
			for unit in groups[group]:
				unit.remove_meta("arrival_group")
				unit.set_meta("assignment","patrol")
				unit.patrol_origin=unit.order
				clear_walk(unit)
			notice("Formation ready. Attack together!")
		elif expired: cancel_arrival_group(int(group))

func create_green_ore(at: Vector2, amount: int, collector: Actor) -> void:
	var ore:=Sprite2D.new()
	ore.texture=preload("res://assets/green_ore_drop.png")
	ore.position=at
	ore.z_index=3
	ore.set_meta("amount",amount)
	add_child(ore)
	ore.add_to_group("green_ore_drop")
	if is_instance_valid(collector) and collector.alive:
		if not collector.has_meta("ore_previous_state"):
			collector.set_meta("ore_previous_state",collector.get_meta("assignment","camp"))
			collector.set_meta("ore_previous_order",collector.order)
		collector.set_meta("ore_target",ore)
		collector.set_meta("assignment","ore_pickup")
		clear_walk(collector)
		ore.set_meta("collector",collector)

func finish_ore_assignment(t: Actor) -> void:
	if t.has_meta("collection_target"): t.remove_meta("collection_target")
	var previous: String=t.get_meta("ore_previous_state","camp")
	var goal: Vector2=t.get_meta("ore_previous_order",t.home)
	if t.has_meta("ore_previous_state"): t.remove_meta("ore_previous_state")
	if t.has_meta("ore_previous_order"): t.remove_meta("ore_previous_order")
	if previous=="patrol":
		t.order=goal
		t.set_meta("assignment","deploy")
	else:
		t.order=t.home
		t.set_meta("assignment","return")
	clear_walk(t)

func update_building_decorations(delta: float) -> void:
	decoration_clock+=delta
	if decoration_clock<2.0: return
	decoration_clock=0.0
	for n in buildings:
		if not is_instance_valid(n): continue
		var kind: String=n.get_meta("kind","")
		if not SHOP.has(kind): continue
		var smoke:=n.get_node_or_null("HouseSmoke") as CPUParticles2D
		var occupied_house: bool=kind=="house" and n.get_meta("built",true) and not n.get_meta("under_construction",false) and house_members(n)>0
		if occupied_house and smoke==null:
			smoke=CPUParticles2D.new()
			smoke.name="HouseSmoke"
			smoke.position=Vector2(26,-115)
			smoke.z_index=8
			smoke.local_coords=true
			smoke.amount=8
			smoke.lifetime=3.0
			smoke.texture=preload("res://assets/house_smoke_puff.png")
			smoke.direction=Vector2(0,-1)
			smoke.spread=18.0
			smoke.gravity=Vector2(4,-8)
			smoke.initial_velocity_min=20.0
			smoke.initial_velocity_max=36.0
			smoke.scale_amount_min=0.85
			smoke.scale_amount_max=1.6
			var gradient:=Gradient.new()
			gradient.colors=PackedColorArray([Color(0.92,0.92,0.9,0.85),Color(0.85,0.85,0.85,0.0)])
			smoke.color_ramp=gradient
			n.add_child(smoke)
		if smoke!=null: smoke.emitting=occupied_house
	for ore in get_tree().get_nodes_in_group("green_ore_drop"):
		if not is_instance_valid(ore) or ore.is_queued_for_deletion(): continue
		var assigned: Actor=meta_node(ore,"collector") as Actor
		if is_instance_valid(assigned) and assigned.alive and assigned.get_meta("assignment","")=="ore_pickup": continue
		var nearest: Actor=null
		for unit in troops:
			if not is_instance_valid(unit) or not unit.alive or not unit.get_meta("assignment","") in ["camp","patrol"] or unit.has_meta("raid_target"): continue
			if nearest==null or unit.global_position.distance_to(ore.global_position)<nearest.global_position.distance_to(ore.global_position): nearest=unit
		if nearest!=null and not route_between(nearest.global_position,ore.global_position).is_empty():
			nearest.set_meta("ore_previous_state",nearest.get_meta("assignment","camp"))
			nearest.set_meta("ore_previous_order",nearest.order)
			nearest.set_meta("ore_target",ore)
			nearest.set_meta("assignment","ore_pickup")
			ore.set_meta("collector",nearest)
			clear_walk(nearest)


func load_audio_preferences() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load("user://kingdom_audio.cfg")!=OK: return
	background_music_db=clampf(float(cfg.get_value("audio","music",background_music_db)),-60.0,0.0)
	invasion_music_db=clampf(float(cfg.get_value("audio","invasion",invasion_music_db)),-60.0,0.0)
	sound_effect_adjustment_db=clampf(float(cfg.get_value("audio","effects",sound_effect_adjustment_db)),-40.0,0.0)
	var bus:=AudioServer.get_bus_index("Master")
	if bus>=0: AudioServer.set_bus_volume_db(bus,clampf(float(cfg.get_value("audio","master",0.0)),-60.0,0.0))

func save_audio_preferences() -> void:
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","music",background_music_db)
	cfg.set_value("audio","invasion",invasion_music_db)
	cfg.set_value("audio","effects",sound_effect_adjustment_db)
	cfg.set_value("audio","master",AudioServer.get_bus_volume_db(0))
	cfg.save("user://kingdom_audio.cfg")

func show_castle_unlocks() -> void:
	close_competing_panels(null)
	if not is_instance_valid(hud): return
	var root:Control=hud.get_child(0)
	if is_instance_valid(unlock_overlay):unlock_overlay.queue_free()
	var overlay:=ColorRect.new()
	unlock_overlay=overlay
	overlay.color=Color(0.04,0.07,0.09,0.85)
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	panel.custom_minimum_size=Vector2(720,0)
	panel.add_theme_stylebox_override("panel",style_panel())
	center.add_child(panel)
	var col:=VBoxContainer.new()
	panel.add_child(col)
	var heading:=make_label(28,Color("f1c776"))
	heading.text="Castle level %d — New unlocks" % castle_level
	task_header(col,heading,250)
	for group in ["Buildings","Troops"]:
		var label:=make_label(19)
		label.text=group
		col.add_child(label)
		var scroll:=ScrollContainer.new()
		scroll.custom_minimum_size=Vector2(680,142)
		scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(scroll)
		var cards:=HBoxContainer.new()
		scroll.add_child(cards)
		if group=="Buildings":
			for kind in SHOP:
				var current:=building_limit_at(kind,castle_level) if castle_level>=int(BUILD_UNLOCK[kind]) else 0
				var previous:=building_limit_at(kind,castle_level-1) if castle_level-1>=int(BUILD_UNLOCK[kind]) else 0
				if current<=previous: continue
				add_unlock_card(cards,SHOP[kind].title,"+%d slots" % (current-previous),shop_building_portrait(kind))
		else:
			for role in TROOP_UNLOCK:
				if int(TROOP_UNLOCK[role])==castle_level:
					add_unlock_card(cards,ROLE_NAMES[role],"New troop",rank_portrait(role,1))
		if cards.get_child_count()==0:
			var empty:=make_label(16)
			empty.text="No new types at this level"
			cards.add_child(empty)
		var arrows:=HBoxContainer.new()
		col.add_child(arrows)
		arrows.add_child(make_button("Previous",func(): scroll.scroll_horizontal=maxi(0,scroll.scroll_horizontal-360)))
		arrows.add_child(make_button("Next",func(): scroll.scroll_horizontal+=360))
	col.add_child(make_button("Continue",overlay.queue_free))
	play_ui_sound("train")
	overlay.modulate.a=0.0
	create_tween().tween_property(overlay,"modulate:a",1.0,0.25)

func add_unlock_card(parent: HBoxContainer, heading: String, detail: String, texture: Texture2D) -> void:
	var card:=VBoxContainer.new()
	card.custom_minimum_size=Vector2(140,130)
	parent.add_child(card)
	var icon:=TextureRect.new()
	icon.texture=texture
	icon.custom_minimum_size=Vector2(130,82)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.add_child(icon)
	var title:=make_label(15)
	title.text=heading
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(title)
	var desc:=make_label(14,Color("f1c776"))
	desc.text=detail
	desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(desc)


func retry_story_checkpoint()->void:
	request_chapter_change(current_chapter_number(),true)

func apply_rank_visual(t:Actor)->void:
	var role:String=t.get_meta("role","warrior")
	var color:String=RANK_LABELS[t.rank-1].to_lower()
	if role in ["warrior","archer"]:
		var frames:SpriteFrames=load("res://data/troops/upgrade_frames/"+role+"_"+color+".tres")
		if frames!=null:t.sprite.sprite_frames=frames
	elif role=="lancer":
		var frames:=t.sprite.sprite_frames.duplicate(true) as SpriteFrames
		for anim in frames.get_animation_names():
			for i in frames.get_frame_count(anim):
				var old:=frames.get_frame_texture(anim,i) as AtlasTexture
				if old==null or old.atlas==null:continue
				var path:=old.atlas.resource_path
				for previous in ["blue","yellow","purple","black"]:
					path=path.replace("/"+previous+"/","/"+color+"/")
				if ResourceLoader.exists(path):
					var tex:=old.duplicate() as AtlasTexture
					tex.atlas=load(path)
					frames.set_frame(anim,i,tex,frames.get_frame_duration(anim,i))
		t.sprite.sprite_frames=frames
	else:t.sprite.modulate=RANK_COLORS[t.rank-1].lightened(0.35)
	t.sprite.play("idle")

func craft_spell(spell:String)->void:
	if slime_essence<2 or not spell_stock.has(spell):return
	slime_essence-=2
	spell_stock[spell]+=1
	village_story.unique("resources","The monastery created a "+spell+" spell.",1)

func cast_spell(spell:String)->void:
	if int(spell_stock.get(spell,0))<=0:return
	spell_stock[spell]-=1
	var allies:Array=troops.duplicate()
	allies.append(hero)
	for t in allies:
		if not is_instance_valid(t) or not t.alive:continue
		match spell:
			"Healing":t.hp=mini(t.max_hp,t.hp+35)
			"Protection":t.set_meta("spell_protection",20.0)
			"Haste":t.set_meta("spell_haste",20.0)
	if spell=="Flame":
		for e in enemies:
			if is_instance_valid(e) and e.alive and e.global_position.distance_to(castle_approach())<700:e.take_damage(30)
	village_story.unique("resources",spell+" spell activated.",1)


func can_afford_building(kind:String)->bool:
	if not SHOP.has(kind):return true
	var item:Dictionary=SHOP[kind]
	return gold>=int(item.gold) and wood>=int(item.wood) and stone>=int(item.stone)

func cancel_placement(announce:bool=true)->void:
	var was_active:=placing!=""
	placing="";move_building=null
	if is_instance_valid(placement_cancel):placement_cancel.hide()
	if was_active and announce:notice("Building placement cancelled.")

func select_building_for_placement(kind:String)->void:
	cancel_placement(false)
	if not can_afford_building(kind):
		notice("Not enough resources for "+SHOP[kind].title+".");return
	placing=kind
	if is_instance_valid(village_story):village_story.before_build(kind)
	shop_overlay.hide()
	building_panel.hide()
	notice("Choose a clear location for "+SHOP[kind].title+". Cancel with Esc or right-click.")

func modal_controls()->Array:
	return [shop_overlay,building_panel,soldier_panel,map_overlay,guide_overlay,mission_overlay,letter_panel,campaign,raid_report_overlay,unlock_overlay,result_panel]

func major_panel_open(except:Node=null)->bool:
	if chapter_loading:return true
	if is_instance_valid(chapter_selector) and chapter_selector.overlay.visible:return true
	if is_instance_valid(pause_menu) and pause_menu.overlay.visible:return true
	for panel in modal_controls():
		if is_instance_valid(panel) and panel!=except and panel.visible:return true
	return false

func close_competing_panels(keep:Node)->void:
	if modal_switching:return
	modal_switching=true
	for panel in modal_controls():
		if is_instance_valid(panel) and panel!=keep and panel.visible:
			if panel==campaign and campaign.in_battle:continue
			panel.hide()
	if is_instance_valid(resource_warning):resource_warning.hide()
	if is_instance_valid(task_toast):task_toast.hide()
	if is_instance_valid(village_story):village_story.panel.hide()
	if is_instance_valid(tutorial_guide):tutorial_guide.hide()
	if is_instance_valid(task_dialogue):task_dialogue.hide()
	modal_switching=false

func setup_exclusive_panels()->void:
	for panel in modal_controls():
		if not is_instance_valid(panel):continue
		panel.visibility_changed.connect(func():
			if panel.visible and not modal_switching:
				close_competing_panels(panel)
				if panel!=shop_overlay:cancel_placement(false))

func is_chapter_unlocked(number:int)->bool:
	return chapter_progress.is_unlocked(number)

func is_chapter_completed(number:int)->bool:
	return chapter_progress.is_completed(number)

func refresh_quick_start()->void:
	if not is_instance_valid(quick_start_button):return
	quick_start_button.disabled=not is_chapter_unlocked(3)
	quick_start_button.text="QUICK START (SKIP I & II)" if not quick_start_button.disabled else "QUICK START · Complete Chapter II first"

func complete_story_chapter(number:int)->void:
	if chapter_progress.mark_completed(number):
		refresh_quick_start()
		if chapter_progress.dirty:
			notice("Chapter complete, but the unlock could not be written. Save a checkpoint.")
		if is_instance_valid(chapter_selector) and chapter_selector.overlay.visible:chapter_selector.refresh_rows()

func current_chapter_number()->int:
	if not chapter_one_complete:return 1
	if not tutorial_done:return 2
	if is_instance_valid(campaign):return clampi(campaign.next_chapter+2,3,10)
	return 2

func chapter_save_path(number:int)->String:
	return (CAMPAIGN_SAVE_PREFIX+"_chapter_%02d.save")%clampi(number,1,10)

func ensure_chapter_checkpoint()->void:
	var number:=current_chapter_number()
	if number<2 or number==chapter_entry or not is_chapter_unlocked(number):return
	if is_instance_valid(campaign) and (campaign.in_battle or campaign.travelling):return
	if wave_preview or not build_jobs.is_empty() or not recruit_queue.is_empty() or not active_raids.is_empty() or attack_hold>0.0:return
	if save_checkpoint(chapter_save_path(number),true):chapter_entry=number

func request_chapter_change(number:int,retry:bool=false)->void:
	if chapter_loading or (restart_scheduled and not retry):return
	if not is_chapter_unlocked(number):
		notice("Chapter locked. Complete the preceding chapter first.");return
	if not retry and phase==Phase.PREPARE and strategic_ready and not cinematic and not chapter_transition_active:
		save_checkpoint(SAVE_FILE,true)
	var req:=FileAccess.open(CHAPTER_REQUEST,FileAccess.WRITE)
	if req==null:
		notice("Could not open the chapter.");return
	req.store_var({"chapter":number,"retry":retry});req.close()
	# Lock every launch control synchronously, before yielding to the renderer.
	var tree:=get_tree()
	var initially_paused:=tree.paused
	show_chapter_loading(number)
	tree.paused=true
	# Give the overlay several rendered frames before synchronous world setup.
	await tree.process_frame
	await tree.process_frame
	await tree.create_timer(0.12,true).timeout
	tree.paused=false
	var error:=tree.reload_current_scene()
	if error!=OK:
		DirAccess.remove_absolute(CHAPTER_REQUEST)
		tree.paused=initially_paused
		finish_chapter_loading()
		notice("Could not open the chapter. Please try again.")

func show_chapter_loading(number:int,continuing:bool=false)->void:
	chapter_loading=true
	if is_instance_valid(chapter_selector):chapter_selector.refresh_rows()
	var screen:=get_tree().root.get_node_or_null("ChapterLoadingScreen")
	if screen==null:
		screen=CHAPTER_LOADING_SCREEN.instantiate()
		get_tree().root.add_child(screen)
	screen.setup(number,continuing)

func finish_chapter_loading()->void:
	var screen:=get_tree().root.get_node_or_null("ChapterLoadingScreen")
	if is_instance_valid(screen):screen.finish()
	chapter_loading=false
	if is_instance_valid(chapter_selector):chapter_selector.refresh_rows()

func request_checkpoint_load()->void:
	if chapter_loading or phase!=Phase.MENU or not FileAccess.file_exists(SAVE_FILE):return
	show_chapter_loading(1,true)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.12,true).timeout
	load_checkpoint()
	finish_chapter_loading()
	# Recover any missed opening from a previous-version checkpoint.
	play_current_chapter_entry()


func play_current_chapter_entry()->void:
	if not is_instance_valid(campaign) or not tutorial_done:return
	if campaign.next_chapter<1 or campaign.next_chapter>=campaign.Story.CHAPTERS.size():return
	if campaign.in_battle or campaign.travelling or campaign.intro_active or chapter_two_thanks_active or dragon_opening_active:return
	if campaign.next_chapter==1 and not campaign.home_defense_done:
		if castle_level<4:return
		chapter_three_shelter_population()
		if chapter_two_thanks_pending:hold_commander_inside()
	if campaign.next_chapter==1 and chapter_two_thanks_pending:await play_chapter_two_thanks()
	if campaign.next_chapter==1 and not campaign.home_defense_done and (not build_jobs.is_empty() or not recruit_queue.is_empty()):return
	await campaign.play_chapter_title(campaign.next_chapter+2)
	if campaign.next_chapter==1 and not campaign.home_defense_done and not campaign.goblin_warning_done and not campaign.goblin_defense_started:
		await campaign.begin_goblin_defense()
	elif campaign.next_chapter==3 and not campaign.orc_defense_done and not campaign.orc_warning_done and not campaign.orc_defense_started:
		await campaign.begin_orc_defense()
	elif campaign.next_chapter==4:
		if dragon_test_countdown<0.0 and not dragon_test_active and phase==Phase.PREPARE:
			await start_dragon_story_defense()
	elif campaign.next_chapter==7 and not campaign.chapter_nine_briefed:
		await campaign.begin_chapter_nine_briefing()
	elif campaign.next_chapter==8 and not campaign.seen_epilogue:
		await campaign.open_epilogue()


func schedule_chapter_retry(reason:String)->void:
	if restart_scheduled:return
	restart_scheduled=true
	phase=Phase.FAILED
	notice(reason+" Restarting this chapter…")
	var col:=result_panel.get_child(0).get_child(0)
	col.get_node("Heading").text="CHAPTER RETRY"
	col.get_node("Subtitle").text="Chapter "+str(current_chapter_number())
	col.get_node("Body").text=reason+"\nRestarting automatically…"
	col.get_child(3).hide()
	result_panel.show()
	await get_tree().create_timer(2.25,false).timeout
	request_chapter_change(current_chapter_number(),true)

func restore_selected_chapter(number:int,retry:bool=false)->void:
	if not is_chapter_unlocked(number):
		finish_chapter_loading()
		notice("Chapter locked. Complete the preceding chapter first.");return
	chapter_loading=true
	if is_instance_valid(chapter_selector):chapter_selector.close()
	if number==1:
		start_intro();finish_chapter_loading();return
	var path:=chapter_save_path(number)
	if FileAccess.file_exists(path):
		load_checkpoint(path)
		if not retry:
			chapter_entry=number
			finish_chapter_loading()
			play_current_chapter_entry()
			return
	else:
		prepare_chapter_start(number)
		save_checkpoint(path,true)
	chapter_entry=number
	if number==7 and chapter_seven_army_target<=0:chapter_seven_army_target=maxi(8,active_troops())
	if number==2:
		# A selected/retried Chapter II starts with the same chapter title and
		# no rescue or kingdom-building objectives are skipped.
		chapter_transition_active=true
		hud.hide()
		chapter_title_layer=CHAPTER_TITLE.new()
		add_child(chapter_title_layer)
		chapter_title_layer.start(audio_enabled,2)
		finish_chapter_loading()
		await chapter_title_layer.completed
		chapter_transition_active=false;hud.show()
		if not village_story.seen.has("village_welcome"):
			tutorial_intro_seen=false
			start_village_welcome()
	elif number==3:
		campaign.hide()
		campaign.journal.hide()
		# A chapter-selection click is a fresh Chapter III entry, including the thank-you dialogue.
		# Migrate a checkpoint accidentally saved after the old V29 theft.
		if campaign.stolen_count>0 and sheep_nodes.is_empty():campaign.return_flock(false)
		campaign.home_defense_done=false
		campaign.goblin_defense_started=false
		campaign.manual_defense_ready=false
		campaign.goblin_warning_done=false
		campaign.formation_prepared=false
		campaign.intro_seen.erase(3)
		chapter_two_thanks_pending=true
		day_cycle.set_elapsed(145.0)
		daylight_label.text=day_cycle.clock_text()
		if castle_level>=4:
			chapter_three_shelter_population()
			hold_commander_inside()
		finish_chapter_loading()
		if castle_level<4:return
		await play_chapter_two_thanks()
		await campaign.play_chapter_title(3,true)
		await campaign.begin_goblin_defense()
	elif number==6:
		campaign.hide();campaign.journal.hide()
		finish_chapter_loading()
		await campaign.play_chapter_title(6,true)
		await start_dragon_story_defense()
	elif number==5:
		campaign.hide();campaign.journal.hide()
		campaign.reset_orc_opening()
		campaign.intro_seen.erase(5)
		day_cycle.set_elapsed(145.0)
		daylight_label.text=day_cycle.clock_text()
		chapter_three_shelter_population()
		hold_commander_inside()
		finish_chapter_loading()
		await campaign.play_chapter_title(5,true)
		await campaign.begin_orc_defense()
	elif number==9:
		campaign.hide();campaign.journal.hide()
		finish_chapter_loading()
		await campaign.play_chapter_title(9,true)
		await campaign.begin_chapter_nine_briefing()
	else:
		campaign.open_journal()
		finish_chapter_loading()
		await campaign.play_chapter_title(number,true)
		if campaign.launch_blocker().is_empty():campaign.start_expedition()

func prepare_chapter_start(number:int)->void:
	# Replays of chapters not reached in the campaign use an independent,
	# ready-to-play starting kingdom rather than editing the campaign save.
	skip_tutorial()
	ensure_commander_house()
	hero.global_position=castle_approach()
	if is_instance_valid(commander_house):
		hero.position=door_threshold(commander_house);commander_home_state="inside";hero.hide()
	if number==2:
		tutorial_done=false;tutorial_step=0
		campaign.next_chapter=0;campaign.viewed=-1
		tutorial_intro_seen=true
		chapter_two_trade_done=false;allied_arrival_pending=false;allied_arrived_count=0;letter_pending=true
		spy_branch=false;spy_revealed=false
		village_story.queue.clear();village_story.seen.clear()
		notice("Chapter II · Build the Kingdom")
		return
	castle_level=4 if number==3 else 5
	castle.set_meta("level",castle_level);castle_max+=150*(castle_level-1);castle_hp=castle_max
	recolor_building(castle,castle_level)
	# Build any missing Chapter II facilities on legal open terrain.
	for kind in SHOP:
		if has_building(kind):continue
		var placed:=false
		for radius in range(360,1760,160):
			for turn in range(16):
				var pt:Vector2=(CASTLE_POS+Vector2.from_angle(TAU*float(turn)/16.0)*radius).snapped(Vector2(32,32))
				placing=kind
				if can_place(pt):
					var b:=register_building(kind,pt)
					update_building_navigation(b);placed=true;break
			if placed:break
	placing=""
	for b in buildings:
		if b.get_meta("kind","") in ["house","barracks"] and not b.get_meta("commander_home",false):
			b.set_meta("level",castle_level);recolor_building(b,castle_level)
	recount_buildings();balance_homes()
	# Ready-made balanced army: at least mission minimum and two ranged troops.
	for t in troops.duplicate():retire_troop(t)
	var roster: Array[String]=["warrior","warrior","warrior","lancer","lancer","archer","archer","archer","monk","monk","cavalry","heavy","axe","axe","archer","warrior"]
	if number==3:
		roster.clear()
		for role in CHAPTER_TWO_TARGETS:
			for i in range(int(CHAPTER_TWO_TARGETS[role])):roster.append(role)
	for i in range(roster.size()):
		var role:String=roster[i]
		if camp_used()+troop_space(role)>camp_capacity():break
		var replay_unit:=recruit_actor(role,current_camp_position()+Vector2((i%5-2)*35,85+floori(float(i)/5)*32),true)
		if number==3 and i<5:replay_unit.set_meta("origin_kingdom","Red Kingdom")
		if number==7:replay_unit.experience=10
	gold=mini(storage,260);wood=mini(storage,220);stone=mini(storage,180);food=mini(food_storage,240)
	chapter_two_trade_done=true;allied_arrival_pending=false;letter_pending=false;letter_index=1
	chapter_two_trade_clue="A broken crown, three seals, and a message: Trust the seal, not the banner."
	chapter_two_trade_soldier="Allied envoy"
	spy_branch=false;spy_revealed=false
	campaign.next_chapter=number-2;campaign.viewed=number-2
	campaign.home_defense_done=number>3;campaign.formation_prepared=false;campaign.goblin_defense_started=false;campaign.goblin_warning_done=number>3;campaign.puzzle_solved=number>8
	campaign.unlocked_epilogue=number>=10;campaign.seen_epilogue=false;campaign.chapter_ten_choice=""
	campaign.witness_seen.clear();campaign.evidence_seen.clear()
	campaign.chapter_eight_roster.clear();campaign.chapter_eight_roster_reviewed=false
	campaign.chapter_eight_traitor_name="";campaign.chapter_eight_traitor_number="";campaign.chapter_eight_escort_done=false;campaign.chapter_eight_confession_done=false;campaign.chapter_eight_judgement_done=false
	campaign.chapter_nine_briefed=number>9
	if number>=8:campaign.witness_seen.assign([0,1,2])
	campaign.intro_seen.clear()
	campaign.child_missing=false
	campaign.reset_orc_opening()
	campaign.checkpoint_chapter=-1
	village_story.queue.clear()

# Chapter III uses the existing editable royal throne room, not the Chapter I intro again.
func play_goblin_royal_audience(chapter:int=3,healer_escort:Actor=null,traitor_escort:Actor=null,confession_only:bool=false,judgement_only:bool=false)->void:
	chapter_transition_active=true
	hud.hide()
	hero.show()
	hero.activity=false
	hero.collision_layer=0;hero.collision_mask=0
	hero.z_index=castle.z_index+2
	hero.global_position=castle_approach()
	hero.play_anim("run")
	var entry:=create_tween().set_parallel(true)
	entry.tween_property(hero,"global_position",castle_door(),0.9)
	if chapter==4 and is_instance_valid(healer_escort):
		healer_escort.show()
		healer_escort.activity=false
		healer_escort.collision_layer=0;healer_escort.collision_mask=0
		healer_escort.z_index=castle.z_index+2
		healer_escort.play_anim("run")
		entry.tween_property(healer_escort,"global_position",castle_door()+Vector2(12,0),0.95)
	await entry.finished
	hero.hide()
	if chapter==4 and is_instance_valid(healer_escort):healer_escort.hide();healer_escort.z_index=0
	make_castle_cloud()
	await animate_castle_cloud(1.0,0.65)
	castle_room_layer=CanvasLayer.new()
	castle_room_layer.layer=50
	add_child(castle_room_layer)
	var container:=SubViewportContainer.new()
	castle_room_layer.add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch=true;container.mouse_filter=Control.MOUSE_FILTER_STOP
	container.focus_mode=Control.FOCUS_ALL
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	viewport.world_2d=World2D.new()
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.gui_disable_input=false
	container.add_child(viewport)
	castle_room=CASTLE_INTERIOR.instantiate()
	castle_room.preview_mode=false
	castle_room.return_audience=true
	castle_room.princess_present=chapter!=3
	castle_room.healer_present=chapter in [3,4]
	castle_room.healer_enters=chapter==4
	castle_room.spy_enters=chapter!=6
	if chapter==11:
		castle_room.reunited_royals=true
		castle_room.elf_guest_present=true
		castle_room.custom_lines=[
			["King Aldren","Our capital is rebuilt, the people are safe, and our brother kingdom is now one with ours.","king",1],
			["King Veyr","We greet the alliance as one Blue Kingdom. Let old rivalries remain in the past.","red_king",1]]
		match campaign.chapter_ten_choice:
			"elara":
				castle_room.custom_lines.append_array([
					["Royal announcement","The Commander has accepted Princess Elara’s marriage offer.","king",1],
					["Princess Elara","Thank you. We will celebrate with both royal families.","princess",3],
					["Princess Rhea","I respect the decision. Our family and our kingdoms remain united.","red_princess",1]])
			"rhea":
				castle_room.custom_lines.append_array([
					["Royal announcement","The Commander has accepted Princess Rhea’s marriage offer.","king",1],
					["Princess Rhea","Thank you. May both families celebrate together.","red_princess",3],
					["Princess Elara","I respect the decision. The peace of our people comes first.","princess",1]])
			_:
				castle_room.custom_lines.append_array([
					["Royal announcement","The Commander has chosen to remain unmarried and continue serving the kingdom.","king",1],
					["Princess Elara","We respect that decision.","princess",1],
					["Princess Rhea","To a peaceful future for all of us.","red_princess",1]])
		castle_room.custom_lines.append_array([
			["Queen Sylva","Greetings from the northern forest. I bring the elves’ goodwill and an agreement of lasting friendship.","elf_guest",1],
			["King Veyr","We welcome you as friends. The former Red Kingdom will honor the renewed treaty.","red_king",1],
			["King Aldren","No more broken alliances. Trade, travel and friendship will connect the islands again.","king",3],
			["Commander","The kingdom is ready for a new beginning.","player",2]])
	elif chapter==10:
		castle_room.reunited_royals=true
		castle_room.custom_lines=[
			["King Aldren","Welcome home, Commander. The capital has surrendered and the two lands are united as the Blue Kingdom.","king",1],
			["King Veyr","My brother and I will live here together. I regret dividing our family and the islands.","red_king",2],
			["King Aldren","We will rebuild in peace, brother. Let the kingdom celebrate our renewed alliance.","king",3],
			["Princess Elara","Commander, you saved our kingdom. I would like to offer my hand in marriage.","princess",3],
			["Princess Rhea","Wait, Elara! I wish to offer my hand in marriage to the Commander as well.","red_princess",3],
			["Princess Elara","No, I asked him first!","princess",2],
			["Princess Rhea","Then let him decide! He should have a choice.","red_princess",2],
			["King Aldren","Both of you, please. The Commander must be free to make his own decision.","king",1],
			["Commander","I appreciate both offers. I will give my answer after the celebration.","player",2]]
	elif chapter==3:
		castle_room.custom_lines=[
			["King Aldren","Welcome home, Commander. I hear the flock is safe.","king",1],
			["Commander","Yes, Your Majesty. We also found weapons made from redwood in the goblin camp.","player",1],
			["King Aldren","The Red Kingdom? We must investigate before drawing conclusions.","king",2],
			["Commander","Where is Princess Elara?","player",1],
			["King Aldren","I have terrible news. Elara has been poisoned. She is resting under the healer's care.","king",2],
			["Royal healer","We need moonleaf, a rare herb protected by the elves of the northern forest. Take a healer with your expedition.","healer",1],
			["Commander","I will find the moonleaf and bring it home.","player",2]]
	elif chapter==4:
		castle_room.custom_lines=[
			["Royal healer","The moonleaf worked. Princess Elara is recovering.","healer",1],
			["Princess Elara","Thank you, Commander. I feel much stronger.","princess",3],
			["Commander","Sylva told us the Red Kingdom demanded that the elves withhold moonleaf from us.","player",1],
			["King Aldren","How could they have known that Elara would need it?","king",2],
			["Commander","Someone within our kingdom may have betrayed us. We must investigate carefully.","player",2],
			["King Aldren","Find the truth, but accuse no one until we have proof.","king",3]]
	elif chapter==9:
		castle_room.custom_lines=[
			["King Aldren","Commander, the truth is known at last. The Red Kingdom intended to turn our allies against us and invade while our defenses were weakened.","king",2],
			["Princess Elara","Our messengers will carry the recovered evidence to the other islands. The goblins, elves and orcs must know who deceived them.","princess",1],
			["Commander","The army has been restored. We will prepare the final expedition to the Red Kingdom.","player",1],
			["King Aldren","I will lead this expedition beside you. We will confront King Veyr and put an end to this war.","king",3],
			["King Aldren","Strengthen the castle to Level 5. Assemble at least eight soldiers, with enough supplies and support for the expedition.","king",1],
			["Commander","Understood, Your Majesty. We will assemble the army before departing.","player",2]]
	elif chapter==8:
		castle_room.traitor_present=true
		castle_room.traitor_already_present=confession_only or judgement_only
		castle_room.traitor_name=campaign.chapter_eight_traitor_name
		if is_instance_valid(traitor_escort):
			castle_room.traitor_frames=traitor_escort.sprite.sprite_frames
		else:
			# Old custody checkpoints retain the soldier's public unit type.
			var role_key:="warrior"
			for record in campaign.chapter_eight_roster:
				if str(record.name)!=campaign.chapter_eight_traitor_name:continue
				for k in ROLE_NAMES:
					if ROLE_NAMES[k]==record.role:role_key=str(k);break
				break
			var visual_sample:Node=UNIT_SCENES[role_key].instantiate()
			castle_room.traitor_frames=visual_sample.get_node("AnimatedSprite2D").sprite_frames
			visual_sample.free()
		var suspect_name:String=campaign.chapter_eight_traitor_name
		castle_room.custom_lines=[]
		if not confession_only and not judgement_only:
			castle_room.custom_lines.append_array([
				["Royal Guard","Your Majesty, we have brought "+suspect_name+" before the council.","officer",0],
				["Commander","The registry number matches the forged orders and the gate ledger. This soldier is the courier we have been looking for.","player",1]])
		if not judgement_only:
			castle_room.custom_lines.append_array([
				["King Aldren","The evidence is clear. Tell us who ordered you to betray the Blue Kingdom.","king",2],
				[suspect_name,"I served the Red Kingdom. North was my alias. Their court ordered me to infiltrate your army and deliver forged orders.","traitor",1],
				["Commander","Were the events on the other islands connected to those orders?","player",2],
				[suspect_name,"Yes. The Red Kingdom supplied redwood weapons to the goblins and encouraged the raid on your flock. It was meant to strain your defenses.","traitor",1],
				[suspect_name,"The warning sent to the elves was part of the same plot. They were told to refuse moonleaf, hoping you would turn against the forest.","traitor",1],
				["Princess Elara","And the orcs? My kidnapping was planned too?","princess",2],
				[suspect_name,"The orcs were promised a bargain in exchange for distracting your army and taking you to the eastern island.","traitor",1],
				[suspect_name,"The dragon's harness bore the Red Kingdom's mark. They unleashed the dragon to weaken your army and damage the village.","traitor",1],
				["Commander","So the broken alliance was their doing. They wanted us to exhaust ourselves fighting the other islands.","player",2],
				[suspect_name,"That was the plan. Once the Blue Kingdom was weakened, the Red Kingdom intended to invade. The letter your scout recovered was genuine.","traitor",1],
				["King Aldren","Record this confession with the recovered documents. The council will now decide the judgement and our response to the Red Kingdom.","king",2]])
		# The royal sentence is spoken only. No execution is shown or simulated.
		castle_room.custom_lines.append_array([
			["King Aldren","The evidence and your confession establish your guilt. For treason against the Blue Kingdom, I sentence you to death.","king",2],
			["King Aldren","Guards, take the prisoner away. Carry out the sentence away from the court.","king",2],
			["Princess Elara","The Red Kingdom tried to divide every island. We must warn the other rulers and put an end to this conflict.","princess",2],
			["King Aldren","Commander, prepare our soldiers for the expedition to the Red Kingdom. I will march with you.","king",3],
			["Commander","We will be ready, Your Majesty.","player",2]])
	elif chapter==7:
		castle_room.custom_lines=[
			["King Aldren","Commander, are our people and our defenses ready again?","king",1],
			["Commander","The damaged buildings have been restored. Our army is back to strength, and our soldiers have been promoted.","player",1],
			["Commander","Our reserves now hold %d gold, %d wood, %d stone and %d food." % [gold,wood,stone,food],"player",1],
			["King Aldren","The council reports a forged royal seal on the orders sent to the other kingdoms.","king",2],
			["Princess Elara","The gate records and the recovered dispatch may reveal who helped the Red Kingdom from inside our own walls.","princess",2],
			["King Aldren","Commander, examine the records with us. We must uncover the traitor before we march.","king",3]]
	elif chapter==6:
		castle_room.custom_lines=[
			["King Aldren","Commander, welcome back. The dragon has been defeated.","king",1],
			["Commander","Your Majesty, we must assess the damage to our kingdom.","player",1],
			["King Aldren","Council heads, give us your reports.","king",2],
			["Military Head","Your Majesty, %d soldiers fell and %d survived. We must prepare the army for the next threat." % [raid_last_report.get("lost",[]).size(),raid_last_report.get("survived",[]).size()],"woman",2],
			["Military Head","Commander, promote at least %d soldiers to Corporal (yellow rank) or higher. You do not need to upgrade the entire army." % chapter_seven_rank_goal(),"woman",0],
			["Rowan · Head of Resources","Our remaining reserves: %d gold, %d wood, %d stone and %d food. We need to replenish our supplies." % [gold,wood,stone,food],"resources",2],
			["Garrick · Head of Workers","%d buildings require repair. We must restore civilian services." % chapter_seven_damaged_count(),"workers",3],
			["Royal Guard","Your Majesty, our scout has returned from the Red Kingdom with an urgent letter.","officer",0],
			["Royal Guard","The scout’s letter confirms that the Red Kingdom is preparing to attack the Blue Kingdom.","officer",3],
			["King Aldren","Their preparations leave us little time. Restore our kingdom. We must be ready to confront the Red Kingdom.","king",2]]
	else:
		castle_room.custom_lines=[
			["King Aldren","Elara! You are safe. Commander, thank you.","king",1],
			["Princess Elara","The orcs were transporting a harness under red banners toward the southern volcano.","princess",2],
			["Commander","The harness may be meant for the dragon. We must protect our kingdom.","player",2],
			["King Aldren","Elara, remain safely inside the castle. Commander, prepare our defenses.","king",2]]
	viewport.add_child(castle_room)
	castle_room.get_node("DialogueAudio").volume_db=-80.0 if not audio_enabled else -20.0+sound_effect_adjustment_db
	container.grab_focus()
	castle_cloud_layer.hide()
	await castle_room.completed
	castle_cloud.material.set_shader_parameter("cover",1.0)
	castle_cloud_layer.show()
	castle_room_layer.queue_free()
	hero.global_position=castle_door()
	hero.show()
	hero.play_anim("run")
	camera.position=castle_approach()
	camera.zoom=Vector2.ONE*1.45
	camera.reset_smoothing()
	await animate_castle_cloud(0.0,0.65)
	castle_cloud_layer.queue_free();castle_cloud_layer=null;castle_cloud=null
	var depart:=create_tween()
	depart.tween_property(hero,"global_position",castle_approach(),0.9)
	await depart.finished
	hero.z_index=0;hero.play_anim("idle");hero.activity=false
	overview=true;camera_goal=clamp_camera(castle_approach(),strategic_zoom)
	camera.position=camera_goal;camera.zoom=Vector2.ONE*strategic_zoom
	commander_home_state="returning"
	clear_walk(hero)
	if chapter==6:
		# Keep the transition locked from the audience through the actual title.
		# VI is also a direct-entry chapter, so its victory advances progress
		# even when the player used that entry instead of completing I–V.
		if chapter_progress.highest_completed<5:
			chapter_progress.merge_completed(6)
			refresh_quick_start()
		else:complete_story_chapter(6)
		campaign.next_chapter=5
		campaign.viewed=5
		campaign.journal.hide()
		campaign.hide()
		campaign.intro_seen.erase(7)
		while campaign.intro_active and is_instance_valid(chapter_title_layer):
			await get_tree().process_frame
		campaign.intro_active=false
		# Give the exterior one rendered frame before the title overlay.
		await get_tree().process_frame
		await campaign.play_chapter_title(7,true)
		commander_home_state=""
		clear_dragon_reserves()
		chapter_transition_active=false
		hud.show()
		ensure_chapter_checkpoint()
		update_hud()
		return
	if chapter==11:
		await play_final_credits()
	chapter_transition_active=false
	hud.show()

func play_final_credits()->void:
	hud.hide()
	var finale_zoom:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	finale_zoom.tween_property(camera,"zoom",Vector2.ONE*strategic_zoom*0.8,3.0)
	await finale_zoom.finished
	kingdom_intro=KINGDOM_CINEMATIC.new()
	add_child(kingdom_intro)
	kingdom_intro.start(self)
	await kingdom_intro.completed
	var credits:=CanvasLayer.new()
	credits.layer=230
	add_child(credits)
	var backdrop:=ColorRect.new()
	credits.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color=Color("17120e")
	var message:=Label.new()
	backdrop.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size",36)
	message.add_theme_color_override("font_color",Color("f4d18a"))
	message.text="Thank you for playing\n\nGame Developer — Jumid Brahma"
	await get_tree().create_timer(5.0).timeout
	var fade:=create_tween()
	fade.tween_property(message,"modulate:a",0.0,0.8)
	fade.parallel().tween_property(backdrop,"color",Color.BLACK,0.8)
	await fade.finished
	credits.queue_free()
	camera.zoom=Vector2.ONE*strategic_zoom

func hold_commander_inside()->void:
	if not is_instance_valid(commander_house):ensure_commander_house()
	if is_instance_valid(commander_house):
		hero.global_position=door_threshold(commander_house)
		hero.hide()
		hero.z_index=0
		commander_home_state="inside"
		clear_walk(hero)
		set_commander_movement(false)
		overview=true

func play_chapter_two_thanks()->void:
	if chapter_two_thanks_active or not chapter_two_thanks_pending:return
	chapter_two_thanks_active=true
	campaign.hide()
	hud.show()
	show_dialogue([
		["Garrick · Head of Workers","Thank you, Commander. Our village stands strong again.","workers",1],
		["Mira · Head of Economy","Our people are prospering because of your leadership.","economy",1],
		["Rowan · Head of Resources","We have enough supplies for the days ahead. Thank you, Commander.","resources",1]])
	while dialogue.visible:await get_tree().process_frame
	chapter_two_thanks_pending=false
	chapter_two_thanks_active=false
	village_story.seen["chapter_two_gratitude"]=true
	# The Chapter III retry begins at its own title, not the finished Chapter II gratitude scene.
	if save_checkpoint(chapter_save_path(3),true):chapter_entry=3

var story_music_tween:Tween
func set_story_music(active:bool)->void:
	if not is_instance_valid(battle_music) or not is_instance_valid(music_player):return
	if story_music_tween!=null and story_music_tween.is_running():story_music_tween.kill()
	if active and audio_enabled and not battle_music.playing:battle_music.play()
	story_music_tween=create_tween().set_parallel(true)
	story_music_tween.tween_property(battle_music,"volume_db",invasion_music_db if active else -60.0,1.35)
	story_music_tween.tween_property(music_player,"volume_db",-60.0 if active else background_music_db,1.35)
	if not active:story_music_tween.chain().tween_callback(func():
		if is_instance_valid(battle_music) and battle_music.volume_db<=-59.0:battle_music.stop())

# Shared entry for the natural Chapter V victory and Chapter VI replay.
func start_dragon_story_defense()->void:
	if dragon_opening_active or dragon_test_active or dragon_test_countdown>=0.0:return
	dragon_opening_active=true
	campaign.hide();campaign.journal.hide()
	ensure_chapter_checkpoint()
	show_dialogue([
		["Lancer","Your Majesty! A dragon has been spotted approaching from the south.","scout",2],
		["King Aldren","Shelter the villagers. Commander, you have thirty seconds to prepare our defenses!","king",2],
		["Military officer","Deploy soldiers where you need them. Archers and siege weapons can reach the dragon in flight.","officer",2]])
	while dialogue.visible:await get_tree().process_frame
	dragon_opening_active=false
	begin_dragon_test()

func begin_dragon_test()->void:
	if dragon_test_active or dragon_test_countdown>=0.0:return
	retaliation_pending=0
	dragon_battle_members.clear()
	dragon_story_boss=null
	dragon_test_countdown=DRAGON_PREPARATION_SECONDS
	chapter_three_shelter_population()
	# Start in Kingdom view so the player can prepare. Tab remains available.
	set_player_view(true,false)
	play_ui_sound("bell")
	notice("The dragon is approaching! You have 30 seconds to prepare.")
	update_hud()

func update_dragon_preparation(delta:float)->void:
	if phase!=Phase.PREPARE or chapter_transition_active or cinematic or dialogue.visible:return
	dragon_test_countdown=maxf(0.0,dragon_test_countdown-delta)
	if dragon_test_countdown<=0.0:launch_dragon_test()

func register_dragon_defender(t:Actor)->void:
	if not is_instance_valid(t) or not t.alive or t.has_meta("raid_session"):return
	var record:Dictionary=snapshot_raid_unit(t)
	# Preserve stationed tower guards and restore ground troops to their
	# pre-invasion patrol destinations or camps after victory.
	var state:String=record.state
	record["marched"]=state not in ["tower","climb","descend","tower_wait"]
	if state=="deploy":record.state="patrol"
	elif state!="patrol" and record.marched:record.state="camp"
	dragon_battle_members[t.get_instance_id()]=record

func launch_dragon_test()->void:
	if dragon_test_active:return
	dragon_test_countdown=-1.0
	chapter_seven_army_target=maxi(8,active_troops())
	dragon_battle_members.clear()
	for t in troops:register_dragon_defender(t)
	dragon_test_active=true
	active_wave_faction="dragon"
	# Spawn just south of the outer village, rather than at the distant
	# defense marker. The airborne dragon heads directly for a structure.
	var target:Vector2=dragon_story_attack_goal(ENEMY_APPROACH["dragon"])
	wave_entry=target+Vector2(0,310)
	dragon_story_boss=spawn_faction_enemy("dragon",wave_entry,false,true)
	phase=Phase.WAVE
	set_story_music(true)
	play_ui_sound("bell")
	notice("The Last Dragon is attacking the village!")
	update_hud()
