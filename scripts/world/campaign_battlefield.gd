extends Node2D
## An isolated tactical expedition on a real existing island scene.
## Soldiers are temporary combat copies of the selected home roster.
## Only the battle result is applied to the home roster.
signal battle_finished(outcome:String, results:Array)
signal battle_status(text:String)
signal daylight_changed(clock_text:String)
const Actor=preload("res://scripts/combat/chapter_actor.gd")
const DAY_NIGHT=preload("res://scripts/world/day_night_cycle.gd")
const DRAGON=preload("res://scenes/enemies/volcanic_dragon.tscn")
const DragonActor=preload("res://scripts/combat/dragon_boss.gd")
const IMPACT=preload("res://scripts/combat/impact_sparks.gd")
const RED_SHADER=preload("res://assets/shaders/red_royal_palette.gdshader")
const HEAL=preload("res://assets/spritesheets/characters/monk/blue/Heal_Effect.png")
const CELL:=32.0
const NO_CELL:=Vector2i(999999,999999)
var game:Node2D
var commander:Actor
var royal_king:Actor
var red_king:Actor
var red_king_surrendered:=false
var red_capital_captured:=false
var guide:Actor
var landing:=Vector2.ZERO
var stage_position:=Vector2.ZERO
var stage_label:Label
var objective_marker:Node2D
var rescuables:Array[Node2D]=[]
var rescued_followers:Array[Node2D]=[]
var enclosure:Node2D
var treasure_marker:Sprite2D
var awaiting_interaction:=false
var returning:=false
var shrine_ready:=false
var interact_held:=false
var manual_rpg:=true
var rescued_count:=0
var clue_reported:=false
var secret_survivor:Actor
var found_evidence:Array[String]=[]

# Goblin expedition: one continuous camp assault, then a private duel.
const GOBLIN_SURVIVORS:=5
const GOBLIN_COMBAT_LIMIT:=30.0
var goblin_contact_started:=false
var goblin_contact_elapsed:=0.0
var goblin_timeout_applied:=false
var goblin_timeout_losses:=0
var timeout_loss_clock:=0.0
const TIMEOUT_LOSS_INTERVAL:=0.85
var elf_escorts:Array[Actor]=[]
var boss_standback_slots:Dictionary={}
var orc_retreating:Array[Actor]=[]
var orc_shore_arrival_elapsed:=0.0
var boss_standback_anchor:=Vector2.INF
var boss_standback_direction:=Vector2.DOWN
var boss_standback_wait:=0.0
const BOSS_REPORT_DELAY:=2.0
# Retreat paths are anchored once to final shore slots, not to the
# commander's ever-changing location.
const AUTO_GOBLIN_RETREAT_LEADER:=true
var shore_return_states:Dictionary={}
var shore_return_elapsed:=0.0
var shore_return_leader_start:=Vector2.ZERO
var shore_return_route_requests:=0
var shore_return_recoveries:=0
var escort_trail:Array[Vector2]=[]
var escort_trail_heading:=Vector2.UP
var goblin_phase:="waiting"
var goblin_huts:Array[Vector2]=[]
var goblin_reinforce_clock:=0.0
var goblin_batches:=0
var goblin_casualty_clock:=0.0
var goblin_last_survivors:=0

var faction:="goblin"
var island:Node2D
var island_night:CanvasModulate
var island_clock:Node
var terrain:TileMapLayer
var combatants:Node2D
var camera:Camera2D
var nav:=AStarGrid2D.new()
var navigable:Dictionary={}
var component:Dictionary={}
var blocked_props:Array[Rect2]=[]
var lava:Array[Polygon2D]=[]
var troops:Array[Actor]=[]
var foes:Array[Actor]=[]
var rows:Array[Dictionary]=[]
var selected:Array[Actor]=[]
var focus_target:Actor
var boss:Actor
var castle:Node2D # dragon's fallback target: a moving friendly rally point
var wave:=1
var wave_total:=1
var running:=false
var red_squad_targets:Dictionary={}
var red_squad_angles:Dictionary={}
var formation_active:=false
var formation_ready:=false
var formation_arrived:=0
var formation_slots:Dictionary={}
var formation_routes:Dictionary={}
var formation_stall:Dictionary={}
var formation_retries:Dictionary={}
var formation_elapsed:=0.0
var formation_deadline:=12.0
var formation_recoveries:=0
var awaiting_attack_order:=false
var attack_order_active:=false
var follow_offsets:Dictionary={}
var shared_speed:=250.0
var rpg_zoom:=0.75
var moonleaf:Node2D
var herb_collected:=false
var finished:=false
var commander_fallen:=false
var last_stand_elapsed:=0.0
var end_clock:=0.0
var status_clock:=0.0
var elapsed:=0.0
var message:=""
var boss_warning:=0.0
var boss_cast_clock:=0.0
var boss_shield:=0.0
var boss_rallied:=false
var boss_warning_at:=Vector2.ZERO
var report_outcome:=""
var selected_group:="All"
var last_marker:=Vector2.INF
var marker_left:=0.0
var rally_point:=Vector2.ZERO
var burns:Array[Dictionary]=[]
var projectile_lines:Array[Dictionary]=[]

func setup(owner:Node2D,index:int,units:Array) -> bool:
	game=owner
	faction=["home","goblin","elf","orc","dragon","red"][index]
	if faction=="home" or units.is_empty(): return false
	name="CampaignBattlefield"
	y_sort_enabled=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var sea:=Polygon2D.new()
	sea.color=Color("47aba9")
	sea.z_index=-20
	sea.polygon=PackedVector2Array([Vector2(-6000,-6000),Vector2(6000,-6000),Vector2(6000,6000),Vector2(-6000,6000)])
	add_child(sea)
	# The Goblin expedition remains at night from landing to withdrawal.
	# Both island time and the independent home kingdom clock keep advancing.
	island_clock=DAY_NIGHT.new()
	add_child(island_clock)
	island_clock.set_elapsed(DAY_NIGHT.EXPEDITION_NIGHT_SECONDS)
	island_night=island_clock.canvas
	daylight_changed.emit(island_clock.clock_text())
	var scene:PackedScene=game.RED_KINGDOM_SCENE if faction=="red" else game.FACTION_SCENES[faction]
	island=scene.instantiate()
	add_child(island)
	island.process_mode=Node.PROCESS_MODE_DISABLED
	terrain=island.get_node("Terrain")
	# Replace the scout-only decorative garrison by actual fighting pawns.
	# Civilians are sheltered for the battle; town buildings remain intact.
	var props:Node2D=island.get_node_or_null("RedGarrison" if faction=="red" else "Environment")
	if props!=null:
		for n in props.get_children():
			if not n is Node2D: continue
			if faction=="red" and (n is AnimatedSprite2D or n is CharacterBody2D):
				n.hide()
				continue
			var lower:=str(n.name).to_lower()
			var at:Vector2=n.global_position
			if (faction=="goblin" and "hut" in lower) or (faction=="orc" and ("cave" in lower or "hut" in lower)) or (faction=="elf" and ("house" in lower or "shrine" in lower)):goblin_huts.append(at)
			# Trees, rocks, bushes and ore are decorative during island raids.
			# Water, lava and actual buildings still reserve their footprint.
			var radius:=0.0
			if "castle" in lower:radius=105.0
			elif "house" in lower or "hut" in lower or "cave" in lower or "tower" in lower or "barracks" in lower or "archery" in lower or "monastery" in lower or "volcano" in lower or "shrine" in lower:radius=50.0
			if radius<=0.0:continue
			blocked_props.append(Rect2(at-Vector2(radius,radius*0.75),Vector2(radius*2,radius*1.4)))
	for n in island.get_children():
		if n is Polygon2D and str(n.name).begins_with("LavaPool") and str(n.name).ends_with("_1"):lava.append(n)
	build_navigation()
	if component.size()<120:return false
	combatants=Node2D.new()
	combatants.name="ExpeditionActors"
	combatants.y_sort_enabled=true
	add_child(combatants)
	camera=Camera2D.new()
	camera.zoom=Vector2.ONE*0.55
	add_child(camera)
	camera.make_current()
	castle=Node2D.new()
	add_child(castle)
	var ordered:=units.duplicate()
	# Put melee in front, ranged behind, support at the rear.
	ordered.sort_custom(func(a,b):return role_order(str(a.get_meta("role","warrior")))<role_order(str(b.get_meta("role","warrior"))))
	var used:Dictionary={}
	var deployment:=choose_goblin_landing() if faction in ["goblin","elf","orc"] else Vector2(0,525)
	for i in range(ordered.size()):
		var unit:Actor=ordered[i]
		if not is_instance_valid(unit) or not unit.alive:continue
		var role:String=unit.get_meta("role","warrior")
		var pos:=spawn_point(deployment+Vector2((float(i%6)-2.5)*(66.0 if faction=="goblin" else 75.0),-65+floori(float(i)/6.0)*65),used)
		var copy:=make_actor(game.UNIT_SCENES[role],pos,"ally")
		copy.sprite.sprite_frames=unit.sprite.sprite_frames
		copy.sprite.modulate=unit.sprite.modulate
		copy.unit_name=unit.unit_name
		copy.rank=unit.rank
		copy.max_hp=unit.max_hp
		copy.hp=unit.hp
		copy.recovery_wait=unit.recovery_wait
		copy.damage=unit.damage
		copy.experience=unit.experience
		copy.morale=unit.morale
		copy.set_meta("role",role)
		copy.set_meta("assignment","expedition")
		if faction=="orc" and game.spy_branch and unit.unit_name==game.chapter_two_trade_soldier:copy.set_meta("story_survivor",true)
		var row:Dictionary={"original":weakref(unit),"copy":weakref(copy),"name":unit.unit_name,"role":role,"hp":unit.hp,"max_hp":unit.max_hp,"lost":false,"kills":0}
		rows.append(row)
		copy.set_meta("report_index",rows.size()-1)
		if faction=="goblin" and str(unit.get_meta("origin_kingdom","")) in ["Red Kingdom","Silver Coast"]:
			copy.set_meta("narrative_cohort",true)
		troops.append(copy)
		copy.set_meta("mode","assault")
		rally_point+=pos
	if troops.is_empty():return false
	if faction=="goblin":
		var cohort:Array[Actor]=[]
		for unit in troops:
			if unit.get_meta("narrative_cohort",false):cohort.append(unit)
		if not cohort.is_empty():
			# Stable, hidden choice among the five ordinary expedition soldiers.
			secret_survivor=cohort[absi(hash(cohort[0].unit_name))%cohort.size()]
			secret_survivor.set_meta("story_survivor",true)
			rows[int(secret_survivor.get_meta("report_index"))]["secret_survivor"]=true
	rally_point/=float(troops.size())
	castle.global_position=rally_point
	landing=rally_point
	var commander_offset:=Vector2(115,0) if faction=="goblin" else Vector2(0,-90)
	commander=make_actor(game.COMMANDER,spawn_point(landing+commander_offset,used),"ally")
	commander.unit_name="Commander"
	commander.max_hp=game.hero.max_hp
	commander.hp=commander.max_hp
	commander.damage=game.hero.damage
	commander.activity=true
	if faction=="red":
		royal_king=make_actor(game.UNIT_SCENES["warrior"],spawn_point(landing+Vector2(-85,-90),used),"ally")
		game.configure_royal_expedition_king(royal_king)
		royal_king.activity=true
		royal_king.set_meta("assignment","expedition")
	if faction=="dragon":
		guide=make_actor(game.UNIT_SCENES["lancer"],spawn_point(landing+Vector2(65,-90),used),"guide")
		guide.unit_name="Island guide"
		guide.activity=true
		var sample:Node2D=game.make_npc("VillagerMan",Vector2.ZERO,65.0)
		var sample_sprite:AnimatedSprite2D=sample.get_node("AnimatedSprite2D")
		var npc_frames:=sample_sprite.sprite_frames.duplicate(true) as SpriteFrames
		npc_frames.rename_animation("walk","run")
		guide.sprite.sprite_frames=npc_frames
		guide.sprite.scale=sample_sprite.scale
		guide.sprite.position=sample_sprite.position
		sample.queue_free()
		guide.sprite.play("idle")
		var tag:=Label.new();tag.text="GUIDE";tag.position=Vector2(-30,-80);tag.z_index=15;guide.add_child(tag)
	objective_marker=Node2D.new();objective_marker.z_index=100;add_child(objective_marker)
	objective_marker.draw.connect(func():
		objective_marker.draw_circle(Vector2.ZERO,24,Color(1,0.83,0.26,0.25))
		objective_marker.draw_arc(Vector2.ZERO,30,0,TAU,40,Color("f9ce67"),4.0,true))
	stage_label=Label.new();stage_label.position=Vector2(-110,-55);stage_label.add_theme_color_override("font_color",Color("fff0a5"));stage_label.add_theme_color_override("font_outline_color",Color("20252b"));stage_label.add_theme_constant_override("outline_size",5);objective_marker.add_child(stage_label)
	treasure_marker=Sprite2D.new();treasure_marker.texture=preload("res://assets/spritesheets/ui/icons/Gold.png");treasure_marker.scale=Vector2.ONE*0.35;treasure_marker.position=Vector2(0,-14);objective_marker.add_child(treasure_marker);treasure_marker.hide()
	wave_total=3 if faction in ["goblin","orc"] else (2 if faction in ["elf","red"] else 1)
	if faction=="dragon":
		stage_position=spawn_point(Vector2(120,100),{})
		awaiting_interaction=true
		message="Guide: Follow me to the ancient shrine and inspect it before approaching Ember."
		refresh_marker("Inspect shrine · E")
	elif faction=="goblin":setup_goblin_camp()
	elif faction in ["elf","orc"]:setup_other_expedition()
	else:spawn_wave()
	select_group("All")
	update_camera(1.0)
	running=true
	return true

# Choose a connected, spacious landing just inland from the east/south shore,
# maximising distance from the actual hut positions, not a hard-coded camp.
func choose_goblin_landing()->Vector2:
	var best:=Vector2(850,600)
	var best_score:=-INF
	for cell in component:
		var at:=point(cell)
		if at.x<0:continue
		var coast:=false
		for d in [Vector2i.RIGHT,Vector2i.DOWN]:
			for distance in [5,6,7,8,9]:
				var p:=point(cell+d*distance)
				if terrain.get_cell_source_id(terrain.local_to_map(terrain.to_local(p)))<0:
					coast=true;break
			if coast:break
		if not coast:continue
		var roomy:=true
		for offset in [Vector2(-175,-95),Vector2(175,-95),Vector2(-175,95),Vector2(175,95),Vector2(115,0)]:
			if not valid(at+offset):roomy=false;break
		if not roomy:continue
		var separation:=2600.0
		for hut in goblin_huts:separation=minf(separation,at.distance_to(hut))
		var score:=separation+at.x*0.16
		if score>best_score:best_score=score;best=at
	return best

func setup_goblin_camp()->void:
	if goblin_huts.is_empty():goblin_huts=[Vector2(-230,-180),Vector2(100,-300),Vector2(430,-230)]
	goblin_phase="waiting"
	goblin_last_survivors=troops.size()
	stage_position=spawn_point(Vector2(100,-100),{})
	refresh_marker("Goblin camp · Assemble and attack")
	# The flock stays enclosed by the camp until the king is defeated.
	make_enclosure(spawn_point(stage_position+Vector2(-175,40),{}))
	var used:Dictionary={}
	for i in range(maxi(0,int(game.campaign.stolen_count))):
		var sheep:Node2D=game.SHEEP.instantiate()
		combatants.add_child(sheep)
		sheep.global_position=spawn_point(enclosure.global_position+Vector2((i%4-1.5)*28,floori(float(i)/4)*28),used)
		sheep.process_mode=Node.PROCESS_MODE_DISABLED
		rescuables.append(sheep)
	spawn_goblin_guards(10,true)
	message="Goblin patrols are near the huts. Form up before ordering the attack."

func spawn_goblin_guards(count:int,initial:bool=false)->void:
	var used:Dictionary={}
	for a in living(troops)+living(foes):used[grid(a.global_position)]=true
	for i in range(count):
		var hut:=goblin_huts[(goblin_batches*3+i)%goblin_huts.size()]
		var at:=spawn_point(hut+Vector2(float(i%3-1)*55,70+float(i%2)*24),used)
		var ranged:bool=i%3==2
		var actor_scene:PackedScene=game.ELF if faction=="elf" else (game.ORC if faction=="orc" else (game.GOBLIN_ARCHER if ranged else game.GOBLIN))
		var a:=make_actor(actor_scene,at,"enemy")
		if faction=="elf":
			a.set_meta("forest_guard",true);a.unit_name="Forest warden"
		elif faction=="orc":a.unit_name="Orc guard"
		a.set_meta("goblin_hut",hut)
		a.set_meta("patrol_clock",float(i%5)*0.28)
		a.set_meta("patrol_turn",i%6)
		a.set_meta("mode","assault")
		# Reinforcements grow tougher if a powerful army holds the line.
		# No scripted troop deaths: enemy strikes determine the casualties.
		var pressure:=mini(12,goblin_batches)
		var resistance:=mini(8,floori(goblin_casualty_clock/12.0))
		a.max_hp+=12+pressure*5+resistance*8
		a.hp=a.max_hp
		a.damage+=3+pressure+resistance*2
		a.knockback_distance=8.0
		a.knockback_duration=0.07
		foes.append(a)
	if not initial:goblin_batches+=1

func tick_goblin_patrol(delta:float)->void:
	for a in living(foes):
		var hut:Vector2=a.get_meta("goblin_hut",stage_position)
		var clock:=float(a.get_meta("patrol_clock",0.0))-delta
		var turn:=int(a.get_meta("patrol_turn",0))
		if clock<=0.0:
			turn+=1
			a.set_meta("patrol_turn",turn)
			clock=2.0+float(a.get_instance_id()%5)*0.2
		a.set_meta("patrol_clock",clock)
		var goal:=point(nearest(hut+Vector2.from_angle(float(turn)*PI/3.0)*95.0))
		if a.global_position.distance_to(goal)>12.0:walk(a,goal,delta,47.0)
		else:a.play_anim("idle")

# Nearest means nearest living combatant, including the commander. No
# rank bias and no distance exception for the hidden story survivor.
func goblin_target(a:Actor,allies:Array[Actor])->Actor:
	var closest:=INF
	var target:Actor=null
	for t in allies:
		if not is_instance_valid(t) or not t.alive:continue
		var distance:=a.global_position.distance_squared_to(t.global_position)
		if distance<closest:
			closest=distance;target=t
	return target

func goblin_cohort_at_risk()->int:
	var count:=0
	for t in living(troops):
		if t!=secret_survivor and t.get_meta("narrative_cohort",false):count+=1
	return count

# Preserve the previously agreed hidden-spy story without changing target
# selection. All five final soldiers can still be struck, but cannot be
# lost during the final guard clearance; the commander is never protected.
func goblin_troop_can_fall(t:Actor)->bool:
	if t==secret_survivor or t.get_meta("story_survivor",false):return false
	var count:=living(troops).size()
	if count<=GOBLIN_SURVIVORS:return false
	if t.get_meta("narrative_cohort",false):return true
	return count>GOBLIN_SURVIVORS+goblin_cohort_at_risk()

func apply_goblin_timeout()->void:
	if living(troops).size()<=GOBLIN_SURVIVORS:return
	goblin_timeout_applied=true
	var candidates:=living(troops)
	candidates.sort_custom(func(a:Actor,b:Actor):
		var a_cohort:bool=a!=secret_survivor and a.get_meta("narrative_cohort",false)
		var b_cohort:bool=b!=secret_survivor and b.get_meta("narrative_cohort",false)
		if a_cohort!=b_cohort:return a_cohort
		# Remove the most battle-worn first, using actual hits where possible.
		var a_hit:int=a.get_meta("goblin_hit_count",0)
		var b_hit:int=b.get_meta("goblin_hit_count",0)
		if (a_hit>0)!=(b_hit>0):return a_hit>0
		return float(a.hp)/maxf(1.0,a.max_hp)<float(b.hp)/maxf(1.0,b.max_hp))
	for t in candidates:
		if living(troops).size()<=GOBLIN_SURVIVORS:break
		if not goblin_troop_can_fall(t):continue
		t.blocking=false
		if t.has_meta("spell_protection"):t.remove_meta("spell_protection")
		t.take_damage(t.hp+1)
		if not t.alive:
			goblin_timeout_losses+=1
			break
	message="The army has suffered heavy losses. Clear the remaining guards!"

func tick_goblin_battle(delta:float)->void:
	if goblin_contact_started and not goblin_timeout_applied:
		goblin_contact_elapsed=minf(GOBLIN_COMBAT_LIMIT,goblin_contact_elapsed+delta)
		if goblin_contact_elapsed>=GOBLIN_COMBAT_LIMIT:
			apply_goblin_timeout()
			timeout_loss_clock=TIMEOUT_LOSS_INTERVAL
	elif goblin_timeout_applied and living(troops).size()>GOBLIN_SURVIVORS:
		timeout_loss_clock-=delta
		if timeout_loss_clock<=0.0:
			apply_goblin_timeout()
			timeout_loss_clock=TIMEOUT_LOSS_INTERVAL
	var count:=living(troops).size()
	if count!=goblin_last_survivors:
		goblin_last_survivors=count
		goblin_casualty_clock=0.0
	else:goblin_casualty_clock+=delta
	var enemy_count:=living(foes).size()
	if count<=GOBLIN_SURVIVORS:
		# Tharn orders the surviving guards to withdraw; they remain visible
		# while running back to their own camp huts. No more reinforcements.
		if faction=="orc":
			begin_orc_guard_withdrawal()
			start_goblin_king_approach()
		elif enemy_count==0:start_goblin_king_approach()
		return
	goblin_reinforce_clock-=delta
	var cap:=mini(22,12+goblin_batches/2)
	if goblin_reinforce_clock<=0.0 and enemy_count<cap:
		spawn_goblin_guards(mini(4,cap-enemy_count))
		goblin_reinforce_clock=2.8
	elif enemy_count>=cap:
		goblin_reinforce_clock=minf(goblin_reinforce_clock,0.3)

func begin_orc_guard_withdrawal()->void:
	for guard in living(foes):
		if guard==boss:continue
		guard.attack_left=0.0;guard.combo_step=0;guard.attack_target=null
		guard.velocity=Vector2.ZERO;guard.activity=false
		guard.collision_layer=0;guard.collision_mask=0
		guard.set_meta("mode","retreat")
		var hut:Vector2=guard.get_meta("goblin_hut",stage_position)
		var goal:=spawn_point(hut+Vector2(0,76),{})
		guard.set_meta("orc_retreat_goal",goal)
		guard.set_meta("orc_retreat_time",0.0)
		guard.set_meta("path",[]);guard.set_meta("retry",0.0)
		orc_retreating.append(guard)
	foes.clear()

func tick_orc_guard_withdrawal(delta:float)->void:
	for guard in orc_retreating.duplicate():
		if not is_instance_valid(guard):
			orc_retreating.erase(guard);continue
		var goal:Vector2=guard.get_meta("orc_retreat_goal")
		var time:float=float(guard.get_meta("orc_retreat_time",0.0))+delta
		guard.set_meta("orc_retreat_time",time)
		if guard.global_position.distance_to(goal)<=18.0 or time>10.0:
			orc_retreating.erase(guard);guard.hide();guard.queue_free()
		else:walk(guard,goal,delta,maxf(guard.speed,210.0))

func spawn_camp_king()->void:
	if is_instance_valid(boss):return
	var hut:=goblin_huts[goblin_huts.size()-1]
	boss=make_actor(game.ORC if faction=="orc" else game.GOBLIN,spawn_point(hut+Vector2(0,90),{}),"enemy")
	boss.unit_name="Tharn · Orc King" if faction=="orc" else "Brakk · Goblin King"
	boss.scale*=1.65 if faction=="orc" else 2.05
	boss.max_hp=280 if faction=="orc" else 220;boss.hp=boss.max_hp
	boss.damage=13;boss.reach=83.0;boss.speed=170.0
	boss.knockback_distance=0.0;boss.knockback_duration=0.05
	boss.set_meta("mode","assault")

func start_goblin_king_approach()->void:
	if goblin_phase!="battle" or (faction in ["goblin","orc"] and living(troops).size()!=GOBLIN_SURVIVORS) or not living(foes).is_empty():return
	goblin_phase="approach"
	attack_order_active=false
	awaiting_attack_order=false
	wave=2
	foes.clear()
	for a in living(troops):
		a.attack_left=0.0;a.combo_step=0;a.attack_target=null
		a.play_anim("idle")
	if not is_instance_valid(boss):spawn_camp_king()
	foes.append(boss)
	boss_standback_slots.clear()
	boss_standback_anchor=Vector2.INF
	boss_standback_wait=0.0
	prepare_boss_standback()
	stage_position=boss.global_position
	refresh_marker("Orc King · Approach" if faction=="orc" else "Goblin King · Approach")
	message="The enemy leader is approaching. Soldiers, fall back behind the commander."
	
# Reserve five distinct legal slots in the half-plane opposite Brakk.
# A landing near the water may lack sufficient depth; in that case use the
# safe side of the commander instead of sending a soldier into the sea.
func boss_standback_cell(wish:Vector2,anchor:Vector2,away:Vector2,used:Dictionary)->Vector2i:
	var origin:=grid(anchor)
	for minimum_projection in [36.0,-6.0]:
		var best:=NO_CELL
		var best_score:=INF
		for y in range(-9,10):
			for x in range(-9,10):
				var cell:=origin+Vector2i(x,y)
				if not component.has(cell) or used.has(cell):continue
				var at:=point(cell)
				var offset:=at-anchor
				if offset.length()<78.0 or offset.dot(away)<minimum_projection:continue
				var score:=at.distance_squared_to(wish)
				if score<best_score:best_score=score;best=cell
		if best!=NO_CELL:return best
	return nearest(wish,used)

func prepare_boss_standback()->void:
	if not is_instance_valid(boss) or not is_instance_valid(commander):return
	var anchor:=commander.global_position
	var away:=boss.global_position.direction_to(anchor)
	if away.is_zero_approx():away=boss_standback_direction
	if not boss_standback_slots.is_empty() and anchor.distance_to(boss_standback_anchor)<35.0 and away.dot(boss_standback_direction)>0.94:return
	boss_standback_anchor=anchor
	boss_standback_direction=away
	boss_standback_slots.clear()
	var used:Dictionary={grid(anchor):true,grid(boss.global_position):true}
	var survivors:=living(troops)
	for i in range(survivors.size()):
		var t:=survivors[i]
		var depth:=125.0+floori(float(i)/5.0)*56.0
		var side:=(float(i%5)-2.0)*54.0
		var wish:=anchor+away*depth+away.orthogonal()*side
		var cell:=boss_standback_cell(wish,anchor,away,used)
		if cell==NO_CELL:continue
		used[cell]=true
		boss_standback_slots[t.get_instance_id()]=point(cell)
		t.set_meta("path",[]);t.set_meta("retry",0.0)

func tick_boss_standback(delta:float)->bool:
	prepare_boss_standback()
	var all_arrived:=true
	for t in living(troops):
		var goal:Vector2=boss_standback_slots.get(t.get_instance_id(),t.global_position)
		if t.global_position.distance_to(goal)>12.0:
			all_arrived=false
			walk(t,goal,delta,shared_speed*1.26)
		else:
			t.velocity=Vector2.ZERO
			t.play_anim("idle")
	return all_arrived

func tick_goblin_king(delta:float)->void:
	if goblin_phase=="approach" and is_instance_valid(boss):
		var standing_back:=tick_boss_standback(delta)
		stage_position=boss.global_position
		objective_marker.position=stage_position
		if boss.global_position.distance_to(commander.global_position)>105.0:
			boss_standback_wait=0.0
			walk(boss,commander.global_position,delta)
		else:
			boss.play_anim("idle")
			boss_standback_wait+=delta
			if faction!="orc" and not standing_back and boss_standback_wait<3.0:return
			# Safety recovery only for a blocked formation member: avoid an
			# indefinite wait before the duel. All slots are connected land.
			if faction!="orc" and not standing_back:
				for t in living(troops):
					var goal:Vector2=boss_standback_slots.get(t.get_instance_id(),t.global_position)
					if t.global_position.distance_to(goal)>12.0:
						t.global_position=goal;t.velocity=Vector2.ZERO;t.play_anim("idle")
			goblin_phase="dialogue"
			running=false
			commander.velocity=Vector2.ZERO
			commander.play_anim("idle");boss.play_anim("idle")
			commander.sprite.flip_h=boss.global_position.x<commander.global_position.x
			boss.sprite.flip_h=commander.global_position.x<boss.global_position.x
			goblin_king_dialogue.call_deferred()
	elif goblin_phase=="duel":
		if not is_instance_valid(boss) or not boss.alive:
			begin_goblin_victory_pause()
		else:
			tick_boss_standback(delta)
			stage_position=boss.global_position
			objective_marker.position=stage_position
			actor_ai(boss,[boss],[commander],delta)

# Triggered from the actual defeat signal. Keep the death animation visible
# for exactly two game seconds before opening the existing portrait report.
func begin_goblin_victory_pause()->void:
	if goblin_phase!="duel":return
	goblin_phase="victory_pause"
	running=false
	commander.velocity=Vector2.ZERO
	commander.attack_left=0.0;commander.combo_step=0;commander.attack_target=null
	commander.hurt_left=0.0;commander.knockback_left=0.0;commander.blocking=false
	commander.play_anim("idle")
	for t in living(troops):
		t.velocity=Vector2.ZERO;t.play_anim("idle")
	message="Orc King defeated." if faction=="orc" else "Goblin King defeated."
	battle_status.emit(message)
	await get_tree().create_timer(BOSS_REPORT_DELAY,false).timeout
	if finished or not is_inside_tree() or goblin_phase!="victory_pause":return
	commander.play_anim("idle")
	goblin_phase="clue"
	if faction=="orc":await orc_camp_victory()
	else:await goblin_camp_victory()

func goblin_king_dialogue()->void:
	if faction=="orc":
		await game.campaign.island_dialogue([["King Tharn","You dare challenge my mountain stronghold?"],["Commander","Release Princess Elara. Your quarrel is with me, not with her."],["King Tharn","Then face me, Commander. Let your soldiers stand aside."]],true)
	else:await game.campaign.island_dialogue([
		["Brakk","Your soldiers fight well, Commander. Yet they cannot win this island for you. Face me yourself."],
		["Commander","You stole our flock and attacked our home. Let my soldiers stand back. This is between us."],
		["Brakk","Your courage will be tested. Come, then!"]])
	if finished:return
	goblin_phase="duel"
	commander.cooldown=0.0
	boss.cooldown=0.0
	running=true
	refresh_marker("Defeat the Orc King · Space" if faction=="orc" else "Defeat the Goblin King · Space")
	message="Duel the leader yourself. Press Space to strike; Q to block."

func goblin_camp_victory()->void:
	wave=3
	clue_reported=true
	rescued_count=int(game.campaign.stolen_count)
	for n in rescuables:
		if is_instance_valid(n):
			rescued_followers.append(n)
			n.process_mode=Node.PROCESS_MODE_INHERIT
			n.set_process(false);n.set_physics_process(false)
	rescuables.clear()
	if is_instance_valid(enclosure):enclosure.queue_free();enclosure=null
	treasure_marker.show()
	await game.campaign.show_goblin_clue()
	if finished:return
	goblin_phase="retreat_ready"
	awaiting_interaction=true
	# Resume the existing formation escort as soon as the dialogue closes.
	escort_trail.clear()
	escort_trail.append(commander.global_position)
	escort_trail_heading=Vector2.UP
	for t in living(troops):
		t.attack_left=0.0;t.combo_step=0;t.attack_target=null
		t.set_meta("path",[]);t.set_meta("retry",0.0)
	running=true
	refresh_marker("Evidence secured · Retreat")
	message="The flock and redwood evidence are secured. Order the retreat."
	battle_status.emit(message)
	
func setup_other_expedition()->void:
	if goblin_huts.is_empty():goblin_huts=[Vector2(-240,100),Vector2(120,-220),Vector2(310,-150)]
	goblin_phase="waiting"
	goblin_last_survivors=troops.size()
	stage_position=spawn_point(goblin_huts[0]+Vector2(0,95),{})
	if faction=="elf":
		spawn_goblin_guards(8,true)
		refresh_marker("Forest watch · Assemble and attack")
		message="Eight forest wardens patrol the grove. No allied soldier will be lost."
	else:
		spawn_goblin_guards(10,true)
		make_enclosure(spawn_point(stage_position+Vector2(-140,60),{}))
		var princess:Node2D=preload("res://scenes/characters/princess.tscn").instantiate()
		combatants.add_child(princess)
		princess.global_position=spawn_point(enclosure.global_position,{})
		princess.get_node("AnimatedSprite2D").play("idle")
		rescuables.append(princess)
		var tag:=Label.new();tag.text="PRINCESS ELARA";tag.position=Vector2(-58,-64);princess.add_child(tag)
		refresh_marker("Orc camp · Assemble and attack")
		message="The orc patrols guard the princess. Form up before attacking."

func tick_other_expedition(delta:float)->void:
	if faction=="elf" and goblin_phase=="battle" and living(foes).is_empty():
		start_elf_council()
	elif faction=="orc" and goblin_phase=="battle":tick_goblin_battle(delta)
	if faction=="elf" and goblin_phase=="approach":
		tick_elf_council(delta)
	elif faction=="orc" and goblin_phase in ["approach","duel"]:
		tick_goblin_king(delta)

func start_elf_council()->void:
	goblin_phase="approach";attack_order_active=false;awaiting_attack_order=false
	wave=2;foes.clear()
	for t in living(troops):
		t.attack_left=0.0;t.combo_step=0;t.attack_target=null;t.play_anim("idle")
	var used:Dictionary={}
	boss=make_actor(game.ELF,spawn_point(goblin_huts.back()+Vector2(0,90),used),"neutral")
	boss.unit_name="Sylva · Elf Queen";boss.scale*=1.4
	for i in range(4):
		var escort:=make_actor(game.ELF,spawn_point(boss.global_position+Vector2((float(i%2)*2-1)*78,30+floori(float(i)/2)*48),used),"neutral")
		escort.unit_name="Royal forest guard";elf_escorts.append(escort)
	boss_standback_slots.clear();boss_standback_anchor=Vector2.INF;boss_standback_wait=0.0
	refresh_marker("Meet the forest leader")
	message="Sylva approaches with her guards. Hold your weapons."

func tick_elf_council(delta:float)->void:
	if not is_instance_valid(boss):return
	var standing_back:=tick_boss_standback(delta)
	stage_position=boss.global_position;objective_marker.position=stage_position
	var close:=boss.global_position.distance_to(commander.global_position)<=113.0
	if not close:walk(boss,commander.global_position,delta,shared_speed*0.85)
	else:boss.play_anim("idle")
	var heading:=boss.global_position.direction_to(commander.global_position)
	if heading.is_zero_approx():heading=Vector2.DOWN
	var used:Dictionary={grid(boss.global_position):true,grid(commander.global_position):true}
	var escorts_ready:=true
	for i in range(elf_escorts.size()):
		var escort:=elf_escorts[i]
		var cell:=nearest(boss.global_position-heading*float(42+floori(float(i)/2)*48)+heading.orthogonal()*float((i%2*2-1)*76),used)
		if cell==NO_CELL:continue
		used[cell]=true
		var goal:=point(cell)
		if escort.global_position.distance_to(goal)>12.0:
			escorts_ready=false;walk(escort,goal,delta,shared_speed*0.95)
		else:escort.play_anim("idle")
	if close:
		boss_standback_wait+=delta
		if (standing_back and escorts_ready) or boss_standback_wait>=4.0:
			goblin_phase="dialogue";running=false
			commander.attack_left=0.0;commander.combo_step=0;commander.attack_target=null;commander.play_anim("idle")
			boss.sprite.flip_h=commander.global_position.x<boss.global_position.x
			commander.sprite.flip_h=boss.global_position.x<commander.global_position.x
			spawn_rescuables()
			elf_council_dialogue.call_deferred()

func elf_council_dialogue()->void:
	await game.campaign.island_dialogue([
		["Queen Sylva","Enough. My eight wardens have yielded. Why have you entered our forest?"],
		["Commander","We came only for moonleaf. Princess Elara has been poisoned, and our healer needs it."],
		["Queen Sylva","What will our people receive in return for sharing our sacred herb?"],
		["Commander","The Blue Kingdom will send 30 wood and 30 stone in exchange. We seek peace, not your land."],
		["Queen Sylva","The Red Kingdom sent envoys here before you. They demanded that we never give moonleaf to the Blue Kingdom."],
		["Commander","They knew we would need moonleaf? That is troubling. We must warn the king."],
		["Queen Sylva","Take the moonleaf. Let our kingdoms stand together against deception."],
		["Healer","Commander, we have the moonleaf. Let's return before the princess grows weaker."]],true)
	if finished:return
	herb_collected=true
	if is_instance_valid(moonleaf):moonleaf.queue_free();moonleaf=null
	found_evidence.append("Red Kingdom demanded that moonleaf be withheld")
	goblin_phase="retreat_ready";awaiting_interaction=true;running=true
	refresh_marker("Moonleaf secured · Retreat")
	message="Moonleaf secured. Press Retreat to return with every soldier."
	battle_status.emit(message)

func orc_camp_victory()->void:
	wave=3;rescued_count=1
	for n in rescuables:
		if is_instance_valid(n):
			rescued_followers.append(n)
			for child in n.get_children():
				if child is Label:child.text="PRINCESS ELARA"
	rescuables.clear()
	if is_instance_valid(enclosure):enclosure.queue_free();enclosure=null
	await game.campaign.island_dialogue([
		["Lancer","Commander! Princess Elara is safe."],
		["Princess Elara","Thank you. I saw crates marked with red banners and a strange harness bound for the southern volcano."],
		["Commander","That connects the Red Kingdom to another island. Soldiers, escort the princess home."]],true)
	if finished:return
	goblin_phase="retreat_ready";awaiting_interaction=true;running=true
	escort_trail.clear();escort_trail.append(commander.global_position)
	escort_trail_heading=commander.global_position.direction_to(landing)
	if escort_trail_heading.is_zero_approx():escort_trail_heading=Vector2.UP
	refresh_marker("Princess rescued · Retreat")
	message="Princess Elara is safe. Press Retreat to return home."
	battle_status.emit(message)

func role_order(role:String) -> int:
	if role=="monk": return 2
	return 1 if role in ["archer","siege"] else 0

func grid(p:Vector2)->Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func point(cell:Vector2i)->Vector2:
	return Vector2(cell)*CELL+Vector2.ONE*CELL*0.5

func build_navigation()->void:
	var r:Rect2i=terrain.get_used_rect()
	nav.region=Rect2i(r.position*2,r.size*2)
	nav.cell_size=Vector2(CELL,CELL)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	var region:=nav.region
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var c:=Vector2i(x,y)
			var p:=point(c)
			var land:=terrain.get_cell_source_id(terrain.local_to_map(terrain.to_local(p)))>=0
			if land:
				for rect in blocked_props:
					if rect.has_point(p):
						land=false;break
			if land:
				for pool in lava:
					if Geometry2D.is_point_in_polygon(pool.to_local(p),pool.polygon):
						land=false;break
			nav.set_point_solid(c,not land)
			if land:navigable[c]=true
	if navigable.is_empty():return
	var seed:=NO_CELL
	var best:=INF
	for c in navigable:
		var dist:float=point(c).length_squared()
		if dist<best:best=dist;seed=c
	# Restrict deployment to the connected playable area, never an offshore tile.
	var queue:Array[Vector2i]=[seed]
	component[seed]=true
	var cursor:=0
	while cursor<queue.size():
		var c:=queue[cursor];cursor+=1
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next:Vector2i=c+d
			if navigable.has(next) and not component.has(next):
				component[next]=true;queue.append(next)

func valid(p:Vector2)->bool:
	return component.has(grid(p))

func nearest(p:Vector2,used:Dictionary={})->Vector2i:
	var cell:=grid(p)
	if component.has(cell) and not used.has(cell):return cell
	for radius in range(1,72):
		var best:=NO_CELL
		var dist:=INF
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(y))!=radius:continue
				var c:=cell+Vector2i(x,y)
				if component.has(c) and not used.has(c):
					var d:=p.distance_squared_to(point(c))
					if d<dist:dist=d;best=c
		if best!=NO_CELL:return best
	return NO_CELL

func spawn_point(p:Vector2,used:Dictionary)->Vector2:
	var c:=nearest(p,used)
	if c==NO_CELL:c=nearest(p)
	used[c]=true
	return point(c)

func make_actor(scene:PackedScene,at:Vector2,team:String)->Actor:
	var a:=scene.instantiate() as Actor
	a.team=team
	a.position=at
	combatants.add_child(a)
	game.align_actor_feet(a,scene)
	a.collision_layer=0
	a.collision_mask=0
	a.terrain_step=func(_from:Vector2,to:Vector2):return valid(to)
	a.strike.connect(on_strike)
	a.defeated.connect(on_defeat)
	a.attack_started.connect(func(unit):game.play_ui_sound("bow" if unit.ranged else "sword"))
	return a

func red_actor(role:String,at:Vector2)->Actor:
	var a:=make_actor(game.UNIT_SCENES[role],at,"enemy")
	a.set_meta("role",role)
	if role in ["warrior","archer"]:
		var packed:PackedScene=load("res://scenes/enemies/red/"+role+".tscn")
		var sample:=packed.instantiate()
		a.sprite.sprite_frames=sample.get_node("AnimatedSprite2D").sprite_frames
		sample.free()
		a.attack_animation=&"attack1" if role=="warrior" else &"shoot"
	else:
		var mat:=ShaderMaterial.new();mat.shader=RED_SHADER
		a.sprite.material=mat
	a.unit_name="Crimson "+role.capitalize()
	a.damage=maxi(7,roundi(a.damage*0.80))
	return a

func spawn_wave()->void:
	# After the opening formation, each camp starts on the commander's order.
	attack_order_active=false
	awaiting_attack_order=(formation_ready and faction in ["goblin","elf","orc"]) or faction=="red"
	red_squad_targets.clear();red_squad_angles.clear()
	var used:Dictionary={}
	for a in troops:
		if is_instance_valid(a) and a.alive: used[grid(a.global_position)]=true
	var specs:Array=[]
	match faction:
		"goblin":specs=[["goblin",false],["goblin",true],["goblin",false]] if wave<3 else [["goblin",true],["goblin",false],["goblin_boss",false]]
		"elf":specs=[["elf",false],["elf",false]] if wave<3 else [["elf",false],["elf",false],["elf_boss",false]]
		"orc":specs=[["orc",false],["orc",false],["orc",false]] if wave==1 else [["orc",false],["orc",false],["orc_boss",false]]
		"dragon":specs=[["dragon",false]]
		"red":
			specs=[["warrior",false],["warrior",false],["archer",false],["archer",false],["lancer",false],["heavy",false]] if wave==1 else [["heavy",false],["archer",false],["lancer",false],["siege",false],["king",false]]
	var centers:Array[Vector2]=[Vector2(-240,100),Vector2(310,-150),Vector2(-120,-470)]
	if faction=="dragon":centers=[Vector2(0,-430)]
	if faction=="red":centers=[Vector2(0,80),Vector2(0,-460)]
	stage_position=spawn_point(centers[wave-1],used)
	awaiting_interaction=false
	refresh_marker(stage_title()+" · clear guards")
	if is_instance_valid(treasure_marker):treasure_marker.hide()
	spawn_rescuables()
	boss=null
	for i in range(specs.size()):
		var kind:String=specs[i][0]
		var target:=stage_position+Vector2((float(i)-float(specs.size()-1)*0.5)*(145.0 if faction=="red" else 95.0),-50+float(i%2)*(115.0 if faction=="red" else 65.0))
		var at:=spawn_point(target,used)
		var a:Actor
		match faction:
			"goblin":a=make_actor(game.GOBLIN_ARCHER if specs[i][1] else game.GOBLIN,at,"enemy")
			"elf":
				a=make_actor(game.ELF,at,"enemy")
				a.set_meta("forest_guard",true)
				a.unit_name="Forest warden"
			"orc":a=make_actor(game.ORC,at,"enemy")
			"dragon":
				a=make_actor(DRAGON,at,"enemy")
				a.configure(self)
				a.terrain_step=Callable()
				a.max_hp=560;a.hp=a.max_hp
				a.unit_name="Ember · Volcanic Dragon"
				boss=a
			"red":
				if kind=="king":
					a=make_actor(game.UNIT_SCENES["warrior"],at,"enemy")
					game.configure_royal_expedition_king(a)
					a.unit_name="King Veyr";a.max_hp=160;a.hp=160;a.damage=13
					a.set_meta("story_survivor",true)
					var mat:=ShaderMaterial.new();mat.shader=RED_SHADER;a.sprite.material=mat
					red_king=a;boss=a;red_king_surrendered=false
					if is_instance_valid(royal_king):royal_king.hp=royal_king.max_hp
				else:a=red_actor(kind,at)
		if kind.ends_with("_boss") or kind=="marshal":
			boss=a
			var names:Dictionary={"goblin_boss":"Brakk · Chieftain","elf_boss":"Sylva · Watch Captain","orc_boss":"Tharn · Warlord","marshal":"Rovan · Royal Champion"}
			a.unit_name=names[kind]
			a.max_hp={"goblin_boss":130,"elf_boss":190,"orc_boss":280,"marshal":400}[kind]
			a.hp=a.max_hp
			a.damage+=4
			a.scale*=1.42 if faction=="goblin" else 1.18
		foes.append(a)
	match faction:
		"goblin":message="Brakk and his camp guard approach." if wave==2 else "Clear the coastal guard to reach Brakk's camp."
		"elf":message="The forest wardens defend their sacred home. Hold your ground; they will yield when defeated."
		"orc":message="Tharn blocks the escape route. Watch the warning circle!" if wave==2 else "Free the villager from the guarded enclosure."
		"dragon":message="Spread your ranged troops outside the warned fire cone."
		"red":message="King Veyr and the elite guard defend the palace!" if wave==2 else "Break the capital's first garrison."
	boss_warning=0;boss_cast_clock=1.8;boss_shield=0;boss_rallied=false

func living(list:Array[Actor])->Array[Actor]:
	var out:Array[Actor]=[]
	for a in list:
		if is_instance_valid(a) and a.alive: out.append(a)
	return out

func select_group(group:String)->void:
	selected_group=group
	selected.clear()
	for a in living(troops):
		var r:String=a.get_meta("role","warrior")
		a.selected=group=="All" or (group=="Frontline" and role_order(r)==0) or (group=="Ranged" and role_order(r)==1) or (group=="Healers" and role_order(r)==2)
		if a.selected:selected.append(a)
		a.queue_redraw()

func set_mode(mode:String)->void:
	for a in living(selected):
		a.set_meta("mode",mode)
		a.set_meta("goal",a.global_position)
		if a.has_meta("path"):a.remove_meta("path")
		if a.has_meta("focus"):a.remove_meta("focus")

func command_at(target:Vector2)->void:
	if not running:return
	var c:=nearest(target)
	if c==NO_CELL:return
	var foe:Actor=null
	var distance:=65.0
	for e in living(foes):
		var hit:Vector2=e.visual_hit_point() if e is DragonActor else e.sprite.global_position
		var d:=minf(hit.distance_to(target),e.global_position.distance_to(target))
		if d<distance:distance=d;foe=e
	var used:Dictionary={}
	var group:=living(selected)
	for i in range(group.size()):
		var a:=group[i]
		if foe!=null:
			a.set_meta("mode","assault")
			a.set_meta("focus",weakref(foe))
		else:
			if a.has_meta("focus"):a.remove_meta("focus")
			a.set_meta("mode","move")
			a.set_meta("goal",spawn_point(point(c)+Vector2((float(i%5)-2.0)*40,floori(float(i)/5.0)*42),used))
		if a.has_meta("path"):a.remove_meta("path")
	last_marker=point(c);marker_left=1.0

func _process(delta:float)->void:
	if not is_instance_valid(island_clock):return
	var changed:bool=island_clock.advance_night(delta) if faction in ["goblin","orc"] else island_clock.advance(delta)
	if changed:daylight_changed.emit(island_clock.clock_text())

func _physics_process(delta:float)->void:
	if not orc_retreating.is_empty():tick_orc_guard_withdrawal(delta)
	if faction=="orc" and goblin_phase=="dialogue" and is_instance_valid(boss) and boss.alive:tick_boss_standback(delta)
	if faction in ["goblin","elf","orc"] and goblin_phase=="waiting":tick_goblin_patrol(delta)
	if formation_active:
		tick_formation(delta)
	elif running:tick(delta)

func formation_route(a:Actor,goal:Vector2)->PackedVector2Array:
	var route:=PackedVector2Array()
	var start:=nearest(a.global_position)
	var end:=grid(goal)
	if start==NO_CELL or not component.has(end):return route
	# All normal spawns are already legal. Recover only an invalid origin.
	if not valid(a.global_position):
		a.global_position=point(start)
		formation_recoveries+=1
	var ids:=nav.get_id_path(start,end)
	for cell in ids:route.append(point(cell))
	if route.is_empty() and start==end:route.append(point(end))
	return route

func tick_formation(delta:float)->void:
	commander.tick_recovery(delta)
	formation_elapsed+=delta
	formation_arrived=0
	var survivors:=formation_members()
	for a in survivors:
		a.tick_recovery(delta)
		var id:=a.get_instance_id()
		var goal:Vector2=formation_slots[id]
		if a.global_position.distance_to(goal)<=2.0:
			a.global_position=goal
			formation_arrived+=1;a.play_anim("idle")
			continue
		var route:PackedVector2Array=formation_routes.get(id,PackedVector2Array())
		var before:=a.global_position
		var budget:=shared_speed*delta
		# Follow fixed cell-center segments. Never alternate between a direct
		# shortcut and A* at the corner of a tree/rock/shore obstacle.
		while not route.is_empty() and budget>0.001:
			var dest:=route[0]
			var distance:=a.global_position.distance_to(dest)
			var next:=a.global_position.move_toward(dest,budget)
			if not valid(dest) or not clear_segment(a.global_position,next):
				route.clear();break
			a.global_position=next
			budget-=minf(budget,distance)
			if distance<=0.001 or a.global_position.distance_to(dest)<0.01:route.remove_at(0)
			else:break
		if a.global_position.distance_to(goal)<=2.0:
			a.global_position=goal
			formation_arrived+=1;a.play_anim("idle")
			formation_routes[id]=PackedVector2Array()
			continue
		if a.global_position.distance_to(before)>0.05:
			formation_stall[id]=0.0
			if absf(a.global_position.x-before.x)>0.3:a.sprite.flip_h=a.global_position.x<before.x
			a.play_anim("run")
		else:
			formation_stall[id]=float(formation_stall.get(id,0.0))+delta
			a.play_anim("idle")
		var stalled:float=formation_stall[id]
		if stalled>=0.65 and int(formation_retries.get(id,0))==0:
			route=formation_route(a,goal)
			formation_retries[id]=1
		# Every slot is a unique connected land cell. A failed/abandoned route
		# must never soft-lock the chapter. Seat the stranded unit safely only
		# after the route retry fails or the actual route deadline expires.
		if stalled>=2.0 or formation_elapsed>=formation_deadline:
			a.global_position=goal
			a.velocity=Vector2.ZERO
			a.play_anim("idle")
			formation_recoveries+=1
			formation_arrived+=1
			route.clear()
		formation_routes[id]=route
	if formation_arrived==survivors.size():
		formation_active=false
		formation_ready=true
		awaiting_attack_order=true

func formation_members()->Array[Actor]:
	var members:=living(troops)
	if faction=="red" and is_instance_valid(royal_king) and royal_king.alive:members.append(royal_king)
	return members

# A wide, role-based formation facing the capital. Infantry and cavalry
# screen the ranged line; healers stay behind, with Aldren at the commander's side.
func prepare_red_formation()->void:
	shared_speed=175.0
	formation_slots.clear();follow_offsets.clear()
	formation_routes.clear();formation_stall.clear();formation_retries.clear()
	formation_elapsed=0.0;formation_deadline=12.0;formation_recoveries=0
	attack_order_active=false;awaiting_attack_order=false
	var heading:=commander.global_position.direction_to(stage_position)
	if heading.is_zero_approx():heading=Vector2.UP
	var lateral:=heading.orthogonal()
	var used:Dictionary={grid(commander.global_position):true}
	var king_goal:=commander.global_position+lateral*96.0
	if is_instance_valid(royal_king):
		formation_slots[royal_king.get_instance_id()]=spawn_point(king_goal,used)
	for rank_index in range(3):
		var line:Array[Actor]=[]
		for a in living(troops):
			if role_order(str(a.get_meta("role","warrior")))==rank_index:line.append(a)
		for i in range(line.size()):
			var columns:=mini(8,line.size()-floori(float(i)/8.0)*8)
			var x:float=(float(i%8)-float(columns-1)*0.5)*72.0
			var depth:float=[80.0,-80.0,-240.0][rank_index]-floori(float(i)/8.0)*64.0
			var desired:=commander.global_position+lateral*x+heading*depth
			formation_slots[line[i].get_instance_id()]=spawn_point(desired,used)
	for a in formation_members():
		var id:=a.get_instance_id()
		var goal:Vector2=formation_slots[id]
		follow_offsets[id]=goal-commander.global_position
		var route:=formation_route(a,goal)
		formation_routes[id]=route
		formation_stall[id]=0.0;formation_retries[id]=0
		formation_deadline=maxf(formation_deadline,route.size()*CELL/shared_speed+4.0)
	formation_arrived=0;formation_ready=false;formation_active=true
	camera.position=commander.global_position
	rpg_zoom=0.55
	camera.zoom=Vector2.ONE*rpg_zoom

# Stable, distributed attack orders: each squad receives a distinct
# opponent before reinforcement squads share targets. Reassignment happens
# only when an opponent falls, not every frame.
func assign_red_targets()->void:
	red_squad_targets.clear();red_squad_angles.clear()
	var enemies:=red_regular_enemies(living(foes))
	if enemies.is_empty():return
	var fighters:=living(troops).filter(func(a):return a.get_meta("role","")!="monk")
	fighters.sort_custom(func(a,b):return a.global_position.x<b.global_position.x)
	enemies.sort_custom(func(a,b):return a.global_position.x<b.global_position.x)
	for i in range(fighters.size()):
		var a:Actor=fighters[i]
		var index:=mini(enemies.size()-1,floori(float(i)*enemies.size()/maxi(1,fighters.size())))
		red_squad_targets[a.get_instance_id()]=weakref(enemies[index])
		red_squad_angles[a.get_instance_id()]=TAU*float(i%8)/8.0

func red_regular_enemies(enemies:Array[Actor])->Array[Actor]:
	var regular:Array[Actor]=[]
	for e in enemies:
		if e!=red_king:regular.append(e)
	return regular

func red_assault(a:Actor,allies:Array[Actor],enemies:Array[Actor],delta:float)->void:
	enemies=red_regular_enemies(enemies)
	if enemies.is_empty():
		a.play_anim("idle");return
	if a.get_meta("role","")=="monk":
		assault_support(a,allies,enemies,delta);return
	var id:=a.get_instance_id()
	var ref:WeakRef=red_squad_targets.get(id)
	var target:Actor=ref.get_ref() if ref!=null else null
	if not is_instance_valid(target) or not target.alive or not enemies.has(target):
		var best:=INF
		for e in enemies:
			var assigned:=0
			for key in red_squad_targets:
				if key!=id and red_squad_targets[key].get_ref()==e:assigned+=1
			var score:=a.global_position.distance_to(e.global_position)+assigned*180.0
			if score<best:best=score;target=e
		if not is_instance_valid(target):return
		red_squad_targets[id]=weakref(target)
		a.set_meta("path",[])
	if a.global_position.distance_to(target.global_position)<=a.reach:
		a.attack(target);return
	var angle:float=red_squad_angles.get(id,0.0)
	var goal:=target.global_position+Vector2.from_angle(angle)*maxf(20.0,a.reach*0.75)
	if not valid(goal):goal=target.global_position.move_toward(a.global_position,maxf(20.0,a.reach*0.72))
	if not valid(goal):goal=target.global_position
	walk(a,goal,delta)

func prepare_formation(offsets:Dictionary,speed_value:float)->void:
	shared_speed=speed_value
	commander.speed=shared_speed
	formation_slots.clear();follow_offsets.clear()
	formation_routes.clear();formation_stall.clear();formation_retries.clear()
	formation_elapsed=0.0;formation_deadline=12.0;formation_recoveries=0
	attack_order_active=false;awaiting_attack_order=false
	var found:=false
	# Snap every authored slot onto its own connected navigable cell.
	# Preserve the arrangement where possible; don't assign a tree/shore
	# corner, duplicate cell, commander tile or guide tile.
	var reserved:Dictionary={grid(commander.global_position):true}
	if is_instance_valid(guide):reserved[grid(guide.global_position)]=true
	for radius in [95.0,145.0,195.0,245.0]:
		for turn in range(12):
			var center:Vector2=commander.global_position+Vector2.from_angle(PI/2.0+TAU*float(turn)/12.0)*radius
			var slots:Dictionary={}
			var used:=reserved.duplicate()
			for a in troops:
				var row:Dictionary=rows[int(a.get_meta("report_index"))]
				var original:Actor=row.original.get_ref()
				var desired:=center+Vector2(offsets.get(original.get_instance_id(),Vector2.ZERO))
				var cell:=grid(desired)
				var at:=point(cell)
				if not component.has(cell) or used.has(cell) or at.distance_to(commander.global_position)<30.0:break
				used[cell]=true
				slots[a.get_instance_id()]=at
			if slots.size()==troops.size():
				formation_slots=slots;found=true;break
		if found:break
	if not found:
		var used:=reserved.duplicate()
		for a in troops:
			var row:Dictionary=rows[int(a.get_meta("report_index"))]
			var original:Actor=row.original.get_ref()
			var desired:=commander.global_position+Vector2(0,125)+Vector2(offsets.get(original.get_instance_id(),Vector2.ZERO))
			# An authored offset that intersects an obstacle is moved to a
			# free neighboring cell rather than leaving a unit walking forever.
			var cell:=nearest(desired,used)
			if cell==NO_CELL:
				for candidate in component:
					if not used.has(candidate):
						cell=candidate;break
			used[cell]=true
			formation_slots[a.get_instance_id()]=point(cell)
	for a in troops:
		a.speed=shared_speed
		var id:=a.get_instance_id()
		var goal:Vector2=formation_slots[id]
		follow_offsets[id]=goal-commander.global_position
		a.set_meta("path",[])
		a.set_meta("retry",0.0)
		var route:=formation_route(a,goal)
		formation_routes[id]=route
		formation_stall[id]=0.0;formation_retries[id]=0
		var length:=0.0
		var previous:=a.global_position
		for waypoint in route:
			length+=previous.distance_to(waypoint)
			previous=waypoint
		formation_deadline=maxf(formation_deadline,length/maxf(1.0,shared_speed)+4.0)
	formation_arrived=0;formation_ready=false;formation_active=true
	camera.position=commander.global_position+Vector2(0,60)
	camera.zoom=Vector2.ONE*0.68

func can_issue_attack_order()->bool:
	return running and formation_ready and not formation_active and awaiting_attack_order and not finished and not returning and not living(foes).is_empty()

func issue_attack_order()->bool:
	if not can_issue_attack_order():return false
	awaiting_attack_order=false
	attack_order_active=true
	if faction in ["goblin","elf","orc"]:
		goblin_phase="battle"
		goblin_contact_started=false
		goblin_contact_elapsed=0.0
		goblin_timeout_applied=false
		goblin_timeout_losses=0
		timeout_loss_clock=0.0
		goblin_reinforce_clock=2.0
		for e in living(foes):
			e.set_meta("path",[]);e.set_meta("retry",0.0)
	for a in living(troops):
		a.set_meta("mode","assault")
		a.set_meta("path",[])
		a.set_meta("retry",0.0)
		if a.has_meta("focus"):a.remove_meta("focus")
	if faction=="red":assign_red_targets()
	if faction=="red" and wave==2:message="The kings face each other while the army attacks the royal guard."
	message=("Aldren faces Veyr while the army attacks the palace guard." if wave==2 else "Attack ordered! The army is advancing across the capital.") if faction=="red" else "Attack ordered! The army is advancing on the camp."
	battle_status.emit(message)
	game.play_ui_sound("trumpet")
	return true

# Healers accompany the frontline when no nearby ally needs healing.
func assault_support(a:Actor,allies:Array[Actor],enemies:Array[Actor],delta:float)->void:
	var wounded:Actor=null
	var closest:=INF
	for b in allies:
		if b.hp>=b.max_hp:continue
		var distance:=a.global_position.distance_to(b.global_position)
		if distance<closest and distance<240.0:
			closest=distance;wounded=b
	if is_instance_valid(wounded):
		if closest<=a.reach:a.attack(wounded)
		else:walk(a,wounded.global_position.move_toward(a.global_position,maxf(12.0,a.reach*0.70)),delta)
		return
	var front:=Vector2.ZERO
	var count:=0
	for b in allies:
		if b==commander or b.get_meta("role","")=="monk":continue
		front+=b.global_position;count+=1
	if count==0:
		a.play_anim("idle");return
	front/=float(count)
	var away:=stage_position.direction_to(front)
	var support_goal:=front+away*65.0+away.orthogonal()*float(int(a.get_instance_id()%3)-1)*24.0
	if a.global_position.distance_to(support_goal)>25.0:walk(a,support_goal,delta)
	else:a.play_anim("idle")

func allies_including_commander()->Array[Actor]:
	var allies:=living(troops)
	if is_instance_valid(commander) and commander.alive:allies.append(commander)
	if is_instance_valid(royal_king) and royal_king.alive:allies.append(royal_king)
	return allies

# Losing the player leader no longer orders every survivor to follow
# his last position or abruptly ends the expedition during combat.
func tick_last_stand(delta:float)->void:
	if not commander_fallen:
		commander_fallen=true
		attack_order_active=true;awaiting_attack_order=false
		for a in living(troops):
			a.set_meta("mode","assault")
			a.set_meta("path",[]);a.set_meta("retry",0.0)
			if a.has_meta("focus"):a.remove_meta("focus")
	last_stand_elapsed+=delta
	var allies:=allies_including_commander()
	var enemies:=living(foes)
	# The Orc King may already be visible behind his ordinary guards.
	if faction=="orc" and goblin_phase=="battle" and living(troops).size()<=GOBLIN_SURVIVORS and not is_instance_valid(boss):spawn_camp_king()
	if faction=="orc" and is_instance_valid(boss) and boss.alive and not foes.has(boss):
		foes.append(boss);enemies.append(boss)
	if allies.is_empty() or enemies.is_empty() or last_stand_elapsed>=25.0 or not allies.any(func(a):return a.get_meta("role","")!="monk"):
		finish("Defeat");return
	for a in allies:
		if a.get_meta("role","")=="monk":assault_support(a,allies,enemies,delta)
		else:actor_ai(a,allies,enemies,delta)
	if not allies.is_empty():castle.global_position=allies[0].global_position
	for e in enemies:
		if e is DragonActor:e.tick_boss(self,delta)
		else:actor_ai(e,enemies,allies,delta)
	update_burns(delta)
	update_camera(delta)
	status_clock-=delta
	if status_clock<=0.0:
		status_clock=0.2
		battle_status.emit("Commander fallen · Surviving troops continue fighting · %d allies / %d foes"%[allies.size(),enemies.size()])
	queue_redraw()

func tick(delta:float)->void:
	if not running:return
	elapsed+=delta
	marker_left=maxf(0.0,marker_left-delta)
	for a in troops+foes+[commander,guide,royal_king]:
		if is_instance_valid(a):a.update_timers(delta)
	# A strike can start the two-second boss victory pause immediately.
	if not running:return
	var allies:=allies_including_commander()
	var enemies:=living(foes)
	if living(troops).is_empty():
		finish("Defeat");return
	if not is_instance_valid(commander) or not commander.alive:
		tick_last_stand(delta);return
	if (faction in ["goblin","elf","orc"] and goblin_phase=="return") or (faction=="red" and returning and not shore_return_states.is_empty()):
		tick_fixed_shore_return(delta);return
	var dir:=Vector2.ZERO if (faction=="red" and awaiting_attack_order) or (faction=="orc" and goblin_phase=="approach") else Input.get_vector("move_left","move_right","move_up","move_down")
	commander.blocking=Input.is_action_pressed("block")
	commander.drive(dir)
	if Input.is_action_just_pressed("attack") and not awaiting_attack_order and (faction not in ["goblin","elf","orc"] or goblin_phase in ["battle","duel"]):
		var target:Actor=null
		var closest:=commander.reach+15.0
		for e in enemies:
			var distance:=commander.global_position.distance_to(e.global_position)
			if distance<closest and can_hit(commander,e):closest=distance;target=e
		commander.attack(target)
	var pressed:=Input.is_physical_key_pressed(KEY_E)
	if pressed and not interact_held:interact()
	interact_held=pressed
	if faction in ["goblin","elf","orc"]:
		if faction=="goblin":
			if goblin_phase=="battle":tick_goblin_battle(delta)
			if goblin_phase in ["approach","duel"]:tick_goblin_king(delta)
		else:tick_other_expedition(delta)
		if not running:return
		enemies=living(foes)
		allies=allies_including_commander()
		if returning:message="Lead the five survivors and the flock to the landing shore."
	elif awaiting_interaction or returning:
		message=("" if faction=="red" else "Guide: ")+stage_title()+" — reach the gold marker and press E."
	if faction not in ["goblin","elf","orc"] and not returning and not awaiting_interaction and enemies.is_empty():
		attack_order_active=false;awaiting_attack_order=false
		awaiting_interaction=true
		refresh_marker(stage_title()+" · E")
		if wave==wave_total:treasure_marker.show()
	var guide_goal:=stage_position
	if not awaiting_interaction and not returning:
		guide_goal=stage_position.move_toward(commander.global_position,180)
	if is_instance_valid(guide) and guide.global_position.distance_to(commander.global_position)<420:
		if guide.global_position.distance_to(guide_goal)>18:walk(guide,guide_goal,delta)
		else:guide.play_anim("idle")
	if faction=="orc" and goblin_phase=="retreat_ready" and not rescued_followers.is_empty():
		tick_orc_escort(delta)
	elif not rescued_followers.is_empty():
		update_escort_trail()
		var used_escort:Dictionary={}
		for i in range(rescued_followers.size()):
			var n:=rescued_followers[i]
			if not is_instance_valid(n):continue
			var target:=escort_goal(i,used_escort)
			walk_rescued(n,target,delta)
	var active_enemies:Array[Actor]=[]
	var living_troops:=living(troops)
	if faction in ["goblin","elf","orc"]:
		if goblin_phase=="battle":active_enemies=enemies
	elif faction=="red" and attack_order_active:
		active_enemies=enemies
	elif not awaiting_attack_order:
		for e in enemies:
			if e.global_position.distance_to(commander.global_position)<560 or living_troops.any(func(t):return t.global_position.distance_to(e.global_position)<220):
				active_enemies.append(e)
	for i in range(troops.size()):
		var a:=troops[i]
		if not is_instance_valid(a) or not a.alive:continue
		if a.attack_left>0 or a.hurt_left>0 or a.knockback_left>0:continue
		if faction=="orc" and goblin_phase=="retreat_ready" and not rescued_followers.is_empty():continue
		if faction in ["goblin","elf","orc"] and goblin_phase in ["approach","duel"]:
			# The stand-back controller already moved and animated each man.
			continue
		if faction in ["goblin","elf","orc"] and goblin_phase in ["dialogue","victory_pause","clue"]:
			a.play_anim("idle");continue
		# The command applies to the entire roster, not just soldiers near
		# the commander. They path toward actual enemies at this camp.
		if attack_order_active and not enemies.is_empty():
			if faction=="red":red_assault(a,allies,enemies,delta)
			elif a.get_meta("role","")=="monk":assault_support(a,allies,enemies,delta)
			else:actor_ai(a,allies,enemies,delta)
			continue
		if awaiting_attack_order and (wave==1 or faction=="red"):
			a.play_anim("idle")
			continue
		var offset:=Vector2((float(i%5)-2.0)*40,70+floori(float(i)/5)*45)
		if faction in ["goblin","elf","orc"] and follow_offsets.has(a.get_instance_id()):
			offset=follow_offsets[a.get_instance_id()]
		var goal:=commander.global_position+offset
		if a.global_position.distance_to(commander.global_position)>290 or active_enemies.is_empty():
			if a.global_position.distance_to(goal)>25:walk(a,goal,delta,shared_speed if faction in ["goblin","elf","orc"] else -1.0)
			else:a.play_anim("idle")
		else:actor_ai(a,allies,active_enemies,delta)
	if is_instance_valid(royal_king) and royal_king.alive:
		tick_royal_king(active_enemies,allies,delta)
	castle.global_position=commander.global_position
	for a in active_enemies:
		if a==red_king and not red_king_surrendered:
			tick_red_duelist(a,royal_king,delta)
		elif a is DragonActor:a.tick_boss(self,delta)
		elif a==boss and tick_champion(a,allies,delta):continue
		else:actor_ai(a,enemies,allies,delta)
	if faction=="red" and red_capital_captured and is_instance_valid(red_king):
		var guest_goal:=commander.global_position+Vector2(88,64)
		if red_king.global_position.distance_to(guest_goal)>32.0:walk(red_king,guest_goal,delta)
		else:red_king.play_anim("idle")
	update_burns(delta)
	update_camera(delta)
	for fx in projectile_lines.duplicate():
		fx.left-=delta
		if fx.left<=0:projectile_lines.erase(fx)
	status_clock-=delta
	if status_clock<=0:
		status_clock=0.2
		if awaiting_attack_order:message="Army ready · Press Attack to advance on the capital." if faction=="red" else "Army ready · Press Attack to advance on the camp."
		if faction in ["goblin","orc"] and goblin_phase=="battle":
			if living(troops).size()<=GOBLIN_SURVIVORS:message="Tharn has emerged · Clear the remaining guards." if faction=="orc" else "Five survivors · Defeat the remaining guards."
			elif goblin_timeout_applied:message="The army is losing soldiers one by one."
			elif goblin_contact_started:message="Reinforcements · %ds until attrition begins"%ceili(maxf(0.0,GOBLIN_COMBAT_LIMIT-goblin_contact_elapsed))
			else:message="Army advancing · Enemy reinforcements emerging from the camp."
		var hp_text:=" · "+boss.unit_name+" "+str(boss.hp)+"/"+str(boss.max_hp) if is_instance_valid(boss) and boss.alive and not red_king_surrendered else (" · Veyr surrendered" if red_king_surrendered else "")
		if is_instance_valid(royal_king):hp_text+=" · King %d/%d HP"%[royal_king.hp,royal_king.max_hp]
		battle_status.emit("Objective %d/%d · Commander %d/%d HP · Troops %d/%d · Enemies %d%s\n%s"%[wave,wave_total,commander.hp,commander.max_hp,living(troops).size(),rows.size(),enemies.size(),hp_text,message])
	queue_redraw()

func stage_title()->String:
	if commander_fallen:return "Surviving army fights on"
	if returning:return "Return to the landing shore"
	match faction:
		"goblin":
			match goblin_phase:
				"waiting":return "Prepare the assault"
				"battle":return "Assault the goblin camp"
				"approach","dialogue":return "Face the Goblin King"
				"duel":return "Defeat the Goblin King"
				"victory_pause":return "Goblin King defeated"
				"clue":return "Investigate the redwood weapon"
				"retreat_ready":return "Retreat with the flock"
			return "Goblin Island"
		"elf":
			match goblin_phase:
				"waiting":return "Prepare forest expedition"
				"battle":return "Defeat forest wardens · %d/8"%(8-living(foes).size())
				"approach","dialogue":return "Negotiate with Sylva"
				"retreat_ready":return "Retreat with moonleaf"
			return "Elf Forest"
		"orc":
			match goblin_phase:
				"waiting":return "Prepare the rescue"
				"battle":return "Assault the orc camp"
				"approach","dialogue":return "Face the Orc King"
				"duel":return "Defeat Tharn"
				"victory_pause","clue":return "Rescue Princess Elara"
				"retreat_ready":return "Retreat with the princess"
			return "Orc Island"
		"dragon":return "Recover Ember's treasure" if shrine_ready else "Inspect ancient shrine"
		"red":return "Capture the capital" if wave==2 and red_king_surrendered else ["Secure the capital gate","Kings’ duel · Defeat the royal guard"][wave-1]
	return "Investigate"

func refresh_marker(title:String)->void:
	objective_marker.position=stage_position
	stage_label.text="◆ "+title
	stage_label.show()

func spawn_rescuables()->void:
	if faction=="goblin" and wave==2:
		var count:int=maxi(0,int(game.campaign.stolen_count))
		make_enclosure(stage_position+Vector2(30,62))
		for i in range(count):
			var sheep:Node2D=game.SHEEP.instantiate()
			combatants.add_child(sheep)
			sheep.global_position=spawn_point(stage_position+Vector2((i%4)*28,45+floori(float(i)/4)*28),{})
			sheep.process_mode=Node.PROCESS_MODE_DISABLED
			rescuables.append(sheep)
	elif faction=="orc" and wave==1:
		make_enclosure(stage_position+Vector2(30,62))
		var child:Node2D=game.make_npc("VillagerChild",Vector2.ZERO,45.0)
		child.reparent(combatants,false)
		child.global_position=spawn_point(stage_position+Vector2(30,65),{})
		rescuables.append(child)
		var tag:=Label.new()
		tag.text="HOSTAGE";tag.position=Vector2(-27,-72)
		tag.add_theme_color_override("font_color",Color("fff1c9"))
		tag.add_theme_color_override("font_outline_color",Color("27333a"))
		tag.add_theme_constant_override("outline_size",4);child.add_child(tag)
	elif faction=="elf" and wave==2:
		moonleaf=Node2D.new();moonleaf.name="MoonleafHerb"
		combatants.add_child(moonleaf)
		moonleaf.global_position=spawn_point(stage_position+Vector2(35,42),{})
		var plant:=Sprite2D.new()
		plant.texture=preload("res://assets/spritesheets/terrain/Decorations/Bushes/Bushe3.png")
		plant.hframes=8;plant.scale=Vector2.ONE*0.56
		plant.modulate=Color("a1f6d7");plant.position=Vector2(0,-15)
		moonleaf.add_child(plant)
		var tag:=Label.new()
		tag.text="Moonleaf";tag.position=Vector2(-35,-60)
		tag.add_theme_color_override("font_color",Color("d5fff2"))
		tag.add_theme_color_override("font_outline_color",Color("263d45"))
		tag.add_theme_constant_override("outline_size",5)
		moonleaf.add_child(tag)
		var ring:=Line2D.new();ring.width=2.5;ring.default_color=Color("a1f6d7");ring.closed=true
		for i in range(24):ring.add_point(Vector2.from_angle(TAU*float(i)/24)*23)
		moonleaf.add_child(ring)

func update_escort_trail()->void:
	var at:=commander.global_position
	if escort_trail.is_empty():
		escort_trail.append(at);return
	var previous:Vector2=escort_trail.back()
	var distance:=previous.distance_to(at)
	if distance<18:return
	escort_trail_heading=previous.direction_to(at)
	# Uniform breadcrumb spacing avoids sudden jumps when the player zigzags.
	while previous.distance_to(at)>=18.0:
		previous=previous.move_toward(at,18.0)
		escort_trail.append(previous)
		if escort_trail.size()>48:escort_trail.pop_front()

func escort_trail_slot(behind:float,lateral:float,used:Dictionary,compact_index:int=-1)->Vector2:
	var at:=commander.global_position
	var trail_at:=at
	var heading:=escort_trail_heading
	for j in range(escort_trail.size()-1,-1,-1):
		var older:=escort_trail[j]
		var dist:=older.distance_to(trail_at)
		if dist<0.01:continue
		heading=older.direction_to(trail_at)
		if dist>=behind:
			trail_at=trail_at.move_toward(older,behind)
			behind=0.0;break
		behind-=dist
		trail_at=older
	if behind>0:trail_at-=heading*behind
	var wish:=trail_at+heading.orthogonal()*lateral
	if compact_index>=0 and returning and at.distance_to(landing)<150.0:
		# Gather on a compact shore grid rather than waiting for long-tailing
		# animals at their former breadcrumb, especially with a large flock.
		wish=landing+Vector2((float(compact_index%7)-3.0)*30.0,(floori(float(compact_index)/7.0)+1.0)*30.0)
	var cell:=nearest(wish,used)
	if cell==NO_CELL:return at
	used[cell]=true
	# The reservation is a cell, but the moving goal is continuous.
	return wish if grid(wish)==cell and valid(wish) else point(cell)

func escort_goal(index:int,used:Dictionary)->Vector2:
	return escort_trail_slot(105.0+floori(float(index)/4.0)*33.0,(float(index%4)-1.5)*24.0,used,index)

func orc_escort_goal(index:int,used:Dictionary)->Vector2:
	# Index zero is Elara, always centered behind the commander.
	if index==0:return escort_trail_slot(85.0,0.0,used)
	var soldier:=index-1
	return escort_trail_slot(160.0+floori(float(soldier)/3.0)*46.0,(float(soldier%3)-1.0)*36.0,used)

func tick_orc_escort(delta:float,settle:bool=false)->void:
	update_escort_trail()
	var used:Dictionary={grid(commander.global_position):true}
	var group:Array[Node2D]=[]
	group.append_array(rescued_followers)
	group.append_array(living(troops))
	for i in range(group.size()):
		var n:=group[i]
		if not is_instance_valid(n):continue
		var goal:=orc_escort_goal(i,used)
		if settle and shore_return_states.has(n.get_instance_id()):
			goal=shore_return_states[n.get_instance_id()].goal
		if n.global_position.distance_to(goal)>10.0:walk_rescued(n,goal,delta)
		else:return_animation(n,Vector2.ZERO)

func walk_rescued(n:Node2D,goal:Vector2,delta:float)->void:
	var at:=n.global_position
	var distance:=at.distance_to(goal)
	var moving:bool=n.get_meta("escort_moving",false)
	if distance>16.0:moving=true
	elif distance<7.0:moving=false
	var speed_value:=shared_speed*clampf(1.05+(distance-55.0)/220.0,1.05,1.5)
	var budget:=speed_value*delta
	var path:PackedVector2Array=n.get_meta("escort_path",PackedVector2Array())
	var retry:=maxf(0.0,float(n.get_meta("escort_retry",0.0))-delta)
	if moving:
		if valid(goal) and distance<250.0 and clear_segment(at,goal):
			n.global_position=at.move_toward(goal,budget)
			path.clear()
			retry=0.0
		else:
			var cell:=nearest(goal)
			var old:Vector2i=n.get_meta("escort_goal",NO_CELL)
			if (path.is_empty() or old.distance_squared_to(cell)>3) and retry<=0.0:
				var start:=nearest(at)
				path.clear()
				if start!=NO_CELL and cell!=NO_CELL:
					for id in nav.get_id_path(start,cell):path.append(point(id))
				n.set_meta("escort_goal",cell)
				retry=0.28+float(n.get_instance_id()%5)*0.04
			while not path.is_empty() and budget>0.001:
				var dest:=path[0]
				var d:=n.global_position.distance_to(dest)
				var step:=n.global_position.move_toward(dest,budget)
				if not clear_segment(n.global_position,step):
					path.clear();retry=0.0;break
				n.global_position=step
				budget-=minf(budget,d)
				if d<=0.001 or n.global_position.distance_to(dest)<0.01:path.remove_at(0)
				else:break
	n.set_meta("escort_path",path);n.set_meta("escort_retry",retry);n.set_meta("escort_moving",moving)
	var sprite:AnimatedSprite2D=n.get_node_or_null("AnimatedSprite2D")
	if is_instance_valid(sprite):
		var moved:=n.global_position-at
		# Hysteresis prevents rapid left/right flips when moving vertically.
		if absf(moved.x)>maxf(1.0,absf(moved.y)*0.45):sprite.flip_h=moved.x<0
		var anim:="idle"
		if moved.length_squared()>0.01 or (moving and retry>0.0):
			anim="walk" if sprite.sprite_frames.has_animation("walk") else ("run" if sprite.sprite_frames.has_animation("run") else "move")
		if sprite.sprite_frames.has_animation(anim) and (sprite.animation!=anim or not sprite.is_playing()):sprite.play(anim)

func make_enclosure(at:Vector2)->void:
	enclosure=Node2D.new()
	combatants.add_child(enclosure);enclosure.position=at
	for offset in [Vector2(-64,-45),Vector2(0,-45),Vector2(64,-45),Vector2(-64,20),Vector2(64,20),Vector2(-64,70),Vector2(64,70)]:
		var post:=Polygon2D.new()
		post.color=Color("86502d")
		post.polygon=PackedVector2Array([Vector2(-5,0),Vector2(-5,-32),Vector2(0,-36),Vector2(6,-32),Vector2(6,0)])
		post.position=offset
		enclosure.add_child(post)
	for endpoints in [[Vector2(-64,-45),Vector2(64,-45)],[Vector2(-64,-45),Vector2(-64,70)],[Vector2(64,-45),Vector2(64,70)]]:
		var rail:=Line2D.new()
		rail.width=6;rail.default_color=Color("ac7544")
		rail.points=PackedVector2Array([endpoints[0]+Vector2(0,-17),endpoints[1]+Vector2(0,-17)])
		enclosure.add_child(rail)

func fixed_shore_path(n:Node2D,goal:Vector2)->PackedVector2Array:
	shore_return_route_requests+=1
	var at:=n.global_position
	if not valid(at):
		var cell:=nearest(at)
		if cell==NO_CELL:return PackedVector2Array()
		n.global_position=point(cell);at=n.global_position
	if clear_segment(at,goal):return PackedVector2Array([goal])
	var start:=nearest(at)
	var end:=grid(goal)
	var raw:=PackedVector2Array()
	for c in nav.get_id_path(start,end):raw.append(point(c))
	if raw.is_empty():return raw
	# Simplify connected cell steps to longer straight segments, once.
	var path:=PackedVector2Array()
	var cursor:=0
	var last:=at
	while cursor<raw.size():
		var chosen:=cursor
		for j in range(cursor+1,mini(cursor+9,raw.size())):
			if not clear_segment(last,raw[j]):break
			chosen=j
		path.append(raw[chosen]);last=raw[chosen];cursor=chosen+1
	return path

func prepare_fixed_shore_return()->void:
	shore_return_states.clear()
	shore_return_elapsed=0.0
	orc_shore_arrival_elapsed=0.0
	shore_return_leader_start=commander.global_position
	shore_return_route_requests=0;shore_return_recoveries=0
	var heading:=commander.global_position.direction_to(landing)
	if heading.is_zero_approx():heading=Vector2.RIGHT
	var used:Dictionary={}
	var group:Array[Node2D]=[commander]
	if faction=="orc":
		group.append_array(rescued_followers);group.append_array(living(troops))
	else:
		group.append_array(living(troops));group.append_array(rescued_followers)
	if faction=="red":
		if is_instance_valid(royal_king):group.append(royal_king)
		if is_instance_valid(red_king):group.append(red_king)
	var soldier_count:=living(troops).size()
	for i in range(group.size()):
		var n:=group[i]
		if not is_instance_valid(n):continue
		var wish:=landing
		if faction=="orc" and i==1:
			wish=landing-heading*85.0
		elif faction=="orc" and i>=2:
			var soldier:=i-2
			wish=landing-heading*(160.0+floori(float(soldier)/3.0)*46.0)+heading.orthogonal()*(float(soldier%3)-1.0)*36.0
		elif i>0:
			var row:=floori(float(i-1)/5.0)
			wish=landing-heading*(70.0+float(row)*37.0)+heading.orthogonal()*(float((i-1)%5)-2.0)*36.0
		var goal:=spawn_point(wish,used)
		var release:=0.0 if i==0 else (0.70+float(i-1)*0.11 if i<=soldier_count else 1.40+float(i-soldier_count-1)*0.08)
		shore_return_states[n.get_instance_id()]={"node":n,"goal":goal,"path":fixed_shore_path(n,goal),"release":release,"stall":0.0,"retried":false}

func return_animation(n:Node2D,moved:Vector2)->void:
	var sprite:AnimatedSprite2D=n.get_node_or_null("AnimatedSprite2D")
	if not is_instance_valid(sprite):return
	var anim:="idle"
	if moved.length_squared()>0.01:
		if absf(moved.x)>maxf(0.8,absf(moved.y)*0.45):sprite.flip_h=moved.x<0.0
		anim="run" if sprite.sprite_frames.has_animation("run") else ("walk" if sprite.sprite_frames.has_animation("walk") else "move")
	if sprite.sprite_frames.has_animation(anim) and (sprite.animation!=anim or not sprite.is_playing()):sprite.play(anim)

func move_fixed_shore_return(state:Dictionary,delta:float,speed_value:float)->void:
	var n:Node2D=state.node
	if not is_instance_valid(n):return
	var goal:Vector2=state.goal
	var at:=n.global_position
	if at.distance_to(goal)<=3.0:
		n.global_position=goal;return_animation(n,Vector2.ZERO);return
	var route:PackedVector2Array=state.path
	var budget:=speed_value*delta
	while not route.is_empty() and budget>0.001:
		var dest:=route[0]
		var distance:=n.global_position.distance_to(dest)
		var step:=n.global_position.move_toward(dest,budget)
		if not clear_segment(n.global_position,step):route.clear();break
		n.global_position=step;budget-=minf(budget,distance)
		if distance<0.001 or n.global_position.distance_to(dest)<0.01:route.remove_at(0)
		else:break
	var moved:=n.global_position-at
	if moved.length_squared()>0.01:state.stall=0.0
	elif n.global_position.distance_to(goal)>3.0:state.stall=float(state.stall)+delta
	if faction!="orc" and float(state.stall)>=0.5 and not state.retried:
		route=fixed_shore_path(n,goal);state.retried=true
	if float(state.stall)>=2.5 and valid(goal):
		# A genuinely blocked/detached member cannot stall the entire return.
		n.global_position=goal;route.clear();shore_return_recoveries+=1
	state.path=route
	return_animation(n,moved)

func fixed_shore_complete()->bool:
	if commander.global_position.distance_to(landing)>125.0:return false
	for state in shore_return_states.values():
		var n:Node2D=state.node
		if not is_instance_valid(n):continue
		if n==commander and not AUTO_GOBLIN_RETREAT_LEADER:continue
		if n.global_position.distance_to(Vector2(state.goal))>15.0:return false
	return true

func tick_fixed_shore_return(delta:float)->void:
	shore_return_elapsed+=delta
	if faction=="orc" and not rescued_followers.is_empty():
		for state in shore_return_states.values():
			if shore_return_elapsed<float(state.release):continue
			move_fixed_shore_return(state,delta,shared_speed)
		update_camera(delta)
		status_clock-=delta
		if status_clock<=0.0:
			status_clock=0.2
			battle_status.emit("Everyone is ready. Return home." if fixed_shore_complete() else "Commander → Princess Elara → surviving soldiers")
		var pressed:=Input.is_physical_key_pressed(KEY_E)
		if pressed and not interact_held:interact()
		interact_held=pressed
		queue_redraw()
		return
	# The leader starts immediately; every other actor travels to its own
	# final slot after a short stagger. No route follows a moving target.
	if not AUTO_GOBLIN_RETREAT_LEADER:
		commander.drive(Input.get_vector("move_left","move_right","move_up","move_down"))
	for state in shore_return_states.values():
		var n:Node2D=state.node
		if not is_instance_valid(n):continue
		if n==commander and not AUTO_GOBLIN_RETREAT_LEADER:continue
		if shore_return_elapsed<float(state.release):
			return_animation(n,Vector2.ZERO);continue
		if not AUTO_GOBLIN_RETREAT_LEADER and n!=commander and commander.global_position.distance_to(shore_return_leader_start)<50.0 and commander.global_position.distance_to(landing)>125.0:
			continue
		move_fixed_shore_return(state,delta,shared_speed)
	update_camera(delta)
	status_clock-=delta
	if status_clock<=0.0:
		status_clock=0.2
		message="Everyone is ready. Return home." if fixed_shore_complete() else "The commander leads the expedition to the shore."
		battle_status.emit(message)
	var pressed:=Input.is_physical_key_pressed(KEY_E)
	if pressed and not interact_held:interact()
	interact_held=pressed
	queue_redraw()

func can_advance_objective()->bool:
	if not running or commander_fallen or not is_instance_valid(commander) or not commander.alive or not (awaiting_interaction or returning):return false
	if faction in ["goblin","elf","orc"] and goblin_phase=="retreat_ready":return true
	if faction in ["goblin","elf","orc","red"] and returning and not shore_return_states.is_empty():return fixed_shore_complete()
	if commander.global_position.distance_to(stage_position)>125:return false
	if returning and living(troops).any(func(t):return t.global_position.distance_to(landing)>290):return false
	if faction=="red" and returning and (not red_capital_captured or not is_instance_valid(red_king) or red_king.global_position.distance_to(landing)>290 or royal_king.global_position.distance_to(landing)>290):return false
	if returning and faction in ["orc","goblin"] and rescued_followers.any(func(n):return is_instance_valid(n) and n.global_position.distance_to(landing)>290):return false
	return true

func interact()->void:
	if not running or commander_fallen or not is_instance_valid(commander) or not commander.alive or not (awaiting_interaction or returning):return
	if faction in ["goblin","elf","orc"] and goblin_phase=="retreat_ready":
		goblin_phase="return"
		returning=true
		stage_position=landing
		treasure_marker.hide()
		prepare_fixed_shore_return()
		refresh_marker("Return to shore · E")
		message="Retreat ordered. The commander leads the expedition to the shore."
		return
	if faction in ["goblin","elf","orc","red"] and returning and not shore_return_states.is_empty():
		if not fixed_shore_complete():
			message="Wait for everyone to arrive.";return
		finish("Victory");return
	if commander.global_position.distance_to(stage_position)>125:
		message="Move closer to the gold objective marker first.";return
	if returning:
		if faction=="red" and not can_advance_objective():
			message="Wait for both kings and the surviving army at the shore.";return
		if living(troops).any(func(t):return t.global_position.distance_to(landing)>290):
			message="Wait for your surviving soldiers to reach the shore.";return
		if faction in ["orc","goblin"] and rescued_followers.any(func(n):return is_instance_valid(n) and n.global_position.distance_to(landing)>290):
			message="Wait for the rescued flock to reach the shore." if faction=="goblin" else "Wait for the rescued villager to reach the shore."
			return
		finish("Victory");return
	if faction=="dragon" and not shrine_ready:
		shrine_ready=true
		spawn_wave()
		return
	if faction=="goblin" and wave==2:
		rescued_count=int(game.campaign.stolen_count)
	if faction=="elf":found_evidence.append(stage_title())
	if faction=="orc" and wave==1:rescued_count=1
	for n in rescuables:
		if is_instance_valid(n):
			rescued_followers.append(n)
			n.process_mode=Node.PROCESS_MODE_INHERIT
			n.set_process(false);n.set_physics_process(false) # Only the expedition escort moves rescued NPCs.
			if faction=="orc":
				for child in n.get_children():
					if child is Label:child.text="RESCUED"
	rescuables.clear()
	if is_instance_valid(enclosure):enclosure.queue_free();enclosure=null
	if is_instance_valid(treasure_marker):treasure_marker.hide()
	if wave<wave_total:
		if faction=="elf":
			running=false
			if wave==1:
				await game.campaign.island_dialogue([
					["Forest warden","Stop! Our forest is sacred. A royal dispatch ordered our sanctuary destroyed."],
					["Commander","We have come for moonleaf to help our princess. We will take nothing else."],
					["Island guide","The wardens have withdrawn. Their captain is beyond the sacred grove."]])
			elif wave==2:
				await game.campaign.island_dialogue([
					["Forest warden","The seal on that dispatch has a broken crown. Our watch captain can verify it."],
					["Commander","We found the same mark among the goblins. Show us to your captain."]])
			running=true
		elif faction=="orc":
			running=false
			await game.campaign.island_dialogue([
				["Soldier","Commander, the enclosure is open! Our villager is safe."],
				["Rescued villager","Thank you! Tharn's guards are blocking the road back to the shore."],
				["Commander","Stay behind our soldiers. We'll secure a way home."]])
			running=true
		wave+=1
		spawn_wave()
	else:
		if faction=="red":
			if not red_king_surrendered:return
			running=false
			red_capital_captured=true
			red_king.team="guide"
			island.set_united(true)
			# The civilian residents emerge after surrender, but the old
			# decorative garrison stays hidden on the combat map.
			for resident in island.civilians:
				if resident.get_meta("role","")!="king":resident.show()
			for worker in island.workers:worker.show()
			await game.campaign.island_dialogue([
				["King Veyr","Enough, Aldren. I yield. The capital is yours."],
				["King Aldren","Brother, this war has hurt both our peoples. Let it end here."],
				["King Veyr","I let the old rivalry divide our family. I accept your terms."],
				["King Aldren","Then our lands shall be reunited under the Blue Kingdom. Your people will be protected."],
				["Commander","The royal guard has surrendered. We will escort King Veyr and his family to our castle."]],false)
			if finished:return
			running=true
		if faction=="elf":
			running=false
			await game.campaign.island_dialogue([
				["Queen Sylva","Enough. You have shown restraint. Your kingdom did not issue that order; the crown mark is forged."],
				["Commander","Princess Elara needs moonleaf. May we take a small amount?"],
				["Queen Sylva","Take what you need with our blessing. Let the true culprit answer for these false orders."],
				["Soldier","Moonleaf collected, Commander. We can return to the princess."]])
			herb_collected=true
			if is_instance_valid(moonleaf):moonleaf.queue_free();moonleaf=null
			running=true
		elif faction=="orc":
			running=false
			await game.campaign.island_dialogue([
				["King Tharn","The mountain road is yours. The crimson crown promised ore and threatened our people."],
				["Rescued villager","I saw a transport harness with red banners. It was going to the southern volcano."],
				["Commander","We have our villager. Soldiers, escort him home."]])
			running=true
		returning=true
		awaiting_interaction=true
		stage_position=landing
		if faction=="red":prepare_fixed_shore_return()
		refresh_marker("Return to shore · E")
		message="Capital secured. Escort both kings and the army to the landing shore." if faction=="red" else ("Moonleaf collected. Return safely to the northern shore." if faction=="elf" else ("Escort the rescued villager and every survivor to the shore." if faction=="orc" else "Treasure recovered. Lead every surviving soldier back to the shore."))
# Each faction's commander has one distinct tactical behavior.
func tick_champion(a:Actor,allies:Array[Actor],delta:float)->bool:
	boss_cast_clock=maxf(0.0,boss_cast_clock-delta)
	boss_shield=maxf(0.0,boss_shield-delta)
	if faction=="elf" and boss_cast_clock<=0.0 and not allies.is_empty():
		var near:=allies[0]
		for t in allies:
			if a.global_position.distance_squared_to(t.global_position)<a.global_position.distance_squared_to(near.global_position):near=t
		if a.global_position.distance_to(near.global_position)<75:
			var away:Vector2=(a.global_position-near.global_position).normalized()
			var destination:=a.global_position+away*100.0
			a.set_meta("evade_goal",destination)
			a.set_meta("evade_left",0.65)
			boss_cast_clock=3.0
	var evade:=float(a.get_meta("evade_left",0.0))
	if evade>0 and a.attack_left<=0:
		a.set_meta("evade_left",maxf(0.0,evade-delta))
		walk(a,a.get_meta("evade_goal",a.global_position),delta)
		return true
	if faction=="orc" and boss_warning>0.0:
		boss_warning=maxf(0.0,boss_warning-delta)
		a.play_anim("idle")
		if boss_warning<=0.0:
			for t in allies:
				if t.global_position.distance_to(boss_warning_at)<=115:t.take_damage(16)
			burst(boss_warning_at,1.4)
			boss_cast_clock=6.0
			message="Tharn's strike landed. Advance while he recovers."
		return true
	if faction=="orc" and boss_cast_clock<=0 and a.attack_left<=0 and allies.any(func(t):return t.global_position.distance_to(a.global_position)<115):
		boss_warning=1.45
		boss_warning_at=a.global_position
		message="THARN · Clear the orange circle!"
		return true
	if faction=="red" and not boss_rallied and a.hp<=a.max_hp*0.5:
		boss_rallied=true;boss_shield=2.2
		message="Rovan braces his shield — attacks are reduced briefly."
	if boss_shield>0.0:return true
	return false

func tick_red_duelist(a:Actor,opponent:Actor,delta:float)->void:
	if not is_instance_valid(opponent) or not opponent.alive or a.attack_left>0 or a.hurt_left>0 or a.knockback_left>0:return
	if a.global_position.distance_to(opponent.global_position)<=a.reach:
		a.attack(opponent)
	else:walk(a,opponent.global_position.move_toward(a.global_position,a.reach*0.72),delta)

func tick_royal_king(enemies:Array[Actor],allies:Array[Actor],delta:float)->void:
	if faction=="red" and wave==2 and attack_order_active and is_instance_valid(red_king) and not red_king_surrendered:
		tick_red_duelist(royal_king,red_king,delta);return
	if royal_king.attack_left>0 or royal_king.hurt_left>0 or royal_king.knockback_left>0:return
	if faction=="red" and awaiting_attack_order:
		royal_king.play_anim("idle");return
	# Aldren stays near the commander and aids the army in close combat.
	var goal:=commander.global_position+Vector2(-72,52)
	var near_enemies:Array[Actor]=[]
	for enemy in enemies:
		if enemy.global_position.distance_to(royal_king.global_position)<=150.0:near_enemies.append(enemy)
	if not awaiting_attack_order and not returning and royal_king.global_position.distance_to(commander.global_position)<240.0 and not near_enemies.is_empty():
		actor_ai(royal_king,allies,near_enemies,delta)
	elif royal_king.global_position.distance_to(goal)>25.0:walk(royal_king,goal,delta)
	else:royal_king.play_anim("idle")

func actor_ai(a:Actor,allies:Array[Actor],enemies:Array[Actor],delta:float)->void:
	if a.attack_left>0 or a.hurt_left>0 or a.knockback_left>0:return
	var role:String=a.get_meta("role","")
	var healer:=role=="monk"
	var mode:String=a.get_meta("mode","assault")
	if mode=="move":
		var goal:Vector2=a.get_meta("goal",a.global_position)
		if a.global_position.distance_to(goal)>5:walk(a,goal,delta);return
		a.set_meta("mode","hold")
		mode="hold"
	var target:Actor=null
	var best:=INF
	if a.has_meta("focus") and not healer:
		var intended:Variant=a.get_meta("focus").get_ref()
		if is_instance_valid(intended) and intended.alive and can_hit(a,intended):target=intended
	if faction in ["goblin","elf","orc"] and a.team=="enemy" and goblin_phase=="battle":
		target=goblin_target(a,enemies)
	if not is_instance_valid(target):
		for b in allies if healer else enemies:
			if b==a or (healer and b.hp>=b.max_hp) or (not healer and not can_hit(a,b)):continue
			var distance:=a.global_position.distance_to(b.global_position)
			if distance<best:best=distance;target=b
	if target==null:
		if not healer and mode=="assault" and not enemies.is_empty():
			# Melee units screen archers while the dragon is airborne.
			var near:Actor=enemies[0]
			var goal:=near.global_position.move_toward(a.global_position,a.reach+16)
			if a.global_position.distance_to(goal)>8:walk(a,goal,delta)
		else:a.play_anim("idle")
		return
	var distance:=a.global_position.distance_to(target.global_position)
	if distance<=a.reach:
		a.velocity=Vector2.ZERO
		a.attack(target)
		return
	if mode=="hold":
		a.play_anim("idle")
		return
	var goal:=target.global_position.move_toward(a.global_position,maxf(20.0,a.reach*0.78))
	if not valid(goal) and valid(target.global_position):
		var cell:=nearest(goal)
		if cell==NO_CELL or point(cell).distance_to(target.global_position)>a.reach:goal=target.global_position
	walk(a,goal,delta)

func can_hit(a:Actor,b:Actor)->bool:
	if faction=="red" and wave==2 and is_instance_valid(red_king) and not red_king_surrendered:
		if a==red_king or b==red_king or a==royal_king or b==royal_king:
			return (a==royal_king and b==red_king) or (a==red_king and b==royal_king)
	return not b.get_meta("airborne",false) or a.ranged or a.get_meta("role","")=="siege"

func clear_segment(at:Vector2,goal:Vector2)->bool:
	var count:=maxi(1,ceili(at.distance_to(goal)/12.0))
	for i in range(1,count+1):
		if not valid(at.lerp(goal,float(i)/count)):return false
	return true

func walk(a:Actor,goal:Vector2,delta:float,speed_override:float=-1.0)->void:
	var speed_value:=speed_override if speed_override>0.0 else (a.speed if a.team=="ally" and faction in ["goblin","elf","orc"] else a.speed*1.15)
	var budget:=speed_value*delta*(1.35 if float(a.get_meta("spell_haste",0))>0 else 1.0)
	var at:=a.global_position
	var moved:=false
	# Clear short segments bypass A*. Reuse a cached route for obstacles.
	if valid(goal) and at.distance_to(goal)<220 and clear_segment(at,goal):
		a.global_position=at.move_toward(goal,budget)
		a.set_meta("path",[])
		a.set_meta("path_to",grid(goal))
	else:
		var to:=nearest(goal)
		var from:=nearest(at)
		if from==NO_CELL or to==NO_CELL:return
		var old:Vector2i=a.get_meta("path_to",NO_CELL)
		var path:Array=a.get_meta("path",[])
		var retry:=maxf(0.0,float(a.get_meta("retry",0.0))-delta)
		if (path.is_empty() or old.distance_squared_to(to)>2) and retry<=0.0:
			path=Array(nav.get_id_path(from,to))
			a.set_meta("path_to",to)
			retry=0.32+float(a.get_instance_id()%7)*0.045
		while not path.is_empty() and budget>0.001:
			var dest:=point(path[0])
			var distance:=a.global_position.distance_to(dest)
			var next:=a.global_position.move_toward(dest,budget)
			if not clear_segment(a.global_position,next):
				path.clear();break
			a.global_position=next
			budget-=minf(distance,budget)
			if distance<0.001 or a.global_position.distance_to(dest)<0.01:path.pop_front()
			else:break
		if path.is_empty() and budget>0 and valid(goal) and clear_segment(a.global_position,goal):
			a.global_position=a.global_position.move_toward(goal,budget)
		a.set_meta("path",path)
		a.set_meta("retry",retry)
	moved=a.global_position.distance_squared_to(at)>0.0001
	if moved:
		if absf(a.global_position.x-at.x)>0.4:a.sprite.flip_h=a.global_position.x<at.x
		a.play_anim("run")
	else:a.play_anim("idle")

func on_strike(a:Actor,victim:Node2D)->void:
	if faction=="red" and awaiting_attack_order and not commander_fallen:return
	if not running or not is_instance_valid(victim) or not victim is Actor or not victim.alive or not a.alive:return
	var b:=victim as Actor
	if faction in ["goblin","elf","orc"] and not commander_fallen:
		if goblin_phase=="battle":pass
		elif goblin_phase=="duel":
			if not ((a==commander and b==boss) or (a==boss and b==commander)):return
		else:return
	if a.global_position.distance_to(b.global_position)>a.reach+30:return
	if a.get_meta("role","")=="monk":
		var group:=allies_including_commander() if a.team=="ally" else foes
		for member in living(group):
			if member.global_position.distance_to(a.global_position)<=a.reach+25 and member.hp<member.max_hp:
				member.hp=mini(member.max_hp,member.hp+a.damage)
				heal_effect(member)
		return
	if a.team==b.team or not can_hit(a,b):return
	var was_alive:=b.alive
	var before_hp:=b.hp
	var amount:=maxi(1,roundi(a.current_strike_damage()*(0.4 if b==boss and boss_shield>0.0 else 1.0)))
	var goblin_troop_hit:=not commander_fallen and faction in ["goblin","orc"] and goblin_phase=="battle" and a.team=="enemy" and b.team=="ally" and b!=commander
	if goblin_troop_hit and not goblin_troop_can_fall(b):amount=mini(amount,maxi(0,b.hp-1))
	if a.team=="enemy" and b.team=="ally" and (faction=="elf" or (faction=="orc" and b.get_meta("story_survivor",false))):amount=mini(amount,maxi(0,b.hp-1))
	if amount<=0:return
	b.take_damage(amount,b.global_position-a.global_position)
	if b==red_king and b.hp<=1 and not red_king_surrendered:
		red_king_surrendered=true
		red_king.attack_left=0.0;red_king.attack_target=null;red_king.activity=false
		red_king.play_anim("idle");red_king.velocity=Vector2.ZERO
		foes.erase(red_king)
		message="King Veyr surrenders! Secure the capital and finish the battle."
	if goblin_troop_hit and b.hp<before_hp:
		b.set_meta("goblin_hit_count",int(b.get_meta("goblin_hit_count",0))+1)
		if not goblin_contact_started:
			goblin_contact_started=true
			goblin_contact_elapsed=0.0
	if a.ranged:
		projectile_lines.append({"from":a.sprite.global_position,"to":b.sprite.global_position,"left":0.13})
	else:burst(b.global_position,0.55)
	if a.team=="ally" and was_alive and not b.alive:
		var idx:int=a.get_meta("report_index",-1)
		if idx>=0:rows[idx].kills+=1

func heal_effect(a:Actor)->void:
	var fx:=Sprite2D.new()
	fx.texture=HEAL;fx.hframes=11;fx.position=Vector2(0,-32);fx.z_index=12
	a.add_child(fx)
	var tw:=fx.create_tween()
	tw.tween_method(func(v:float):if is_instance_valid(fx):fx.frame=mini(10,int(v)),0.0,10.99,1.0)
	tw.tween_callback(fx.queue_free)

func burst(at:Vector2,factor:float)->void:
	var fx:=IMPACT.new()
	fx.position=at-Vector2(0,20);fx.scale=Vector2.ONE*factor
	fx.z_index=8;add_child(fx)

func on_defeat(a:Actor)->void:
	if a==royal_king:
		message="King Aldren has fallen. Retry the expedition."
		finish("Defeat")
		return
	if a.get_meta("forest_guard",false):
		# Forest defenders yield and retreat rather than die.
		var origin:=commander.global_position if is_instance_valid(commander) and commander.alive else camera.position
		var away:=origin.direction_to(a.global_position)
		var destination:=point(nearest(a.global_position+away*125))
		var elapsed_retreat:=0.0
		while is_instance_valid(a) and elapsed_retreat<1.4:
			var dt:=get_process_delta_time();elapsed_retreat+=dt
			walk(a,destination,dt)
			await get_tree().process_frame
		if is_instance_valid(a):a.queue_free()
		return
	burst(a.global_position,1.25)
	if not commander_fallen and faction in ["goblin","orc"] and a==boss and goblin_phase=="duel":
		begin_goblin_victory_pause()
	if a.team=="ally":
		var idx:int=a.get_meta("report_index",-1)
		if idx>=0:rows[idx].lost=true;rows[idx].hp=0

func adjust_rpg_zoom(factor:float)->void:
	rpg_zoom=clampf(rpg_zoom*factor,0.35,1.65)
	if is_instance_valid(camera):camera.zoom=Vector2.ONE*rpg_zoom

func update_camera(delta:float)->void:
	if is_instance_valid(commander) and commander.alive:
		camera.position=camera.position.lerp(commander.global_position-Vector2(0,40),minf(1.0,delta*5.0))
		camera.zoom=Vector2.ONE*rpg_zoom
		return
	var actors:=living(troops)+living(foes)
	if actors.is_empty():return
	var bounds:=Rect2(actors[0].global_position,Vector2.ZERO)
	for a in actors:bounds=bounds.expand(a.global_position)
	var view_size:=get_viewport_rect().size
	var zoom:=clampf(minf(view_size.x/(bounds.size.x+300),view_size.y/(bounds.size.y+270)),0.25,0.82)
	camera.position=camera.position.lerp(bounds.get_center()-Vector2(0,65),minf(1.0,delta*4.0))
	camera.zoom=camera.zoom.lerp(Vector2.ONE*zoom,minf(1.0,delta*4.0))

# Adapter for the exact existing mouth-flame boss. No other attacks are added.
func notice(text:String)->void:message=text
func play_ui_sound(key:String)->void:game.play_ui_sound(key)
func play_world_sound(key:String,_p:Vector2,_db:float)->void:game.play_ui_sound(key)
func dragon_cone_hit(at:Vector2,direction:Vector2,length:float,angle:float,amount:int,_building_damage:int,_source:Actor)->void:
	for a in allies_including_commander():
		var diff:=a.global_position-at
		if diff.length()<=length and (diff.length()<12 or absf(direction.angle_to(diff))<=angle):a.take_damage(amount)
func make_dragon_burn(at:Vector2,radius:float,amount:int,_source:Actor)->void:
	burns.append({"at":at,"radius":radius,"damage":amount,"left":3.0,"tick":0.5})
func update_burns(delta:float)->void:
	for fire in burns.duplicate():
		fire.left-=delta;fire.tick-=delta
		if fire.tick<=0:
			fire.tick+=0.5
			for a in allies_including_commander():
				if a.global_position.distance_to(fire.at)<fire.radius:a.take_damage(fire.damage)
		if fire.left<=0:burns.erase(fire)
func dragon_area_hit(at:Vector2,radius:float,amount:int,_damage:int,_source:Actor,_push:float)->void:
	for a in allies_including_commander():
		if a.global_position.distance_to(at)<=radius:a.take_damage(amount)
func dragon_burst(at:Vector2,factor:float)->void:burst(at,factor)

func finish(outcome:String)->void:
	if finished:return
	running=false;finished=true
	for row in rows:
		var a:Actor=row.copy.get_ref()
		if is_instance_valid(a) and a.alive:row.hp=a.hp
		else:row.hp=0;row.lost=true
		row.erase("copy")
	battle_finished.emit(outcome,rows)

func _draw()->void:
	if is_instance_valid(objective_marker):
		objective_marker.queue_redraw()
	if boss_warning>0:
		draw_circle(boss_warning_at,115.0,Color(1.0,0.49,0.08,0.22))
		draw_arc(boss_warning_at,115.0,0.0,TAU,40,Color("ffbc56"),4.0)
	if boss_shield>0 and is_instance_valid(boss):
		draw_arc(boss.global_position,46.0,0.0,TAU,32,Color("d6dde3"),4.0)
	for fire in burns:
		draw_circle(fire.at,fire.radius,Color(1.0,0.35,0.06,0.20))
		draw_arc(fire.at,fire.radius,0.0,TAU,32,Color(1.0,0.65,0.15,0.75),3.0)
	for fx in projectile_lines:draw_line(fx.from,fx.to,Color("ffe6a2"),3.0)
	if marker_left>0 and last_marker!=Vector2.INF:
		draw_arc(last_marker,24.0,0.0,TAU,28,Color("fff1a4"),3.0)

func cast_spell(spell:String)->void:
	if commander_fallen or not is_instance_valid(commander) or not commander.alive:return
	for t in allies_including_commander():
		match spell:
			"Healing":t.hp=mini(t.max_hp,t.hp+35);heal_effect(t)
			"Protection":t.set_meta("spell_protection",20.0)
			"Haste":t.set_meta("spell_haste",20.0)
	if spell=="Flame":
		if (faction in ["goblin","elf","orc"] and goblin_phase!="battle") or (faction=="red" and awaiting_attack_order):return
		for e in living(foes):
			if e!=red_king and e.global_position.distance_to(commander.global_position)<250:
				e.take_damage(30);burst(e.global_position,0.6)

