extends State

class_name GroundState

@export var air_state: State
@export var light_attack1: State
@export var heavy_finisher: State
@export var heavy_launcher: State
@export var heavy_gapcloser: State
@export var jump_velocity: float = -450.0


var vertical_input: float
var horizontal_input: float

func on_enter():
	playback.travel("move")

func state_process(delta):
	if(!character.is_on_floor()):
		next_state = air_state

func state_input(event: InputEvent):
	if (event.is_action_pressed("jump")):
		jump()
	elif (event.is_action_pressed("light_attack")):
		attack()
	elif event.is_action_pressed("heavy_attack"):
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
	pass
	
func jump():
	character.velocity.y = jump_velocity
	next_state = air_state

func attack():
	next_state = light_attack1
	
