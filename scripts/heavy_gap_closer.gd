extends State

class_name HeavyGapCloser

@export var return_state: State
@export var return_animation_node: String = "move"

@export var advancing_velocity: float

var dir: int

func on_enter():
		playback.travel("heavy_gapcloser")
		character.lock_movement = true
		dir = -1 if character.sprite.flip_h else 1
	
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "heavy_gapcloser"):
		character.lock_movement = false
		next_state = return_state
		playback.travel(return_animation_node)

func advance():
	character.velocity.x = advancing_velocity * dir
