extends CanvasLayer
## Non-modal dialogue reports. Stable story IDs prevent replay; runtime
## warnings are edge-triggered/debounced, never block the working army.
const CIVILIAN=preload("res://assets/spritesheets/ui/dialogue/civilian_expressions.png")
const ROYAL=preload("res://assets/spritesheets/ui/dialogue/royal_expressions.png")
const HEROES=preload("res://assets/spritesheets/ui/dialogue/hero_expressions.png")
const RANKS=["Private","Corporal","Sergeant","Lieutenant"]
const BUILDINGS={
	"house":["woman","Our families need more room as the village grows. Build a house for them.","Thank you, Commander. More families have a home."],
	"fire_stand":["boy","It gets so dark when night comes. Could you build a light near our homes?","Wow! The path is bright now."],
	"gold_mine":["economy","We need a steady income to support the kingdom. Establish a Gold Mine.","The treasury finally has a steady income."],
	"lumber":["workers","Our builders need timber. A Woodcutter will supply it.","The Woodcutter is ready to supply timber."],
	"quarry":["workers","We need stone for strong buildings. Establish a Quarry.","We can now build stronger structures."],
	"warehouse":["resources","We need room for gold, wood and stone. Construct a Resource Warehouse.","We've made more room for supplies."],
	"food_storage":["woman","We need a place to store the harvest for coming days.","Our harvest has a safe place now."],
	"farm":["man","Our sheep need a proper farm and grazing area.","The flock has a safe home."],
	"hen_farm":["woman","Hens can provide fresh eggs for our people.","We'll gather fresh eggs every morning."],
	"cow_farm":["boy","Can we look after cows too? Then we'll have milk!","Look! Our cows have a home."],
	"barracks":["officer","Our new recruits need a place to train and rest.","Our army has a training ground."],
	"archery":["officer","An Archery Range will train the soldiers who defend from a distance.","The archers are ready to train."],
	"tower":["boy","Can guards keep watch over the village while we sleep?","Our guards have a new lookout."],
	"monastery":["woman","We need healers to care for our soldiers when they come home.","The healers have a place to work."]
}
const SPEAKERS={"boy":"Village boy","man":"Villager","woman":"Village woman","workers":"Garrick · Head of Workers","economy":"Mira · Head of Economy","resources":"Rowan · Head of Resources","officer":"Military officer","shepherd":"Shepherd","king":"King Aldren","player":"Commander","scout":"Scout","worker":"Worker"}
var game:Node2D
var panel:PanelContainer
var portrait:TextureRect
var speaker:Label
var message:Label
var ok_button:Button
var queue:Array[Dictionary]=[]
var seen:Dictionary={}
var last_at:Dictionary={}
var conditions:Dictionary={}
var display_left:=0.0
var clock:=0.0
var need_clock:=0.0
var intro_clock:=0.0
var serial:=0
var latest:Dictionary={}
var current_key:=""
var last_day:=0
const REPORT_INTERVAL:=60.0
var report_clock:=0.0
var quiet_left:=0.0
var day_report_due:=false
var routine_events:Dictionary={}
var need_alerts:Dictionary={}


static func face(role:String,expression:int=0)->Texture2D:
	var a:=AtlasTexture.new()
	var col:=clampi(expression,0,3)
	if role in ["player","king"]:
		a.atlas=HEROES if role=="player" else ROYAL
		var columns:=5 if role=="player" else 4
		var w:=floori(float(a.atlas.get_width())/columns)
		var h:=a.atlas.get_height()/2
		a.region=Rect2(w*col,0,w,h)
	else:
		a.atlas=CIVILIAN
		var row:int=0 if role=="boy" else (2 if role in ["woman","economy"] else 1)
		var w:=a.atlas.get_width()/4
		var h:=a.atlas.get_height()/3
		a.region=Rect2(w*col,row*h,w,h)
	return a

func setup(g:Node2D)->void:
	game=g;layer=21;name="VillageDialogueReports"
	panel=PanelContainer.new()
	# Upper middle-right, beneath the resource row; no blocking mouse surface.
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left=-820;panel.offset_right=-370;panel.offset_top=145
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new();style.bg_color=Color("172b35f2");style.border_color=Color("e4be73")
	style.set_border_width_all(2);style.set_corner_radius_all(8)
	style.content_margin_left=10;style.content_margin_right=10;style.content_margin_top=9;style.content_margin_bottom=9
	panel.add_theme_stylebox_override("panel",style)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left=-820;panel.offset_right=-370;panel.offset_top=145
	var row:=HBoxContainer.new();row.mouse_filter=Control.MOUSE_FILTER_IGNORE;panel.add_child(row)
	portrait=TextureRect.new();portrait.custom_minimum_size=Vector2(80,85)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(portrait)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(content)
	speaker=Label.new();speaker.add_theme_color_override("font_color",Color("f0ce88"));speaker.add_theme_font_size_override("font_size",16);speaker.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(speaker)
	message=Label.new();message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;message.custom_minimum_size.x=294;message.add_theme_font_size_override("font_size",15);message.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(message)
	ok_button=game.make_button("OK",dismiss_report)
	ok_button.custom_minimum_size=Vector2(80,30)
	content.add_child(ok_button)
	panel.hide()

func dismiss_report()->void:
	display_left=0.0
	quiet_left=12.0
	panel.hide()

func report(key:String,role:String,txt:String,expr:int=0,once:bool=false,gap:float=10.0)->bool:
	if once and seen.has(key):return false
	if not once and last_at.has(key) and clock-float(last_at[key])<gap:return false
	if queue.size()>=8:
		if key.begins_with("warning_"):queue.pop_back()
		else:return false
	if once:seen[key]=true
	last_at[key]=clock
	# Keep urgent player feedback available, but never accumulate dozens of
	# obsolete reports about the same village situation.
	if key.begins_with("warning_"):
		queue.push_front({"key":key,"role":role,"text":txt,"expr":expr})
	else:
		queue.append({"key":key,"role":role,"text":txt,"expr":expr})
	return true

func unique(role:String,txt:String,expr:int=0)->void:
	if role in ["woman","shepherd","worker","workers","resources","officer"] and ("new " in txt.to_lower() or "born" in txt.to_lower() or "joined" in txt.to_lower() or "completed training" in txt.to_lower()):
		routine_events[role]=int(routine_events.get(role,0))+1
		return
	serial+=1
	report("event_%d"%serial,role,txt,expr,true)

func before_build(kind:String)->void:
	if not BUILDINGS.has(kind):return
	var d:Array=BUILDINGS[kind]
	report("build_intro_"+kind,d[0],d[1],2,true)

func completed(kind:String,level:int=1,upgrade:bool=false)->void:
	if not BUILDINGS.has(kind):return
	var d:Array=BUILDINGS[kind]
	if not upgrade:
		report("built_"+kind,d[0],d[2],1,true)
	elif kind=="tower":
		report("up_tower_%d"%level,"workers","Chief, this tower has reached Level %d. It can now hold %d archers. Assign another available archer."%[level,level],1,true)
	elif kind=="barracks":
		report("up_camp_%d"%level,"officer","The expanded barracks is Level %d. Our army now uses %d of %d available spaces."%[level,game.camp_used(),game.camp_capacity()],1,true)
	else:
		report("up_%s_%d"%[kind,level],d[0],"%s has reached Level %d. Check its improved capacity or production."%[game.SHOP[kind].title,level],1,true)

func trained(unit:Node2D)->void:
	var role:String=unit.get_meta("role","warrior")
	unique("officer","We have a new %s! %s has completed training and is ready at camp. Living troops: %d."%[game.ROLE_NAMES.get(role,role),unit.unit_name,game.active_troops()],1)

func promoted(unit:Node2D)->void:
	unique("officer","%s has earned the rank of %s. The unit's new uniform is ready, Commander."%[unit.unit_name,RANKS[clampi(unit.rank-1,0,3)]],1)

func boundary(key:String,on:bool,role:String,txt:String,expr:int=2)->void:
	if on and not conditions.get(key,false):
		need_alerts[key]={"key":"need_"+key,"role":role,"text":txt,"expr":expr}
	if not on:need_alerts.erase(key)
	conditions[key]=on

func warning(txt:String)->bool:
	var s:=txt.to_lower()
	var role:="workers"
	var body:=""
	if "choose flat land" in s:body="Commander, clear the trees, resources and building footprints first. Choose level ground."
	elif "not enough" in s or "insufficient" in s:
		role="economy";body="Commander, "+txt
	elif "storage full" in s or "storage space" in s:role="resources";body="Our storage is full. Free space or construct another warehouse."
	elif "all workers busy" in s or "worker is busy" in s:body="Our workers are occupied. Please wait until a worker is free."
	elif "building limit" in s or "unlock this building" in s:body="This construction requires a higher castle level or a free building slot."
	elif "capacity" in s or "camp slots" in s or "army space" in s:role="officer";body=txt
	elif "upgrade needs" in s:role="officer";body="The soldier needs more experience and gold before promotion."
	elif "unreachable" in s or "no reachable" in s:body=txt
	if body.is_empty():return false
	report("warning_"+s,role,body,2,true)
	return true

func command_feedback(txt:String)->void:
	var s:=txt.to_lower()
	if s.begins_with("worker ") and ("assigned to" in s or "will collect" in s):
		report("command_"+s,"worker","Understood, Commander. "+txt,0,false,6.0)
	elif "slime" in s and ("assigned" in s or "collection" in s):
		report("command_"+s,"officer","We'll recover the slime's magical essence. "+txt,0,false,8.0)
	elif "troops assigned" in s or "formation deployed" in s:
		report("command_"+s,"officer","Understood, Commander. "+txt,0,false,8.0)
	elif "construction started" in s or "builder assigned" in s:
		report("command_"+s,"worker","I'll begin the work immediately. "+txt,0,false,8.0)
	elif "worker recruited" in s:unique("workers","A new worker has joined the workforce.",1)
	elif "a new villager has joined" in s:unique("woman","A new villager has arrived. Village population: %d."%game.population(),1)

func _process(delta:float)->void:
	if not is_instance_valid(game):return
	clock+=delta
	if game.strategic_ready and game.tutorial_intro_seen and not game.dialogue.visible and game.phase in [game.Phase.PREPARE,game.Phase.WAVE] and not game.cinematic and not game.chapter_transition_active and not game.campaign.in_battle and not game.campaign.visible:
		report_clock=minf(REPORT_INTERVAL,report_clock+delta)
		day_report_due=report_clock>=REPORT_INTERVAL
	var allowed:bool=game.strategic_ready and game.tutorial_intro_seen and not game.chapter_transition_active and game.phase in [game.Phase.PREPARE,game.Phase.WAVE] and not game.cinematic and not game.dialogue.visible and not game.major_panel_open() and game.day_cycle.phase_name=="Day"
	if not allowed:
		panel.hide();return
	quiet_left=maxf(0.0,quiet_left-delta)
	need_clock+=delta
	if need_clock>=8.0:
		need_clock=0
		if game.chapter_two_active() and game.tutorial_intro_seen:
			# Already-present capped structures get introductions as tutorial
			# milestones, not impossible duplicate construction orders.
			for key in BUILDINGS:
				if game.has_building(key) and not seen.has("building_tour_"+key):
					report("building_tour_"+key,BUILDINGS[key][0],"Our "+game.SHOP[key].title+" is already standing. "+BUILDINGS[key][2],0,true)
					break
		boundary("housing",game.population()+game.active_troops()+game.recruit_queue.size()>=game.housing_capacity()-2,"woman","Our houses are nearly full. Could you build another house?")
		boundary("dark",game.day_cycle.darkness>0.75 and not game.has_building("fire_stand"),"boy","It's very dark outside! Can we build a fire stand near our homes?")
		boundary("resource_storage",maxi(game.gold,maxi(game.wood,game.stone))>=game.storage*0.9,"resources","One of our resource stores is almost full. We need more warehouse space.")
		boundary("food_storage",game.food>=game.food_storage*0.9,"economy","Our food store is nearly full. Build or upgrade Food Storage.")
		boundary("low_wood",game.wood<20,"workers","Commander, our timber is running low. Build a Woodcutter in the Shop, or assign a worker to cut trees.")
		boundary("low_gold",game.gold<20,"economy","Commander, our treasury is running low. Build a Gold Mine and collect its gold icon, or assign workers to a deposit.")
		boundary("low_stone",game.stone<20,"resources","Commander, we are low on stone. Build a Quarry in the Shop once the castle reaches Level 2, or assign a worker to a stone deposit.")
		boundary("low_food",game.food<15,"economy","Commander, food supplies are low. Collect the food icons above our farms or send workers to gather milk and eggs.")
		boundary("army_space",game.camp_used()>=game.camp_capacity() and game.camp_capacity()>0,"officer","Our army space is full. Upgrade the barracks or add housing.")
		if not game.southern_flights.is_empty() or (game.chapter_two_active() and clock>25.0):report("dragon_seen","scout","Scouts have spotted the Volcanic Dragon on the southern island. It has not attacked the kingdom.",2,true)
		if game.enemies.any(func(e):return is_instance_valid(e) and e.alive and e.get_meta("wild_slime",false)):
			report("slime_seen","resources","Scouts found slimes beyond the village. Collect their essence for monastery spells.",0,true)
		if game.slime_essence>=2 and game.has_building("monastery"):
			report("essence_ready","resources","We've delivered magical essence. Open the monastery to create a spell.",1,true)
		for t in game.troops:
			if not is_instance_valid(t) or not t.alive or t.rank>=4:continue
			if t.experience>=10:
				report("rank_%s_%d"%[t.unit_name,t.rank],"officer","%s qualifies for promotion to %s. Select the soldier and approve Upgrade if you have 25 gold and camp space."%[t.unit_name,RANKS[t.rank]],1,true)
	if display_left>0:
		display_left-=delta;panel.show()
		if display_left<=0:panel.hide();quiet_left=12.0
		return
	if quiet_left>0:
		panel.hide();return
	if day_report_due:
		report_clock=0.0;day_report_due=false
		latest={"key":"minute_report","role":"resources","text":summary_text(),"expr":0}
		routine_events.clear()
	elif not need_alerts.is_empty():
		var need_key:String=need_alerts.keys()[0]
		latest=need_alerts[need_key]
		need_alerts.erase(need_key)
	elif not queue.is_empty():latest=queue.pop_front()
	else:panel.hide();return
	current_key=latest.key
	speaker.text=SPEAKERS.get(latest.role,latest.role)
	message.text=latest.text
	portrait.texture=face(latest.role,latest.expr)
	panel.reset_size();panel.show()
	display_left=clampf(float(message.text.length())/22.0+2.0,6.0,14.0)

func summary_text()->String:
	var animals:Array=game.farm_animals_of("hen_farm")
	var cocks:int=animals.filter(func(a):return a.get_meta("animal_sex","hen")=="cock").size()
	var heads:int=game.population()+game.active_troops()
	var txt:="Till now, our population is %d (%d civilians, %d workers, %d soldiers).\nGold %d · Wood %d · Stone %d · Food %d.\nSheep %d · Hens %d · Cock %d · Cows %d."%[heads,game.civilians,game.workers,game.active_troops(),game.gold,game.wood,game.stone,game.food,game.sheep_nodes.size(),animals.size()-cocks,cocks,game.farm_animals_of("cow_farm").size()]
	return txt

func serialize()->Dictionary:return {"seen":seen.duplicate(),"serial":serial,"conditions":conditions.duplicate(),"report_clock":report_clock,"routine_events":routine_events.duplicate(),"need_alerts":need_alerts.duplicate(true)}
func restore(data:Dictionary)->void:
	seen=data.get("seen",{}).duplicate();serial=int(data.get("serial",0));conditions=data.get("conditions",{}).duplicate()
	queue.clear();display_left=0
	report_clock=clampf(float(data.get("report_clock",0)),0,REPORT_INTERVAL)
	routine_events=data.get("routine_events",{}).duplicate()
	need_alerts=data.get("need_alerts",{}).duplicate(true)
