extends State

class_name GroundState

@export var jump_velocity: float = -450.0
@export var air_state: State
@export var ground_attack_state: State

func state_process(delta):
	if(!character.is_on_floor()):
		next_state = air_state

func state_input(event: InputEvent):
	if (event.is_action_pressed("jump")):
		jump()
	if (event.is_action_pressed("light_attack") || event.is_action_pressed("heavy_attack")):
		attack()
	pass
	
func jump():
	character.velocity.y = jump_velocity
	next_state = air_state
	playback.travel("jump")

func attack():
	#playback.travel("attack_light1")
	next_state = ground_attack_state
