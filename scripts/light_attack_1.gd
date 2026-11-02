extends State

class_name LightAttack1

@export var return_state: State
@export var light_attack2: State
@export var heavy_launcher: State
@export var heavy_gapcloser: State
@export var heavy_finisher: State
@export var return_animation_node: String = "move"

var vertical_input: float
var horizontal_input: float

func on_enter():
		playback.travel("attack_light1")
	
	
func state_input(event: InputEvent):
	if(event.is_action_pressed("light_attack")):
		next_state = light_attack2
	if event.is_action_pressed("heavy_attack"):
		vertical_input = Input.get_axis("up", "down")
		horizontal_input = Input.get_axis("left", "right")
	
		if vertical_input < 0:
			#state_machine.change_state(up_heavy_launcher)
			next_state = heavy_launcher
		elif horizontal_input != 0 and horizontal_input == character.facing_direction:
			#state_machine.change_state(forward_heavy_gap_closer)
			next_state = heavy_gapcloser
		else:
			#state_machine.change_state(heavy_finisher)
			next_state = heavy_finisher

func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_light1"):
		next_state = return_state
		playback.travel(return_animation_node)
