extends State

class_name LandingState

@export var ground_state: State

#func on_enter():
	#playback.travel("land")
		
func _on_animation_tree_animation_finished(anim_name: StringName) -> void:
	next_state = ground_state
