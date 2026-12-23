extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(150).timeout.connect(func():quit(2))

func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false);g.set_process(false);g.tutorial_guide.set_process(false)
	g.menu.hide();g.dialogue.hide()
	g.phase=g.Phase.PREPARE;g.overview=true;g.strategic_ready=true
	for e in g.enemies: e.queue_free()
	g.enemies.clear()
	g.king.position=g.CASTLE_POS+Vector2(4,85)
	g.princess.position=g.escort_meeting
	g.hero.position=g.meeting_hero_goal
	for royal in [g.king,g.princess,g.hero]:
		var finished:=false
		for i in range(1800):
			if g.royal_enter(royal,1.0/60,royal==g.hero):
				finished=true;break
			assert(royal.visible)
		assert(finished,"Royal did not reach gate: "+str(royal.name)+str(royal.position))
		assert(not royal.visible and royal.position.distance_to(g.castle_door())<0.1)
	print("PASS all royals walk to the real gate before hiding")
	var w:Dictionary=g.worker_nodes[0]
	w.node.position=g.CASTLE_POS+Vector2(0,130)
	w.carry_kind="wood";w.carry=20
	g.wood=50
	var deposited:=false
	var inside_frames:=0
	for i in range(1800):
		g.deliver_worker(w,1.0/60)
		if w.get("delivery_state","")=="inside":
			inside_frames+=1
			assert(not w.node.visible and g.wood==70)
			deposited=true
		if deposited and not w.has("delivery_state"): break
	assert(deposited and inside_frames>=59 and inside_frames<=61)
	assert(w.carry==0 and w.node.visible and w.node.position.distance_to(g.castle_approach())<0.1)
	print("PASS delivery: exact gate, deposit once, ",inside_frames," hidden ticks, same doorway exit")
	var closest:Dictionary={}
	var d:=INF
	for item in g.resources:
		var dist:float=w.node.position.distance_to(item.position)
		if item.kind=="wood" and item.ready and dist<d:
			d=dist;closest=item
	assert(not closest.is_empty())
	w.resource=closest
	closest.reserved=true
	var work_at:Vector2=g.worker_work_point(w,closest.position,g.resource_nav_rect(closest),closest.position+Vector2(0,24),closest.node.get_instance_id())
	assert(work_at!=Vector2.INF and g.valid_ground(work_at))
	assert(work_at.distance_to(closest.position)<100)
	for i in range(1800):
		if g.worker_walk(w,work_at,1.0/60,"Pawn_Run Axe","Pawn_Interact Axe"): break
	var sprite:AnimatedSprite2D=w.node.get_node("AnimatedSprite2D")
	assert(sprite.animation=="Pawn_Interact Axe")
	sprite.set_frame_and_progress(2,0.0)
	g.worker_tree_strike(w)
	var tree:Sprite2D=closest.node.get_node("AnimatedTreeSprite")
	assert(tree.material.get_shader_parameter("flash")>0.9)
	await create_timer(0.2).timeout
	assert(tree.material.get_shader_parameter("flash")<0.1)
	print("PASS tree flash on axe frame 2 and return to original color")
	g.release_work_point(w)
	w.resource={};closest.reserved=false
	var t=g.recruit_actor("warrior",g.TRAIN_CAMP+Vector2(0,100))
	var goal:Vector2=g.approach_spawn(g.CASTLE_POS+Vector2(-35,180),g.castle_approach())
	assert(g.assign_troop(t,goal))
	var searches:int=g.nav_astar_searches
	for i in range(2500):
		g.troop_ai(t)
		if t.get_meta("assignment")=="patrol": break
	assert(t.get_meta("assignment")=="patrol" and g.nav_astar_searches==searches)
	print("PASS deployment to exact patrol point reuses assigned path")
	var tower:Node2D=g.tower_nodes[0]
	assert(g.tower_capacity(tower)==1)
	tower.set_meta("level",3)
	assert(g.tower_capacity(tower)==3)
	var dragon=g.spawn_faction_enemy("dragon",goal,false,false)
	assert(not g.can_target_enemy(t,dragon))
	var archer=g.recruit_actor("archer",g.TRAIN_CAMP+Vector2(50,100))
	assert(g.can_target_enemy(archer,dragon))
	var hp:int=dragon.hp
	g.on_strike(t,dragon)
	assert(dragon.hp==hp)
	dragon.queue_free();g.enemies.erase(dragon)
	print("PASS upgraded tower capacity and air-target restrictions")
	for faction in ["goblin","orc","elf","dragon"]:
		g.open_enemy_scout(faction)
		assert(is_instance_valid(g.scout_land))
		var total:=0
		for child in g.scout_land.get_children():
			if child is CharacterBody2D: total+=1
		assert(total== (1 if faction=="dragon" else 8))
	g.scout_overlay.hide()
	print("PASS four separate live island scouts with their own defenders")
	g.letter_pending=true;g.letter_index=0;g.wood=200
	var amount:int=g.active_troops()
	g.open_letters()
	g.accept_letter()
	assert(g.wood==160 and g.active_troops()==amount+1 and g.letter_index==1)
	print("PASS letter trade credits a new troop exactly once")
	g.tutorial_step=6;g.tutorial_done=false
	g.start_practice_invasion()
	assert(g.practice_active and g.live_enemies()==5 and g.wave==0)
	await create_timer(10.5).timeout
	assert(g.phase==g.Phase.WAVE)
	for e in g.enemies:
		if is_instance_valid(e): e.alive=false;e.queue_free()
	g.enemies.clear()
	g.update_kingdom(0.016)
	assert(g.tutorial_done and not g.practice_active and g.countdown==g.first_wave_delay)
	print("PASS five-goblin tutorial and full preparation timer")
	var base:Dictionary=g.create_enemy_base("goblin",Vector2(-1800,-2420))
	if base.is_empty():
		for off in [Vector2(-1500,100),Vector2(-1000,300),Vector2(1100,300),Vector2(700,-950)]:
			base=g.create_enemy_base("goblin",g.CASTLE_POS+off)
			if not base.is_empty():break
	assert(not base.is_empty())
	var old_level:int=base.level
	base.clock=0.0
	g.update_enemy_bases(0.1)
	assert(base.level>old_level)
	g.open_enemy_base(base);assert(g.building_panel.visible)
	var xp:int=t.experience
	g.destroy_enemy_base(base,t)
	assert(base.captured and t.experience==xp+25)
	assert(g.create_enemy_base("dragon",goal).is_empty())
	print("PASS outpost growth, selection, capture XP and no dragon bases")
	quit()
