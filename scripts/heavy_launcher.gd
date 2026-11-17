extends State

class_name HeavyLauncher


@export var return_state: State
@export var return_animation_node: String = "fall"
@export var x_launching_velocity: float
@export var y_launching_velocity: float
@export var modifier: float

@export var attack_data: AttackData

var vertical_input: float
var horizontal_input: float

func on_enter():
	character.direction_locked = true
	playback.travel("attack_launcher")
	character.lock_movement = true
	var dir = -1 if character.sprite.flip_h else 1
	character.velocity.x = x_launching_velocity * dir
	character.gravity_mult = modifier
	
	# Único añadido necesario para la Hitbox: asignarle los datos de este estado
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = attack_data

func _on_animation_tree_animation_finished(anim_name: StringName):
	if (anim_name == "attack_launcher"):
		character.gravity_mult = 1
		character.lock_movement = false
		next_state = return_state
		#playback.travel(return_animation_node)

func launch():
	character.velocity.y = y_launching_velocity

func on_exit():
	character.gravity_mult = 1
	character.lock_movement = false
	character.direction_locked = false
	set_cancel_window("all", false)
