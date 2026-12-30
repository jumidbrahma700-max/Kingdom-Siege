extends Control
## A durable objective card. Acknowledging never changes quest state; only the
## real simulation decides when Next becomes available.
const Faces=preload("res://scripts/ui/village_story.gd")
var game:Node2D
var panel:PanelContainer
var compact:Button
var title_label:Label
var speaker_label:Label
var portrait:TextureRect
var body:Label
var progress_label:Label
var ok_button:Button
var next_button:Button
var mission_action:Button
var checklist:RichTextLabel
var list_heading:Label
var last_checklist:=""
var shop_summary:PanelContainer
var shop_task:Label
var active_id:=""
var minimized:=false
var was_complete:=false
var refresh_clock:=0.0
var latest:Dictionary={}
# Independent of the detailed card's acknowledgement/Next state.
var tracking_id:=""
var tracking:Dictionary={}
var tracking_completed:=0
var tracking_total:=0
var last_face:=""
var last_render:=""
const ARROW=preload("res://assets/spritesheets/ui/icons/TutorialArrow.png")
var arrow_target:=Vector2.INF

func setup(g:Node2D)->void:
	game=g
	name="PersistentTaskDialogue"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=49
	panel=PanelContainer.new()
	panel.position=Vector2(925,145)
	panel.custom_minimum_size=Vector2(340,0)
	panel.add_theme_stylebox_override("panel",game.style_panel())
	add_child(panel)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",7)
	panel.add_child(col)
	var header:=HBoxContainer.new()
	col.add_child(header)
	portrait=TextureRect.new()
	portrait.custom_minimum_size=Vector2(48,52)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(portrait)
	speaker_label=game.make_label(14,Color("f1c776"))
	speaker_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speaker_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(speaker_label)
	title_label=game.make_label(18,Color("f1c776"))
	title_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title_label.custom_minimum_size.x=310
	col.add_child(title_label)
	body=game.make_label(15)
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x=310
	col.add_child(body)
	progress_label=game.make_label(14,Color("b9d5c6"))
	progress_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(progress_label)
	list_heading=game.make_label(14,Color("f1c776"))
	list_heading.text="Chapter objectives"
	col.add_child(list_heading)
	checklist=RichTextLabel.new()
	checklist.bbcode_enabled=true
	checklist.fit_content=false
	checklist.scroll_active=true
	checklist.custom_minimum_size=Vector2(310,102)
	checklist.add_theme_font_size_override("normal_font_size",13)
	col.add_child(checklist)
	var actions:=HBoxContainer.new()
	col.add_child(actions)
	ok_button=game.make_button("OK",acknowledge)
	next_button=game.make_button("Next",advance)
	for b in [ok_button,next_button]:
		b.custom_minimum_size=Vector2(90,34)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		actions.add_child(b)
	mission_action=game.make_button("Form Army",perform_story_action)
	mission_action.custom_minimum_size=Vector2(310,42)
	col.add_child(mission_action)
	mission_action.hide()
	compact=game.make_button("Show task",reopen)
	compact.position=Vector2(925,145)
	compact.custom_minimum_size=Vector2(340,58)
	compact.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(compact)
	# A non-interactive summary stays in the shop's vacant upper-right area.
	# The full task card is suppressed while a modal occupies the same space.
	shop_summary=PanelContainer.new()
	shop_summary.name="ShopCurrentTask"
	shop_summary.position=Vector2(922,14)
	shop_summary.custom_minimum_size=Vector2(342,70)
	shop_summary.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shop_summary.add_theme_stylebox_override("panel",game.style_panel())
	game.shop_overlay.add_child(shop_summary)
	shop_task=game.make_label(14,Color("f1c776"))
	shop_task.custom_minimum_size.x=312
	shop_task.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	shop_task.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shop_summary.add_child(shop_task)
	shop_summary.hide()
	hide()

func perform_story_action()->void:
	# Never dispatch a stale click or re-enter an active expedition.
	if not mission_action.is_visible_in_tree() or mission_action.disabled or not available() or game.dialogue.visible:return
	if game.campaign.travelling or game.campaign.in_battle or game.campaign.intro_active:return
	if game.campaign.next_chapter==3:
		match tracking_id:
			"v_prepare_defense":
				if not game.campaign.travelling and not game.campaign.orc_manual_defense_ready:
					mission_action.disabled=true
					game.campaign.prepare_orc_defense()
			"v_defend":
				for e in game.enemies:
					if is_instance_valid(e) and e.alive and e.get_meta("chapter_five_raider",false):
						game.camera_goal=game.clamp_camera(e.global_position,game.strategic_zoom);return
			"v_launch","story:3":game.campaign.launch_next_island()
		return
	if game.campaign.next_chapter==7 and tracking_id=="ix_briefing":
		game.play_current_chapter_entry();return
	if game.campaign.next_chapter==5 and tracking_id=="story:5":
		game.campaign.open_journal();return
	if game.campaign.next_chapter==2:
		game.campaign.launch_next_island();return
	if game.campaign.next_chapter!=1:return
	if tracking_id=="iii_defend":
		for e in game.enemies:
			if is_instance_valid(e) and e.alive and e.get_meta("chapter_three_raider",false):
				if not game.overview:game.set_player_view(true,false)
				game.camera_goal=game.clamp_camera(e.global_position,game.strategic_zoom)
				return
	if tracking_id=="iii_prepare_defense":game.campaign.prepare_manual_defense()
	elif tracking_id=="iii_formation":game.campaign.show_formation_help()
	elif tracking_id=="iii_launch":game.campaign.launch_goblin_attack()

func acknowledge()->void:
	minimized=true
	refresh()
func reopen()->void:
	# Opening from the tracker focuses the task the player can act on now.
	if not tracking_id.is_empty() and task_ids().has(tracking_id):
		if active_id!=tracking_id:
			active_id=tracking_id
			was_complete=false
	minimized=false
	refresh()
func advance()->void:
	if active_id.is_empty() or not bool(describe(active_id).done):return
	active_id=""
	minimized=false
	was_complete=false
	refresh()

func _process(delta:float)->void:
	refresh_clock-=delta
	if refresh_clock>0:return
	refresh_clock=0.15
	refresh()

func available()->bool:
	if not is_instance_valid(game) or game.menu.visible or game.cinematic or game.kingdom_cinematic_active or game.chapter_transition_active or game.major_panel_open():return false
	if game.phase in [game.Phase.APPROACH,game.Phase.RESCUE,game.Phase.ESCORT,game.Phase.KING_TALK]:return true
	return game.strategic_ready and game.phase in [game.Phase.PREPARE,game.Phase.WAVE] and game.tutorial_intro_seen

func owns_task_ui()->bool:
	if not is_instance_valid(game):return false
	return game.phase in [game.Phase.TALK,game.Phase.APPROACH,game.Phase.RESCUE,game.Phase.ESCORT,game.Phase.KING_TALK,game.Phase.FAILED,game.Phase.VICTORY] or (game.strategic_ready and game.chapter_one_complete)

func task_ids()->Array[String]:
	var ids:Array[String]=[]
	if not game.chapter_one_complete:
		ids.assign(["i_find","i_rescue","i_escort","i_castle"])
		return ids
	if game.chapter_two_active():
		ids.append("ii_gather")
		ids.append("ii_castle")
		for kind in game.chapter_two_building_kinds():ids.append("build:"+kind)
		for role in game.CHAPTER_TWO_TARGETS:ids.append("train:"+role)
		ids.append("ii_exchange")
		if game.chapter_two_requirements_met() and (not game.build_jobs.is_empty() or not game.recruit_queue.is_empty()):ids.append("ii_jobs")
		return ids
	if game.tutorial_done and game.campaign.next_chapter>=1 and game.campaign.next_chapter<9:
		var index:int=game.campaign.next_chapter
		var info:Dictionary=game.campaign.Story.CHAPTERS[index]
		if index==1:
			# Level 4 is sufficient. Level 5 remains optional.
			if game.castle_level<4:ids.append("mission_castle:1")
			ids.append("iii_warning")
			ids.append("iii_prepare_defense")
			ids.append("iii_defend")
			if game.campaign.home_defense_done and game.campaign.eligible().size()<3:ids.append("mission_army:1")
			ids.append("iii_launch")
			return ids
		if index==3:
			ids.append("v_warning")
			ids.append("v_prepare_defense")
			ids.append("v_defend")
			if game.campaign.orc_defense_done and game.campaign.eligible().size()<int(info.minimum):ids.append("mission_army:3")
			ids.append("v_launch")
			return ids
		if index==4:
			ids.assign(["vi_defend"])
			return ids
		if index==5:
			ids.assign(["vii_rebuild","vii_army","vii_rank","vii_resources","story:5"])
			return ids
		if index==7:
			ids.append("ix_briefing")
			ids.append("ix_castle")
		elif int(info.level)>1:ids.append("mission_castle:"+str(index))
		if not game.campaign.is_story_chapter(index):ids.append("mission_army:"+str(index))
		if index==1:
			ids.append("iii_defend")
			ids.append("iii_formation")
		ids.append("story:"+str(index))
	elif game.tutorial_done and game.campaign.seen_epilogue:
		ids.append("free_play")
	return ids

func make_task(title:String,role:String,text:String,progress:String,done:bool)->Dictionary:
	return {"title":title,"role":role,"text":text,"progress":progress,"done":done}

func job_text(kind:String)->String:
	for job in game.build_jobs:
		if not is_instance_valid(job.node):continue
		if (kind=="castle" and job.node==game.castle) or job.node.get_meta("kind","")==kind:
			return " • %d%% · %ds left"%[int(100.0*(1.0-float(job.left)/maxf(0.01,float(job.total)))),ceili(job.left)]
	return ""

func describe(id:String)->Dictionary:
	if id=="vi_defend":
		var time:float=game.dragon_test_countdown
		var progress:="Dragon attacking!" if game.dragon_test_active else ("Dragon arrives in %ds" % ceili(time) if time>=0.0 else "Await the lancer report")
		return make_task("Defend the Blue Kingdom","officer","You have 30 seconds to prepare. Deploy archers and siege troops to protect the village from the dragon.",progress,false)
	if id=="vii_rebuild":
		var damaged:int=game.chapter_seven_damaged_count()
		return make_task("Rebuild damaged buildings","workers","Select each damaged building and use Rebuild. Each repair costs 20 wood.","%d buildings remaining"%damaged,damaged==0)
	if id=="vii_army":
		var count:int=game.active_troops()
		var goal:int=game.chapter_seven_army_goal()
		return make_task("Restore the army","officer","Train replacement troops at the barracks and other training buildings.","Troops %d / %d"%[count,goal],count>=goal and game.recruit_queue.is_empty())
	if id=="vii_resources":
		return make_task("Replenish kingdom reserves","resources","Assign workers, collect passive resources and gather food. Keep the required supplies in storage.",game.chapter_seven_resource_progress(),game.chapter_seven_resources_ready())
	if id=="vii_rank":
		var count:int=game.chapter_seven_ranked_count()
		var goal:int=game.chapter_seven_rank_goal()
		return make_task("Promote %d soldiers"%goal,"officer","Promote any %d soldiers to Corporal (yellow, Rank 2) or higher. Select each soldier and press Upgrade (10 XP, 25 gold, 1 free camp slot). No other promotions are required."%goal,"Promoted soldiers %d / %d"%[mini(count,goal),goal],count>=goal)
	match id:
		"free_play":
			return make_task("Kingdom at peace","king","All ten chapters complete. Build, explore and manage your kingdom freely.","Campaign 10 / 10",false)
		"i_find":
			return make_task("Find Princess Elara","player","Follow the forest road east using WASD or the arrow keys.","Reach the forest clearing.",game.phase in [game.Phase.RESCUE,game.Phase.ESCORT,game.Phase.KING_TALK,game.Phase.PREPARE,game.Phase.WAVE] or game.chapter_one_complete)
		"i_rescue":
			return make_task("Rescue the princess","player","Approach the goblins and defend Elara. Space attacks; Q guards.","Goblins remaining: %d"%game.live_enemies(),game.chapter_one_complete or game.phase in [game.Phase.ESCORT,game.Phase.KING_TALK,game.Phase.PREPARE])
		"i_escort":
			return make_task("Escort Elara","player","Stay alongside Elara and follow the path to the kingdom.","Reach the castle entrance.",game.escort_arrived or game.chapter_one_complete or game.phase in [game.Phase.KING_TALK,game.Phase.PREPARE])
		"i_castle":
			return make_task("Enter the castle","king","Approach Elara and enter the castle together. Complete the royal audience.","Meet King Aldren.",game.chapter_one_complete)
		"ii_gather":
			return make_task("Gather supplies","resources","Assign a worker to a tree or deposit and collect resources for construction.","Collected %d / 10"%mini(game.gathered,10),game.gathered>=10 or game.tutorial_done)
		"ii_castle":
			return make_task("Upgrade the castle","king","Commander, restore our castle to Level 4. Use workers and storage to fund upgrades.","Castle %d / 4"%mini(game.castle_level,4)+job_text("castle"),game.castle_level>=4 or game.tutorial_done)
		"ii_jobs":
			return make_task("Finish current construction and training","workers","Let work already underway finish before the next chapter begins.","Construction: %d · Training: %d"%[game.build_jobs.size(),game.recruit_queue.size()],game.build_jobs.is_empty() and game.recruit_queue.is_empty())
		"ii_exchange":
			if game.allied_arrival_pending:
				return make_task("Allied warriors are arriving","scout","Five allied warriors are walking from the northern road to your camp. Wait for them to arrive.","Arrived %d / 5"%game.allied_arrived_count,false)
			if game.missing_warrior_stage==1:
				return make_task("Rescue the unknown warrior","scout","An unconscious warrior was found north of the kingdom. Select him in Kingdom view or approach him and press E.","Find the marked warrior.",false)
			if game.missing_warrior_stage==2 and not game.chapter_two_trade_done:
				return make_task("Welcome the rescued warrior","officer","Our guest is recovering. Make room for one warrior in the barracks and housing.","Wait for him to join.",false)
			return make_task("Royal correspondence","economy","The allied kingdom offers five warriors for 10 gold. You can accept from LETTERS or continue rebuilding.","Offer accepted or northern rescue completed.",game.chapter_two_trade_done)
		"iii_warning":
			return make_task("Hear the scout report","scout","Wait for nightfall and the western scout's warning.","Scout reported" if game.campaign.goblin_warning_done else "Waiting for nightfall",game.campaign.goblin_warning_done or game.campaign.home_defense_done)
		"iii_prepare_defense":
			return make_task("Deploy defenders manually","officer","Select soldiers and place them on clear land in the west. Press Begin defense when ready.","Ready" if game.campaign.manual_defense_ready else "No formation required.",game.campaign.manual_defense_ready or game.campaign.home_defense_done)
		"iii_defend":
			return make_task("Defend the western approach","officer","Select soldiers and deploy them towards the west. Defeat all five goblins.","Goblins remaining: %d / 5"%game.story_raiders_remaining() if game.story_defense_active else ("Raid defeated" if game.campaign.home_defense_done else ("Waiting for nightfall" if game.campaign.manual_defense_ready else "Place your troops manually.")),game.campaign.home_defense_done or game.campaign.next_chapter>1)
		"iii_launch":
			return make_task("Launch Attack","officer","Lead the rescue expedition to the western island. The commander and soldiers will march together.","Lead up to 15 soldiers. Formation is made on the island.",game.campaign.next_chapter>1)
		"v_warning":
			return make_task("Hear the eastern scout","scout","Wait for nightfall and the orc warning.","Scout reported" if game.campaign.orc_warning_done else "Waiting for nightfall",game.campaign.orc_warning_done or game.campaign.orc_defense_done)
		"v_prepare_defense":
			return make_task("Deploy defenders manually","officer","Select soldiers and place them on clear land in the east. Press Begin defense when ready.","Ready" if game.campaign.orc_manual_defense_ready else "No formation required.",game.campaign.orc_manual_defense_ready or game.campaign.orc_defense_done)
		"v_defend":
			return make_task("Defend the eastern approach","officer","Defeat all five attacking orcs and protect the kingdom.","Orcs remaining: %d / 5"%game.story_raiders_remaining() if game.story_defense_active else ("Raid defeated" if game.campaign.orc_defense_done else "Prepare for the assault."),game.campaign.orc_defense_done or game.campaign.next_chapter>3)
		"v_launch":
			return make_task("Rescue Princess Elara","king","Form the rescue expedition, march east and defeat the Orc King.","Launch Attack · up to 15 soldiers.",game.campaign.next_chapter>3)
		"ix_briefing":
			return make_task("Hear the royal briefing","king","Return to the castle to hear King Aldren’s plan for the Red Kingdom expedition.","Briefing completed" if game.campaign.chapter_nine_briefed else "Royal council awaits",game.campaign.chapter_nine_briefed)
		"ix_castle":
			return make_task("Upgrade the castle","king","Commander, reach Castle Level 5 before the final expedition.","Castle %d / 5"%game.castle_level+job_text("castle"),game.castle_level>=5)
	if id.begins_with("build:"):
		var kind:=id.get_slice(":",1)
		var name_text:String=game.SHOP[kind].title
		var details:Array=Faces.BUILDINGS.get(kind,["workers","Build a "+name_text+".",""])
		return make_task("Build "+name_text,str(details[0]),str(details[1]),"Completed %d / 1"%int(game.has_building(kind))+job_text(kind),game.has_building(kind) or game.tutorial_done)
	if id.begins_with("train:"):
		var role:=id.get_slice(":",1)
		var count:int=game.chapter_two_troop_count(role)
		var required:int=game.CHAPTER_TWO_TARGETS[role]
		var role_text:String=game.CHAPTER_TWO_NAMES[role]
		var queued:int=game.recruit_queue.count(role)
		var station:String=game.SHOP[game.TRAINS[role][2]].title
		return make_task("Train "+role_text,"officer","Train the required troops at the "+station+". Expand housing and camp space as needed.","%d / %d trained · %d queued"%[mini(count,required),required,queued],count>=required or game.tutorial_done)
	if id.begins_with("mission_castle:"):
		var index:=int(id.get_slice(":",1))
		var required:int=game.campaign.Story.CHAPTERS[index].level
		return make_task("Upgrade castle to Level %d"%required,"king","Meet the castle requirement before opening this mission.","Castle %d / %d"%[game.castle_level,required]+job_text("castle"),game.castle_level>=required)
	if id.begins_with("mission_army:"):
		var index:=int(id.get_slice(":",1))
		var chapter:Dictionary=game.campaign.Story.CHAPTERS[index]
		var eligible:Array=game.campaign.eligible()
		var count:int=game.active_troops() if index==1 and not game.campaign.home_defense_done else eligible.size()
		var needed:int=chapter.minimum
		var ranged:int=eligible.filter(func(t):return t.ranged or t.get_meta("role","")=="siege").size()
		var detail:="Train or recall enough living troops for the mission. Select an army in STORY."
		var progress:="Ready %d / %d"%[count,needed]
		var healers:int=eligible.filter(func(t):return t.get_meta("role","")=="monk").size()
		if index==2:
			detail+=" Include a healer for moonleaf."
			progress+=" · Healer %d / 1"%mini(1,healers)
		if index==4:
			detail+=" Include two archers or siege troops."
			progress+=" · Ranged %d / 2"%ranged
		return make_task("Prepare the expedition army","officer",detail,progress,count>=needed and (index!=4 or ranged>=2) and (index!=2 or healers>=1))
	if id.begins_with("story:"):
		var index:=int(id.get_slice(":",1))
		var info:Dictionary=game.campaign.Story.CHAPTERS[index]
		var progress:="Chapter %s"%info.number
		if index==5:progress="Return to the castle for the final restoration report."
		elif index==6:
			if game.campaign.chapter_eight_confession_done:progress="Confession recorded · Hear royal judgement"
			elif game.campaign.chapter_eight_escort_done:progress="Suspect in custody · Hear confession"
			elif game.campaign.puzzle_solved:progress="Identity confirmed · Escort suspect to the castle"
			else:progress=("Register reviewed" if game.campaign.chapter_eight_roster_reviewed else "Review the soldier roster")+" · Evidence %d / 3"%game.campaign.evidence_seen.size()
		elif index==8:progress="Royal ceremony and ending"
		elif index in [1,2,3,4,7]:progress="Castle %d / %d · Ready troops %d / %d"%[game.castle_level,int(info.level),game.campaign.eligible().size(),int(info.minimum)]
		return make_task(str(info.title),"king",("Form expedition or open STORY to choose your soldiers. " if index in [2,3] else "Open STORY. ")+str(info.orders),progress,game.campaign.next_chapter>index or (index==8 and game.campaign.seen_epilogue))
	return make_task("Objective","player","","",true)

func hint_target()->Vector2:
	match active_id:
		"i_find":return game.RESCUE_POS
		"i_escort":return game.princess.global_position
		"i_castle","ii_castle","ix_castle":return game.castle_approach()
		"ii_exchange":
			if is_instance_valid(game.missing_warrior):return game.missing_warrior.global_position
	return Vector2.INF

func _draw()->void:
	if arrow_target==Vector2.INF or minimized or was_complete or game.dialogue.visible:return
	var screen:Vector2=get_viewport().get_canvas_transform()*arrow_target
	var vp:=get_viewport_rect().size
	screen=screen.clamp(Vector2(28,110),vp-Vector2(28,130))
	if panel.get_rect().has_point(screen):return
	var direction:=(screen-panel.get_rect().get_center()).normalized()
	draw_set_transform(screen-direction*30.0,direction.angle()-PI/2.0,Vector2.ONE)
	draw_texture_rect(ARROW,Rect2(-14,-20,28,40),false,Color(1,1,1,0.85))
	draw_set_transform(Vector2.ZERO)

func update_tracking(ids:Array[String],items:Dictionary)->void:
	tracking_id=""
	tracking={}
	tracking_total=ids.size()
	tracking_completed=0
	for id in ids:
		var item:Dictionary=items[id]
		if id=="free_play":tracking_completed+=1
		elif item.done:tracking_completed+=1
		if tracking_id.is_empty() and not item.done:
			tracking_id=id
			tracking=item
	if is_instance_valid(game.campaign) and game.campaign.in_battle and is_instance_valid(game.campaign.field):
		var field:Node2D=game.campaign.field
		tracking_id=""
		tracking=make_task(field.stage_title(),"officer","Follow the marked objective.","Objective %d/%d"%[field.wave,field.wave_total],false)
	elif game.phase==game.Phase.FAILED:
		tracking_id=""
		tracking=make_task("Retry the current chapter","officer","The chapter will restart from its checkpoint.","Chapter %d"%game.current_chapter_number(),false)
	elif game.phase==game.Phase.VICTORY:
		tracking_id=""
		tracking=make_task("Review the results","king","Continue to the next chapter or return to the kingdom.","Chapter complete",true)
	elif game.phase==game.Phase.WAVE and ids.has("vi_defend"):
		tracking_id="vi_defend";tracking=items["vi_defend"]
	elif game.phase==game.Phase.WAVE:
		tracking_id="v_defend" if ids.has("v_defend") else ("iii_defend" if ids.has("iii_defend") else "")
		var orc_raid:bool=game.story_defense_active and game.active_wave_faction=="orc"
		tracking=make_task(("Defend the east" if orc_raid else "Defend the west") if game.story_defense_active else "Defend the kingdom","officer","Protect the castle and defeat the remaining enemies.",(("Orcs remaining: %d / 5" if orc_raid else "Goblins remaining: %d / 5")%game.story_raiders_remaining()) if game.story_defense_active else "Enemies remaining: %d"%game.live_enemies(),false)
	elif game.phase==game.Phase.PREPARE and game.wave_preview:
		tracking=make_task("Prepare for the invasion","officer","Position troops before the incoming enemy wave.","Enemy scouts approaching",false)
		tracking_id="iii_defend" if ids.has("iii_defend") else ""
	elif tracking.is_empty() and not ids.is_empty():
		tracking=make_task("Chapter objectives complete","king","Continue the story to begin the next chapter.","All objectives completed",true)
	elif tracking.is_empty():
		tracking=make_task("Continue the story","king","Follow the current story and royal guidance.","Chapter %d"%game.current_chapter_number(),false)

func tracker_text()->String:
	if tracking.is_empty():return ""
	return ("✓ " if tracking.done else "TASK · ")+str(tracking.title)+"
"+str(tracking.progress)

func refresh()->void:
	if not owns_task_ui():
		shop_summary.hide()
		tracking={};tracking_id="";tracking_completed=0;tracking_total=0
		game.update_task_tracker("",0,0)
		hide()
		return
	var ids:=task_ids()
	var items:Dictionary={}
	for id in ids:items[id]=describe(id)
	update_tracking(ids,items)
	var summary:=tracker_text()
	game.update_task_tracker(summary,tracking_completed,tracking_total)
	shop_summary.visible=game.shop_overlay.visible and not game.chapter_transition_active
	shop_task.text=summary
	# Never retain an earlier chapter's task after a chapter transition.
	if not active_id.is_empty() and not ids.has(active_id):
		active_id="";minimized=false;was_complete=false
	var chapter_three:bool=game.tutorial_done and game.campaign.next_chapter==1
	var chapter_five:bool=game.tutorial_done and game.campaign.next_chapter==3
	var guided_defense:=chapter_three or chapter_five
	if (guided_defense or (game.tutorial_done and game.campaign.next_chapter==2)) and not tracking_id.is_empty() and active_id!=tracking_id:
		active_id=tracking_id;minimized=false;was_complete=false
	if active_id.is_empty():
		for id in ids:
			if not bool(items[id].done):
				active_id=id
				break
		if active_id.is_empty():
			# No detailed card is necessary, but the persistent bar remains.
			hide()
			return
		was_complete=false
	latest=items[active_id]
	var done:bool=latest.done
	if done and not was_complete:minimized=false
	was_complete=done
	if not available():
		hide()
		return
	show()
	panel.visible=not minimized and not game.dialogue.visible
	compact.visible=minimized and not game.dialogue.visible
	compact.text="Show objective details"
	compact.tooltip_text="Show current objective" if guided_defense else "Show all chapter objectives"
	list_heading.visible=not guided_defense
	checklist.visible=not guided_defense
	# Compute the final state first; toggling false -> true every refresh
	# cancels BaseButton's mouse capture before the release can arrive.
	var action_visible:=false
	var action_text:=""
	if not game.dialogue.visible and game.tutorial_done:
		match tracking_id:
			"iii_defend":
				action_visible=chapter_three and game.story_defense_active
				action_text="Locate goblins"
			"iii_prepare_defense":
				action_visible=chapter_three and game.campaign.goblin_warning_done and not game.campaign.manual_defense_ready
				action_text="Begin defense"
			"iii_launch":
				action_visible=chapter_three and game.campaign.home_defense_done
				action_text="Launch Attack"
			"story:2":
				action_visible=game.campaign.next_chapter==2
				action_text="Start expedition"
			"story:5":
				action_visible=game.campaign.next_chapter==5
				action_text="Report to the king"
			"ix_briefing":
				action_visible=game.campaign.next_chapter==7
				action_text="Attend royal briefing"
			"v_defend":
				action_visible=chapter_five and game.story_defense_active
				action_text="Locate orcs"
			"v_prepare_defense":
				action_visible=chapter_five and game.campaign.orc_warning_done and not game.campaign.orc_manual_defense_ready
				action_text="Begin defense"
			"v_launch","story:3":
				action_visible=chapter_five and game.campaign.orc_defense_done
				action_text="Launch Attack"
	var action_disabled:bool=game.campaign.travelling or game.campaign.in_battle or game.campaign.intro_active
	if mission_action.text!=action_text:mission_action.text=action_text
	if mission_action.disabled!=action_disabled:mission_action.disabled=action_disabled
	if mission_action.visible!=action_visible:mission_action.visible=action_visible
	var rows:=PackedStringArray()
	var finished:=0
	for id in ids:
		var item:Dictionary=items[id]
		if item.done:finished+=1
		var mark:="✓ " if item.done else ("◆ " if id==active_id else "○ ")
		var color:="#9ee2ad" if item.done else ("#f1c776" if id==active_id else "#dbd7cb")
		rows.append("[color="+color+"]"+mark+str(item.title)+"[/color]")
	var list_text:="
".join(rows)
	list_heading.text="Chapter objectives · %d/%d"%[finished,ids.size()]
	if last_checklist!=list_text:
		checklist.text=list_text
		last_checklist=list_text
	var new_title:String=("✓ " if done else "")+str(latest.title)
	if title_label.text!=new_title:title_label.text=new_title
	speaker_label.text=Faces.SPEAKERS.get(latest.role,latest.role)
	var face_key:String=str(latest.role)+str(done)
	if last_face!=face_key:
		last_face=face_key
		portrait.texture=Faces.face(latest.role,1 if done else 0)
	var new_body:String="Objective complete. Press Next for the next task." if done else latest.text
	if body.text!=new_body:body.text=new_body
	if progress_label.text!=latest.progress:progress_label.text=latest.progress
	next_button.disabled=not done
	var render_key:String=title_label.text+speaker_label.text+body.text+progress_label.text+str(chapter_three)+str(mission_action.visible)
	if last_render!=render_key:
		last_render=render_key
	arrow_target=hint_target()
	queue_redraw()

func serialize()->Dictionary:
	return {"active":active_id,"minimized":minimized,"complete":was_complete}
func restore(data:Dictionary)->void:
	active_id=str(data.get("active",""))
	minimized=bool(data.get("minimized",false))
	was_complete=bool(data.get("complete",false))
