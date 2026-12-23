extends SceneTree
## Headless integration test. Teleports shorten travel and defeat calls shorten later wave checks.
var game: Node
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1

func run() -> void:
	game=load("res://scenes/world/chapter_one.tscn").instantiate()
	root.add_child(game)
	await frames(2)
	check(game.phase==0,"menu opens")
	var button: Button = game.menu.get_child(0).get_child(0).get_child(3)
	button.pressed.emit()
	await frames(3)
	check(game.phase==1 and game.hero.activity,"start tutorial")
	var sheep: Node2D=game.sheep_nodes[0]
	var original: Vector2=sheep.global_position
	var sprite: AnimatedSprite2D=sheep.get_node("AnimatedSprite2D")
	check(sprite.sprite_frames.get_frame_count("idle")==6 and sprite.sprite_frames.get_frame_count("move")==4 and sprite.sprite_frames.get_frame_count("graze")==12,"sheep has 6 idle / 4 move / 12 graze frames")
	Input.action_press("move_right")
	await frames(85)
	Input.action_release("move_right")
	await frames(2)
	check(game.hero.global_position.x>390,"player movement")
	check(game.phase==2 and game.dialogue.visible,"rescue dialogue triggers")
	for i in 3:game.advance_dialogue()
	await frames(2)
	check(game.phase==3 and game.live_enemies()==2,"two rescue enemies activate")
	var enemy=game.enemies[0]
	game.hero.global_position=enemy.global_position+Vector2(-40,0)
	var hp_before: int=enemy.hp
	enemy.activity=false
	var hit_start: Vector2=enemy.global_position
	game.hero.attack(enemy)
	check(game.hero.sprite.animation=="attack1","first sword animation starts")
	await frames(14)
	check(enemy.hp==hp_before-17,"first combo strike deals half damage")
	check(enemy.flash_material.get_shader_parameter("flash")==1.0,"hit flash shader turns enemy white")
	check(get_nodes_in_group("impact_particles").size()>0,"impact particle burst spawns on hit")
	await frames(8)
	check(enemy.global_position.x>hit_start.x+10.0,"enemy moves backward from the hit")
	check(enemy.flash_material.get_shader_parameter("flash")==0.0,"white flash clears automatically")
	await frames(6)
	check(game.hero.sprite.animation=="attack2","second sword animation follows automatically")
	await frames(12)
	check(enemy.hp==hp_before-34,"second combo strike applies its own damage")
	await frames(25)
	check(get_nodes_in_group("impact_particles").is_empty(),"impact particles clean themselves up")
	check(game.hero.combo_step==0,"combo returns to regular movement")
	enemy.activity=true
	for e in game.enemies:
		if is_instance_valid(e) and e.alive:e.take_damage(500)
	await frames(5)
	check(game.phase==4,"escort unlocks after defeating ambush")
	game.advance_dialogue()
	var princess_start: Vector2=game.princess.global_position
	game.hero.global_position=princess_start+Vector2(-30,0)
	await frames(30)
	check(game.princess.global_position.x>princess_start.x+15 and game.princess_sprite.animation=="walk","princess leads independently and walks")
	game.hero.global_position=Vector2(300,750)
	await frames(3)
	check(game.princess_sprite.animation=="idle","princess waits when hero falls behind")
	for i in range(30):
		game.hero.global_position=game.princess.global_position+Vector2(-25,0)
		await frames(30)
		if game.phase==5: break
	await frames(4)
	check(game.phase==5 and game.dialogue.visible,"king dialogue triggers")
	for i in 3:game.advance_dialogue()
	await frames(4)
	check(game.phase==6 and game.overview and game.active_troops()==2,"chief appointment opens strategy view with two guards")
	var g: int=game.gold
	var pop: int=game.population()
	var available: int=game.civilians
	game.train("warrior")
	check(game.gold==g-30 and game.recruit_queue.size()==1,"training costs resources")
	check(game.civilians==available-1 and game.population()==pop,"recruitment reserves civilian without increasing population")
	await frames(195)
	check(game.active_troops()==3 and game.recruit_queue.is_empty(),"trained guard joins roster")
	check(game.population()==pop,"training completion preserves population")
	check(not game.king.visible and not game.princess.visible,"royals enter castle")
	check(game.villagers[0].node.get_node("AnimatedSprite2D").sprite_frames.has_animation("walk"),"villager walk animation exists")
	game.shop_button.pressed.emit()
	check(game.shop_overlay.visible,"shop opens from bottom bar")
	game.shop_overlay.hide()
	var cap: int=game.storage
	game.wood=250;game.gold=250;game.stone=250
	game.placing="warehouse"
	game.place_defense(Vector2(2320,1130))
	check(game.storage==cap+150,"warehouse increases resource storage")
	game.open_building(game.buildings[0])
	check(game.building_panel.visible,"clicking barracks opens training panel")
	game.building_panel.hide()
	check(sheep.global_position.distance_to(original)>1.0,"sheep actually changes world position")
	check(sheep.global_position.distance_to(sheep.home)<=sheep.wander_radius+5.0,"sheep stays near pasture")
	var houses_before: int=game.houses
	game.placing="house"
	game.place_defense(Vector2(2070,1150))
	check(game.houses==houses_before+1,"house increases troop capacity")
	var view: bool=game.overview
	game.toggle_view()
	check(game.overview!=view,"camera view toggles")
	game.toggle_view()
	game.start_wave()
	await frames(5)
	check(game.phase==7 and game.wave==1 and game.live_enemies()==3,"wave 1 spawns 3 monsters")
	await frames(280)
	check(game.villagers[0].sheltered and not game.villagers[0].node.visible,"villagers shelter during invasion")
	var t=game.troops[0]
	var target=game.nearest_enemy(Vector2(1000,800),1000)
	t.global_position=target.global_position+Vector2(-30,0)
	var enemyhp: int=target.hp
	await frames(50)
	check(target.hp<enemyhp or not target.alive,"guard automatically fights nearby enemy")
	for wave_number in range(1,4):
		for e in game.enemies:
			if is_instance_valid(e) and e.alive:e.take_damage(2000)
		await frames(6)
		if wave_number<3:
			check(game.phase==6,"wave "+str(wave_number)+" cleared; preparation starts")
			if wave_number==1:
				game.select_troop(game.troops[0])
				game.selected.experience=20
				var rank_before: int=game.selected.rank
				game.reinforce_button.pressed.emit()
				check(game.selected.rank==rank_before+1 and game.selected.sprite.sprite_frames.has_animation("attack"),"experience upgrade changes rank and loads colored animation")
			game.start_wave()
			await frames(5)
			if game.wave==2:check(is_instance_valid(game.raider),"wave 2 sheep raid alert exists")
		else:check(game.phase==8,"three waves unlock chapter victory")
	print("SMOKE RESULT: ",failures," failures")
	quit(0 if failures==0 else 1)
