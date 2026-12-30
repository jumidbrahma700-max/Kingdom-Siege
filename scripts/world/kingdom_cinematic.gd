extends Node
signal completed
## Live in-engine cinematic. The simulation continues; only camera, HUD and
## music are overridden. Never plays a prerecorded gameplay video.
const DURATION := 38.0
const TITLE_START := 2.8
const TITLE_END := 23.0
const TITLE_FPS := 15.0
const PAGE_FRAMES := 15
const LAST_FRAME := 224
const FRAME_SIZE := Vector2(768,432)
var game: Node2D
var elapsed := 0.0
var active := false
var ui_root: Control
var title_layer: CanvasLayer
var title_rect: TextureRect
var title_atlas := AtlasTexture.new()
var current_page := -1
var requested_pages: Dictionary = {}
var soundtrack: AudioStreamPlayer
var normal_volume := -19.0
var original_limits: Array[int] = []
var original_smoothing := true
var original_island_mode: int
var original_island_visible := false
var islands: Node2D

func page_path(page: int) -> String:
	return "res://assets/cinematic/title_%02d.png" % page

func request_page(page: int) -> void:
	if page > LAST_FRAME / PAGE_FRAMES or requested_pages.has(page): return
	var path := page_path(page)
	if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
		requested_pages[page] = true

func start(g: Node2D) -> void:
	game=g
	active=true
	game.kingdom_cinematic_active=true
	game.wave_camera_locked=true
	ui_root=game.hud.get_child(0)
	var cam: Camera2D=game.camera
	original_limits=[cam.limit_left,cam.limit_top,cam.limit_right,cam.limit_bottom]
	original_smoothing=cam.position_smoothing_enabled
	cam.position_smoothing_enabled=false
	cam.limit_left=-100000
	cam.limit_top=-100000
	cam.limit_right=100000
	cam.limit_bottom=100000
	islands=game.map_layout.get_node("EnemyIslands")
	original_island_mode=islands.process_mode
	original_island_visible=islands.visible
	islands.show()
	islands.process_mode=Node.PROCESS_MODE_INHERIT
	title_layer=CanvasLayer.new()
	title_layer.layer=20
	add_child(title_layer)
	var blocker:=Control.new()
	title_layer.add_child(blocker)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter=Control.MOUSE_FILTER_STOP
	title_rect=TextureRect.new()
	blocker.add_child(title_rect)
	title_rect.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_rect.offset_left=-384
	title_rect.offset_right=384
	title_rect.offset_top=-216
	title_rect.offset_bottom=216
	title_rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	title_rect.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_rect.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	title_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_rect.modulate=Color(1.10,1.06,0.98,1.0)
	title_rect.hide()
	title_atlas.filter_clip=true
	request_page(0)
	request_page(1)
	normal_volume=game.music_player.volume_db
	soundtrack=AudioStreamPlayer.new()
	add_child(soundtrack)
	soundtrack.stream=load("res://assets/cinematic/reference_audio.ogg")
	soundtrack.volume_db=-80.0
	if game.audio_enabled:
		soundtrack.play()
	update_shot(0.0)

func update_shot(t: float) -> void:
	var cam: Camera2D=game.camera
	var u:=clampf((t-0.65)/14.35,0,1)
	if t>=23.0: u=1.0-clampf((t-23.0)/14.35,0,1)
	var ease:=u*u*(3.0-2.0*u)
	var start_point: Vector2=game.VILLAGE_VIEW
	cam.position=start_point.lerp(Vector2(3352,-1968),ease)
	var zoom_value:=exp(lerpf(log(0.80),log(0.0403917),ease))
	cam.zoom=Vector2.ONE*zoom_value
	cam.force_update_scroll()
	ui_root.modulate.a=1.0-smoothstep(0.6,2.8,t)+smoothstep(34.8,37.2,t)
	if t>=TITLE_START and t<TITLE_END:
		var frame:=mini(LAST_FRAME,floori((t-TITLE_START)*TITLE_FPS))
		var page:=floori(float(frame)/PAGE_FRAMES)
		# Never block the render/physics thread waiting for a title atlas.
		# Consume older completed requests so fast-forwarding does not retain pages.
		for old_page in requested_pages.keys():
			if old_page>=page: continue
			var old_path:=page_path(old_page)
			var old_status:=ResourceLoader.load_threaded_get_status(old_path)
			if old_status==ResourceLoader.THREAD_LOAD_LOADED:
				ResourceLoader.load_threaded_get(old_path)
				requested_pages.erase(old_page)
			elif old_status in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
				requested_pages.erase(old_page)
		if current_page!=page:
			request_page(page)
			var path:=page_path(page)
			if requested_pages.has(page):
				var status:=ResourceLoader.load_threaded_get_status(path)
				if status==ResourceLoader.THREAD_LOAD_LOADED:
					var texture:=ResourceLoader.load_threaded_get(path) as Texture2D
					requested_pages.erase(page)
					if texture!=null:
						title_atlas.atlas=texture
						title_rect.texture=title_atlas
						current_page=page
				elif status in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
					requested_pages.erase(page)
		request_page(page+1)
		if current_page==page:
			var cell:=frame%PAGE_FRAMES
			title_atlas.region=Rect2(Vector2(cell%5,floori(float(cell)/5))*FRAME_SIZE,FRAME_SIZE)
		# Hold the last valid title frame while waiting for a page, rather than freezing.
		if current_page>=0:
			title_rect.modulate.a=smoothstep(TITLE_START,TITLE_START+0.18,t)*(1.0-smoothstep(21.2,23.0,t))
			title_rect.show()
	else:
		title_rect.hide()
	if game.audio_enabled:
		var blend:=clampf(t/3.0,0,1)*(1.0-clampf((t-34.0)/4.0,0,1))
		game.music_player.volume_db=normal_volume+linear_to_db(maxf(0.0001,cos(blend*PI/2.0)))
		soundtrack.volume_db=-5.0+linear_to_db(maxf(0.0001,sin(blend*PI/2.0)))

func advance(delta: float) -> void:
	if not active: return
	elapsed=minf(DURATION,elapsed+delta)
	update_shot(elapsed)
	if elapsed>=DURATION: finish()

func finish() -> void:
	if not active: return
	active=false
	var cam: Camera2D=game.camera
	cam.limit_left=original_limits[0]
	cam.limit_top=original_limits[1]
	cam.limit_right=original_limits[2]
	cam.limit_bottom=original_limits[3]
	cam.position_smoothing_enabled=original_smoothing
	game.strategic_zoom=0.80
	game.camera_goal=game.VILLAGE_VIEW
	cam.position=game.VILLAGE_VIEW
	cam.zoom=Vector2.ONE*0.80
	cam.reset_smoothing()
	cam.force_update_scroll()
	ui_root.modulate.a=1.0
	game.music_player.volume_db=normal_volume
	soundtrack.stop()
	islands.visible=original_island_visible
	islands.process_mode=original_island_mode
	game.wave_camera_locked=false
	game.kingdom_cinematic_active=false
	game.update_hud()
	completed.emit()
	title_layer.queue_free()
	# Release consumed and pending image references without blocking on exit.
	title_atlas.atlas=null
	while not requested_pages.is_empty() and is_inside_tree():
		for page in requested_pages.keys():
			var path:=page_path(page)
			var status:=ResourceLoader.load_threaded_get_status(path)
			if status==ResourceLoader.THREAD_LOAD_LOADED:
				ResourceLoader.load_threaded_get(path)
				requested_pages.erase(page)
			elif status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				requested_pages.erase(page)
		if not requested_pages.is_empty(): await get_tree().process_frame
	queue_free()
