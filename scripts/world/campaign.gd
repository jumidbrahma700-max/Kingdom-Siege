extends Control
## A persistent campaign journal, expedition planning, battle and epilogue.
const Story=preload("res://scripts/world/campaign_content.gd")
const Field=preload("res://scripts/world/campaign_battlefield.gd")
const CHAPTER_TITLE=preload("res://scripts/cutscenes/chapter_title.gd")
const WITNESSES=[
	["Captain Merek","My shift was at the northern gate. Afterward I reviewed the western gate register: three supply crates went out on a temporary pass with a damaged crown. The messenger wore a Blue Kingdom cloak."],
	["Archivist Sera","The genuine royal seal has three complete points. It never left the locked archive. The dispatch shown by the goblins has a damaged third point; that seal is a forgery."],
	["Store clerk Tovin","I copied the departure ledger. The three crates were registered to Quartermaster Corvin’s office, but the document described them as grain. No other office signed for those crates."]
]
const EVIDENCE=[
	["Allied warrior’s letter","An allied warrior delivered a recovered dispatch in Chapter II. The envoy did not write it. Its anonymous author promises the Red Kingdom three crates and uses the same damaged crown mark. The signature is a blurred office abbreviation, not a personal name."],
	["Comparison of seals","The genuine Blue seal is intact. The seized dispatch and the western gate pass share precisely the same damaged third point. The Blue cloak alone is not proof of identity."],
	["Western gate ledger","The gate entry records three crates, dispatch Q-17, assigned exclusively to the Quartermaster’s office. The guard signed at the northern gate and the archive lock log confirms that the genuine seal was secured."]
]
const SPY_WITNESSES=[
	["Captain Merek","A warrior on our army roster carried a folded dispatch to the castle. The western gate guard later recorded a pass with a damaged crown."],
	["Archivist Sera","The genuine royal seal has three complete points. The seized dispatch and the counterfeit gate pass both contain a damaged third point."],
	["Store clerk Tovin","The quartermaster’s office issued a general grain order; a courier collected it using a temporary pass. I copied the courier's roster number into the western gate ledger."]
]
const SPY_EVIDENCE=[
	["Intercepted dispatch","The folded dispatch promises three crates to the Red Kingdom. A second message identifies a courier by his army roster number and the alias North."],
	["Comparison of seals","The genuine Blue seal is intact. The northern dispatch and western gate pass have identical damage to the third crown point. Their seals were forged."],
	["Western gate ledger","The courier recorded as North signed for the three crates under a temporary pass issued through the quartermaster's office. His army roster number matches that on the northern dispatch, not the quartermaster or the captain."]
]
const Actor=preload("res://scripts/combat/chapter_actor.gd")
const GOLD:=Color("f1c776")
const CREAM:=Color("e9e4d7")
const MUTED:=Color("b7bdc1")
const REWARDS:=["gold","wood","stone","food"]
var game:Node2D
var checkpoint_chapter:=-1
var stolen_count:=0
var hidden_child:Node2D
var child_missing:=false
var home_posts:Dictionary={}
var home_shore:=Vector2.ZERO
var travelling:=false
var expedition_lighting:=false
var home_departure_time:=0.0

var next_chapter:=0
var viewed:=0
var pending_rewards:=[0,0,0,0]
var unlocked_epilogue:=false
var seen_epilogue:=false
var in_battle:=false
var intro_active:=false
var intro_seen:Array[int]=[]
var home_defense_done:=false # The nighttime battle AND theft report are complete.
var goblin_defense_started:=false
var goblin_warning_done:=false
var manual_defense_ready:=false
# Chapter V has its own pre-raid checkpoint and kidnapping gate.
var orc_warning_done:=false
var orc_manual_defense_ready:=false
var orc_defense_started:=false
var orc_defense_done:=false
var east_raid_position:=Vector2.ZERO
var kidnapping_princess:Node2D
var kidnapping_escorts:Array[Node2D]=[]
var kidnapping_group:Node2D
var royal_healer_escort:Actor
var royal_expedition_king:Actor
const MARCH_SPEED:=250.0
const SHORE_ARRIVAL_RADIUS:=36.0
var manual_march_active:=false
var march_zoom:=0.85
var march_arrived:=0
var island_preview_done:=false
var scripted_flock_active:=false
var defense_post:=Vector2.ZERO
var northern_herd:Array=[]
var north_escape_start:=Vector2.ZERO
var north_escape_end:=Vector2.ZERO
# No story flag can stop the clock. Shelter and battle state are separate.
var expedition_assembled:=false
var expedition_assembly_goals:Dictionary={}
var expedition_march_offsets:Dictionary={}
var formation_prepared:=false
var pre_departure_formation:=false
var formation_report_active:=false
var west_raid_position:=Vector2.ZERO
var witness_seen:Array[int]=[]
var evidence_seen:Array[int]=[]
# Frozen royal register: only public service records, never the secret allegiance.
var chapter_eight_roster:Array[Dictionary]=[]
var chapter_eight_roster_reviewed:=false
var chapter_eight_traitor_name:=""
var chapter_eight_traitor_number:=""
var chapter_eight_escort_done:=false
var chapter_eight_confession_done:=false
var chapter_eight_judgement_done:=false
var chapter_nine_briefed:=false
var case_roster_view:Control
var puzzle_solved:=false
var story_scene:Control
var story_readout:RichTextLabel
var story_submit:Button
var case_buttons:Dictionary={}
var suspect_choice:OptionButton
var proof_choice:OptionButton
var journal:Control
var battle_view:Control
var briefing:RichTextLabel
var chapter_list:VBoxContainer
var roster:VBoxContainer
var roster_title:Label
var launch:Button
var reward_button:Button
var status:Label
var roster_choices:Dictionary={}
var roster_selected:Dictionary={}
var field:Node2D
var battle_status_label:Label
var battle_task_line:Label
var battle_task_detail:Label
var battle_task_ok:Button
var battle_task_next:Button
var battle_attack_button:Button
var battle_task_minimized:=false
var battle_task_key:=""
var case_ok:Button
var case_task_label:Label
var case_next:Button
var case_current:=-1
var verdict_ready:=false
var battle_status_panel:PanelContainer
var old_objects_process:int
var old_map_process:int
var epilogue_screen:Control
var chapter_ten_choice:="" # elara, rhea, or none; persisted with the kingdom
var last_result:Dictionary={}
var result_box:PanelContainer
var open_count:=0

func setup(owner:Node2D)->void:
	game=owner
	name="Campaign"
	z_index=100
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	build_journal()
	hide()

func label(txt:String,size:int=16,color:Color=CREAM)->Label:
	var l:=Label.new()
	l.text=txt;l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",size)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func button(txt:String,call:Callable)->Button:
	var b:=Button.new()
	b.text=txt;b.custom_minimum_size=Vector2(90,42);b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",16)
	b.pressed.connect(func():game.play_ui_sound("click"))
	b.pressed.connect(call)
	return b

func panel(parent:Control,margin:float=18.0)->VBoxContainer:
	var bg:=ColorRect.new()
	bg.color=Color("101c24")
	bg.mouse_filter=Control.MOUSE_FILTER_STOP
	parent.add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m:=MarginContainer.new()
	parent.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]:m.add_theme_constant_override("margin_"+side,int(margin))
	var outer:=PanelContainer.new()
	outer.add_theme_stylebox_override("panel",game.style_panel())
	m.add_child(outer)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",10)
	outer.add_child(v)
	return v

func build_journal()->void:
	journal=Control.new();add_child(journal);journal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout:=panel(journal)
	var header:=HBoxContainer.new();layout.add_child(header)
	var title:=label("THE BROKEN CROWN  ·  Campaign",30,GOLD);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
	game.add_task_summary(header,300)
	header.add_child(button("Return to kingdom",close_journal))
	var body:=HBoxContainer.new();body.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",18);layout.add_child(body)
	var chapter_scroll:=ScrollContainer.new()
	chapter_scroll.custom_minimum_size.x=280
	chapter_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	chapter_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(chapter_scroll)
	chapter_list=VBoxContainer.new()
	chapter_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chapter_list.add_theme_constant_override("separation",7)
	chapter_scroll.add_child(chapter_list)
	var divider:=VSeparator.new();body.add_child(divider)
	var story_panel:=VBoxContainer.new();story_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_child(story_panel)
	briefing=RichTextLabel.new();briefing.bbcode_enabled=true;briefing.add_theme_font_size_override("normal_font_size",17)
	briefing.size_flags_vertical=Control.SIZE_EXPAND_FILL
	briefing.custom_minimum_size=Vector2(430,350);story_panel.add_child(briefing)
	var note:=label("Chapter missions use your trained troops and actual island battlefields. Main-kingdom tasks remain available.",14,MUTED);story_panel.add_child(note)
	var right_div:=VSeparator.new();body.add_child(right_div)
	var right:=VBoxContainer.new();right.custom_minimum_size.x=310;body.add_child(right)
	roster_title=label("Expedition roster",20,GOLD);right.add_child(roster_title)
	var info:=label("Choose camp or patrol troops. Tower guards stay home.",14,MUTED);right.add_child(info)
	var roster_scroll:=ScrollContainer.new();roster_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	roster_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;roster_scroll.custom_minimum_size=Vector2(290,290);right.add_child(roster_scroll)
	roster=VBoxContainer.new();roster.size_flags_horizontal=Control.SIZE_EXPAND_FILL;roster_scroll.add_child(roster)
	var row:=HBoxContainer.new();right.add_child(row)
	row.add_child(button("Select best",select_best))
	row.add_child(button("Clear",clear_selection))
	launch=button("Launch expedition",start_expedition)
	right.add_child(launch)
	status=label("",15,MUTED);status.custom_minimum_size.y=46;layout.add_child(status)
	var footer:=HBoxContainer.new();layout.add_child(footer)
	reward_button=button("Collect campaign rewards",claim_rewards);footer.add_child(reward_button)
	footer.add_child(button("Save checkpoint",func():game.save_checkpoint();status.text=game.status))
	footer.add_child(button("View last report",show_last_report))
	footer.add_child(button("Ending & credits",open_epilogue))

func sync_tutorial()->void:
	if next_chapter==0 and game.tutorial_done:
		next_chapter=1
		viewed=1
		game.task_complete("CHAPTER II COMPLETE · The Goblin Threat unlocked")
		game.notice("Chapter III is beginning. The western scouts have an urgent report.")

func serialize()->Dictionary:
	return {"version":16,"chapter_ten_choice":chapter_ten_choice,"chapter_nine_briefed":chapter_nine_briefed,"chapter_eight_judgement_done":chapter_eight_judgement_done,"chapter_eight_confession_done":chapter_eight_confession_done,"chapter_eight_escort_done":chapter_eight_escort_done,"chapter_eight_traitor_name":chapter_eight_traitor_name,"chapter_eight_traitor_number":chapter_eight_traitor_number,"chapter_eight_roster":chapter_eight_roster.duplicate(true),"chapter_eight_roster_reviewed":chapter_eight_roster_reviewed,"orc_defense_done":orc_defense_done,"goblin_warning_done":goblin_warning_done,"formation_prepared":formation_prepared,"next_chapter":next_chapter,"pending_rewards":pending_rewards.duplicate(),"epilogue_seen":seen_epilogue,"intro_seen":intro_seen.duplicate(),"home_defense_done":home_defense_done,"witness_seen":witness_seen.duplicate(),"evidence_seen":evidence_seen.duplicate(),"puzzle_solved":puzzle_solved,"checkpoint_chapter":checkpoint_chapter,"stolen_count":stolen_count,"child_missing":child_missing}

func restore(data:Dictionary)->void:
	next_chapter=clampi(int(data.get("next_chapter",0)),0,Story.CHAPTERS.size())
	checkpoint_chapter=int(data.get("checkpoint_chapter",-1))
	stolen_count=int(data.get("stolen_count",0))
	if int(data.get("version",1))<2 and next_chapter>=6:next_chapter=8
	intro_seen.assign(data.get("intro_seen",[]))
	# V25/V26 opened the eastern title only after the kidnapping dialogue.
	orc_defense_done=bool(data.get("orc_defense_done",false))
	orc_warning_done=orc_defense_done
	orc_manual_defense_ready=orc_defense_done
	orc_defense_started=false
	child_missing=bool(data.get("child_missing",false))
	if next_chapter==3:child_missing=orc_defense_done
	witness_seen.assign(data.get("witness_seen",[]))
	evidence_seen.assign(data.get("evidence_seen",[]))
	chapter_eight_roster.assign(data.get("chapter_eight_roster",[]))
	chapter_eight_roster_reviewed=bool(data.get("chapter_eight_roster_reviewed",false))
	chapter_eight_traitor_name=str(data.get("chapter_eight_traitor_name",""))
	chapter_eight_traitor_number=str(data.get("chapter_eight_traitor_number",""))
	chapter_eight_escort_done=bool(data.get("chapter_eight_escort_done",false))
	chapter_eight_confession_done=bool(data.get("chapter_eight_confession_done",false))
	chapter_eight_judgement_done=bool(data.get("chapter_eight_judgement_done",next_chapter>6))
	chapter_nine_briefed=bool(data.get("chapter_nine_briefed",next_chapter>7))
	home_defense_done=bool(data.get("home_defense_done",next_chapter>1))
	formation_prepared=bool(data.get("formation_prepared",false))
	goblin_defense_started=false
	manual_defense_ready=false
	goblin_warning_done=bool(data.get("goblin_warning_done",home_defense_done))
	if not home_defense_done:formation_prepared=false
	if next_chapter==1 and int(data.get("version",1))<4 and stolen_count<=0:home_defense_done=false
	# Older saves could stop after the theft but before forming the army.
	# Restart that unfinished Chapter III scene rather than leaving a locked task.
	if next_chapter==1 and int(data.get("version",1))<6 and home_defense_done and not formation_prepared:
		if stolen_count>0 and game.sheep_nodes.is_empty():return_flock(false)
		home_defense_done=false
		goblin_warning_done=false
		intro_seen.erase(3)
		game.chapter_two_thanks_pending=true
	puzzle_solved=bool(data.get("puzzle_solved",next_chapter>6))
	if game.tutorial_done:next_chapter=maxi(1,next_chapter)
	var saved:Array=data.get("pending_rewards",[0,0,0,0])
	pending_rewards=[0,0,0,0]
	for i in range(mini(4,saved.size())):pending_rewards[i]=maxi(0,int(saved[i]))
	seen_epilogue=bool(data.get("epilogue_seen",false))
	chapter_ten_choice=str(data.get("chapter_ten_choice",""))
	if chapter_ten_choice not in ["elara","rhea","none"]:chapter_ten_choice=""
	unlocked_epilogue=next_chapter>=8
	viewed=mini(next_chapter,Story.CHAPTERS.size()-1)

func objective()->String:
	if next_chapter>=Story.CHAPTERS.size():return "Campaign complete · Free kingdom"
	return "Story "+Story.CHAPTERS[next_chapter].number+" · "+Story.CHAPTERS[next_chapter].title

func open_journal()->void:
	if in_battle or intro_active or travelling:return
	sync_tutorial()
	if (next_chapter==1 or (next_chapter==3 and not orc_defense_done) or next_chapter==4) and game.tutorial_done:
		# Chapter III is guided entirely from the world task card.
		hide()
		game.close_competing_panels(null)
		game.task_dialogue.reopen()
		return
	if not game.strategic_ready or game.phase not in [game.Phase.PREPARE,game.Phase.WAVE]:
		game.notice("Reach the kingdom before opening the campaign.");return
	open_count+=1
	game.shop_overlay.hide();game.building_panel.hide();game.map_overlay.hide();game.mission_overlay.hide();game.guide_overlay.hide()
	viewed=-1 if game.chapter_one_complete and not game.tutorial_done else mini(next_chapter,Story.CHAPTERS.size()-1)
	clear_selection_no_refresh()
	rebuild()
	if viewed==next_chapter and viewed>0 and next_chapter<Story.CHAPTERS.size():select_best()
	show();journal.show();move_to_front()
	if game.tutorial_done and viewed==next_chapter and viewed>=1 and viewed<Story.CHAPTERS.size() and (not intro_seen.has(viewed+2) or (viewed==1 and not home_defense_done) or (viewed==7 and not chapter_nine_briefed and chapter_nine_briefing_blocker().is_empty()) or (viewed==8 and not seen_epilogue and not chapter_ten_choice.is_empty())):
		game.play_current_chapter_entry.call_deferred()

func close_journal()->void:
	if in_battle or intro_active or travelling:return
	if is_instance_valid(result_box) and last_result.get("outcome","Victory")!="Victory":return
	if is_instance_valid(story_scene):
		story_scene.queue_free();story_scene=null
		journal.show()
	hide()
	if is_instance_valid(result_box):result_box.queue_free();result_box=null
	if is_instance_valid(epilogue_screen):epilogue_screen.queue_free();epilogue_screen=null
	game.update_hud()

func eligible()->Array:
	var ready:Array=[]
	for t in game.troops:
		if is_instance_valid(t) and t.alive and t.hp>0 and t.get_meta("assignment","camp") in ["camp","patrol"] and not t.has_meta("raid_session") and not t.has_meta("arrival_group") and not t.has_meta("raid_target"):
			ready.append(t)
	return ready

func selected_units()->Array:
	var result:Array=[]
	for a in eligible():
		if roster_selected.has(a.get_instance_id()):result.append(a)
	return result

func clear_selection_no_refresh()->void:roster_selected.clear()
func clear_selection()->void:
	clear_selection_no_refresh()
	refresh_roster()
func mission_reinforcements()->Array:
	var assigned:Array=[]
	if next_chapter!=1:return assigned
	for t in eligible():
		if str(t.get_meta("origin_kingdom","")) in ["Silver Coast","Red Kingdom"]:assigned.append(t)
	return assigned

func active_formation()->Dictionary:
	if game.saved_rallies.is_empty():return {}
	if not game.rally_slots.is_empty():return game.rally_slots
	return game.saved_rallies.values().back()

func select_best()->void:
	roster_selected.clear()
	if viewed!=next_chapter or viewed<=0 or viewed>=Story.CHAPTERS.size() or is_story_chapter(viewed):return
	var units:=eligible()
	units.sort_custom(func(a,b):
		var score_a:float=float(a.hp)*0.6+float(a.damage)*2.2+float(a.rank)*12+(120.0 if viewed==4 and (a.ranged or a.get_meta("role","")=="siege") else 0.0)
		var score_b:float=float(b.hp)*0.6+float(b.damage)*2.2+float(b.rank)*12+(120.0 if viewed==4 and (b.ranged or b.get_meta("role","")=="siege") else 0.0)
		return score_a>score_b)
	if viewed==1:
		var reinforcements:=mission_reinforcements()
		for t in reinforcements:
			if roster_selected.size()<15:roster_selected[t.get_instance_id()]=true
	if viewed==2:
		for t in units:
			if t.get_meta("role","")=="monk":
				roster_selected[t.get_instance_id()]=true;break
	var target_count:int=int(Story.CHAPTERS[viewed].limit)
	for t in units:
		if roster_selected.size()>=target_count:break
		roster_selected[t.get_instance_id()]=true
	refresh_roster()

func view_chapter(index:int)->void:
	viewed=index
	roster_selected.clear()
	rebuild()

func rebuild()->void:
	for n in chapter_list.get_children():
		chapter_list.remove_child(n);n.queue_free()
	var complete_count:=next_chapter+1 if next_chapter>0 else (1 if game.chapter_one_complete else 0)
	var progress:=label("%d / 10 chapters completed"%mini(10,complete_count),16,GOLD);chapter_list.add_child(progress)
	for i in range(Story.CHAPTERS.size()):
		var d:Dictionary=Story.CHAPTERS[i]
		var state:="COMPLETE" if i<next_chapter or (i==0 and game.chapter_one_complete) else ("CURRENT" if i==next_chapter and i==0 else ("CURRENT" if i==next_chapter and game.tutorial_done else "LOCKED"))
		var b:=button(d.number+" · "+d.title+"\n"+state,view_chapter.bind(i))
		b.custom_minimum_size=Vector2(270,50)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size",15)
		b.modulate=Color("b9e1b3") if state=="COMPLETE" else (Color.WHITE if state=="CURRENT" else Color("8b969d"))
		b.disabled=state=="LOCKED"
		chapter_list.add_child(b)
		if i==0:
			var build_state:="COMPLETE" if game.tutorial_done else ("CURRENT" if game.chapter_one_complete else "LOCKED")
			var build_btn:=button("II · Build the Kingdom\n"+build_state,view_chapter.bind(-1))
			build_btn.custom_minimum_size=Vector2(270,50)
			build_btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
			build_btn.add_theme_font_size_override("font_size",15)
			build_btn.modulate=Color("b9e1b3") if game.tutorial_done else (Color.WHITE if game.chapter_one_complete else Color("8b969d"))
			build_btn.disabled=build_state=="LOCKED"
			chapter_list.add_child(build_btn)
	if viewed==-1:
		briefing.clear()
		briefing.append_text("[color=#f1c776][font_size=27]CHAPTER II — Build the Kingdom[/font_size][/color]\n\nKing Aldren has entrusted you with restoring the kingdom. Build and train in peace before the island expeditions.\n\n"+("Chapter complete.\n\nSealed exchange note: "+game.chapter_two_trade_clue if game.tutorial_done and game.chapter_two_trade_done else ("Chapter complete." if game.tutorial_done else game.chapter_two_checklist())))
		status.text="Complete every objective to unlock Chapter III. No invasion or deadline during Chapter II."
		refresh_roster()
		return
	var chapter:Dictionary=Story.CHAPTERS[viewed]
	briefing.clear()
	briefing.append_text("[color=#f1c776][font_size=27]CHAPTER "+chapter.number+" — "+chapter.title+"[/font_size][/color]\n[color=#b7bdc1]"+chapter.place+"[/color]\n\n")
	if viewed>next_chapter:
		briefing.append_text("Complete the preceding chapter to reveal this mission.\n\nRequired castle level: "+str(chapter.level))
	elif viewed<next_chapter or (viewed==0 and game.chapter_one_complete):
		briefing.append_text("[color=#b9e1b3][b]Chapter complete[/b][/color]\n\n"+chapter.ending)
	else:
		briefing.append_text(chapter.brief+"\n\n[color=#f1c776][b]Council orders[/b][/color]\n"+chapter.orders+"\n\n")
		for line in chapter.dialogue:
			# The briefing must not reveal the enemy's later surrender text.
			if line[0] not in ["Aldren","Elara","Commander"]:continue
			briefing.append_text("[color=#dfc090][b]"+line[0]+"[/b][/color]\n"+line[1]+"\n\n")
		if viewed>0:briefing.append_text("[color=#b9e1b3]Victory rewards: %dg · %dw · %ds · %df[/color]"%chapter.reward)
	reward_button.text="Collect rewards (%d)"%int(pending_rewards.reduce(func(a,b):return a+b,0))
	reward_button.disabled=pending_rewards.all(func(value):return int(value)==0)
	if next_chapter>=Story.CHAPTERS.size():status.text="All current chapters complete. Continue sandbox play or replay the ending."
	else:status.text="The kingdom's progress is recorded in your peaceful checkpoint."
	refresh_roster()

func is_story_chapter(index:int)->bool:
	return index>=0 and index<Story.CHAPTERS.size() and Story.CHAPTERS[index].faction in ["investigation","puzzle","ending"]

func refresh_roster()->void:
	for n in roster.get_children():
		roster.remove_child(n);n.queue_free()
	roster_choices.clear()
	if viewed<=0 or viewed!=next_chapter or next_chapter>=Story.CHAPTERS.size():
		roster.add_child(label("No expedition available for this chapter.",15,MUTED))
		launch.disabled=true
		return
	if is_story_chapter(viewed):
		roster_title.text="Council mission"
		roster.add_child(label("Report the restored buildings, army and supplies to King Aldren inside the castle." if viewed==5 else ("No expedition roster is required. Read the testimony and evidence to progress." if viewed!=8 else "Choose the Commander’s story outcome, welcome the allied visitors, and watch the finale."),16,MUTED))
		refresh_status()
		return
	if viewed==1 and not home_defense_done:
		roster_title.text="Nighttime report"
		roster.add_child(label("Watch the nighttime raid and hear the shepherd’s report before assembling an expedition.",16,CREAM))
		refresh_status()
		return
	var units:=eligible()
	var lim:int=Story.CHAPTERS[viewed].limit
	roster_title.text="Expedition %d / %d"%[selected_units().size(),lim]
	if viewed==7:
		roster.add_child(label("King Aldren · Royal companion (automatic)",15,GOLD))
	for t in units:
		var row:=CheckBox.new()
		row.text="%s  R%d  %d/%d HP"%[t.unit_name,t.rank,t.hp,t.max_hp]
		row.clip_text=true;row.custom_minimum_size=Vector2(285,36);row.focus_mode=Control.FOCUS_NONE
		row.add_theme_font_size_override("font_size",14)
		var id:int=t.get_instance_id()
		row.button_pressed=roster_selected.has(id)
		row.toggled.connect(func(yes:bool):
			if yes and roster_selected.size()>=lim:
				row.set_pressed_no_signal(false)
			elif yes:roster_selected[id]=true
			else:roster_selected.erase(id)
			refresh_status())
		roster.add_child(row);roster_choices[id]=row
	if units.is_empty():roster.add_child(label("Train troops in your barracks or archery range first.",15,MUTED))
	refresh_status()

func chapter_nine_briefing_blocker()->String:
	if next_chapter!=7 or not game.tutorial_done or not game.strategic_ready:return "Reach Chapter IX first."
	if game.phase!=game.Phase.PREPARE or game.wave_preview or game.attack_hold>0.0 or not game.active_raids.is_empty() or game.retaliation_pending>0:return "Finish the current invasion or raid before attending the council."
	if not game.build_jobs.is_empty() or not game.recruit_queue.is_empty():return "Finish construction and training before attending the council."
	return ""

func begin_chapter_nine_briefing()->void:
	if next_chapter!=7 or chapter_nine_briefed or travelling or in_battle or intro_active:return
	var blocker:=chapter_nine_briefing_blocker()
	if not blocker.is_empty():
		status.text=blocker
		return
	travelling=true
	if is_instance_valid(story_scene):
		story_scene.queue_free()
		story_scene=null
	journal.hide()
	hide()
	await game.play_goblin_royal_audience(9)
	chapter_nine_briefed=true
	travelling=false
	game.task_complete("Chapter IX: Royal briefing completed")
	game.ensure_chapter_checkpoint()
	game.save_checkpoint(game.SAVE_FILE,true)
	game.update_hud()
	game.notice("Chapter IX · Upgrade the castle and prepare the expedition.")

func launch_blocker()->String:
	if next_chapter==4:return "Prepare for the dragon invasion at home."
	if not game.tutorial_done or next_chapter<1 or next_chapter>=Story.CHAPTERS.size() or viewed!=next_chapter:return "Select the current chapter."
	if game.phase!=game.Phase.PREPARE or game.wave_preview or game.attack_hold>0.0 or not game.active_raids.is_empty() or (game.retaliation_pending>0 and next_chapter not in [1,3]):return "Finish the current invasion or army raid first."
	if next_chapter==7 and not chapter_nine_briefed:return "Attend the royal briefing first."
	var d:Dictionary=Story.CHAPTERS[next_chapter]
	if game.castle_level<int(d.level):return "Upgrade your castle to Level "+str(d.level)+"."
	if next_chapter==5 and (game.chapter_seven_damaged_count()>0 or not game.chapter_seven_military_ready()):return "Rebuild the damaged buildings and restore and upgrade the army first."
	if next_chapter==5 and not game.chapter_seven_resources_ready():return "Replenish the kingdom reserves: "+game.chapter_seven_resource_progress()
	if next_chapter==5 and not game.build_jobs.is_empty():return "Finish construction before returning to the royal council."
	if is_story_chapter(next_chapter):return ""
	if next_chapter==3 and not orc_defense_done:return "Defend the kingdom and discover what happened to Elara first."
	if next_chapter==1:
		if not home_defense_done:return "Witness the nighttime raid first."
		if mission_reinforcements().any(func(t):return not roster_selected.has(t.get_instance_id())):return "Use Select best to assemble the assigned expedition roster."
	var units:=selected_units()
	if units.size()<int(d.minimum):return "Select at least "+str(d.minimum)+" available soldiers."
	if units.size()>int(d.limit):return "Select no more than "+str(d.limit)+" soldiers."
	if not units.any(func(t):return t.get_meta("role","")!="monk"):return "Select at least one combat troop."
	if next_chapter==2 and not units.any(func(t):return t.get_meta("role","")=="monk"):return "Select a healer for the moonleaf expedition."
	if next_chapter==4 and units.filter(func(t):return t.ranged or t.get_meta("role","")=="siege").size()<2:return "Ember requires at least two archers or siege troops."
	return ""

func refresh_status()->void:
	if viewed!=next_chapter or viewed<=0 or next_chapter>=Story.CHAPTERS.size():return
	var reason:=launch_blocker()
	if viewed==7 and not chapter_nine_briefed:
		var briefing_blocker:=chapter_nine_briefing_blocker()
		launch.text="Attend royal briefing"
		launch.disabled=not briefing_blocker.is_empty()
		status.text=briefing_blocker if not briefing_blocker.is_empty() else "King Aldren is waiting in the castle."
		return
	if is_story_chapter(viewed):
		launch.text="Begin Chapter X" if viewed==8 else ("Report to the king" if viewed==5 else "Inspect evidence")
		launch.disabled=not reason.is_empty()
		status.text=reason if not reason.is_empty() else "The Royal Council is ready."
		return
	if viewed==1 and not home_defense_done:
		launch.text="Nighttime report"
		launch.disabled=true
		status.text=reason
		return
	launch.text="Launch Attack" if viewed in [1,3] else "Launch expedition"
	launch.disabled=not reason.is_empty()
	status.text=reason if not reason.is_empty() else "Ready to sail. Your kingdom continues working while the expedition is away."
	roster_title.text="Expedition %d / %d"%[selected_units().size(),Story.CHAPTERS[viewed].limit]

func play_chapter_title(number:int,force:bool=false)->void:
	if intro_active or (intro_seen.has(number) and not force):return
	intro_active=true
	# Chapter entry can happen at home, without an open journal or ready army.
	var journal_was_visible:bool=journal.visible
	var hud_was_visible:bool=game.hud.visible
	var previous_transition:bool=game.chapter_transition_active
	game.chapter_transition_active=true
	game.hud.hide()
	journal.hide()
	if game.audio_enabled and game.music_player.playing:
		var fade:=create_tween()
		fade.tween_property(game.music_player,"volume_db",-60.0,0.45)
		await fade.finished
	game.chapter_title_layer=CHAPTER_TITLE.new()
	game.add_child(game.chapter_title_layer)
	game.chapter_title_layer.start(game.audio_enabled,number)
	await game.chapter_title_layer.completed
	if not intro_seen.has(number):intro_seen.append(number)
	if game.audio_enabled:
		create_tween().tween_property(game.music_player,"volume_db",game.background_music_db,1.3)
	journal.visible=journal_was_visible
	game.hud.visible=hud_was_visible
	game.chapter_transition_active=previous_transition
	intro_active=false

func complete_home_defense()->void:
	# The fifth real combat defeat, not a cinematic timer, triggers the theft.
	if next_chapter==3 and orc_defense_started and not orc_defense_done:
		game.task_complete("Eastern attack stopped · 5/5")
		play_orc_kidnapping.call_deferred();return
	if next_chapter!=1 or home_defense_done or not goblin_defense_started:return
	game.task_complete("Western attack stopped · 5/5")
	play_goblin_theft.call_deferred()

func uses_march()->bool:
	return next_chapter in [1,2,3]

func show_formation_help()->void:
	if not uses_march() or not in_battle or not is_instance_valid(field) or formation_prepared:return
	game.open_rally_editor()

func on_rescue_formation_saved()->void:
	if pre_departure_formation:
		formation_prepared=true;return
	if not uses_march() or not in_battle or not is_instance_valid(field):return
	formation_prepared=true

func prepare_manual_defense()->void:
	if next_chapter!=1 or not goblin_warning_done or manual_defense_ready or travelling or home_defense_done:return
	manual_defense_ready=true
	travelling=true
	await launch_western_defense()

func launch_western_defense()->void:
	# No formation or automatic deployment at home. Respect every manual post.
	west_raid_position=game.approach_spawn(game.ENEMY_APPROACH["goblin"],game.castle_approach())
	if west_raid_position==Vector2.INF:west_raid_position=story_ground(game.ENEMY_APPROACH["goblin"])
	# If manual deployment took until morning, the troops wait
	# at their posts for the next real night. Civilians stay sheltered.
	await wait_for_western_night()
	game.chapter_transition_active=true
	game.hud.hide()
	game.camera.position_smoothing_enabled=false
	show();journal.hide()
	# A brief camera preview of five real raiders on the far western land.
	game.active_wave_faction="goblin"
	game.wave_entry=west_raid_position
	var raiders:Array=[]
	for i in range(5):
		var point:Vector2=game.approach_spawn(west_raid_position+Vector2(-48*(i/3),56*(i%3)),game.castle_approach())
		if point==Vector2.INF:point=west_raid_position
		var gob:Actor=game.spawn_faction_enemy("goblin",point,i==4,false)
		gob.set_meta("chapter_three_raider",true)
		raiders.append(gob)
	game.set_story_music(true)
	await camera_cut(west_raid_position,1.05,1.3)
	game.play_ui_sound("bell")
	await get_tree().create_timer(0.45,false).timeout
	goblin_defense_started=true
	game.phase=game.Phase.WAVE
	game.story_defense_active=true
	game.wave_preview=false
	game.wave_camera_locked=false
	for gob in raiders:
		if is_instance_valid(gob):gob.activity=true
	game.overview=true
	game.camera_goal=game.clamp_camera(west_raid_position,game.strategic_zoom)
	game.camera.position=game.camera_goal
	game.camera.zoom=Vector2.ONE*game.strategic_zoom
	game.camera.reset_smoothing();game.camera.force_update_scroll()
	game.chapter_transition_active=false
	travelling=false
	game.hud.show()
	hide()
	game.notice("Defend the western approach · Goblins remaining: 5")
	game.task_dialogue.reopen()
	game.update_hud()

func launch_goblin_attack()->void:
	if next_chapter!=1 or travelling or in_battle or not home_defense_done:return
	viewed=1
	select_best()
	var reason:=launch_blocker()
	if not reason.is_empty():
		game.notice(reason);return
	start_expedition()

func launch_next_island()->void:
	if next_chapter not in [2,3] or travelling or in_battle or intro_active:return
	if next_chapter==3 and not orc_defense_done:return
	viewed=next_chapter
	select_best()
	var reason:=launch_blocker()
	if not reason.is_empty():
		open_journal();game.notice(reason);return
	start_expedition()


func start_expedition()->void:
	if intro_active or in_battle or travelling:return
	if next_chapter==4:
		hide();journal.hide()
		game.play_current_chapter_entry();return
	if game.tutorial_done and viewed==next_chapter and next_chapter>=1 and next_chapter<Story.CHAPTERS.size():
		await play_chapter_title(next_chapter+2)
	if next_chapter==7 and not chapter_nine_briefed:
		await begin_chapter_nine_briefing()
		return
	if (next_chapter==1 and not home_defense_done) or (next_chapter==3 and not orc_defense_done):
		return
	var reason:=launch_blocker()
	if not reason.is_empty():status.text=reason;return
	var chapter_path:String=game.chapter_save_path(next_chapter+2)
	if checkpoint_chapter!=next_chapter or not FileAccess.file_exists(chapter_path):
		if not game.build_jobs.is_empty() or not game.recruit_queue.is_empty():
			status.text="Finish construction and training before the chapter checkpoint.";game.notice(status.text);return
		checkpoint_chapter=next_chapter
		# Chapter III already has a pre-theft checkpoint. Never replace it with a stolen-flock save.
		if not (next_chapter in [1,3] and FileAccess.file_exists(chapter_path)) and not game.save_checkpoint(chapter_path,true):
			checkpoint_chapter=-1
			status.text="A peaceful chapter checkpoint is required.";game.notice(status.text);return
	if next_chapter==1:
		close_journal()
		travelling=true
		await home_dialogue([
			["Military officer","Commander, the expedition soldiers are ready to follow you.","officer",1],
			["Commander","Soldiers! We fight for our homes and our people. Stand together, protect one another, and bring our flock home!","player",2],
			["Commander","We march west today. The goblin camps will not threaten our people again.","player",2]])
		travelling=false
		show();journal.hide()
	elif next_chapter==2:
		close_journal()
		travelling=true
		await home_dialogue([
			["Royal healer","Moonleaf is our only hope. I will accompany your expedition to identify it.","man",2],
			["Commander","Form up. We march north to the elf forest and will seek a peaceful exchange.","player",2]])
		travelling=false
		show();journal.hide()
	elif next_chapter==3:
		close_journal()
		travelling=true
		await home_dialogue([
			["Military officer","Commander, our expedition is ready. We know the eastern shore where the orcs fled.","officer",1],
			["Commander","Form up. Bring Princess Elara home safely.","player",2]])
		travelling=false
		show();journal.hide()
	if is_story_chapter(next_chapter):
		if next_chapter==8:open_epilogue()
		elif next_chapter==5:finish_chapter_seven()
		else:open_investigation(next_chapter)
		return
	var units:=selected_units()
	if units.is_empty():select_best();units=selected_units()
	if units.is_empty():return
	journal.hide()
	travelling=true
	var march_units:=units.duplicate()
	if next_chapter==7:
		await deploy_royal_expedition_king()
		if is_instance_valid(royal_expedition_king):march_units.append(royal_expedition_king)
	if next_chapter==7:island_preview_done=false
	if uses_march():
		formation_prepared=false
		expedition_assembled=false
		island_preview_done=false
		if next_chapter in [2,3]:
			pre_departure_formation=true
			game.open_rally_editor()
			while not formation_prepared:
				await get_tree().process_frame
				if formation_prepared:break
				if not is_instance_valid(game.rally_editor) or not game.rally_editor.visible:
					# Allow the deferred save callback to finish before treating closure as cancellation.
					await get_tree().process_frame
					if formation_prepared:break
					pre_departure_formation=false
					travelling=false
					hide()
					game.hud.show()
					game.notice("Formation cancelled. Start expedition again when ready.")
					game.task_dialogue.reopen()
					return
			pre_departure_formation=false
		await march_player_to_shore(march_units,str(Story.CHAPTERS[next_chapter].faction))
	else:await march_to_shore(march_units,str(Story.CHAPTERS[next_chapter].faction))
	game.make_castle_cloud()
	await game.animate_castle_cloud(1.0,1.0)
	# The island starts at night on its own clock; the home clock continues.
	home_departure_time=game.day_cycle.elapsed
	expedition_lighting=true
	for unit in march_units:
		if is_instance_valid(unit):unit.hide()
	game.hero.hide()
	if is_instance_valid(result_box):result_box.queue_free();result_box=null
	in_battle=true
	old_objects_process=game.objects.process_mode
	old_map_process=game.map_layout.process_mode
	# The island uses its own viewport. Keep the home world processing in
	# the background; only the expedition participants are script-controlled.
	battle_view=Control.new();battle_view.name="IslandExpedition";add_child(battle_view);battle_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout:=panel(battle_view,10)
	var d:Dictionary=Story.CHAPTERS[next_chapter]
	var header:=HBoxContainer.new();layout.add_child(header)
	var title:=label("CHAPTER "+d.number+" · "+d.place+" · Night",23,GOLD);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
	header.add_child(button("Withdraw",confirm_withdraw))
	battle_status_label=label("Preparing the expedition...",15,CREAM)
	battle_status_label.custom_minimum_size.y=44
	var task_row:=HBoxContainer.new()
	layout.add_child(task_row)
	battle_status_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	task_row.add_child(battle_status_label)
	var task_text:=VBoxContainer.new();task_text.custom_minimum_size.x=365;task_row.add_child(task_text)
	battle_task_line=label("CURRENT TASK · Prepare the expedition",17,GOLD);task_text.add_child(battle_task_line)
	battle_task_detail=label("Reach the marked objective, then press E or Next.",13,MUTED);task_text.add_child(battle_task_detail)
	battle_task_minimized=false;battle_task_key=""
	battle_task_ok=button("OK",func():
		battle_task_minimized=not battle_task_minimized
		refresh_battle_task())
	task_row.add_child(battle_task_ok)
	battle_task_next=button("Next",func():
		if is_instance_valid(field) and field.can_advance_objective():field.interact()
		refresh_battle_task())
	battle_task_next.disabled=true
	task_row.add_child(battle_task_next)
	battle_attack_button=button("Attack",func():
		if is_instance_valid(field) and field.issue_attack_order():refresh_battle_task())
	battle_attack_button.name="IslandAttackButton"
	battle_attack_button.disabled=true
	battle_attack_button.visible=uses_march() or d.faction=="red"
	battle_attack_button.add_theme_color_override("font_color",Color("ffda8a"))
	battle_attack_button.add_theme_color_override("font_hover_color",Color.WHITE)
	task_row.add_child(battle_attack_button)
	var container:=SubViewportContainer.new()
	container.stretch=true;container.size_flags_vertical=Control.SIZE_EXPAND_FILL;container.custom_minimum_size=Vector2(900,420)
	container.mouse_filter=Control.MOUSE_FILTER_STOP;layout.add_child(container)
	container.gui_input.connect(func(event:InputEvent):
		if not is_instance_valid(field) or not field.running:return
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			field.adjust_rpg_zoom(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12)
			container.accept_event()
		elif event is InputEventMagnifyGesture:
			field.adjust_rpg_zoom(event.factor)
			container.accept_event())
	var viewport:=SubViewport.new();viewport.world_2d=World2D.new();viewport.gui_disable_input=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.size=Vector2i(1190,470);container.add_child(viewport)
	field=Field.new();viewport.add_child(field)
	field.battle_finished.connect(on_battle_finished)
	field.daylight_changed.connect(func(clock_text:String):
		if is_instance_valid(title):title.text="CHAPTER "+d.number+" · "+d.place+" · "+clock_text)
	field.battle_status.connect(func(text:String):
		battle_status_label.text=text
		refresh_battle_task())
	var battle_index:int=["home","goblin","elf","orc","dragon","red"].find(str(d.faction))
	if not field.setup(game,battle_index,units):
		finish_view()
		# Setup failed: restore the participants without rewinding world time.
		restore_home_posts()
		expedition_lighting=false
		await fade_cloud_open()
		game.chapter_transition_active=false
		game.hud.show()
		travelling=false
		rebuild();status.text="No connected landing area was found. Please try again."
		return
	field.running=false
	var bar:=HBoxContainer.new();layout.add_child(bar)
	bar.add_child(button("Interact (E)",func():if is_instance_valid(field):field.interact()))
	var formation_button:=button("Form Army",show_formation_help)
	if uses_march():bar.add_child(formation_button)
	for spell in game.spell_stock:
		var spell_button:=button(spell+" (%d)"%game.spell_stock[spell],func():
			if is_instance_valid(field) and field.running and (spell!="Flame" or (not field.awaiting_attack_order and (field.faction not in ["goblin","elf","orc"] or field.goblin_phase=="battle"))) and int(game.spell_stock[spell])>0:
				game.spell_stock[spell]-=1
				field.cast_spell(spell)
				for child in bar.get_children():
					if child is Button and child.text.begins_with(spell+" ("):child.text=spell+" (%d)"%game.spell_stock[spell];child.disabled=int(game.spell_stock[spell])==0)
		spell_button.disabled=int(game.spell_stock[spell])<=0
		bar.add_child(spell_button)
	var help:=label("WASD / arrows: move · Wheel: zoom · Space: attack · Q: block · E: interact",14,MUTED)
	help.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bar.add_child(help)
	battle_status_label.text="Landfall secured. Assemble your army." if d.faction in ["goblin","elf","orc","red"] else "Night landfall secured. Follow the guide, and your troops will follow you."
	game.hud.show()
	game.play_ui_sound("trumpet")
	await fade_cloud_open()
	game.chapter_transition_active=false
	if uses_march():
		game.set_story_music(true)
		await island_dialogue([
			["Lancer","Commander, everyone has reached the island. Arrange our soldiers before the attack."],
			["Commander","Form up! No one advances until every soldier is in position."]])
		battle_task_line.text="TASK · Form the expedition army"
		battle_task_detail.text="Arrange all %d soldiers and save the formation."%field.troops.size()
		battle_status_label.text="The island guards will remain inactive until the entire army is ready."
		show_formation_help()
		while not formation_prepared and is_instance_valid(field):await get_tree().process_frame
		if not is_instance_valid(field):return
		formation_button.hide()
		expedition_march_offsets=expedition_layout_offsets(units)
		battle_task_line.text="TASK · Assemble on "+str(d.place).get_slice(" · ",0)
		field.prepare_formation(expedition_march_offsets,MARCH_SPEED)
		while is_instance_valid(field) and not field.formation_ready:
			battle_status_label.text="Formation assembling · %d / %d"%[field.formation_arrived,field.troops.size()]
			refresh_battle_task()
			await get_tree().process_frame
		if not is_instance_valid(field):return
		expedition_assembled=true
		battle_status_label.text="Every soldier is ready. Scout the enemy camp."
		var preview:=create_tween().set_parallel(true)
		preview.tween_property(field.camera,"position",field.stage_position-Vector2(0,40),1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		preview.tween_property(field.camera,"zoom",Vector2.ONE*0.8,1.5)
		await preview.finished
		await get_tree().create_timer(0.95).timeout
		if not is_instance_valid(field):return
		var back:=create_tween()
		back.tween_property(field.camera,"position",field.commander.global_position-Vector2(0,40),1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await back.finished
		island_preview_done=true
	if d.faction=="red" and is_instance_valid(field):
		await island_dialogue([
			["King Aldren","Commander, open the ranks. Let our infantry and cavalry form the front, and our archers and healers support them."],
			["Commander","All companies, assemble! Wait for my order, then advance across the battlefield."]])
		if not is_instance_valid(field):return
		field.prepare_red_formation()
		while is_instance_valid(field) and not field.formation_ready:
			battle_status_label.text="Formation assembling · %d / %d"%[field.formation_arrived,field.formation_members().size()]
			refresh_battle_task()
			await get_tree().process_frame
		island_preview_done=true
	if is_instance_valid(field):
		field.running=true
		if field.awaiting_attack_order:
			battle_status_label.text="Formation ready · Press Attack to launch the army."
			field.message="Army ready · Press Attack to advance on the capital." if field.faction=="red" else "Army ready · Press Attack to advance on the camp."
		refresh_battle_task()
	travelling=false

func refresh_battle_task()->void:
	if not is_instance_valid(field) or not is_instance_valid(battle_task_line):return
	var ready:bool=field.can_advance_objective()
	var order_ready:bool=field.can_issue_attack_order()
	var key:String=field.stage_title()+(" · ready" if ready else (" · order" if order_ready else ""))
	if key!=battle_task_key:
		battle_task_key=key
		battle_task_minimized=false
	if field.formation_active:
		battle_task_line.text="TASK · Assemble formation"
	elif field.formation_ready and not island_preview_done and uses_march():
		battle_task_line.text="TASK · Scout the camp"
	else:
		battle_task_line.text=("✓ " if ready else "TASK · ")+field.stage_title()+(" · Next" if ready else "")
		if not field.returning:battle_task_line.text+=" (%d/%d)"%[field.wave,field.wave_total]
	battle_task_line.visible=true
	battle_task_detail.visible=not battle_task_minimized
	if order_ready:battle_task_detail.text="Press Attack to send all companies across the capital." if field.faction=="red" else "Press Attack to order all soldiers toward the camp."
	elif field.commander_fallen:battle_task_detail.text="The commander has fallen. The remaining soldiers fight on."
	elif field.attack_order_active:battle_task_detail.text="Your army is attacking. Control the commander with WASD."
	elif field.formation_active:battle_task_detail.text="Every soldier must reach their assigned slot."
	elif field.faction in ["goblin","elf","orc"]:
		match field.goblin_phase:
			"approach","dialogue":battle_task_detail.text="The leader approaches. Your soldiers fall back behind the commander."
			"duel":battle_task_detail.text="Fight the leader yourself · Space: attack · Q: block."
			"victory_pause":battle_task_detail.text="Enemy leader defeated. Await the soldier's report."
			"retreat_ready":battle_task_detail.text="Mission complete. Press Retreat to depart."
			"return":battle_task_detail.text="The commander leads the group to the shore. Each follows a fixed route."
			_:battle_task_detail.text="Complete the marked objective."
	elif field.faction=="red" and field.returning:
		battle_task_detail.text="Both kings and all survivors are ready. Return to the Blue Kingdom." if ready else "The army and both kings are marching together to the shore."
	else:battle_task_detail.text="Objective ready — press Next." if ready else ("Reach the marked objective." if field.faction=="red" else "Follow the guide and complete the marked objective.")
	battle_task_ok.text="Show task" if battle_task_minimized else "OK"
	battle_task_next.disabled=not ready
	battle_task_next.text="Retreat" if field.faction in ["goblin","elf","orc"] and field.goblin_phase=="retreat_ready" else ("Return home" if field.returning else "Next")
	if is_instance_valid(battle_attack_button):
		battle_attack_button.visible=(uses_march() or field.faction=="red") and not field.returning and not field.awaiting_interaction and field.goblin_phase in ["waiting","battle"]
		battle_attack_button.text="Attacking" if field.attack_order_active else "Attack"
		battle_attack_button.disabled=not order_ready

func steal_flock()->void:
	if stolen_count>0:return
	stolen_count=game.sheep_nodes.size()
	for sheep in game.sheep_nodes:
		if is_instance_valid(sheep):sheep.queue_free()
	game.sheep_nodes.clear()
	

func return_flock(announce:bool=true)->void:
	for i in range(stolen_count):
		var sheep:Node2D=game.place_scene(game.SHEEP,game.current_farm_position()+Vector2((i%4)*24,90+floori(float(i)/4)*25))
		game.sheep_nodes.append(sheep)
		game.configure_sheep(sheep)
	if announce:game.village_story.unique("shepherd","All %d missing sheep are home safely! Thank you, Commander."%stolen_count,1)
	stolen_count=0

func hide_child()->void:
	# Preserve the save-key for old checkpoints; do not hide any village child.
	child_missing=true

func fade_cloud_open()->void:
	await get_tree().process_frame
	await get_tree().process_frame
	await game.animate_castle_cloud(0.0,1.0)
	if is_instance_valid(game.castle_cloud_layer):game.castle_cloud_layer.queue_free()
	game.castle_cloud_layer=null
	game.castle_cloud=null

func deploy_royal_expedition_king()->void:
	if next_chapter!=7 or is_instance_valid(royal_expedition_king):return
	var actor:Actor=game.UNIT_SCENES["warrior"].instantiate()
	actor.team="ally"
	actor.position=game.castle_door()
	game.objects.add_child(actor)
	game.configure_royal_expedition_king(actor)
	game.add_ground_shadow(actor)
	actor.activity=false
	actor.collision_layer=0;actor.collision_mask=0
	royal_expedition_king=actor
	game.king.hide()
	actor.show()
	actor.play_anim("run")
	var entry:=create_tween()
	entry.tween_property(actor,"global_position",game.castle_approach(),0.9)
	await entry.finished
	actor.home=game.castle_approach();actor.order=actor.home
	actor.play_anim("idle")

func clear_royal_expedition_king()->void:
	if is_instance_valid(royal_expedition_king):
		royal_expedition_king.hide()
		royal_expedition_king.queue_free()
	royal_expedition_king=null
	if is_instance_valid(game.king):game.king.hide()

func march_to_shore(units:Array,faction:String)->void:
	home_posts.clear()
	var direction:Vector2=game.enemy_base_heading(faction)
	var origin:Vector2=game.castle_approach()
	var shore:=origin
	# Walk to the furthest reachable coastal point along this island's heading.
	for i in range(1,95):
		var point:Vector2=origin+direction*float(i)*65.0
		if not game.is_land(point):break
		if game.valid_ground(point):shore=point
	if game.route_between(origin,shore).is_empty():shore=origin
	home_shore=shore
	for unit in units:
		home_posts[unit.get_instance_id()]={"position":unit.global_position,"home":unit.home,"order":unit.order}
		game.clear_walk(unit)
	var elapsed:=0.0
	while elapsed<14.0:
		var delta:=get_process_delta_time()
		elapsed+=delta
		var all_arrived:=true
		for i in range(units.size()):
			var unit:Actor=units[i]
			var goal:=shore+Vector2((i%5-2)*24,floori(float(i)/5)*24)
			if game.travel_node(unit,goal,maxf(unit.speed,300.0),delta)!=2:
				all_arrived=false;unit.play_anim("run")
			else:unit.play_anim("idle")
		game.camera.position=game.camera.position.lerp(units[0].global_position,minf(1.0,delta*3.0))
		if all_arrived:break
		await get_tree().process_frame

func restore_home_posts()->void:
	for unit in game.troops:
		if not is_instance_valid(unit) or not unit.alive or not home_posts.has(unit.get_instance_id()):continue
		var record:Dictionary=home_posts[unit.get_instance_id()]
		unit.home=record.home;unit.order=record.order
		unit.collision_layer=int(record.get("layer",unit.collision_layer));unit.collision_mask=int(record.get("mask",unit.collision_mask))
		unit.show();unit.activity=true
		if game.valid_ground(record.position):unit.global_position=record.position
		game.clear_walk(unit)
		unit.play_anim("idle")
	home_posts.clear()
	clear_royal_expedition_king()

func march_home(survivor_ids:Array=[])->void:
	var units:Array=[]
	for unit in game.troops:
		if is_instance_valid(unit) and unit.alive and home_posts.has(unit.get_instance_id()) and unit.get_instance_id() in survivor_ids:
			units.append(unit);unit.show();game.clear_walk(unit)
	if is_instance_valid(royal_expedition_king) and home_posts.has(royal_expedition_king.get_instance_id()):
		units.append(royal_expedition_king);royal_expedition_king.show();game.clear_walk(royal_expedition_king)
	var elapsed:=0.0
	# Give long coastal routes time to complete before the sunrise reveal.
	# The final safety restore only runs for obstructed/very long routes.
	while not units.is_empty() and elapsed<35.0:
		var delta:=get_process_delta_time();elapsed+=delta
		var all_arrived:=true
		for unit in units:
			var record:Dictionary=home_posts[unit.get_instance_id()]
			if game.travel_node(unit,record.position,maxf(unit.speed,340.0),delta)!=2:
				all_arrived=false;unit.play_anim("run")
			else:unit.play_anim("idle")
		game.camera.position=game.camera.position.lerp(units[0].global_position,minf(1.0,delta*3.0))
		game.animate_expedition_torches(delta)
		if all_arrived:break
		await get_tree().process_frame

func return_with_clouds(survivor_ids:Array,lost_ids:Array)->void:
	# Island night -> home night -> march home -> morning, all swaps covered.
	game.make_castle_cloud()
	await game.animate_castle_cloud(1.0,1.0)
	finish_view()
	journal.hide()
	# Failed/withdrawn missions keep the saved checkpoint intact, but
	# casualties must not appear alive in the homeward procession.
	for unit in game.troops:
		if is_instance_valid(unit) and unit.get_instance_id() in lost_ids:unit.hide()
	await fade_cloud_open()
	await march_home(survivor_ids)
	game.make_castle_cloud()
	await game.animate_castle_cloud(1.0,1.0)
	restore_home_posts()
	expedition_lighting=false
	# Reset the strategic camera goal to the returned army's view.
	game.camera_goal=game.clamp_camera(game.camera.position,game.strategic_zoom)
	await fade_cloud_open()

func confirm_withdraw()->void:
	if not in_battle or travelling or not is_instance_valid(field) or field.finished:return
	var box:=ConfirmationDialog.new()
	box.title="Withdraw the expedition?"
	box.dialog_text="Withdraw and retry from the beginning of this chapter. The earlier chapters are kept."
	add_child(box)
	box.confirmed.connect(func():
		if is_instance_valid(field):field.finish("Withdrawn")
		box.queue_free())
	box.canceled.connect(box.queue_free)
	box.popup_centered()

func on_battle_finished(outcome:String,rows:Array)->void:
	# Defer until the field finishes the active physics callback.
	apply_battle_result.call_deferred(outcome,rows)

func apply_battle_result(outcome:String,rows:Array)->void:
	if not in_battle:return
	travelling=true
	var index:=next_chapter
	var won:=outcome=="Victory"
	var lost:Array=[]
	var returned:Array=[]
	var survivor_ids:Array=[]
	var lost_ids:Array=[]
	for row in rows:
		var unit:Actor=row.original.get_ref()
		if not is_instance_valid(unit):continue
		var record:Dictionary={"name":row.name,"role":row.role,"rank":unit.rank,"hp":row.hp,"max_hp":row.max_hp}
		if row.lost:
			lost_ids.append(unit.get_instance_id())
			lost.append(record)
			if won and unit.alive:
				unit.blocking=false
				unit.take_damage(unit.hp+1)
		else:
			survivor_ids.append(unit.get_instance_id())
			if won:
				if index==1 and bool(row.get("secret_survivor",false)):
					game.spy_branch=true
					game.spy_revealed=false
					game.chapter_two_trade_soldier=unit.unit_name
				unit.hp=clampi(int(row.hp)+12,1,unit.max_hp)
				unit.experience+=int(row.kills)*5+25
				unit.kills+=int(row.kills)
				unit.battles_survived+=1
			record.hp=unit.hp
			returned.append(record)
	if won:
		if index==1:
			# The flock appears at the shore and physically returns with the army.
			pass
		var d:Dictionary=Story.CHAPTERS[index]
		for i in range(4):pending_rewards[i]+=int(d.reward[i])
		next_chapter=mini(Story.CHAPTERS.size(),next_chapter+1)
		unlocked_epilogue=next_chapter>=8
		game.reputation+=20
		if index==2:
			# The negotiated gift is part of the expedition rewards, not a storage penalty.
			pending_rewards[1]-=30;pending_rewards[2]-=30
		claim_rewards(false)
		game.task_complete("CHAPTER "+str(d.number)+" COMPLETE · "+d.title)
	last_result={"rescued":stolen_count if index==1 and not won else (int(field.rescued_count) if is_instance_valid(field) and index in [1,3] else 0),"chapter":index,"outcome":outcome,"lost":lost,"returned":returned,"ending":Story.CHAPTERS[index].ending if won else "Retry from this chapter’s starting checkpoint. Earlier chapters remain complete."}
	if index in [1,2,3] and won:
		game.set_story_music(false)
		await return_story_expedition(index,survivor_ids,lost_ids)
		await game.play_goblin_royal_audience(index+2,royal_healer_escort)
		if is_instance_valid(royal_healer_escort):
			restore_home_posts();royal_healer_escort=null
		game.chapter_transition_active=false
		game.hud.show()
	elif outcome!="Defeat":
		game.set_story_music(false)
		await return_with_clouds(survivor_ids,lost_ids)
		if won and index==7:
			hide();journal.hide()
			await game.play_goblin_royal_audience(10)
			show()
	travelling=false
	if outcome=="Defeat":
		game.set_story_music(false)
		journal.hide()
		show_last_report()
		await get_tree().create_timer(3.0,false).timeout
		game.retry_story_checkpoint()
		return
	if won:game.complete_story_chapter(index+2)
	if index in [1,2] and won:
		await play_chapter_title(index+3)
		game.notice("Chapter IV · Select an expedition with a healer." if index==1 else "Chapter V · Prepare to defend the eastern approach.")
	journal.visible=index not in [1,2]
	viewed=mini(next_chapter,Story.CHAPTERS.size()-1)
	roster_selected.clear()
	rebuild()
	if won and index in [1,2]:select_best()
	game.refresh_roster()
	# Checkpoint rules still apply; the campaign state is included in the save.
	if won and game.phase==game.Phase.PREPARE and game.active_raids.is_empty() and game.build_jobs.is_empty() and game.recruit_queue.is_empty() and not game.wave_preview and not (game.outpost_started and not game.outpost_captured) and game.attack_hold<=0.0:
		game.save_checkpoint()
	show_last_report()

func finish_view()->void:
	in_battle=false
	if is_instance_valid(battle_view):
		battle_view.hide();battle_view.queue_free();battle_view=null
	field=null
	game.objects.process_mode=old_objects_process
	game.map_layout.process_mode=old_map_process
	journal.show()

func claim_rewards(refresh:bool=true)->void:
	var claimed:=[]
	for i in range(4):
		var room:int=maxi(0,game.resource_room(REWARDS[i]))
		var amount:=mini(int(pending_rewards[i]),room)
		if amount>0:
			game.set(REWARDS[i],int(game.get(REWARDS[i]))+amount)
			pending_rewards[i]-=amount
			claimed.append(str(amount)+" "+REWARDS[i])
	if refresh:
		rebuild()
		status.text="Collected: "+", ".join(claimed) if not claimed.is_empty() else "Free storage space to collect any remaining rewards."

func show_last_report()->void:
	if last_result.is_empty():
		status.text="No completed expedition report yet.";return
	if is_instance_valid(result_box):result_box.queue_free()
	result_box=PanelContainer.new();result_box.add_theme_stylebox_override("panel",game.style_panel())
	result_box.z_index=5
	add_child(result_box)
	result_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_box.custom_minimum_size=Vector2(760,580)
	result_box.position=(size-Vector2(760,580))*0.5
	var col:=VBoxContainer.new();result_box.add_child(col);col.add_theme_constant_override("separation",10)
	var title:=label(last_result.outcome+" · "+Story.CHAPTERS[last_result.chapter].title,26,GOLD)
	var report_header:=HBoxContainer.new();col.add_child(report_header)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;report_header.add_child(title)
	var report_task:=label("TASK · Review the report and continue" if last_result.outcome=="Victory" else "TASK · Restart the chapter",14,GOLD)
	report_task.custom_minimum_size.x=230;report_header.add_child(report_task)
	var moral:=label(last_result.ending,17);col.add_child(moral)
	var report:=RichTextLabel.new();report.bbcode_enabled=true;report.custom_minimum_size=Vector2(700,280);report.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(report)
	report.append_text(("[color=#b9e1b3][b]Surviving soldiers (%d)[/b][/color]\n" if last_result.outcome=="Defeat" else "[color=#b9e1b3][b]Returned to original posts (%d)[/b][/color]\n")%last_result.returned.size())
	for t in last_result.returned:report.append_text("%s · Rank %d · %d/%d HP\n"%[t.name,t.rank,t.hp,t.max_hp])
	if last_result.outcome=="Victory":
		if last_result.chapter==1:report.append_text("\nSheep rescued: %d\n"%last_result.get("rescued",0))
		if last_result.chapter==2:report.append_text("\nMoonleaf herb delivered to the royal healer. Supplies sent to the elves: 30 wood and 30 stone.\n")
		if last_result.chapter==3:report.append_text("\nPrincess Elara returned home safely.\n")
		var reward:Array=Story.CHAPTERS[last_result.chapter].reward.duplicate()
		if last_result.chapter==2:reward[1]-=30;reward[2]-=30
		report.append_text("\nTreasure: %d gold · %d wood · %d stone · %d food\n"%reward)
	report.append_text("\n[color=#e7a394][b]Troops lost (%d)[/b][/color]\n"%last_result.lost.size())
	for t in last_result.lost:report.append_text("%s · Rank %d\n"%[t.name,t.rank])
	if last_result.outcome=="Defeat":
		col.add_child(label("Restarting this chapter automatically…",19,GOLD))
		return
	if last_result.outcome!="Victory":
		col.add_child(button("Retry chapter from beginning",game.retry_story_checkpoint))
		return
	var action:="Begin Chapter X" if unlocked_epilogue and not seen_epilogue else "Continue"
	col.add_child(button(action,func():
		result_box.queue_free();result_box=null
		if unlocked_epilogue and not seen_epilogue:open_epilogue()
		else:
			if int(last_result.chapter) in [1,2,3]:hide()
			game.play_current_chapter_entry()))

func case_items(index:int)->Array:
	if index==6:
		prepare_chapter_eight_case()
		var ledger_lines:=PackedStringArray()
		var decoys:Array[String]=[]
		for record in chapter_eight_roster:
			if str(record.number)!=chapter_eight_traitor_number:decoys.append(str(record.number))
			if decoys.size()>=2:break
		if not decoys.is_empty():ledger_lines.append("Q-12 • "+decoys[0]+" • Flour • genuine seal")
		ledger_lines.append("Q-17 • "+chapter_eight_traitor_number+" • Three crates • damaged crown seal")
		if decoys.size()>1:ledger_lines.append("Q-21 • "+decoys[1]+" • Medical supplies • genuine seal")
		return [
			["Intercepted dispatch","A recovered message addressed to the Red Kingdom reads: 'North will deliver three crates under the grain order Q-17. Use the damaged crown mark.' No soldier name is written on it."],
			["Comparison of seals","King Aldren's real crown seal has three intact points. The Red Kingdom dispatch and the Q-17 gate pass both have the same damaged third point. The other recorded passes bear genuine seals."],
			["Western gate ledger","The archive clerk copied these dispatch entries, including the courier's registered military number:\n\n"+"\n".join(ledger_lines)+"\n\nCompare the incriminating dispatch number and seal with the Royal Army Register. The registered number identifies the courier."]
		]
	return SPY_WITNESSES if game.spy_branch else WITNESSES

# Keep the original planted warrior if he survived. On a replay or a campaign
# where that soldier is gone, the plot uses a serving infiltrator instead.
# The chosen identity is private and frozen in the checkpoint.
func prepare_chapter_eight_case()->void:
	capture_chapter_eight_roster()
	if not chapter_eight_traitor_number.is_empty():return
	var candidate_names:Array[String]=[]
	var foreign_names:Array[String]=[]
	var warrior_names:Array[String]=[]
	for t in game.troops:
		if not is_instance_valid(t) or not t.alive or t.is_queued_for_deletion():continue
		var soldier_name:String=t.unit_name
		if not chapter_eight_roster.any(func(r):return str(r.name)==soldier_name):continue
		candidate_names.append(soldier_name)
		if str(t.get_meta("origin_kingdom","")) in ["Red Kingdom","Unknown"]:foreign_names.append(soldier_name)
		if str(t.get_meta("role",""))=="warrior":warrior_names.append(soldier_name)
	if game.spy_branch and candidate_names.has(game.chapter_two_trade_soldier):
		chapter_eight_traitor_name=game.chapter_two_trade_soldier
	elif not foreign_names.is_empty():chapter_eight_traitor_name=foreign_names[0]
	elif not warrior_names.is_empty():chapter_eight_traitor_name=warrior_names[0]
	elif not candidate_names.is_empty():chapter_eight_traitor_name=candidate_names[0]
	elif not chapter_eight_roster.is_empty():chapter_eight_traitor_name=str(chapter_eight_roster[0].name)
	for record in chapter_eight_roster:
		if str(record.name)==chapter_eight_traitor_name:
			chapter_eight_traitor_number=str(record.number)
			break

func selected_case_number()->String:
	if not is_instance_valid(suspect_choice) or suspect_choice.selected<=0:return ""
	return str(suspect_choice.get_item_metadata(suspect_choice.selected))

func case_verdict_correct()->bool:
	return not chapter_eight_traitor_number.is_empty() and selected_case_number()==chapter_eight_traitor_number and is_instance_valid(proof_choice) and proof_choice.selected==2

func show_case_confirmation()->void:
	verdict_ready=true
	if is_instance_valid(case_task_label):case_task_label.text="✓ Identity confirmed"
	story_readout.text="[color=#f1c776]King Aldren[/color]\n\nThe intercepted dispatch, forged seal and gate ledger all agree. The register identifies "+chapter_eight_traitor_name+" as the courier known as North. The guards must bring this soldier before the council.\n\n[color=#b9e1b3]Identity confirmed. Await the royal audience.[/color]"
	for b in case_buttons.values():b.disabled=true
	case_ok.disabled=true
	case_next.disabled=true
	suspect_choice.disabled=true
	proof_choice.disabled=true
	if chapter_eight_confession_done:
		story_readout.text="[color=#f1c776]King Aldren[/color]\n\nThe confession confirms that the Red Kingdom planned the crises involving the goblins, elves, orcs and dragon. The council must now decide the verdict and prepare its response."
		case_task_label.text="✓ Confession recorded"
		story_submit.text="Hear royal judgement"
		story_submit.disabled=false
	elif chapter_eight_escort_done:
		story_readout.text="[color=#f1c776]King Aldren[/color]\n\n"+chapter_eight_traitor_name+" has been brought before the royal council and placed in custody. The council will hear the testimony next."
		case_task_label.text="✓ Suspect in custody"
		story_submit.text="Hear confession"
		story_submit.disabled=false
	else:
		story_submit.text="Escort suspect to castle"
		story_submit.disabled=false

func escort_confirmed_traitor()->void:
	if next_chapter!=6 or not puzzle_solved or chapter_eight_escort_done or travelling or in_battle or intro_active:return
	if chapter_eight_traitor_name.is_empty():return
	viewed=6
	var blocker:=launch_blocker()
	if not blocker.is_empty():
		game.notice(blocker)
		return
	travelling=true
	if is_instance_valid(story_submit):story_submit.disabled=true
	if is_instance_valid(story_scene):
		story_scene.queue_free()
		story_scene=null
	journal.hide()
	hide()
	var suspect:Actor=null
	for t in game.troops:
		if is_instance_valid(t) and t.alive and t.unit_name==chapter_eight_traitor_name:
			suspect=t
			break
	await game.play_goblin_royal_audience(8,null,suspect)
	# Remove only the convicted identity from the serving army after the
	# scene. No damage, battle effect or duplicate recruit is involved.
	if is_instance_valid(suspect) and suspect.alive:game.retire_troop(suspect)
	game.spy_revealed=true
	chapter_eight_escort_done=true
	chapter_eight_confession_done=true
	travelling=false
	game.task_complete("Chapter VIII: Suspect brought before the council")
	game.task_complete("Chapter VIII: Confession recorded")
	finish_chapter_eight_judgement()

# A Part 3 checkpoint may already have the suspect in custody. Resume with
# the confession without replaying the arrest or removing another soldier.
func hear_chapter_eight_confession()->void:
	if next_chapter!=6 or not puzzle_solved or not chapter_eight_escort_done or chapter_eight_confession_done or travelling or in_battle or intro_active:return
	viewed=6
	var blocker:=launch_blocker()
	if not blocker.is_empty():
		game.notice(blocker)
		return
	travelling=true
	if is_instance_valid(story_submit):story_submit.disabled=true
	if is_instance_valid(story_scene):
		story_scene.queue_free()
		story_scene=null
	journal.hide()
	hide()
	await game.play_goblin_royal_audience(8,null,null,true)
	chapter_eight_confession_done=true
	travelling=false
	game.task_complete("Chapter VIII: Confession recorded")
	finish_chapter_eight_judgement()

# Part 4 saves may stop after the testimony. Open the royal judgement only,
# with the already-detained suspect present, and never repeat the arrest.
func hear_chapter_eight_judgement()->void:
	if next_chapter!=6 or not puzzle_solved or not chapter_eight_escort_done or not chapter_eight_confession_done or chapter_eight_judgement_done or travelling or in_battle or intro_active:return
	viewed=6
	var blocker:=launch_blocker()
	if not blocker.is_empty():
		game.notice(blocker)
		return
	travelling=true
	if is_instance_valid(story_submit):story_submit.disabled=true
	if is_instance_valid(story_scene):
		story_scene.queue_free()
		story_scene=null
	journal.hide()
	hide()
	await game.play_goblin_royal_audience(8,null,null,true,true)
	travelling=false
	finish_chapter_eight_judgement()

func finish_chapter_eight_judgement()->void:
	if next_chapter!=6 or chapter_eight_judgement_done or not puzzle_solved or not chapter_eight_escort_done or not chapter_eight_confession_done:return
	chapter_eight_judgement_done=true
	var chapter:Dictionary=Story.CHAPTERS[6]
	for i in range(4):pending_rewards[i]+=int(chapter.reward[i])
	next_chapter=7
	viewed=7
	chapter_nine_briefed=false
	game.complete_story_chapter(8)
	game.reputation+=10
	claim_rewards(false)
	game.task_complete("CHAPTER VIII COMPLETE · "+chapter.title)
	game.ensure_chapter_checkpoint()
	game.save_checkpoint(game.SAVE_FILE,true)
	game.update_hud()
	game.notice("Chapter IX unlocked. Prepare for the final expedition.")
	# The existing chapter-entry controller plays the Chapter IX title.
	game.play_current_chapter_entry.call_deferred()

func capture_chapter_eight_roster()->void:
	if not chapter_eight_roster.is_empty():return
	var active:Array=[]
	for t in game.troops:
		if is_instance_valid(t) and t.alive and not t.is_queued_for_deletion():active.append(t)
	active.sort_custom(func(a,b):return a.unit_name.naturalnocasecmp_to(b.unit_name)<0)
	for i in range(active.size()):
		var t=active[i]
		var role:String=str(t.get_meta("role","warrior"))
		chapter_eight_roster.append({
			"number":"B-%04d"%(i+1),
			"name":str(t.unit_name),
			"role":str(game.ROLE_NAMES.get(role,role.capitalize())),
			"rank":str(game.RANK_TITLES[clampi(t.rank-1,0,game.RANK_TITLES.size()-1)])
		})

func case_register_row(parent:VBoxContainer,values:Array,heading:bool=false)->HBoxContainer:
	var row:=HBoxContainer.new()
	row.custom_minimum_size.y=36
	row.add_theme_constant_override("separation",14)
	parent.add_child(row)
	for i in range(values.size()):
		var cell:=label(str(values[i]),16,GOLD if heading else CREAM)
		if i==0:cell.custom_minimum_size.x=120
		elif i==1:cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		elif i==2:cell.custom_minimum_size.x=230
		else:cell.custom_minimum_size.x=190
		row.add_child(cell)
	return row

func open_case_roster()->void:
	if next_chapter!=6 or not is_instance_valid(story_scene) or is_instance_valid(case_roster_view):return
	capture_chapter_eight_roster()
	chapter_eight_roster_reviewed=true
	case_roster_view=Control.new()
	case_roster_view.z_index=10
	story_scene.add_child(case_roster_view)
	case_roster_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	case_roster_view.mouse_filter=Control.MOUSE_FILTER_STOP
	var v:=panel(case_roster_view,24)
	var head:=HBoxContainer.new()
	v.add_child(head)
	var title:=label("Royal Army Register",28,GOLD)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(button("Return to evidence",func():
		case_roster_view.hide()
		case_roster_view.queue_free()
		case_roster_view=null
		refresh_case_submit(6)))
	v.add_child(label("All serving soldiers when the council opened the investigation. Compare their registry numbers with the recovered documents.",16,MUTED))
	var search:=LineEdit.new()
	search.placeholder_text="Search name, registry number, rank or role"
	search.custom_minimum_size.y=42
	v.add_child(search)
	var total:=label("%d soldiers"%chapter_eight_roster.size(),16,GOLD)
	v.add_child(total)
	case_register_row(v,["Registry no.","Soldier name","Unit","Rank"],true)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var rows:Array=[]
	for record in chapter_eight_roster:
		var values:Array=[record.number,record.name,record.role,record.rank]
		var row:=case_register_row(list,values)
		rows.append({"node":row,"filter":" ".join(values).to_lower()})
	if rows.is_empty():v.add_child(label("No serving soldiers are recorded.",16,MUTED))
	search.text_changed.connect(func(query:String):
		var visible_count:=0
		for data in rows:
			var matches:bool=str(data.filter).contains(query.strip_edges().to_lower())
			data.node.visible=matches
			if matches:visible_count+=1
		total.text="%d / %d soldiers"%[visible_count,rows.size()])
	refresh_case_submit(6)

func open_investigation(index:int)->void:
	if index!=next_chapter or index not in [5,6]:return
	if index==6:prepare_chapter_eight_case()
	if is_instance_valid(story_scene):story_scene.queue_free()
	journal.hide()
	story_scene=Control.new()
	add_child(story_scene)
	story_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v:=panel(story_scene,24)
	var head:=HBoxContainer.new();v.add_child(head)
	var title:=label("CHAPTER "+str(Story.CHAPTERS[index].number)+" · "+Story.CHAPTERS[index].title,27,GOLD)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;head.add_child(title)
	case_task_label=label("TASK",16,GOLD)
	case_task_label.custom_minimum_size.x=250
	head.add_child(case_task_label)
	if index==6:head.add_child(button("Soldier roster (%d)"%chapter_eight_roster.size(),open_case_roster))
	head.add_child(button("Return to journal",func():
		story_scene.queue_free();story_scene=null
		journal.show();rebuild()))
	var subtitle:=label("Royal Council • Select each account to collect the evidence." if index==5 else "Royal Archive • Match the dispatch and gate ledger to a soldier in the register.",16,MUTED)
	v.add_child(subtitle)
	var row:=HBoxContainer.new();row.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(row)
	var side:=VBoxContainer.new();side.custom_minimum_size.x=295;row.add_child(side)
	case_buttons.clear()
	case_current=-1;verdict_ready=false
	var items:Array=case_items(index)
	var read:Array=witness_seen if index==5 else evidence_seen
	story_readout=RichTextLabel.new()
	story_readout.bbcode_enabled=true
	story_readout.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	story_readout.size_flags_vertical=Control.SIZE_EXPAND_FILL
	story_readout.add_theme_font_size_override("normal_font_size",21)
	story_readout.text="[color=#f1c776]"+("King Aldren" if index==5 else "Princess Elara")+"[/color]\n\n"+("Civil unrest is spreading. Listen before making a decision." if index==5 else "Trust the seal, not the banner. Every clue matters.")
	for i in range(items.size()):
		var b:=button(("✓ " if read.has(i) else "")+str(items[i][0]),read_case_item.bind(index,i))
		b.custom_minimum_size=Vector2(280,64)
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		side.add_child(b)
		case_buttons[i]=b
	row.add_child(story_readout)
	if index==6:
		var options:=HBoxContainer.new();v.add_child(options)
		suspect_choice=OptionButton.new();suspect_choice.custom_minimum_size.x=340
		options.add_child(suspect_choice)
		suspect_choice.add_item("Select a soldier")
		suspect_choice.set_item_metadata(0,"")
		for record in chapter_eight_roster:
			suspect_choice.add_item(str(record.name)+" · "+str(record.number))
			suspect_choice.set_item_metadata(suspect_choice.item_count-1,str(record.number))
		suspect_choice.get_popup().max_size=Vector2i(650,420)
		proof_choice=OptionButton.new();proof_choice.size_flags_horizontal=Control.SIZE_EXPAND_FILL;options.add_child(proof_choice)
		for x in ["Select decisive evidence","Messenger's Blue cloak","Q-17 dispatch + forged seal + gate ledger","Soldier rank alone"]:proof_choice.add_item(x)
		suspect_choice.item_selected.connect(func(_i):refresh_case_submit(index))
		proof_choice.item_selected.connect(func(_i):refresh_case_submit(index))
	var case_nav:=HBoxContainer.new();v.add_child(case_nav)
	case_ok=button("OK",func():
		story_readout.text="[color=#f1c776]Evidence collected[/color]\n\nYou can reopen any account from the list."
		case_ok.disabled=true)
	case_ok.disabled=true;case_nav.add_child(case_ok)
	case_next=button("Next",func():
		for i in range(case_items(index).size()):
			if not (witness_seen if index==5 else evidence_seen).has(i):
				read_case_item(index,i)
				return)
	case_next.disabled=true;case_nav.add_child(case_next)
	story_submit=button("Bring accounts to the king" if index==5 else "Submit verdict",func():submit_case(index))
	story_submit.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	case_nav.add_child(story_submit)
	refresh_case_submit(index)
	if index==6 and puzzle_solved and not chapter_eight_traitor_number.is_empty():show_case_confirmation()

func read_case_item(index:int,item:int)->void:
	if not is_instance_valid(story_scene) or index!=next_chapter or verdict_ready:return
	var items:Array=case_items(index)
	if item<0 or item>=items.size():return
	if index==5:
		if not witness_seen.has(item):witness_seen.append(item)
	else:
		if not evidence_seen.has(item):evidence_seen.append(item)
	var detail:String=items[item][1]
	
	case_current=item
	case_ok.disabled=false
	story_readout.text="[color=#f1c776][b]"+str(items[item][0])+"[/b][/color]\n\n"+detail
	if case_buttons.has(item) and is_instance_valid(case_buttons[item]):case_buttons[item].text="✓ "+str(items[item][0])
	refresh_case_submit(index)

func refresh_case_submit(index:int)->void:
	if not is_instance_valid(story_submit) or verdict_ready:return
	if is_instance_valid(case_task_label):
		case_task_label.text=("TASK · Interview witnesses %d/3"%witness_seen.size()) if index==5 else ("TASK · Inspect evidence %d/3"%evidence_seen.size())
		if index==6 and not chapter_eight_roster_reviewed:case_task_label.text="TASK · Review soldier roster"
		elif index==6 and evidence_seen.size()==3:case_task_label.text="TASK · Choose suspect and proof"
	if is_instance_valid(case_next):case_next.disabled=case_current<0 or (witness_seen if index==5 else evidence_seen).size()>=3
	if index==5:
		story_submit.text="Bring accounts to the king (%d/3)"%witness_seen.size()
		story_submit.disabled=witness_seen.size()<3
	else:
		story_submit.text="Submit verdict · Evidence %d/3"%evidence_seen.size()
		story_submit.disabled=not chapter_eight_roster_reviewed or evidence_seen.size()<3 or suspect_choice.selected<=0 or proof_choice.selected<=0

# Completion is one transaction, reached only after all recovery goals are met.
func finish_chapter_seven()->void:
	if next_chapter!=5 or travelling or intro_active or in_battle:return
	viewed=5
	var blocker:=launch_blocker()
	if not blocker.is_empty():
		status.text=blocker
		game.notice(blocker)
		return
	travelling=true
	if is_instance_valid(story_scene):
		story_scene.queue_free()
		story_scene=null
	journal.hide()
	hide()
	await game.play_goblin_royal_audience(7)
	# The audience provides the three reports that lead into the archive case.
	witness_seen.assign([0,1,2])
	evidence_seen.clear()
	chapter_eight_roster.clear()
	chapter_eight_roster_reviewed=false
	chapter_eight_traitor_name=""
	chapter_eight_traitor_number=""
	chapter_eight_escort_done=false
	chapter_eight_confession_done=false
	chapter_eight_judgement_done=false
	prepare_chapter_eight_case()
	puzzle_solved=false
	var chapter:Dictionary=Story.CHAPTERS[5]
	for i in range(4):pending_rewards[i]+=int(chapter.reward[i])
	next_chapter=6
	viewed=6
	game.complete_story_chapter(7)
	game.reputation+=10
	claim_rewards(false)
	game.task_complete("CHAPTER VII COMPLETE · "+chapter.title)
	travelling=false
	# Save the recovered kingdom before playing Chapter VIII's intro.
	game.ensure_chapter_checkpoint()
	game.save_checkpoint()
	await play_chapter_title(8)
	game.notice("Chapter VIII · The Traitor's Shadow. Open STORY to investigate the forged orders.")
	game.save_checkpoint()
	game.update_hud()

func submit_case(index:int)->void:
	if next_chapter!=index:return
	if index==5:
		finish_chapter_seven()
		return
	if index==6:
		if puzzle_solved:
			if chapter_eight_confession_done:hear_chapter_eight_judgement()
			elif chapter_eight_escort_done:hear_chapter_eight_confession()
			else:escort_confirmed_traitor()
			return
		if verdict_ready:return
		if not chapter_eight_roster_reviewed or evidence_seen.size()<3 or suspect_choice.selected<=0 or proof_choice.selected<=0:return
		if not case_verdict_correct():
			story_readout.text="[color=#f1c776]King Aldren[/color]\n\nThat conclusion is not supported by the dispatch, seal comparison and gate ledger. Match the correct registry number to the soldier's name. Review the evidence and try again."
			return
		puzzle_solved=true
		show_case_confirmation()
		game.task_complete("Chapter VIII: Traitor identified")
		game.save_checkpoint(game.SAVE_FILE,true)

func open_epilogue()->void:
	if intro_active or travelling or in_battle:return
	if not unlocked_epilogue:
		status.text="Complete Chapter IX to unlock the ending.";return
	if is_instance_valid(epilogue_screen) and epilogue_screen.visible:return
	if seen_epilogue:
		show_epilogue_credits();return
	await play_chapter_title(10)
	if travelling or is_instance_valid(epilogue_screen):return
	game.hud.show();show();journal.hide()
	if not chapter_ten_choice.is_empty():
		await play_peaceful_finale();return
	epilogue_screen=Control.new();epilogue_screen.name="ChapterTenChoice";add_child(epilogue_screen);epilogue_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v:=panel(epilogue_screen,54)
	var title:=label("CHAPTER X · THE UNITED KINGDOMS",30,GOLD)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(title)
	var question:=label("Choose the Commander’s future",25,CREAM);question.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(question)
	var detail:=label("Both royal families will respect the Commander’s decision. The kingdoms remain united in every ending.",16,MUTED)
	detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;v.add_child(detail)
	var choices:=HBoxContainer.new();choices.alignment=BoxContainer.ALIGNMENT_CENTER;choices.add_theme_constant_override("separation",24)
	choices.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(choices)
	add_princess_choice(choices,"elara","Princess Elara","Blue Kingdom",false)
	add_princess_choice(choices,"rhea","Princess Rhea","Former Red Kingdom",true)
	var no_choice:=button("Commander remains unmarried",func():choose_chapter_ten("none"))
	no_choice.name="ChooseUnmarried";v.add_child(no_choice)

func add_princess_choice(parent:HBoxContainer,key:String,display_name:String,kingdom_name:String,crimson:bool)->void:
	var frame:=PanelContainer.new();frame.custom_minimum_size=Vector2(270,250)
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel",game.style_panel());parent.add_child(frame)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",8);frame.add_child(col)
	var portrait:=TextureRect.new();portrait.texture=preload("res://assets/spritesheets/ui/dialogue/princess_portrait.tres")
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size=Vector2(180,165);portrait.size_flags_vertical=Control.SIZE_EXPAND_FILL
	portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if crimson:
		var material:=ShaderMaterial.new();material.shader=preload("res://assets/shaders/red_royal_palette.gdshader");portrait.material=material
	col.add_child(portrait)
	var name_label:=label(display_name,23,GOLD);name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;col.add_child(name_label)
	var sub:=label(kingdom_name,15,MUTED);sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;col.add_child(sub)
	var choose:=button("Choose "+display_name,func():choose_chapter_ten(key));choose.name="Choose"+key.capitalize();col.add_child(choose)

func choose_chapter_ten(choice:String)->void:
	if travelling or seen_epilogue or not chapter_ten_choice.is_empty() or not unlocked_epilogue or choice not in ["elara","rhea","none"]:return
	chapter_ten_choice=choice
	if is_instance_valid(epilogue_screen):epilogue_screen.queue_free();epilogue_screen=null
	# Save the branch before beginning the cinematic, so a reload cannot
	# lose the decision. If the world is busy, the final checkpoint retries.
	game.save_checkpoint(game.SAVE_FILE,true)
	await play_peaceful_finale()

func chapter_ten_outcome()->String:
	match chapter_ten_choice:
		"elara":return "The Commander accepts Princess Elara’s offer."
		"rhea":return "The Commander accepts Princess Rhea’s offer."
		"none":return "The Commander remains unmarried and continues serving the kingdom."
	return "The kingdoms are united in peace."

func play_peaceful_finale()->void:
	if travelling or seen_epilogue or chapter_ten_choice.is_empty():return
	travelling=true
	journal.hide();hide()
	game.chapter_transition_active=true
	game.hud.hide()
	game.overview=true
	game.day_cycle.set_elapsed(35.0)
	# Real locations in the player’s kingdom, not baked screenshots.
	var start_point:Vector2=game.castle_approach()
	var saved_smoothing:bool=game.camera.position_smoothing_enabled
	game.camera.position_smoothing_enabled=false
	game.camera.position=start_point;game.camera.zoom=Vector2.ONE*0.95
	game.camera.reset_smoothing()
	await get_tree().create_timer(0.8).timeout
	await camera_cut(game.current_farm_position(),0.78,2.0)
	await get_tree().create_timer(0.8).timeout
	await camera_cut(game.current_camp_position(),0.72,2.0)
	await get_tree().create_timer(0.7).timeout
	await camera_cut(game.VILLAGE_VIEW,0.45,2.7)
	await get_tree().create_timer(1.4).timeout
	await camera_cut(start_point,1.0,2.0)
	game.camera.position_smoothing_enabled=saved_smoothing
	await game.play_goblin_royal_audience(11)
	travelling=false
	seen_epilogue=true
	next_chapter=Story.CHAPTERS.size()
	unlocked_epilogue=true
	game.complete_story_chapter(10)
	game.task_complete("CHAPTER X COMPLETE · The United Kingdoms")
	game.save_checkpoint(game.SAVE_FILE,true)
	get_tree().paused=false
	get_tree().reload_current_scene.call_deferred()

func show_epilogue_credits()->void:
	get_tree().paused=false
	get_tree().reload_current_scene.call_deferred()

# Chapter III is a camera-led theft sequence, not a strategic invasion.
func home_dialogue(lines:Array)->void:
	hide()
	game.hud.show()
	game.chapter_transition_active=false
	game.show_dialogue(lines)
	while game.dialogue.visible:await get_tree().process_frame
	show()
	journal.hide()

func camera_cut(at:Vector2,zoom_value:float=1.15,duration:float=1.1)->void:
	var movement:=create_tween().set_parallel(true)
	movement.tween_property(game.camera,"position",at,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	movement.tween_property(game.camera,"zoom",Vector2.ONE*zoom_value,duration)
	await movement.finished

func scene_move(actors:Array,goals:Array,duration:float,speed:float=210.0)->void:
	var elapsed:=0.0
	while elapsed<duration:
		var delta:=maxf(0.001,get_process_delta_time())
		elapsed+=delta
		var done:=true
		for i in range(actors.size()):
			var n:Node2D=actors[i]
			if not is_instance_valid(n):continue
			var prior:Vector2=n.global_position
			var result:int=game.travel_node(n,goals[i],speed,delta)
			if result!=2:done=false
			var sprite:AnimatedSprite2D=n.get_node_or_null("AnimatedSprite2D")
			if sprite!=null:
				var moving:=prior.distance_to(n.global_position)>0.05
				if moving and absf(prior.x-n.global_position.x)>0.05:sprite.flip_h=n.global_position.x<prior.x
				var anim: String="run" if sprite.sprite_frames.has_animation("run") else ("walk" if sprite.sprite_frames.has_animation("walk") else "move")
				if moving and sprite.sprite_frames.has_animation(anim):sprite.play(anim)
				elif sprite.sprite_frames.has_animation("idle"):sprite.play("idle")
		game.animate_expedition_torches(delta)
		if done:break
		await get_tree().process_frame

func story_ground(at:Vector2)->Vector2:
	var cell:Vector2i=game.nearest_cell(at)
	return game.nav_world(cell) if cell!=game.INVALID_CELL else game.castle_approach()

func wait_for_western_night()->void:
	# No forced clock value or pause: waiting happens in the playable kingdom.
	# Leave a few seconds before dawn for the actual western spawn preview.
	if game.day_cycle.elapsed>=150.0 and game.day_cycle.elapsed<207.0:return
	game.chapter_transition_active=false
	game.hud.show()
	hide()
	game.notice("Everyone is safe indoors. Waiting for nightfall.")
	while game.day_cycle.elapsed<150.0 or game.day_cycle.elapsed>=207.0:
		await get_tree().process_frame

func begin_goblin_defense()->void:
	if travelling or in_battle or home_defense_done or goblin_warning_done or goblin_defense_started or next_chapter!=1:return
	if not game.build_jobs.is_empty() or not game.recruit_queue.is_empty():return
	var checkpoint:String=game.chapter_save_path(3)
	if not FileAccess.file_exists(checkpoint):
		if not game.save_checkpoint(checkpoint,true):return
	checkpoint_chapter=1
	formation_prepared=false
	manual_defense_ready=false
	travelling=true
	game.retaliation_pending=0
	game.chapter_three_shelter_population()
	await wait_for_western_night()
	game.play_ui_sound("bell")
	await home_dialogue([
		["Scout","Commander! We have spotted goblins approaching from the west!","scout",2],
		["Military officer","Select soldiers and place them manually on clear land in the west. No formation is required. Press Begin defense when your troops are positioned.","officer",2],
		["Commander","Everyone is safe inside. Prepare our defenses!","player",2]])
	goblin_warning_done=true
	west_raid_position=game.approach_spawn(game.ENEMY_APPROACH["goblin"],game.castle_approach())
	if west_raid_position==Vector2.INF:west_raid_position=story_ground(game.ENEMY_APPROACH["goblin"])
	defense_post=game.approach_spawn(west_raid_position+Vector2(850,0),game.castle_approach())
	if defense_post==Vector2.INF:defense_post=game.castle_approach()
	game.camera_goal=game.clamp_camera(defense_post,game.strategic_zoom)
	travelling=false
	game.chapter_transition_active=false
	game.hud.show()
	hide()
	game.task_dialogue.reopen()
	game.update_hud()

func northern_escape_route(direction:float=-1.0)->Vector2:
	# Reveal a location on the northern road, far from the farm. Three
	# parallel lanes permit the whole flock to flee west without clipping.
	var anchor:Vector2=game.CASTLE_POS+Vector2(1000,-2260)
	for dy in range(0,481,32):
		for dx in [0,128,-128,256,-256,384,-384]:
			var start:=anchor+Vector2(dx,dy)
			var clear:=true
			for lane in range(3):
				var p:=start+Vector2(0,lane*32)
				if not game.local_walk_clear(p,p+Vector2(660.0*direction,0)):
					clear=false;break
			if clear:return start
	return Vector2.INF

func play_goblin_theft()->void:
	if travelling or in_battle or home_defense_done or not goblin_defense_started or next_chapter!=1:return
	if game.story_raiders_remaining()>0:return
	travelling=true
	game.chapter_transition_active=true
	game.hud.hide()
	show();journal.hide()
	var previous:Vector2=game.camera.position
	var previous_zoom:float=game.camera.zoom.x
	game.camera.position_smoothing_enabled=false
	# After all FIVE raiders are defeated, reveal the already-stolen flock.
	# No farm attack, arrival, or pickup is shown, and no sheep remain at home.
	await get_tree().create_timer(0.55,false).timeout
	var route_start:=northern_escape_route()
	var direct_route:=route_start!=Vector2.INF
	if not direct_route:route_start=story_ground(game.CASTLE_POS+Vector2(1000,-2260))
	north_escape_start=route_start
	north_escape_end=route_start+Vector2(-460,0)
	var thieves:Array=[]
	var herd:Array=[]
	var goals:Array=[]
	scripted_flock_active=true
	northern_herd.clear()
	for sheep in game.sheep_nodes:
		if is_instance_valid(sheep):herd.append(sheep)
	stolen_count=herd.size()
	game.sheep_nodes.clear()
	# Clear any worker resource reference to an animal that is now stolen.
	for item in game.resources:
		if item.get("farm",false) and item.get("farm_kind","")=="farm":
			item.erase("animal")
			item.reserved=false
	for i in range(herd.size()):
		var sheep:Node2D=herd[i]
		sheep.show();sheep.set_process(false);sheep.set_physics_process(false)
		var point:=route_start+Vector2(-20*(i%10),32*int(i/10))
		var goal:=point+Vector2(-460,0)
		sheep.global_position=point if direct_route else story_ground(point)
		game.clear_walk(sheep)
		sheep.z_index=0
		var sprite:AnimatedSprite2D=sheep.get_node("AnimatedSprite2D")
		sprite.flip_h=true;sprite.play("move",2.0)
		goals.append(goal if direct_route else story_ground(goal))
		northern_herd.append(sheep)
	for i in range(2):
		var point:=route_start+Vector2(-195 if i==0 else 0,32 if i==0 else 64)
		var gob:Actor=game.spawn_actor(game.GOBLIN,point if direct_route else story_ground(point))
		gob.activity=false;gob.collision_layer=0;gob.collision_mask=0
		gob.sprite.flip_h=true;gob.play_anim("run")
		thieves.append(gob)
		herd.append(gob)
		goals.append(point+Vector2(-460,0) if direct_route else story_ground(point+Vector2(-460,0)))
	if direct_route:
		# They are already fleeing as the camera arrives, not running in place.
		var motion:=create_tween().set_parallel(true)
		for i in range(herd.size()):
			motion.tween_property(herd[i],"global_position",goals[i],4.2)
		await camera_cut(route_start+Vector2(-305,24),1.15,1.5)
		if motion.is_running():await motion.finished
	else:
		await camera_cut(route_start+Vector2(-305,24),1.15,1.5)
		await scene_move(herd,goals,4.0,165.0)
	await camera_cut(previous,previous_zoom,1.65)
	for n in herd:
		if is_instance_valid(n):n.queue_free()
	northern_herd.clear()
	scripted_flock_active=false
	game.camera_goal=game.clamp_camera(previous,game.strategic_zoom)
	game.camera.position=game.camera_goal
	game.camera.zoom=Vector2.ONE*game.strategic_zoom
	# Make any surviving deployed defenders available for the rescue roster.
	for t in game.troops:
		if is_instance_valid(t) and t.alive and t.get_meta("assignment","")=="deploy":
			if t.get_meta("assignment","")=="deploy":
				t.set_meta("assignment","patrol")
				t.patrol_origin=t.global_position;t.order=t.global_position
				t.set_meta("patrol_destination",t.global_position)
				game.clear_walk(t)
	home_defense_done=true
	await home_dialogue([
		["Shepherd","Commander! They took all our sheep!","shepherd",2],
		["Scout","They're fleeing west toward their island.","scout",2],
		["Commander","We will march to their base and bring our flock home.","player",2]])
	game.set_story_music(false)
	game.attack_hold=0.0
	game.attack_target=null
	travelling=false
	game.chapter_transition_active=false
	game.hud.show()
	hide()
	game.task_complete("Stolen flock discovered")
	game.notice("Launch Attack to lead the rescue expedition.")
	game.task_dialogue.reopen()
	game.update_hud()

# Chapter V begins with a genuine playable eastern defense. The kidnapping is
# revealed only after the last of the five attacking orcs is defeated.
func reset_orc_opening()->void:
	orc_warning_done=false
	orc_manual_defense_ready=false
	orc_defense_started=false
	orc_defense_done=false
	child_missing=false
	formation_prepared=false

func begin_orc_defense()->void:
	if travelling or in_battle or orc_defense_done or orc_warning_done or orc_defense_started or next_chapter!=3:return
	if game.phase!=game.Phase.PREPARE or not game.build_jobs.is_empty() or not game.recruit_queue.is_empty():return
	var checkpoint:String=game.chapter_save_path(5)
	if not FileAccess.file_exists(checkpoint):
		if not game.save_checkpoint(checkpoint,true):return
	checkpoint_chapter=3
	travelling=true
	game.retaliation_pending=0
	game.chapter_three_shelter_population()
	await wait_for_western_night()
	game.play_ui_sound("bell")
	await home_dialogue([
		["Scout","Commander! Five orc raiders have been spotted approaching our eastern borders!","scout",2],
		["Military officer","Place your defenders manually along the eastern approach. Press Begin defense when your soldiers are ready.","officer",2],
		["Commander","Keep the villagers inside. We must protect our kingdom!","player",2]])
	orc_warning_done=true
	east_raid_position=game.approach_spawn(game.ENEMY_APPROACH["orc"],game.castle_approach())
	if east_raid_position==Vector2.INF:east_raid_position=story_ground(game.ENEMY_APPROACH["orc"])
	defense_post=game.approach_spawn(east_raid_position+Vector2(-850,0),game.castle_approach())
	if defense_post==Vector2.INF:defense_post=game.castle_approach()
	game.camera_goal=game.clamp_camera(defense_post,game.strategic_zoom)
	game.chapter_transition_active=false
	travelling=false
	game.hud.show();hide()
	game.task_dialogue.reopen();game.update_hud()

func prepare_orc_defense()->void:
	if next_chapter!=3 or not orc_warning_done or orc_manual_defense_ready or travelling or orc_defense_done:return
	orc_manual_defense_ready=true
	travelling=true
	game.notice("Defense started. Orcs approaching the eastern border.")
	game.chapter_transition_active=true
	game.hud.hide()
	game.camera.position_smoothing_enabled=false
	show();journal.hide()
	game.active_wave_faction="orc"
	game.wave_entry=east_raid_position
	var raiders:Array=[]
	for i in range(5):
		var point:Vector2=game.approach_spawn(east_raid_position+Vector2(48*(i/3),56*(i%3)),game.castle_approach())
		if point==Vector2.INF:point=east_raid_position
		var orc:Actor=game.spawn_faction_enemy("orc",point,false,false)
		orc.set_meta("chapter_five_raider",true)
		raiders.append(orc)
	game.set_story_music(true)
	await camera_cut(east_raid_position,1.05,1.3)
	game.play_ui_sound("bell")
	await get_tree().create_timer(0.45,false).timeout
	orc_defense_started=true
	game.phase=game.Phase.WAVE
	game.story_defense_active=true
	game.wave_preview=false;game.wave_camera_locked=false
	for orc in raiders:
		if is_instance_valid(orc):orc.activity=true
	game.overview=true
	game.camera_goal=game.clamp_camera(east_raid_position,game.strategic_zoom)
	game.camera.position=game.camera_goal
	game.camera.zoom=Vector2.ONE*game.strategic_zoom
	game.camera.reset_smoothing();game.camera.force_update_scroll()
	game.chapter_transition_active=false
	travelling=false;game.hud.show();hide()
	game.notice("Defend the eastern approach · Orcs remaining: 5")
	game.task_dialogue.reopen();game.update_hud()

# The escape is a single visual procession: no combat AI or independent
# walking can separate the two carriers from Elara or hide her behind them.
func make_kidnapping_group(at:Vector2)->Node2D:
	var group:=Node2D.new()
	group.name="ElaraCarryProcession"
	group.z_index=24
	group.y_sort_enabled=false
	game.objects.add_child(group)
	group.global_position=at
	kidnapping_group=group
	kidnapping_escorts.clear()
	# Two orcs carry Elara from the upper and lower sides. Keep their heads
	# to the right of her silhouette, and her head on the open left side.
	for i in range(2):
		var orc_sample:Node2D=game.ORC.instantiate()
		var carrier:=Node2D.new()
		carrier.name="UpperOrc" if i==0 else "LowerOrc"
		carrier.position=Vector2(33,-39 if i==0 else 47)
		carrier.z_index=1 if i==0 else 3
		group.add_child(carrier)
		game.add_ground_shadow(carrier)
		var visual:=orc_sample.get_node("AnimatedSprite2D").duplicate() as AnimatedSprite2D
		carrier.add_child(visual)
		orc_sample.free()
		visual.flip_h=false
		visual.play("run",1.05)
		kidnapping_escorts.append(carrier)
	# A simple carrying support, visible beneath her existing princess sprite.
	var support:=Polygon2D.new()
	support.name="CarrySupport"
	support.color=Color("81604a")
	support.polygon=PackedVector2Array([Vector2(-69,-38),Vector2(27,-38),Vector2(27,-5),Vector2(-69,-5)])
	support.z_index=2
	group.add_child(support)
	var edge:=Line2D.new()
	edge.points=PackedVector2Array([Vector2(-70,-38),Vector2(33,-38),Vector2(33,-5),Vector2(-70,-5),Vector2(-70,-38)])
	edge.default_color=Color("41362f");edge.width=3.0;edge.z_index=2;group.add_child(edge)
	kidnapping_princess=preload("res://scenes/characters/princess.tscn").instantiate()
	kidnapping_princess.name="KidnappedPrincess"
	kidnapping_princess.position=Vector2(-20,-22)
	kidnapping_princess.z_index=4
	group.add_child(kidnapping_princess)
	var princess_visual:AnimatedSprite2D=kidnapping_princess.get_node("AnimatedSprite2D")
	princess_visual.position=Vector2.ZERO
	princess_visual.scale=Vector2.ONE*0.49
	princess_visual.rotation=-PI/2.0
	princess_visual.flip_h=false
	princess_visual.animation=&"idle"
	princess_visual.frame=0
	princess_visual.pause()
	return group

func kidnapping_route()->PackedVector2Array:
	var start:=northern_escape_route(1.0)
	if start!=Vector2.INF:return PackedVector2Array([start,start+Vector2(660,0)])
	var anchor:Vector2=game.CASTLE_POS+Vector2(1000,-2260)
	for y in range(0,640,32):
		for x in [0,128,-128,256,-256,384,-384]:
			var point:=anchor+Vector2(x,y)
			if not game.valid_ground(point):continue
			for direction in [1.0,-1.0]:
				var end:=point+Vector2(460*direction,0)
				if game.local_walk_clear(point,end) and game.local_walk_clear(point+Vector2(0,-40),end+Vector2(0,-40)) and game.local_walk_clear(point+Vector2(0,48),end+Vector2(0,48)):
					return PackedVector2Array([point,end])
	return PackedVector2Array()

func advance_kidnapping_shot(route:PackedVector2Array,distance:float)->void:
	if not is_instance_valid(kidnapping_group) or route.is_empty():return
	var remaining:=distance
	var at:=route[0]
	for i in range(1,route.size()):
		var segment:=route[i-1].distance_to(route[i])
		if remaining<=segment:
			at=route[i-1].move_toward(route[i],remaining);break
		remaining-=segment
		at=route[i]
	kidnapping_group.global_position=at
	# The carried sprite bobs slightly with the running animation, but
	# stays attached to the same procession throughout the whole shot.
	kidnapping_princess.position.y=-22.0+sin(distance*0.065)*2.0
	game.camera.position=at+Vector2(-12,-26)
	game.camera.force_update_scroll()

func play_orc_kidnapping()->void:
	if travelling or in_battle or orc_defense_done or not orc_defense_started or next_chapter!=3 or game.story_raiders_remaining()>0:return
	travelling=true
	game.chapter_transition_active=true
	game.hud.hide();show();journal.hide()
	var previous:Vector2=game.camera.position
	var previous_zoom:float=game.camera.zoom.x
	var previous_smoothing:bool=game.camera.position_smoothing_enabled
	game.camera.position_smoothing_enabled=false
	await get_tree().create_timer(0.55,false).timeout
	# The princess is clearly visible on the carrying support before
	# the escape moves. Track the group with a close camera for the shot.
	var route:=kidnapping_route()
	if route.is_empty():
		game.notice("The orcs escaped through the northern jungle.")
	else:
		var route_start:Vector2=route[0]
		make_kidnapping_group(route_start)
		game.camera.zoom=Vector2.ONE*1.75
		advance_kidnapping_shot(route,0.0)
		var length:=0.0
		for i in range(1,route.size()):length+=route[i-1].distance_to(route[i])
		var motion:=create_tween()
		motion.tween_method(func(v:float):advance_kidnapping_shot(route,v),0.0,length,length/120.0)
		await motion.finished
	child_missing=true
	if is_instance_valid(kidnapping_group):
		kidnapping_group.hide()
		kidnapping_group.queue_free()
	kidnapping_group=null;kidnapping_princess=null;kidnapping_escorts.clear()
	await camera_cut(previous,previous_zoom,1.65)
	game.camera_goal=game.clamp_camera(previous,game.strategic_zoom)
	game.camera.position=game.camera_goal
	game.camera.zoom=Vector2.ONE*game.strategic_zoom
	game.camera.position_smoothing_enabled=previous_smoothing
	game.camera.reset_smoothing()
	for t in game.troops:
		if is_instance_valid(t) and t.alive and t.get_meta("assignment","")=="deploy":
			t.set_meta("assignment","patrol")
			t.patrol_origin=t.global_position;t.order=t.global_position
			t.set_meta("patrol_destination",t.global_position)
			game.clear_walk(t)
	await home_dialogue([
		["King Aldren","Commander! That raid was a distraction. The orcs have taken my daughter, Princess Elara, and are escaping toward the eastern shore!","king",2],
		["King Aldren","Please rescue her. Their king must answer for this deception.","king",2],
		["Commander","We will bring Princess Elara home. Soldiers, prepare the expedition.","player",2]])
	orc_defense_done=true
	game.set_story_music(false)
	game.attack_hold=0.0;game.attack_target=null
	travelling=false;game.chapter_transition_active=false
	game.hud.show();hide()
	game.task_complete("Princess Elara's kidnapping revealed")
	game.notice("Launch Attack to rescue Princess Elara.")
	game.task_dialogue.reopen();game.update_hud()

func procession_marker(at:Vector2,caption_text:String)->Node2D:
	var marker:=Node2D.new()
	game.add_child(marker);marker.global_position=at;marker.z_index=12
	var ring:=Line2D.new();ring.default_color=GOLD;ring.width=4.0;ring.closed=true
	for i in range(32):ring.add_point(Vector2.from_angle(TAU*float(i)/32.0)*32.0)
	marker.add_child(ring)
	var title:=Label.new();title.text=caption_text;title.position=Vector2(-95,-66);title.add_theme_font_size_override("font_size",22);title.add_theme_color_override("font_color",GOLD);marker.add_child(title)
	return marker

func expedition_layout_offsets(units:Array)->Dictionary:
	var offsets:Dictionary={}
	var used:Dictionary={}
	var layout:=active_formation()
	var points:Array=[]
	for key in layout:points.append(game.formation_offset(key))
	var center:=Vector2.ZERO
	for p in points:center+=Vector2(p)
	if not points.is_empty():center/=float(points.size())
	var extent:=1.0
	for p in points:extent=maxf(extent,Vector2(p).distance_to(center))
	var scale_factor:=minf(1.0,150.0/extent)
	var vacant:Array=[]
	# Saved positions keep their relative shape. Extra troops take a
	# supplementary row; they are not left behind or stacked on one slot.
	for key in layout:
		var role:String=str(layout[key]).get_slice(":",0)
		var rank:int=int(str(layout[key]).get_slice(":",1))
		var matching:Actor=null
		for t in units:
			if not used.has(t.get_instance_id()) and t.get_meta("role","")==role:
				if matching==null:matching=t
				if rank==0 or t.rank==rank:matching=t;break
		if not is_instance_valid(matching):
			vacant.append((game.formation_offset(key)-center)*scale_factor)
			continue
		var id:int=matching.get_instance_id()
		used[id]=true
		offsets[id]=(game.formation_offset(key)-center)*scale_factor
	for t in units:
		var id:int=t.get_instance_id()
		if offsets.has(id) or vacant.is_empty():continue
		offsets[id]=vacant.pop_front()
	var extra:=0
	var rear_y:=40.0
	for point in offsets.values():rear_y=maxf(rear_y,Vector2(point).y+48.0)
	for t in units:
		var id:int=t.get_instance_id()
		if offsets.has(id):continue
		offsets[id]=Vector2((float(extra%5)-2.0)*45.0,rear_y+floori(float(extra)/5.0)*48.0)
		extra+=1
	return offsets

func formation_goals(units:Array,door:Vector2,offsets:Dictionary)->Dictionary:
	for radius in [144.0,208.0,272.0,336.0,400.0,480.0,560.0,680.0]:
		for turn in range(16):
			var center:Vector2=door+Vector2.from_angle(PI/2.0+TAU*float(turn)/16.0)*radius
			var goals:Dictionary={}
			var legal:=true
			for t in units:
				var id:int=t.get_instance_id()
				var point:Vector2=center+Vector2(offsets[id])
				if not game.valid_ground(point) or point.distance_to(door)<42.0 or goals.values().any(func(other):return Vector2(other).distance_to(point)<26.0):
					legal=false;break
				goals[id]=point
			if not legal:continue
			for t in units:
				if game.route_between(t.global_position,goals[t.get_instance_id()]).is_empty():
					legal=false;break
			if legal:return goals
	# A player may build over the usual parade ground. Choose distinct legal
	# connected cells near the requested shape instead of discarding troops.
	var fallback:Dictionary={}
	for t in units:
		var id:int=t.get_instance_id()
		var ideal:Vector2=door+Vector2(0,160)+Vector2(offsets[id])
		for ring in range(0,16):
			for step in range(16):
				var point:Vector2=game.approach_spawn(ideal+Vector2.from_angle(TAU*step/16.0)*float(ring)*40.0,t.global_position)
				if point==Vector2.INF or point.distance_to(door)<35.0 or fallback.values().any(func(other):return Vector2(other).distance_to(point)<28.0):continue
				fallback[id]=point;break
			if fallback.has(id):break
		if not fallback.has(id):fallback[id]=story_ground(t.global_position)
	return fallback

# A shared movement budget, staggered cached routes and a direct-ground shortcut.
# No unit collision or per-frame full A* request as the commander moves.
func march_follow(unit:Actor,goal:Vector2,dt:float,index:int,state:Dictionary)->void:
	var at:=unit.global_position
	if at.distance_to(goal)<5.0:
		unit.play_anim("idle")
		return
	var next:=at.move_toward(goal,MARCH_SPEED*dt)
	var direct:bool=at.distance_to(goal)<190.0 and game.local_walk_clear(at,goal)
	if direct:
		unit.global_position=next
		state.path=PackedVector2Array()
	else:
		state.cooldown=maxf(0.0,float(state.cooldown)-dt)
		var path:PackedVector2Array=state.path
		if state.cooldown<=0.0 and (path.is_empty() or Vector2(state.goal).distance_to(goal)>52.0):
			path=game.route_between(at,goal)
			state.goal=goal
			state.cooldown=0.38+float(index%5)*0.055
		var remaining:=MARCH_SPEED*dt
		while not path.is_empty() and remaining>0.001:
			var point:Vector2=path[0]
			var distance:=unit.global_position.distance_to(point)
			var step:=unit.global_position.move_toward(point,remaining)
			if not game.step_allowed(unit.global_position,step) or (game.valid_ground(unit.global_position) and not game.local_walk_clear(unit.global_position,step)):
				path=PackedVector2Array();break
			unit.global_position=step
			remaining-=minf(remaining,distance)
			if distance<0.001 or unit.global_position.distance_to(point)<0.01:path.remove_at(0)
			else:break
		state.path=path
	var moved:=unit.global_position-at
	if moved.length_squared()>0.01:
		if absf(moved.x)>0.5:unit.sprite.flip_h=moved.x<0
		unit.play_anim("run")
	else:unit.play_anim("idle")

func _input(event:InputEvent)->void:
	if not manual_march_active:return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		march_zoom=clampf(march_zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12),0.42,1.8)
		get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		march_zoom=clampf(march_zoom*event.factor,0.42,1.8)
		get_viewport().set_input_as_handled()

func march_player_to_shore(units:Array,faction:String="goblin")->void:
	game.chapter_transition_active=true
	game.hud.hide()
	game.camera.position_smoothing_enabled=false
	var origin:Vector2=game.castle_approach()
	var heading:Vector2=game.enemy_base_heading(faction)
	var shore_name:String={"goblin":"Western shore","elf":"Northern shore","orc":"Eastern shore"}.get(faction,"Shore")
	home_shore=origin
	for i in range(1,95):
		var p:=origin+heading*float(i)*65.0
		if not game.is_land(p):break
		if game.valid_ground(p):home_shore=p
	if game.route_between(origin,home_shore).is_empty():home_shore=story_ground(origin+heading*500.0)
	home_posts.clear()
	var states:Array=[]
	for i in range(units.size()):
		var t:Actor=units[i]
		home_posts[t.get_instance_id()]={"position":t.global_position,"home":t.home,"order":t.order,"layer":t.collision_layer,"mask":t.collision_mask}
		game.clear_walk(t)
		t.activity=false;t.velocity=Vector2.ZERO;t.collision_layer=0;t.collision_mask=0
		t.show()
		states.append({"path":PackedVector2Array(),"goal":Vector2.INF,"cooldown":float(i)*0.045})
	game.hero.activity=false
	game.hero.velocity=Vector2.ZERO
	var hero_layer: int=game.hero.collision_layer
	var hero_mask: int=game.hero.collision_mask
	game.hero.collision_layer=0;game.hero.collision_mask=0
	if is_instance_valid(game.commander_house):
		game.hero.global_position=game.door_threshold(game.commander_house)
		game.hero.z_index=game.commander_house.z_index+2
		game.hero.show();game.hero.play_anim("run")
		game.camera.position=game.hero.global_position
		game.camera.zoom=Vector2.ONE*1.1
		var exit:=create_tween()
		exit.tween_property(game.hero,"global_position",game.home_door(game.commander_house),0.65)
		await exit.finished
		game.hero.z_index=0
	else:game.hero.global_position=origin
	game.hero.show();game.commander_home_state="out"
	game.clear_walk(game.hero)
	if faction in ["elf","orc"]:
		expedition_march_offsets=expedition_layout_offsets(units)
		expedition_assembly_goals=formation_goals(units,game.hero.global_position,expedition_march_offsets)
		var goals:Array=[]
		for t in units:goals.append(expedition_assembly_goals[t.get_instance_id()])
		var assembly_marker:=procession_marker(game.hero.global_position,"Assemble expedition")
		await scene_move(units,goals,12.0,MARCH_SPEED)
		for i in range(units.size()):
			if units[i].global_position.distance_to(goals[i])>10.0:units[i].global_position=goals[i]
			units[i].play_anim("idle");game.clear_walk(units[i])
		assembly_marker.queue_free()
	var marker:=procession_marker(home_shore,shore_name)
	var arrow:=Polygon2D.new()
	arrow.name="ShoreDirectionArrow"
	arrow.color=Color("ffd06b")
	arrow.polygon=PackedVector2Array([Vector2(25,0),Vector2(-10,-13),Vector2(-5,0),Vector2(-10,13)])
	arrow.z_index=25;game.add_child(arrow)
	var layer:=CanvasLayer.new();layer.layer=35;game.add_child(layer)
	var panel_node:=PanelContainer.new();panel_node.add_theme_stylebox_override("panel",game.style_panel());layer.add_child(panel_node)
	panel_node.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel_node.offset_left=-425;panel_node.offset_right=-20;panel_node.offset_top=24;panel_node.offset_bottom=122
	var task:=label("",19,GOLD);panel_node.add_child(task)
	task.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var trail:Array[Vector2]=[game.hero.global_position]
	var last_heading:=heading
	march_zoom=0.85
	# The arrow is a destination compass, not a waypoint indicator.
	arrow.global_position=game.hero.global_position+Vector2(0,-120)
	arrow.rotation=(home_shore-game.hero.global_position).angle()
	march_arrived=0
	manual_march_active=true
	while true:
		var dt:=maxf(0.001,get_process_delta_time())
		var previous:Vector2=game.hero.global_position
		var direction:=Input.get_vector("move_left","move_right","move_up","move_down")
		if direction.length_squared()>0.01 and game.hero.global_position.distance_to(home_shore)>SHORE_ARRIVAL_RADIUS:
			# Split large frame steps, allowing slide along clear ground.
			var remaining:=MARCH_SPEED*dt
			while remaining>0.001:
				var part:=minf(remaining,8.0)
				var at:Vector2=game.hero.global_position
				var step:=direction.normalized()*part
				if game.local_walk_clear(at,at+step):game.hero.global_position=at+step
				elif absf(step.x)>0.0 and game.local_walk_clear(at,at+Vector2(step.x,0)):game.hero.global_position=at+Vector2(step.x,0)
				elif absf(step.y)>0.0 and game.local_walk_clear(at,at+Vector2(0,step.y)):game.hero.global_position=at+Vector2(0,step.y)
				else:break
				remaining-=part
				if game.hero.global_position.distance_to(home_shore)<=SHORE_ARRIVAL_RADIUS:break
		# Entering the visible shore circle immediately ends the player-led leg.
		# The caller begins closing the cloud this frame and transfers the whole roster
		# only after the screen is opaque. Island formation still gates combat.
		if game.hero.global_position.distance_to(home_shore)<=SHORE_ARRIVAL_RADIUS:
			march_arrived=units.filter(func(t):return is_instance_valid(t) and t.global_position.distance_to(home_shore)<230.0).size()
			break
		var moved:Vector2=game.hero.global_position-previous
		if moved.length_squared()>0.01:
			last_heading=moved.normalized()
			if absf(moved.x)>0.5:game.hero.sprite.flip_h=moved.x<0
			game.hero.play_anim("run")
			if trail.back().distance_to(game.hero.global_position)>18.0:
				trail.append(game.hero.global_position)
				if trail.size()>36:trail.pop_front()
		else:game.hero.play_anim("idle")
		for i in range(units.size()):
			var t:Actor=units[i]
			var trail_index:=maxi(0,trail.size()-1-3-floori(float(i)/5.0)*2)
			var goal:Vector2=trail[trail_index]+last_heading.orthogonal()*float((i%5-2)*26)
			if not game.valid_ground(goal):goal=trail[trail_index]
			march_follow(t,goal,dt,i,states[i])
		game.camera.position=game.camera.position.lerp(game.hero.global_position,1.0-exp(-dt*9.0))
		game.camera.zoom=Vector2.ONE*march_zoom
		game.camera.force_update_scroll()
		arrow.global_position=game.hero.global_position+Vector2(0,-120)
		# Set absolute bearing directly every frame. No A* refresh, waypoint
		# switching, accumulated rotation or shortest-path interpolation.
		arrow.rotation=(home_shore-game.hero.global_position).angle()
		game.animate_expedition_torches(dt)
		task.text="TASK · %s · %dm\nWASD · wheel zoom · %d soldiers"%[shore_name,roundi(game.hero.global_position.distance_to(home_shore)/32.0),units.size()]
		await get_tree().process_frame
	manual_march_active=false
	game.hero.play_anim("idle");game.clear_walk(game.hero)
	game.hero.collision_layer=hero_layer;game.hero.collision_mask=hero_mask
	marker.hide();arrow.hide();layer.hide()
	marker.queue_free();arrow.queue_free();layer.queue_free()

# Continuous breadcrumb target and throttled routing for animals during
# the home procession. Soldiers retain their original formation movement.
func home_flock_goal(trail:Array[Vector2],head:Vector2,index:int)->Vector2:
	var remaining:=110.0+floori(float(index)/4.0)*32.0
	var at:=head
	var direction:=Vector2.UP
	for j in range(trail.size()-1,-1,-1):
		var older:Vector2=trail[j]
		var length:=at.distance_to(older)
		if length<0.01:continue
		direction=older.direction_to(at)
		if length>=remaining:
			at=at.move_toward(older,remaining)
			remaining=0.0;break
		at=older;remaining-=length
	if remaining>0.0:at-=direction*remaining
	return at+direction.orthogonal()*(float(index%4)-1.5)*24.0

func home_flock_follow(n:Node2D,goal:Vector2,dt:float,index:int,state:Dictionary)->int:
	var at:=n.global_position
	var distance:=at.distance_to(goal)
	if distance<=9.0:return 2
	var budget:=MARCH_SPEED*clampf(1.05+(distance-55.0)/230.0,1.05,1.5)*dt
	if distance<200.0 and game.local_walk_clear(at,goal):
		n.global_position=at.move_toward(goal,budget)
		state.path=PackedVector2Array();state.cooldown=0.0
		return 1
	state.cooldown=maxf(0.0,float(state.cooldown)-dt)
	var path:PackedVector2Array=state.path
	if state.cooldown<=0.0 and (path.is_empty() or Vector2(state.goal).distance_to(goal)>48.0):
		path=game.route_between(at,goal)
		state.goal=goal
		state.cooldown=0.32+float(index%5)*0.045
	while not path.is_empty() and budget>0.001:
		var dest:=path[0]
		var dist:=n.global_position.distance_to(dest)
		var step:=n.global_position.move_toward(dest,budget)
		if not game.step_allowed(n.global_position,step) or (game.valid_ground(n.global_position) and not game.local_walk_clear(n.global_position,step)):
			path.clear();state.cooldown=0.0;break
		n.global_position=step;budget-=minf(budget,dist)
		if dist<0.001 or n.global_position.distance_to(dest)<0.01:path.remove_at(0)
		else:break
	state.path=path
	return 1 if n.global_position.distance_to(at)>0.01 else 0

# Home procession uses one fixed route per actor.  It no longer recalculates
# a target behind the moving commander every few frames.
var home_return_route_requests:=0
var home_return_recoveries:=0

func reserve_home_return_goal(wish:Vector2,used:Dictionary,anchor:Vector2)->Vector2:
	# Search actual land cells, never use story_ground's far-away castle
	# fallback for a formation position that happens to be over water.
	var ref:Vector2i=game.nearest_cell(anchor)
	var component_id:int=game.static_components.get(ref,-1)
	for center in [game.grid_cell(wish),ref]:
		for radius in range(0,18):
			var best:=Vector2.INF
			var distance:=INF
			for y in range(-radius,radius+1):
				for x in range(-radius,radius+1):
					if maxi(absi(x),absi(y))!=radius:continue
					var cell:Vector2i=center+Vector2i(x,y)
					var at:Vector2=game.nav_world(cell)
					if not game.valid_ground(at) or used.has(at):continue
					if component_id>=0 and int(game.static_components.get(cell,-2))!=component_id:continue
					var d:=at.distance_squared_to(wish)
					if d<distance:distance=d;best=at
			if best!=Vector2.INF:
				used[best]=true;return best
	var fallback:Vector2=game.approach_spawn(wish,anchor)
	if fallback==Vector2.INF:fallback=anchor
	used[fallback]=true
	return fallback

# Reserve the starting procession positions while the cloud is still closed.
func position_home_return_group(units:Array,flock:Array)->void:
	var target:Vector2=game.castle_approach()
	var heading:Vector2=home_shore.direction_to(target)
	if heading.is_zero_approx():heading=Vector2.UP
	var reserved:Dictionary={story_ground(home_shore):true}
	var princess_escort:bool=is_instance_valid(hidden_child) and flock.has(hidden_child)
	var group:Array=flock+units if princess_escort else units+flock
	for i in range(group.size()):
		var n:Node2D=group[i]
		if not is_instance_valid(n):continue
		var wish:Vector2=home_shore-heading*(65.0+floori(float(i)/5.0)*40.0)+heading.orthogonal()*(float(i%5)-2.0)*32.0
		if princess_escort:
			wish=home_shore-heading*85.0 if i==0 else home_shore-heading*(160.0+floori(float(i-1)/3.0)*46.0)+heading.orthogonal()*(float((i-1)%3)-1.0)*36.0
		n.global_position=reserve_home_return_goal(wish,reserved,home_shore)
		game.clear_walk(n)

func fixed_home_return_path(n:Node2D,goal:Vector2)->PackedVector2Array:
	home_return_route_requests+=1
	if game.local_walk_clear(n.global_position,goal):return PackedVector2Array([goal])
	var raw:PackedVector2Array=game.route_between(n.global_position,goal)
	if raw.is_empty():return raw
	var route:=PackedVector2Array()
	var cursor:=0
	var last:=n.global_position
	while cursor<raw.size():
		var chosen:=cursor
		for j in range(cursor+1,mini(cursor+9,raw.size())):
			if not game.local_walk_clear(last,raw[j]):break
			chosen=j
		route.append(raw[chosen]);last=raw[chosen];cursor=chosen+1
	return route

func advance_home_return(state:Dictionary,dt:float)->bool:
	var n:Node2D=state.node
	if not is_instance_valid(n):return true
	var goal:Vector2=state.goal
	var at:=n.global_position
	var route:PackedVector2Array=state.path
	var budget:=MARCH_SPEED*dt
	if at.distance_to(goal)>3.0:
		while not route.is_empty() and budget>0.001:
			var dest:=route[0]
			var distance:=n.global_position.distance_to(dest)
			var step:=n.global_position.move_toward(dest,budget)
			if not game.step_allowed(n.global_position,step) or (game.valid_ground(n.global_position) and not game.local_walk_clear(n.global_position,step)):
				route.clear();break
			n.global_position=step;budget-=minf(budget,distance)
			if distance<0.001 or n.global_position.distance_to(dest)<0.01:route.remove_at(0)
			else:break
		if at.distance_to(n.global_position)>0.10:state.stall=0.0
		else:state.stall=float(state.stall)+dt
		if float(state.stall)>0.6 and not state.retried:
			route=fixed_home_return_path(n,goal);state.retried=true
		if float(state.stall)>2.5 and game.valid_ground(goal):
			n.global_position=goal;route.clear();home_return_recoveries+=1
	else:n.global_position=goal
	state.path=route
	var sprite:AnimatedSprite2D=n.get_node_or_null("AnimatedSprite2D")
	if is_instance_valid(sprite):
		var moved:=n.global_position-at
		var anim:="idle"
		if moved.length_squared()>0.01:
			if absf(moved.x)>maxf(0.8,absf(moved.y)*0.45):sprite.flip_h=moved.x<0.0
			anim="run" if sprite.sprite_frames.has_animation("run") else ("walk" if sprite.sprite_frames.has_animation("walk") else "move")
		if sprite.sprite_frames.has_animation(anim) and (sprite.animation!=anim or not sprite.is_playing()):sprite.play(anim)
	return n.global_position.distance_to(goal)<=3.0

func home_escort_trail_goal(trail:PackedVector2Array,heading:Vector2,index:int)->Vector2:
	var behind:=85.0 if index==1 else 160.0+floori(float(index-2)/3.0)*46.0
	var side:=0.0 if index==1 else (float((index-2)%3)-1.0)*36.0
	var at:Vector2=game.hero.global_position
	for i in range(trail.size()-1,-1,-1):
		var older:=trail[i]
		var dist:=at.distance_to(older)
		if dist<0.01:continue
		heading=older.direction_to(at)
		if dist>=behind:
			at=at.move_toward(older,behind);behind=0.0;break
		behind-=dist;at=older
	if behind>0.0:at-=heading*behind
	var wish:=at+heading.orthogonal()*side
	if game.valid_ground(wish):return wish
	return story_ground(at)

func follow_home_escort(n:Node2D,goal:Vector2,dt:float)->void:
	var at:=n.global_position
	if at.distance_to(goal)>10.0:
		if game.local_walk_clear(at,goal):
			n.global_position=at.move_toward(goal,MARCH_SPEED*1.2*dt)
		else:game.travel_node(n,goal,MARCH_SPEED*1.2,dt)
	var sprite:AnimatedSprite2D=n.get_node_or_null("AnimatedSprite2D")
	if is_instance_valid(sprite):
		var moved:=n.global_position-at
		if absf(moved.x)>0.8:sprite.flip_h=moved.x<0.0
		var animation:="idle" if moved.length_squared()<0.01 else ("walk" if sprite.sprite_frames.has_animation("walk") else "run")
		if sprite.sprite_frames.has_animation(animation) and sprite.animation!=animation:sprite.play(animation)

func chapter_three_march(units:Array,returning:bool,flock:Array=[])->void:
	game.chapter_transition_active=true
	game.hud.hide()
	game.camera.position_smoothing_enabled=false
	var target:Vector2=game.castle_approach()
	game.hero.global_position=home_shore
	game.hero.show()
	game.commander_home_state="out"
	game.hero.activity=false
	game.clear_walk(game.hero)
	var marker:=procession_marker(target,"Castle" if returning else "Western shore")
	var layer:=CanvasLayer.new();layer.layer=35;game.add_child(layer)
	var task:=Label.new()
	task.text="TASK · Return to the castle" if returning else "TASK · March to the western shore"
	task.add_theme_font_size_override("font_size",23);task.add_theme_color_override("font_color",GOLD)
	layer.add_child(task);task.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);task.position=Vector2(game.get_viewport_rect().size.x-410,24);task.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var group:Array=[game.hero]
	var princess_escort:bool=returning and is_instance_valid(hidden_child) and flock.has(hidden_child)
	if princess_escort:
		group.append_array(flock);group.append_array(units)
	else:
		group.append_array(units);group.append_array(flock)
	var trail:=PackedVector2Array([home_shore])
	var heading:Vector2=home_shore.direction_to(target)
	if heading.is_zero_approx():heading=Vector2.UP
	var reserved:Dictionary={}
	var states:Array[Dictionary]=[]
	home_return_route_requests=0;home_return_recoveries=0
	for i in range(group.size()):
		var n:Node2D=group[i]
		if not is_instance_valid(n):continue
		# All units arrive near the castle independently, in separate cells.
		var want:=target
		if princess_escort and i==1:want=target+Vector2(0,85.0)
		elif princess_escort and i>=2:want=target+Vector2((float((i-2)%3)-1.0)*36.0,160.0+floori(float(i-2)/3.0)*46.0)
		elif i>0:want=target+Vector2((float((i-1)%5)-2.0)*36.0,65.0+floori(float(i-1)/5.0)*40.0)
		var goal:=reserve_home_return_goal(want,reserved,target)
		var release:=0.0 if i==0 else (0.7+float(i-1)*0.10 if i<=units.size() else 1.4+float(i-units.size()-1)*0.08)
		states.append({"node":n,"goal":goal,"path":fixed_home_return_path(n,goal),"stall":0.0,"retried":princess_escort,"release":release})
	var elapsed:=0.0
	while elapsed<55.0:
		var dt:=maxf(0.001,get_process_delta_time());elapsed+=dt
		var all_arrived:=true
		for state in states:
			if elapsed<float(state.release):all_arrived=false;continue
			if not advance_home_return(state,dt):all_arrived=false
		game.camera.position=game.camera.position.lerp(game.hero.global_position,minf(1.0,dt*5.0))
		game.camera.zoom=Vector2.ONE*1.1
		game.animate_expedition_torches(dt)
		task.text=("TASK · Return to castle" if returning else "TASK · Western shore")+"  %dm"%roundi(game.hero.global_position.distance_to(target)/32.0)
		if all_arrived:break
		await get_tree().process_frame
	# A rare blocked member is recovered to its already-validated final slot
	# instead of indefinitely holding up the royal meeting.
	for state in states:
		var n:Node2D=state.node
		if is_instance_valid(n):
			if n.global_position.distance_to(Vector2(state.goal))>3.0:
				n.global_position=state.goal;home_return_recoveries+=1
			game.clear_walk(n)
			var sprite:AnimatedSprite2D=n.get_node_or_null("AnimatedSprite2D")
			if is_instance_valid(sprite) and sprite.sprite_frames.has_animation("idle"):sprite.play("idle")
	game.hero.global_position=target
	game.hero.play_anim("idle")
	marker.queue_free();layer.queue_free()

func return_story_expedition(index:int,survivor_ids:Array,lost_ids:Array)->void:
	game.make_castle_cloud()
	await game.animate_castle_cloud(1.0,1.0)
	finish_view();journal.hide()
	game.chapter_transition_active=true
	game.hud.hide()
	for unit in game.troops:
		if is_instance_valid(unit) and unit.get_instance_id() in lost_ids:unit.hide()
	expedition_lighting=false
	var units:Array=[]
	for unit in game.troops:
		if is_instance_valid(unit) and unit.alive and unit.get_instance_id() in survivor_ids:
			units.append(unit);unit.show()
	var flock:Array=[]
	var followers:Array=[]
	if index==1:
		scripted_flock_active=true
		for i in range(stolen_count):
			var sheep:Node2D=game.place_scene(game.SHEEP,story_ground(home_shore+Vector2((i%5-2)*28,130+floori(float(i)/5.0)*26)))
			game.configure_sheep(sheep)
			sheep.set_process(false);sheep.set_physics_process(false)
			flock.append(sheep)
		stolen_count=0
		followers.append_array(flock)
	elif index==3:
		hidden_child=game.place_scene(preload("res://scenes/characters/princess.tscn"),story_ground(home_shore+Vector2(0,92)))
		followers.append(hidden_child)
	game.hero.global_position=home_shore
	game.hero.show()
	game.hero.activity=false
	position_home_return_group(units,followers)
	game.camera.position=home_shore
	game.camera.zoom=Vector2.ONE*1.10
	game.camera.force_update_scroll()
	await fade_cloud_open()
	await chapter_three_march(units,true,followers)
	if index==1:
		var goals:Array=[]
		for i in range(flock.size()):goals.append(story_ground(game.current_farm_position()+Vector2((i%4-2)*27,100+floori(float(i)/4.0)*24)))
		await scene_move(flock,goals,8.0,235.0)
		for i in range(flock.size()):
			var sheep:Node2D=flock[i]
			if not is_instance_valid(sheep):continue
			sheep.global_position=goals[i]
			game.sheep_nodes.append(sheep)
			sheep.set_process(true);sheep.set_physics_process(true)
		scripted_flock_active=false
		game.village_story.unique("shepherd","Our sheep are home safely! Thank you, Commander.",1)
	elif index==3:
		if is_instance_valid(hidden_child):
			# Navigate onto the open entrance approach, then cross the actual
			# door threshold (the castle footprint itself is not navigable).
			await scene_move([hidden_child],[game.castle_approach()],3.0,200.0)
			hidden_child.global_position=game.castle_approach()
			hidden_child.z_index=game.castle.z_index+2
			var princess_sprite:AnimatedSprite2D=hidden_child.get_node("AnimatedSprite2D")
			princess_sprite.play("walk")
			game.camera.position=game.castle_approach()
			game.camera.zoom=Vector2.ONE*1.45
			game.camera.force_update_scroll()
			var entry:=create_tween()
			entry.tween_property(hidden_child,"global_position",game.castle_door(),1.0)
			await entry.finished
			hidden_child.hide()
			hidden_child.queue_free()
		hidden_child=null
		child_missing=false
	royal_healer_escort=null
	var healer_post:Dictionary={}
	if index==2:
		for unit in units:
			if is_instance_valid(unit) and unit.alive and unit.get_meta("role","")=="monk" and home_posts.has(unit.get_instance_id()):
				royal_healer_escort=unit
				healer_post=home_posts[unit.get_instance_id()]
				home_posts.erase(unit.get_instance_id())
				break
	restore_home_posts()
	if is_instance_valid(royal_healer_escort):
		home_posts[royal_healer_escort.get_instance_id()]=healer_post
		royal_healer_escort.activity=false
		royal_healer_escort.collision_layer=0;royal_healer_escort.collision_mask=0
	game.camera_goal=game.clamp_camera(game.camera.position,game.strategic_zoom)
	game.overview=true
	game.commander_home_state="returning"
	game.chapter_transition_active=false

func show_goblin_clue()->void:
	await island_dialogue([
		["Lancer","Commander! The flock is safe. We found old remains and several weapons made of redwood near the camp."],
		["Lancer","Only the Red Kingdom makes weapons from this wood."],
		["Commander","The Red Kingdom? Could they be involved? A clue is not proof. Collect the evidence."],
		["Commander","The flock is safe. Soldiers, let's go home."]],true)

# Every Chapter III island line uses the same existing portrait panel,
# including the initial formation conversation and the pre-boss challenge.
func island_portrait_for_speaker(speaker_name:String)->Texture2D:
	match speaker_name.to_lower():
		"brakk","goblin king":
			return preload("res://assets/spritesheets/ui/dialogue/goblin_king_portrait.png")
		"soldier","lancer":
			return game.rank_portrait("lancer",1)
		"healer","royal healer":
			return game.rank_portrait("monk",1)
		"princess elara":
			return preload("res://assets/spritesheets/ui/dialogue/princess_portrait.tres")
		"sylva","queen sylva","elf queen":
			return preload("res://assets/spritesheets/ui/dialogue/elf_queen_portrait.png")
		"tharn","king tharn","orc king":
			return preload("res://assets/spritesheets/ui/dialogue/orc_king_portrait.png")
		"commander":
			return preload("res://assets/spritesheets/ui/dialogue/player_portrait.tres")
		_:
			return game.rank_portrait("warrior",1)

func island_dialogue(messages:Array,with_portraits:bool=false)->void:
	var use_portraits:bool=with_portraits or (is_instance_valid(field) and field.faction in ["goblin","elf","orc"])
	var frame:=PanelContainer.new()
	frame.name="IslandPortraitDialogue" if use_portraits else "IslandDialogue"
	frame.add_theme_stylebox_override("panel",game.style_panel())
	frame.z_index=20;add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	frame.offset_left=-400;frame.offset_right=400;frame.offset_top=-235 if use_portraits else -205;frame.offset_bottom=-20
	var col:=VBoxContainer.new();frame.add_child(col)
	var text_col:=col
	var portrait:TextureRect
	if use_portraits:
		var row:=HBoxContainer.new();row.add_theme_constant_override("separation",18);col.add_child(row)
		portrait=TextureRect.new()
		portrait.name="SpeakerPortrait"
		portrait.custom_minimum_size=Vector2(132,132)
		portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(portrait)
		text_col=VBoxContainer.new();text_col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(text_col)
	var speaker:=label("",22,GOLD);text_col.add_child(speaker)
	var line:=label("",19,CREAM);line.custom_minimum_size.y=76;text_col.add_child(line)
	var next:=button("Next",func():pass);col.add_child(next)
	for m in messages:
		speaker.text=m[0];line.text=m[1]
		if is_instance_valid(portrait):
			portrait.texture=island_portrait_for_speaker(str(m[0]))
			portrait.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR if str(m[0])=="Commander" else CanvasItem.TEXTURE_FILTER_NEAREST
		await next.pressed
	frame.queue_free()
