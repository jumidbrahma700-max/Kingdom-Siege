extends Control
const TUTORIAL_ARROW=preload("res://assets/spritesheets/ui/icons/TutorialArrow.png")
var practice_page:=0
## A non-blocking tutorial that points to real controls and valid map targets.
## Existing action counters determine progress; no fake clicks or resources.
var game: Node2D
var panel: PanelContainer
var heading: Label
var body: Label
var next_button: Button
var headline := ""
var message := ""
var target := Rect2()
var has_target := false
var intro_page := 0
var advanced_page := 0
var did_intro := false
var advanced_finished := false
var atlas_hint_seen := false
var clock := 0.0
var point_cache := Vector2.INF
var point_mode := ""
var point_timer := 0.0
var point_offsets: Array[Vector2] = []
var point_center := Vector2.INF
var point_revision := -1
var point_zoom := Vector2.ZERO
var point_ignore := -1

func setup(g: Node2D) -> void:
	game=g
	for y in range(-12,13):
		for x in range(-16,17):
			point_offsets.append(Vector2(x,y)*32.0)
	point_offsets.sort_custom(func(a: Vector2,b: Vector2) -> bool:
		return a.distance_squared_to(Vector2(110,150))<b.distance_squared_to(Vector2(110,150)))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=50
	panel=PanelContainer.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("172b35ed")
	style.border_color=Color("f2c96b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.content_margin_left=13
	style.content_margin_right=13
	style.content_margin_top=10
	style.content_margin_bottom=10
	panel.add_theme_stylebox_override("panel",style)
	add_child(panel)
	var column:=VBoxContainer.new()
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	heading=Label.new()
	heading.mouse_filter=Control.MOUSE_FILTER_IGNORE
	heading.add_theme_color_override("font_color",Color("f2c96b"))
	heading.add_theme_font_size_override("font_size",17)
	column.add_child(heading)
	body=Label.new()
	body.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.custom_minimum_size=Vector2(318,0)
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size",15)
	column.add_child(body)
	next_button=Button.new()
	next_button.text="Next"
	next_button.pressed.connect(next_page)
	column.add_child(next_button)
	hide()

func next_page() -> void:
	if not game.tutorial_intro_seen:
		intro_page+=1
		if intro_page>=3:
			game.tutorial_intro_seen=true
			did_intro=true

	else:
		advanced_page+=1
		if advanced_page>=4: advanced_finished=true

func button_rect(control: Control) -> Rect2:
	if is_instance_valid(control) and control.is_visible_in_tree():
		return control.get_global_rect()
	return Rect2()

func bottom_rect(i: int) -> Rect2:
	if game.bottom.get_child_count()>i:
		return button_rect(game.bottom.get_child(i))
	return Rect2()

func find_button(prefix: String) -> Rect2:
	for child in game.building_column.get_children():
		if child is Button and child.text.begins_with(prefix):
			return button_rect(child)
	return Rect2()

func world_rect(point: Vector2, size_pixels: Vector2=Vector2(54,54)) -> Rect2:
	var screen:=get_viewport().get_canvas_transform()*point
	var vp:=get_viewport_rect().size
	screen=screen.clamp(Vector2(30,85),vp-Vector2(30,110))
	return Rect2(screen-size_pixels/2.0,size_pixels)

func suggested_point(mode: String) -> Vector2:
	var center: Vector2=game.camera.get_screen_center_position().snapped(Vector2(32,32))
	var ignore_id: int=game.move_building.get_instance_id() if is_instance_valid(game.move_building) else -1
	if mode==point_mode and point_timer>0.0 and center==point_center and game.navigation_revision==point_revision and game.camera.zoom==point_zoom and point_ignore==ignore_id:
		return point_cache
	point_timer=0.5
	point_mode=mode
	point_center=center
	point_revision=game.navigation_revision
	point_zoom=game.camera.zoom
	point_ignore=ignore_id
	point_cache=Vector2.INF
	var transform:=get_viewport().get_canvas_transform()
	# Already sorted by preference: stop on the first valid visible candidate.
	for offset in point_offsets:
		var at:=center+offset
		if not Rect2(280,100,660,450).has_point(transform*at): continue
		if mode=="deploy":
			if not game.valid_ground(at): continue
		elif not game.can_place(at,game.move_building): continue
		if mode=="relocate" and is_instance_valid(game.move_building) and at.distance_to(game.move_building.position)<130: continue
		point_cache=at
		break
	return point_cache

func can_suggest_relocation(n: Node2D) -> bool:
	if not is_instance_valid(n) or n==game.castle or n.get_meta("under_construction",false): return false
	if n.get_meta("kind","") in ["barracks","archery","farm"]: return false
	if n.get_meta("kind","")=="house" and (game.houses-1)*20<game.population()+game.active_troops(): return false
	for t in game.troops:
		if is_instance_valid(t) and t.alive and t.has_meta("tower") and t.get_meta("tower")==n: return false
	return true

func show_hint(title: String, description: String, rect: Rect2=Rect2(), next:=false) -> void:
	headline=title
	message=description
	target=rect
	has_target=rect.has_area()
	show()
	var label_text: String="Done" if (not game.tutorial_intro_seen and intro_page==2) or (game.tutorial_done and advanced_page==3) else "Next"
	if heading.text!=title or body.text!=description or next_button.visible!=next or next_button.text!=label_text:
		heading.text=title
		body.text=description
		next_button.visible=next
		next_button.text=label_text
		panel.reset_size()
	var vp:=get_viewport_rect().size
	var desired:=Vector2(450,115)
	if has_target:
		var center:=target.get_center()
		desired=Vector2(center.x-170,target.end.y+42)
		if center.y>vp.y*0.5: desired.y=target.position.y-panel.size.y-42
		if center.x<300: desired.x=target.end.x+30
		elif center.x>950: desired.x=target.position.x-panel.size.x-30
	panel.position=desired.clamp(Vector2(12,12),vp-panel.size-Vector2(12,12))
	queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(game): return
	clock+=delta
	point_timer-=delta
	if game.kingdom_cinematic_active or game.dialogue.visible or game.cinematic or game.guide_overlay.visible or game.mission_overlay.visible or game.menu.visible or (is_instance_valid(game.letter_panel) and game.letter_panel.visible):
		hide()
		return
	# Forest movement and encounter coaching.
	if game.phase==game.Phase.APPROACH:
		show_hint("Find Princess Elara","WASD / arrow keys: move toward the clearing. Follow the forest path.",world_rect(game.RESCUE_POS))
		return
	if game.phase==game.Phase.RESCUE:
		show_hint("Rescue the princess","Move near a goblin and press Space to attack. Hold Q to guard.")
		return
	if game.phase==game.Phase.ESCORT:
		if game.escort_arrived:
			show_hint("Meet King Aldren","Walk toward the king to begin the royal meeting.",world_rect(game.king.global_position))
		else:
			show_hint("Follow the princess","Stay close to Elara on the road. She waits if you fall behind and finds a safe route around obstacles.",world_rect(game.princess.global_position))
		return
	if game.practice_active and game.phase==game.Phase.WAVE:
		show_hint("Practice invasion","Five goblins are attacking. Use Troops to deploy patrols near the castle. Place archers on towers, and recall units after the attack.")
		return
	if game.phase!=game.Phase.PREPARE or not game.strategic_ready or game.wave_preview:
		hide()
		return
	if game.map_overlay.visible:
		if game.red_scout.visible or (is_instance_valid(game.scout_overlay) and game.scout_overlay.visible):
			atlas_hint_seen=true
			hide()
		elif did_intro and not atlas_hint_seen:
			show_hint("Explore the world atlas","Use the Scout buttons to inspect enemy islands, or click the Red Kingdom marker. Close the atlas when finished.",button_rect(game.atlas_red_marker))
		else: hide()
		return
	if not game.tutorial_intro_seen:
		match intro_page:
			0: show_hint("Your kingdom resources","Gold, wood, stone and food are used to build and train. Bars show storage limits; houses provide population space.",button_rect(game.resource_panel),true)
			1: show_hint("Your builders","Two workers gather supplies and deliver them to storage. Click deposits to assign a worker, or Workers to assign individual tasks. Builders construct and demolish.",bottom_rect(3),true)
			_: show_hint("Move around the kingdom","Pan by moving the pointer to the screen edge or dragging with the middle mouse button. Pinch or scroll to zoom. Click buildings to inspect them. Only ramps connect different elevations.",Rect2(),true)
		return
	if game.tutorial_done:
		if did_intro and not advanced_finished:
			match advanced_page:
				0: show_hint("Upgrade your castle","Click the castle to inspect upgrade costs, recruit workers or repair it. Upgrade levels unlock stronger troops and buildings.",world_rect(game.castle.global_position+Vector2(0,-100)),true)
				1: show_hint("Manage your army","Select a deployed soldier to Recall them; returning troops patrol at camp. Surviving troops gain XP and can be upgraded. Archers can be assigned to towers.",bottom_rect(4),true)
				2: show_hint("Missions and raids","Tasks lists rewards and scout missions. The invasion timer is now running: guard the farm and castle before the first faction arrives.",bottom_rect(7),true)
				_: show_hint("You are ready, Chief","Open GUIDE or press F1 any time to review all controls, resources, buildings, troops, combat and the world map.",bottom_rect(6),true)
		else: hide()
		return
	if game.tutorial_step==6:
		var total:=ceili(game.practice_countdown)
		var tower:Node2D=game.tower_nodes[0] if not game.tower_nodes.is_empty() else null
		if total>13:
			show_hint("7 / 7 · Tower defence","Archer cards can be dropped onto towers. Each tower upgrade adds one slot. Goblins arrive automatically in %ds." % total,world_rect(tower.global_position+Vector2(0,-100)) if tower!=null else Rect2())
		else:
			show_hint("7 / 7 · Patrol positions","Deploy a warrior card to clear ground for patrol duty. Five goblins are leaving the western island in %ds. Defeat them to finish the tutorial." % total,bottom_rect(1))
		return

	match game.tutorial_step:
		0:
			show_hint("1 / 7 · Gather supplies","Workers gather automatically. Click a tree or deposit, then Assign worker, to choose the resource. Collect 10 resources.",bottom_rect(3))
		1:
			if game.shop_overlay.visible:
				show_hint("2 / 7 · Choose a building","Click House for extra housing. Its gold and wood cost is shown on the card.",button_rect(game.shop_items["house"]))
			elif game.placing!="" and game.placing!="relocate":
				var at:=suggested_point("build")
				show_hint("2 / 7 · Build here","Click the indicated clear ground (or any valid green placement). The timer starts immediately while a builder travels to the site.",world_rect(at) if at!=Vector2.INF else Rect2())
			elif not game.build_jobs.is_empty():
				var n: Node2D=game.build_jobs[0].node
				show_hint("2 / 7 · Construction","Your builder is travelling or constructing. Watch the progress bar above the building.",world_rect(n.global_position+Vector2(0,-65)))
			else:
				show_hint("2 / 7 · Open the shop","Click SHOP to buy a building. Houses increase population capacity; towers provide defensive posts.",bottom_rect(0))
		2:
			if game.placing=="relocate":
				var at:=suggested_point("relocate")
				show_hint("3 / 7 · Move the building","Click another clear spot. Relocation is free when the building is finished and safe to move.",world_rect(at) if at!=Vector2.INF else Rect2())
			elif game.building_panel.visible and is_instance_valid(game.selected_building) and can_suggest_relocation(game.selected_building):
				show_hint("3 / 7 · Relocate","Click Relocate, then choose a new clear location.",find_button("Relocate"))
			else:
				var n: Node2D=null
				for i in range(game.buildings.size()-1,-1,-1):
					if can_suggest_relocation(game.buildings[i]):
						n=game.buildings[i];break
				show_hint("3 / 7 · Select your new building","Click a completed nonessential building to open its actions: upgrade, relocate or demolish.",world_rect(n.global_position+Vector2(0,-35)) if n!=null else Rect2())
		3:
			if game.building_panel.visible and is_instance_valid(game.selected_building) and game.selected_building.get_meta("kind","")=="barracks":
				show_hint("4 / 7 · Train a warrior","Click Warrior. Training uses gold, food, an eligible adult and free camp space.",find_button("Warrior"))
			else:
				var n: Node2D=null
				for building in game.buildings:
					if building.get_meta("kind","")=="barracks": n=building;break
				show_hint("4 / 7 · Open the barracks","Click the barracks to see troop training options. A trained warrior joins the camp.",world_rect(n.global_position+Vector2(0,-35)) if n!=null else Rect2())
		4:
			if not game.recruit_queue.is_empty() and game.available_troop("warrior",1)==null:
				show_hint("5 / 7 · Training in progress","Wait a few seconds until your new warrior reaches the camp.",world_rect(game.TRAIN_CAMP+Vector2(0,90)))
			elif game.armed_card!="" and not game.card_panel.visible:
				var at:=suggested_point("deploy")
				show_hint("5 / 7 · Deploy here","Click the indicated clear land, or drop the selected card there. Your warrior runs to the post and patrols it.",world_rect(at) if at!=Vector2.INF else Rect2())
			elif game.card_panel.visible:
				if game.rank_filter!=1:
					show_hint("5 / 7 · Blue recruits","Select the Blue R1 tab to see your newly trained soldier.",button_rect(game.rank_tabs[0]))
				else:
					show_hint("5 / 7 · Choose a troop card","Click the Warrior card then click a clear position, or drag the card onto the map.",button_rect(game.card_buttons["warrior"]))
			else:
				show_hint("5 / 7 · Open troops","Click TROOPS to open your cards. Each rank is kept separate.",bottom_rect(1))
		_:
			show_hint("6 / 7 · Scout the world","Click MAP to inspect the six islands and scout the independent Red Kingdom. Close the atlas to learn about towers and fight five practice goblins.",bottom_rect(2))

func _draw() -> void:
	if not has_target or not is_visible_in_tree(): return
	var color:=Color("ffe18a")
	var pulse:=0.78+0.22*sin(clock*5.0)
	color.a=pulse
	var mark:=target.grow(4)
	draw_rect(mark,Color(1,0.84,0.35,0.12),true)
	draw_rect(mark,color,false,3.0)
	var from:=panel.get_rect().get_center()
	var to:=target.get_center()
	var direction:=(to-from).normalized()
	if direction==Vector2.ZERO: direction=Vector2.DOWN
	var target_half:=target.size/2.0
	var distance:=minf(target_half.x/maxf(absf(direction.x),0.001),target_half.y/maxf(absf(direction.y),0.001))
	var tip:=to-direction*(distance+8)
	# The original gold PNG points down. Rotate it toward the actual control,
	# and bob gently; it is rendered only while a real target is available.
	var angle:=direction.angle()-PI/2.0
	var pos:=tip-direction*(26.0+3.0*sin(clock*5.0))
	draw_set_transform(pos,angle,Vector2.ONE)
	draw_texture_rect(TUTORIAL_ARROW,Rect2(-19,-29,38,57),false,Color(1,1,1,pulse))
	draw_set_transform(Vector2.ZERO)
