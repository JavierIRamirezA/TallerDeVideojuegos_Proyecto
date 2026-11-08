extends State
 
class_name AirHeavyFinisher

@export var return_state: State
@export var return_animation_node: String = "fall"
@export var modifier: float

func on_enter():
		playback.travel("attack_finisher")
		character.velocity.y = 10
		character.gravity_mult = modifier
	
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_finisher"):
		character.gravity_mult = 1
		next_state = return_state
		playback.travel(return_animation_node)
