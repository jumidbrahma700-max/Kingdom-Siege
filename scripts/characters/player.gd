extends CharacterBody2D

@export var speed: float = 200.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _physics_process(_delta):

	var direction = Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	velocity = direction * speed

	move_and_slide()

	if direction != Vector2.ZERO:
		sprite.play("run")

		if direction.x > 0:
			sprite.flip_h = false

		elif direction.x < 0:
			sprite.flip_h = true

	else:
		sprite.play("idle")
