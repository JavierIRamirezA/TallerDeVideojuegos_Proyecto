extends CharacterBody2D

@export var speed: float = 200.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var state_machine: CharacterStateMachine = $CharacterStateMachine

@onready var wall_ray_left: RayCast2D = $WallRayLeft
@onready var wall_ray_right: RayCast2D = $WallRayRight
@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var front_ray_cast: RayCast2D = $FrontRayCast # <-- Referencia al RayCast frontal

var direction: Vector2 = Vector2.ZERO
var gravity_mult: float = 1.0
var lock_movement: bool = false
var direction_locked: bool = false

var facing_direction: float:
	get:
		return -1.0 if sprite.flip_h else 1.0

func _ready():
	animation_tree.active = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("light_attack"):
		InputBuffer.buffer_action("light_attack")
	elif event.is_action_pressed("heavy_attack"):
		InputBuffer.buffer_action("heavy_attack")

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * gravity_mult * delta
		
	direction = Input.get_vector("left", "right", "up", "down")
	
	if not lock_movement:
		var input_axis = Input.get_axis("left", "right")
		if input_axis != 0 && state_machine.check_if_can_move():
			if is_on_floor():
				velocity.x = input_axis * speed
			else:
				velocity.x = move_toward(velocity.x, input_axis * speed, speed * 0.12)
		else:
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0, speed * 0.5)
			else:
				velocity.x = move_toward(velocity.x, 0, speed * 0.04)
	
	move_and_slide()
	update_animation_parameters()
	update_facing()

func update_animation_parameters():
	animation_tree.set("parameters/move/blend_position", direction.x)

func update_facing():
	if not direction_locked:
		if direction.x > 0:
			sprite.flip_h = false
		elif direction.x < 0:
			sprite.flip_h = true

	if attack_hitbox:
		attack_hitbox.scale.x = facing_direction
		
	# Sincronizar la dirección del RayCast frontal con hacia dónde mira el personaje
	if front_ray_cast:
		front_ray_cast.target_position.x = abs(front_ray_cast.target_position.x) * facing_direction

func is_touching_wall() -> float:
	if wall_ray_right and wall_ray_right.is_colliding():
		return 1.0
	elif wall_ray_left and wall_ray_left.is_colliding():
		return -1.0
	return 0.0
