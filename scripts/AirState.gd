extends State

class_name AirState

@export var ground_state: State
@export var double_jump_velocity: float = -300.0

var has_double_jumped: bool = false

func state_process(delta):
	if(character.is_on_floor()):
		next_state = ground_state
		playback.travel("move")

func state_input(event: InputEvent):
	if (event.is_action_pressed("jump") && !has_double_jumped):
		double_jump()
		playback.travel("jump_double")
	pass
	
func on_exit():
	if (next_state == ground_state):
		has_double_jumped = false

func double_jump():
	character.velocity.y = double_jump_velocity
	has_double_jumped = true
