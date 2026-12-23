extends CharacterBody2D
## A tiny idle / graze / wander state machine. Home limits keep sheep in their pasture.
@export var wander_radius: float = 86.0
@export var walk_speed: float = 22.0
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var home: Vector2
var destination: Vector2
var state: String = "idle"
var remaining: float = 0.0
var rng := RandomNumberGenerator.new()
# Bound by the owning terrain controller for both initial and newly born sheep.
var terrain_step: Callable
var route_finder: Callable
var navigation_version: Callable
var herd_needs_route:=false
var herd_route_revision:=-1
var herd_active:=false
var herd_goal:=Vector2.INF
var herd_path:=PackedVector2Array()
var herd_retry:=0.0
var herd_arrived:=false

func set_herd_goal(goal: Vector2) -> void:
	if not herd_active or herd_goal.distance_to(goal)>16:
		herd_goal=goal
		herd_path=PackedVector2Array()
		herd_retry=0.0
		herd_arrived=false
		herd_needs_route=true
	herd_active=true

func release_herd(at: Vector2) -> void:
	herd_active=false
	herd_arrived=false
	herd_needs_route=false
	home=at
	rest()

func follow_herd(delta: float) -> void:
	if herd_arrived:
		sprite.play("graze")
		return
	herd_retry-=delta
	# Reaching a fixed herd destination doesn't request a second path.
	if global_position.distance_to(herd_goal)<3:
		herd_arrived=true
		sprite.play("graze")
		return
	var revision:int=navigation_version.call() if navigation_version.is_valid() else 0
	if herd_path.is_empty() and revision!=herd_route_revision: herd_needs_route=true
	if herd_path.is_empty() and herd_needs_route and herd_retry<=0:
		herd_path=route_finder.call(global_position,herd_goal) if route_finder.is_valid() else PackedVector2Array([herd_goal])
		herd_route_revision=revision
		herd_needs_route=false
		herd_retry=1.0
	while not herd_path.is_empty() and global_position.distance_to(herd_path[0])<3:
		herd_path.remove_at(0)
	if herd_path.is_empty():
		if global_position.distance_to(herd_goal)<48: herd_arrived=true
		sprite.play("graze" if herd_arrived else "idle")
		return
	var v:=herd_path[0]-global_position
	var before:=global_position
	var step:=v.normalized()*minf(v.length(),44.0*delta)
	if can_walk(before,before+step):
		global_position+=step
		sprite.flip_h=v.x<0
		sprite.play("move")
	else:
		herd_path=PackedVector2Array()
		herd_needs_route=true
		herd_retry=0.5
		sprite.play("idle")

func can_walk(from: Vector2, to: Vector2) -> bool:
	if not terrain_step.is_valid():
		return true
	# Inspect the entire segment so random destinations cannot skip a cliff.
	var segments := maxi(1, ceili(from.distance_to(to) / 4.0))
	var previous := from
	for i in range(1, segments + 1):
		var point := from.lerp(to, float(i) / segments)
		if not terrain_step.call(previous, point):
			return false
		previous = point
	return true

func _ready() -> void:
	home = global_position
	rng.randomize()
	remaining = rng.randf_range(0.3, 1.6)
	sprite.play("idle")

func _physics_process(delta: float) -> void:
	if herd_active:
		follow_herd(delta)
		return
	remaining -= delta
	if state == "move":
		var offset := destination - global_position
		if offset.length() < 5.0 or remaining <= 0.0:
			rest()
		else:
			velocity = offset.normalized() * walk_speed
			if absf(velocity.x) > 1.0:
				sprite.flip_h = velocity.x < 0.0
			var before := global_position
			if not can_walk(before, before + velocity * delta):
				rest()
				return
			move_and_slide()
			# Collision sliding can change the actual direction of travel.
			if not can_walk(before, global_position):
				global_position = before
				rest()
			elif get_slide_collision_count() > 0:
				rest()
	else:
		velocity = Vector2.ZERO
		if remaining <= 0.0:
			for attempt in range(6):
				var direction:=Vector2.from_angle(rng.randf_range(0.0,TAU))
				if global_position.distance_to(home)>wander_radius*0.65:
					direction=(home-global_position).normalized().rotated(rng.randf_range(-1.2,1.2))
				var candidate:=global_position+direction*rng.randf_range(18.0,45.0)
				if candidate.distance_to(home)>wander_radius and candidate.distance_to(home)>=global_position.distance_to(home): continue
				if not can_walk(global_position, candidate):
					continue
				destination = candidate
				state = "move"
				remaining = 5.0
				sprite.play("move")
				return
			rest()

func rest() -> void:
	state = "graze" if rng.randf() < 0.7 else "idle"
	remaining = rng.randf_range(1.2, 3.0)
	velocity = Vector2.ZERO
	sprite.play(state)
