extends State

class_name AirDiveKick

@export var return_state: State
@export var return_animation_node: String = "move"
@export var advancing_velocity_x: float
@export var advancing_velocity_y: float

var dir: int
var is_advancing: bool = false

func on_enter():
	playback.travel("heavy_gapcloser")
	character.lock_movement = true
	dir = -1 if character.sprite.flip_h else 1
	
func physics_update(delta: float):
	if is_advancing:
		character.velocity.x = advancing_velocity_x * dir

func _on_animation_tree_animation_finished(anim_name: StringName):
	if (anim_name == "heavy_gapcloser"):
		character.lock_movement = false
		next_state = return_state
		playback.travel(return_animation_node)

func advance():
	is_advancing = true
	var dir = -1 if character.sprite.flip_h else 1
	character.velocity.x = advancing_velocity_x * dir
	character.velocity.y = advancing_velocity_y * dir
	
func brake():
	is_advancing = false
	character.velocity.x = 0
	character.velocity.y = 0
	
func on_exit():
	is_advancing = false
	character.lock_movement = false
	set_cancel_window("all", false)
	character.direction_locked = false
