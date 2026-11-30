extends State

class_name AirState

@export var ground_state: State
@export var double_jump_velocity: float = -300.0
@export var air_light_attack1: State
@export var air_heavy_finisher: State


var has_double_jumped: bool = false

func on_enter():
	playback.travel("jump")
	
func state_process(delta):
	if(character.is_on_floor()):
		next_state = ground_state
		playback.travel("move")

func state_input(event: InputEvent):
	if (event.is_action_pressed("jump") && !has_double_jumped):
		double_jump()
		playback.travel("jump_double")
	if(event.is_action_pressed("light_attack")) and air_light_attack1 and not character.get("air_light_combo_used"):
		next_state = air_light_attack1
	if event.is_action_pressed("heavy_attack"):
		next_state = air_heavy_finisher
	pass
	
func on_exit():
	if (next_state == ground_state):
		has_double_jumped = false

func double_jump():
	character.velocity.y = double_jump_velocity
	has_double_jumped = true
	if character and character.has_method("play_sfx"):
		character.play_sfx("res://SFX/15_human_dash_1.wav", 1.68, -8.5)
	
