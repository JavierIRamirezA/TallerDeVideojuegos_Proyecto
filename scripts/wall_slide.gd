extends State

class_name WallSlideState

@export var jump_state: State
@export var fall_state: State
@export var ground_state: State

@export var slide_gravity: float = 150.0
@export var wall_jump_velocity_x: float = 1000.0 # Impulso horizontal fuerte estilo Mega Man Zero
@export var wall_jump_velocity_y: float = -450.0 # Impulso vertical

var wall_direction: float = 0.0

func on_enter():
	playback.travel("wall_slide")
	character.lock_movement = true
	character.gravity_mult = 0.0
	character.velocity.y = 0.0

func state_process(delta: float):
	wall_direction = character.is_touching_wall()
	var input_dir = Input.get_axis("left", "right")
	
	# Si toca el suelo, no hay pared, o el jugador suelta la dirección hacia el muro, cae
	if character.is_on_floor() or wall_direction == 0.0 or sign(input_dir) != sign(wall_direction):
		next_state = fall_state
		return

	character.sprite.flip_h = (wall_direction < 0)
	character.velocity.y = min(character.velocity.y + slide_gravity * delta, slide_gravity)
	character.velocity.x = 0.0

func state_input(event: InputEvent):
	if event.is_action_pressed("jump"):
		execute_wall_jump()

func execute_wall_jump():
	var jump_dir = -wall_direction # Salta hacia el lado opuesto (-1 o 1)
	
	# Aplicamos velocidad de inmediato y bloqueamos movimiento
	character.velocity.x = jump_dir * wall_jump_velocity_x
	character.velocity.y = wall_jump_velocity_y
	character.lock_movement = true
	
	# TRUCO CLAVE: Desplazamos al personaje 8 píxeles hacia afuera para evitar que 
	# Godot detecte colisión lateral con el muro y frene el velocity.x en el primer frame
	character.global_position.x += jump_dir * 8.0
	playback.travel("wall_jump")
	character.sprite.flip_h = (jump_dir < 0)
	next_state = jump_state

func on_exit():
	character.lock_movement = false
	character.gravity_mult = 1.0
