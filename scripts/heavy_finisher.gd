extends State

class_name HeavyFinisher

@export var return_state: State
@export var return_animation_node: String = "move"

@export var attack_data: AttackData

func on_enter():
	character.direction_locked = true
	playback.travel("attack_finisher")
	
	# Único añadido necesario para la Hitbox: asignarle los datos de este estado
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = attack_data
	
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_finisher"):
		next_state = return_state
		playback.travel(return_animation_node)

func on_exit():
	character.direction_locked = false
	set_cancel_window("all", false)
