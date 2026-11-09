class_name EnemyBase
extends CharacterBody2D

enum State { IDLE, CHASE, ATTACK, HIT, DEAD, SPECIAL }
var current_state = State.IDLE

@export var speed: float = 100.0
@export var max_health: int = 100
var current_health: int

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var player_ref: Node2D = null

@onready var anim = $AnimatedSprite2D

func _ready():
	current_health = max_health

func _physics_process(delta):
	if current_state == State.DEAD or current_state == State.HIT:
		return
		
	if not is_on_floor():
		velocity.y += gravity * delta

	# Llama a la máquina de estados que los enemigos hijos sobreescribirán
	process_state_machine(delta)
	move_and_slide()

# Función virtual para ser sobreescrita por los hijos
func process_state_machine(_delta):
	pass

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, _gravity_mult: float = 1.0) -> void:
	if current_state == State.DEAD:
		return
	
	current_health -= int(amount)
	if knockback != Vector2.ZERO:
		velocity = knockback
		
	if current_health <= 0:
		current_state = State.DEAD
		anim.play("death")
	else:
		current_state = State.HIT
		anim.play("hit")

func _on_player_detector_body_entered(body):
	if body.is_in_group("player"):
		player_ref = body
		current_state = State.CHASE
