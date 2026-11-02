extends State

class_name HeavyFinisher

@export var return_state: State
@export var return_animation_node: String = "move"

func on_enter():
		playback.travel("attack_finisher")
	
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_finisher"):
		next_state = return_state
		playback.travel(return_animation_node)
