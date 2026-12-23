extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(90).timeout.connect(func():quit(2))

func run() -> void:
	var g=load("res://scenes/world/original_kingdom.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false);g.set_physics_process(false);g.tutorial_guide.set_process(false)
	g.menu.hide();g.dialogue.hide()
	g.phase=g.Phase.PREPARE;g.strategic_ready=true;g.overview=true;g.tutorial_done=true
	var cycle=g.day_cycle
	cycle.set_elapsed(0.0)
	assert(cycle.canvas.color==Color.WHITE and cycle.darkness==0.0)
	cycle.set_elapsed(135.0)
	assert(cycle.phase_name=="Dusk" and cycle.darkness>0.0 and cycle.darkness<1.0)
	cycle.set_elapsed(170.0)
	assert(cycle.phase_name=="Night" and cycle.darkness==1.0 and cycle.canvas.color.b>cycle.canvas.color.r)
	cycle.set_elapsed(225.0)
	assert(cycle.phase_name=="Dawn" and cycle.darkness>0.0 and cycle.darkness<1.0)
	cycle.set_elapsed(239.99)
	cycle.advance(0.1)
	assert(cycle.phase_name=="Day" and cycle.canvas.color==Color.WHITE)
	print("PASS smooth day, dusk, night, dawn and wrap")
	assert(g.SHOP.has("fire_stand") and g.BUILD_UNLOCK.fire_stand==1)
	g.filter_shop("Decorations")
	assert(g.shop_items.fire_stand.visible and not g.shop_items.house.visible)
	g.filter_shop("All")
	var site:=Vector2.INF
	var builder:Dictionary=g.free_builder()
	assert(not builder.is_empty())
	g.placing="fire_stand"
	for y in range(-2752,-1856,32):
		for x in range(1472,3392,32):
			var candidate:=Vector2(x,y)
			if g.can_place(candidate) and not g.route_between(builder.node.global_position,candidate+Vector2(0,65)).is_empty():
				site=candidate;break
		if site!=Vector2.INF: break
	assert(site!=Vector2.INF)
	var gold:int=g.gold
	var wood:int=g.wood
	var stone:int=g.stone
	g.gold=100;g.wood=100;g.stone=100
	g.place_defense(site)
	assert(g.fire_stands.size()==1 and g.build_jobs.size()==1)
	assert(g.gold==92 and g.wood==85 and g.stone==95)
	var stand=g.fire_stands[0]
	stand.update_fire(1.0,0.0)
	assert(not stand.flame.visible and not stand.light.enabled)
	var job:Dictionary=g.build_jobs[0]
	var worker:Dictionary={}
	for w in g.worker_nodes:
		if w.get("build_job",{})==job: worker=w;break
	assert(not worker.is_empty())
	g.tick_construction(job,worker,6.1)
	assert(stand.get_meta("built") and not stand.get_meta("under_construction"))
	stand.update_fire(1.0,1.0)
	assert(stand.light is PointLight2D and stand.light.enabled and stand.light.energy>0 and stand.flame.visible)
	assert(stand.flame.texture.get_width()==256 and stand.flame.hframes==8)
	var frame:int=stand.flame.frame
	stand.update_fire(1.0,1.11)
	assert(frame!=stand.flame.frame)
	stand.update_fire(0.0,2.0)
	assert(not stand.light.enabled and stand.flame.visible)
	stand.set_meta("dragon_disabled",true)
	stand.update_fire(1.0,2.0)
	assert(not stand.light.enabled and not stand.flame.visible)
	stand.set_meta("dragon_disabled",false)
	assert(g.building_safe_to_change(stand))
	print("PASS shop purchase, immediate construction, completed flame animation, PointLight2D, damage and relocation eligibility")
	var guards:Array=g.island_garrisons.dragon
	assert(guards.size()==1)
	var patrol:Dictionary=guards[0]
	var dragon=patrol.actor
	assert(dragon.unit_name=="Volcanic Dragon" and dragon.shadow is Sprite2D and not dragon.shadow.z_as_relative)
	var terrain:TileMapLayer=g.actual_islands.dragon.get_node("Terrain")
	var previous:=Vector2.INF
	var directions:Dictionary={}
	var max_height:=0.0
	var max_distance:=0.0
	for i in range(640):
		patrol.clock=float(i)*0.05
		g.update_volcanic_patrol(dragon,patrol)
		assert(terrain.get_cell_source_id(terrain.local_to_map(dragon.position))>=0)
		max_height=maxf(max_height,dragon.altitude)
		max_distance=maxf(max_distance,dragon.position.distance_to(patrol.home))
		if dragon.altitude>100:
			directions[dragon.facing_direction]=true
			assert(dragon.sprite.position.y<dragon.base_sprite_y-100)
			assert(dragon.shadow.global_position.is_equal_approx(dragon.global_position))
		if previous!=Vector2.INF:
			assert(dragon.position.distance_to(previous)<25)
		previous=dragon.position
	assert(max_height>160 and max_distance>350 and directions.size()==4)
	assert(dragon.altitude==0 and not dragon.get_meta("airborne"))
	g.open_enemy_scout("dragon")
	assert(g.scout_view.world_2d==g.get_viewport().world_2d)
	assert(g.scout_land==g.actual_islands.dragon)
	assert(not FileAccess.file_exists("res://scenes/enemies/dragon.tscn"))
	print("PASS single volcanic dragon, four directions, large land-bound orbit, descent and separate ground shadow; height ",max_height," range ",max_distance)
	g.scout_overlay.hide()
	g.gold=gold;g.wood=wood;g.stone=stone
	quit()
