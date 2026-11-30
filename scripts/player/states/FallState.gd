extends State

class_name FallState

@export var ground_state: State
@export var wall_slide_state: State
@export var double_jump_velocity: float = -300.0
@export var air_light_attack1: State
@export var air_heavy_finisher: State

var has_double_jumped: bool = false

func on_enter():
	character.gravity_mult = 1.0
	playback.travel("fall")
	
func state_process(delta):
	# Si toca el suelo de forma imprevista, liberamos siempre
	if character.is_on_floor():
		next_state = ground_state
		return

	var wall_dir = character.is_touching_wall()
	var input_dir = Input.get_axis("left", "right")
	
	if wall_dir != 0.0 and sign(input_dir) == sign(wall_dir) and character.velocity.y > 0:
		if wall_slide_state:
			next_state = wall_slide_state
			return

	if InputBuffer.has_action("light_attack") and air_light_attack1:
		next_state = air_light_attack1
	elif InputBuffer.has_action("heavy_attack") and air_heavy_finisher:
		next_state = air_heavy_finisher

func state_input(event: InputEvent):
	if event.is_action_pressed("jump") && !has_double_jumped:
		character.gravity_mult = 1
		double_jump()
		playback.travel("jump_double")
		
	if event.is_action_pressed("light_attack") and air_light_attack1 and not character.get("air_light_combo_used"):
		next_state = air_light_attack1
	elif event.is_action_pressed("heavy_attack") and air_heavy_finisher:
		next_state = air_heavy_finisher

func on_exit():
	if next_state == ground_state:
		has_double_jumped = false

func double_jump():
	character.velocity.y = double_jump_velocity
	has_double_jumped = true
	if character and character.has_method("play_sfx"):
		character.play_sfx("res://SFX/15_human_dash_1.wav", 1.68, -8.5)
