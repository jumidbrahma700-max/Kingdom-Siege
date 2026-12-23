extends SceneTree
func _initialize():
	call_deferred("run")
	create_timer(90).timeout.connect(func():quit(2))

func tick(boss, game, seconds:float):
	for i in range(ceili(seconds*60.0)):
		boss.update_timers(1.0/60.0)
		boss.tick_boss(game,1.0/60.0)

func run():
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false);g.set_process(false);g.tutorial_guide.set_process(false)
	g.menu.hide();g.dialogue.hide()
	g.phase=g.Phase.WAVE;g.overview=true;g.strategic_ready=true;g.tutorial_done=true
	for e in g.enemies: e.queue_free()
	g.enemies.clear()
	var p:Vector2=g.castle_approach()
	var boss=g.spawn_faction_enemy("dragon",p+Vector2(-150,0),false,true)
	assert(boss.max_hp==720 and boss.hp==720)
	assert(boss.get_meta("airborne")==true)
	for anim in ["idle","run","charge","attack","dive","ground","takeoff","hurt","defeat"]:
		assert(boss.sprite.sprite_frames.has_animation(anim))
		assert(boss.sprite.sprite_frames.get_frame_count(anim)>=2)
		for i in range(boss.sprite.sprite_frames.get_frame_count(anim)):
			var tex=boss.sprite.sprite_frames.get_frame_texture(anim,i)
			assert(tex.get_size()==Vector2(224,224))
	print("PASS aligned independent boss animation atlas")
	var dirs=[["down",Vector2.DOWN],["left",Vector2.LEFT],["right",Vector2.RIGHT],["up",Vector2.UP]]
	for row in range(dirs.size()):
		var d:String=dirs[row][0]
		var dir:Vector2=dirs[row][1]
		boss.face(boss.global_position+dir*200)
		boss.play_anim("run")
		assert(boss.sprite.animation==StringName("fly_"+d))
		assert(boss.sprite.sprite_frames.get_frame_count("fly_"+d)==6)
		assert(boss.sprite.sprite_frames.get_animation_speed("fly_"+d)==9.0)
		assert(boss.sprite.sprite_frames.get_frame_count("attack_"+d)==4)
		assert(boss.sprite.sprite_frames.get_animation_speed("attack_"+d)==7.0)
		assert(not boss.sprite.sprite_frames.get_animation_loop("attack_"+d))
		for col in range(6):
			var frame:AtlasTexture=boss.sprite.sprite_frames.get_frame_texture("fly_"+d,col)
			assert(frame.region==Rect2(col*224,row*224,224,224))
			assert(frame.atlas.resource_path.ends_with("ElementalDragons/Ember.png"))
		var ground:AtlasTexture=boss.sprite.sprite_frames.get_frame_texture("ground_"+d,0)
		assert(ground.atlas.resource_path.ends_with("ElementalDragons/Ember_Ground.png"))
		assert(boss.visual_forward==dir)
	boss.face(boss.global_position+Vector2.RIGHT*100)
	boss.play_anim("run")
	boss.sprite.set_frame_and_progress(3,0.4)
	boss.face(boss.global_position+Vector2.LEFT*100)
	boss.play_anim("run")
	assert(boss.sprite.frame==3 and absf(boss.sprite.frame_progress-0.4)<0.01)
	print("PASS all four directions, original 6/4 pose sequence and fixed-frame turn")

	var warrior=g.recruit_actor("warrior",p)
	var archer=g.recruit_actor("archer",p)
	warrior.global_position=boss.global_position+Vector2(30,0)
	archer.global_position=boss.global_position+Vector2(40,0)
	var old_hp:int=boss.hp
	assert(not g.can_target_enemy(warrior,boss) and g.can_target_enemy(archer,boss))
	g.on_strike(warrior,boss)
	assert(boss.hp==old_hp)
	g.on_strike(archer,boss)
	assert(boss.hp<old_hp)
	print("PASS air targeting and projectile damage")
	warrior.max_hp=500;warrior.hp=500
	archer.max_hp=500;archer.hp=500
	warrior.global_position=p
	archer.global_position=p+Vector2(0,185)
	var castle_before:int=g.castle_hp
	boss.begin_attack(g,p)
	assert(boss.mode=="fireball_warning")
	tick(boss,g,1.3)
	assert(warrior.hp==500 and g.castle_hp==castle_before)
	tick(boss,g,1.0)
	assert(warrior.hp==466 and archer.hp==500)
	assert(g.castle_hp<castle_before)
	assert(g.dragon_burns.size()==1)
	g.update_dragon_burns(0.9)
	assert(warrior.hp<466)
	print("PASS warning, fireball AoE, castle damage, burning ground")
	boss.global_position=p-Vector2(140,0)
	warrior.global_position=p
	archer.global_position=boss.global_position-Vector2(100,0)
	var a_hp:int=archer.hp
	var w_hp:int=warrior.hp
	boss.next_attack=1
	boss.begin_attack(g,p)
	tick(boss,g,1.1)
	assert(warrior.hp==w_hp)
	tick(boss,g,1.4)
	assert(warrior.hp<w_hp and archer.hp==a_hp)
	print("PASS fire breath cone hits only front")
	boss.next_attack=2
	boss.begin_attack(g,p)
	assert(boss.mode=="dive_warning","Expected safe landing near castle")
	tick(boss,g,2.4)
	assert(not boss.get_meta("airborne") and g.valid_ground(boss.global_position))
	assert(g.can_target_enemy(warrior,boss))
	warrior.global_position=boss.global_position+Vector2(15,0)
	old_hp=boss.hp
	g.on_strike(warrior,boss)
	assert(boss.hp<old_hp)
	tick(boss,g,5.2)
	assert(boss.get_meta("airborne"))
	print("PASS legal dive landing, melee vulnerability and takeoff")
	var building:Node2D=g.buildings[0]
	g.wood=100
	g.dragon_damage_structure(building,1000)
	assert(g.building_dragon_hp(building)==0 and building.get_meta("dragon_disabled"))
	g.repair_dragon_building(building)
	assert(g.building_dragon_hp(building)==85 and not building.get_meta("dragon_disabled") and g.wood==80)
	print("PASS scorched building repair")
	boss.hp=200
	tick(boss,g,0.05)
	assert(boss.enraged and boss.scaled_damage(34)>34 and boss.duration(1.0)<1.0)
	g.update_dragon_hud()
	assert(g.boss_panel.visible and g.boss_health.value==200)
	print("PASS rage phase and boss health UI")
	var rep:int=g.reputation
	boss.take_damage(1000)
	assert(not boss.alive and boss.mode=="defeat" and g.reputation==rep+25)
	g.update_dragon_burns(1.0)
	assert(g.dragon_burns.is_empty())
	await create_timer(1.85).timeout
	assert(not is_instance_valid(boss))
	print("PASS defeat, bonus, hazard cleanup and delayed removal")
	g.queue_free()
	await process_frame
	quit()
