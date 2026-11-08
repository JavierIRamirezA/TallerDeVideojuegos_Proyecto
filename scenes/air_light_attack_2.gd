extends State

class_name AirLightAttack2

@export var return_state: State
@export var air_light_attack3: State
@export var air_heavy_finisher: State
@export var return_animation_node: String = "fall"
@export var modifier: float

var vertical_input: float
var horizontal_input: float

func on_enter():
		playback.travel("attack_light2")
		character.velocity.y = 10
		character.gravity_mult = modifier
	
	
func state_input(event: InputEvent):
	if(event.is_action_pressed("light_attack")):
		next_state = air_light_attack3
	if event.is_action_pressed("heavy_attack"):
		next_state = air_heavy_finisher
		#vertical_input = Input.get_axis("up", "down")
		#horizontal_input = Input.get_axis("left", "right")
		
		#if vertical_input > 0:
			#next_state = air_divekick
		#else:
			#next_state = air_heavy_finisher
			
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_light2"):
		character.gravity_mult = 1
		next_state = return_state
		playback.travel(return_animation_node)
