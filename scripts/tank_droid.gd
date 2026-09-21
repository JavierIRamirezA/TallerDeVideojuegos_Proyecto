extends CharacterBody2D

const SPEED = 60

var direction = -1
var health = 3

@onready var ray_cast_left: RayCast2D = $RayCastLeft
@onready var ray_cast_right: RayCast2D = $RayCastRight
@onready var ray_cast_down: RayCast2D = $RayCastDown
@onready var ray_cast_down2: RayCast2D = $RayCastDown2
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D


# Called every frame. 'delta' is the elapsed time since the previous frame.

func take_damage(amount):
	health -= amount
	print("enemigo golpeado")

	if health <= 0:
		die()

func die():
	queue_free()
	
func _process(delta: float) -> void:
	if ray_cast_right.is_colliding():
		direction = -1
		animated_sprite_2d.flip_h = false
	if ray_cast_left.is_colliding():
		direction = 1
		animated_sprite_2d.flip_h = true
	if not ray_cast_down.is_colliding():
		direction *= -1
		animated_sprite_2d.flip_h = true
	
	position.x += direction * SPEED * delta
	
