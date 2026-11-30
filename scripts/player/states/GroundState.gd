extends State

class_name GroundState

@export var jump_state: State # <-- Cambiamos air_state por jump_state para ir directo al salto
@export var ground_dash: State
@export var light_attack1: State
@export var heavy_finisher: State
@export var heavy_launcher: State
@export var heavy_gapcloser: State
var vertical_input: float
var horizontal_input: float

func on_enter():
	character.gravity_mult = 1
	character.air_light_combo_used = false
	character.lock_movement = false
	character.direction_locked = false
	playback.travel("move")

func state_process(delta):
	# Si por alguna razón el personaje cae de un borde sin saltar, pasa a la caída (AirFall)
	if (!character.is_on_floor()):
		# Aquí puedes apuntar directamente a tu estado de caída si lo deseas
		pass

	if InputBuffer.has_action("light_attack") and light_attack1:
		next_state = light_attack1
	elif InputBuffer.has_action("heavy_attack"):
		vertical_input = Input.get_axis("up", "down")
		horizontal_input = Input.get_axis("left", "right")
		if vertical_input < 0:
			next_state = heavy_launcher
		elif horizontal_input != 0 and horizontal_input == character.facing_direction:
			next_state = heavy_gapcloser
		else:
			next_state = heavy_finisher

func state_input(event: InputEvent):
	if (event.is_action_pressed("jump")):
		# Transición directa al JumpState (que se encarga de la velocidad y animación de salto)
		next_state = jump_state
	elif (event.is_action_pressed("dash")):
		next_state = ground_dash
	elif (event.is_action_pressed("light_attack")):
		next_state = light_attack1
	elif event.is_action_pressed("heavy_attack"):
		vertical_input = Input.get_axis("up", "down")
		horizontal_input = Input.get_axis("left", "right")
	
		if vertical_input < 0:
			next_state = heavy_launcher
		elif horizontal_input != 0 and horizontal_input == character.facing_direction:
			next_state = heavy_gapcloser
		else:
			next_state = heavy_finisher
