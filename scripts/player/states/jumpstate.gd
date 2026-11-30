extends State

class_name JumpState

@export var fall_state: State
@export var ground_state: State
@export var wall_slide_state: State

@export var jump_velocity: float = -450.0
@export var double_jump_velocity: float = -350.0
@export var air_light_attack1: State
@export var air_heavy_finisher: State

@export_group("Efecto Estela Dash Jump")
@export var ghost_interval: float = 0.04
@export var ghost_color: Color = Color(0.2, 0.6, 1.0, 0.6)
@export var ghost_fade_time: float = 0.2

var is_dash_jump: bool = false
var dash_jump_direction: float = 0.0
var dash_jump_speed: float = 0.0
var ghost_timer: float = 0.0
var has_double_jumped: bool = false
var entering_from_jump_cancel: bool = false

# Control de seguridad para el doble salto
var double_jump_lock_timer: float = 0.0
const DOUBLE_JUMP_DELAY: float = 0.05

func setup_dash_jump(dir: float, spd: float):
	is_dash_jump = true
	dash_jump_direction = dir
	dash_jump_speed = spd * 1.15

func on_enter():
	if entering_from_jump_cancel:
		entering_from_jump_cancel = false
		playback.travel("jump_double")
		double_jump()
		double_jump_lock_timer = DOUBLE_JUMP_DELAY
		return

	playback.travel("jump")
	
	# Si no venimos de un wall slide con velocidad ya asignada, aplicamos salto normal
	if not character.lock_movement:
		character.velocity.y = jump_velocity
		
	has_double_jumped = false
	double_jump_lock_timer = DOUBLE_JUMP_DELAY
	
	if is_dash_jump:
		character.lock_movement = true
		character.velocity.x = dash_jump_direction * dash_jump_speed
		ghost_timer = 0.0
		_spawn_ghost()

func state_process(delta: float):
	if double_jump_lock_timer > 0:
		double_jump_lock_timer -= delta

	# Si venimos de un wall jump o dash jump con lock_movement activo, 
	# dejamos que la inercia ruede libre. Si el jugador presiona en contra, liberamos el bloqueo.
	if character.lock_movement and not is_dash_jump:
		var input_dir = Input.get_axis("left", "right")
		# Si empuja en dirección opuesta al salto, le devolvemos el control inmediato
		if input_dir != 0 and sign(input_dir) != sign(character.velocity.x):
			character.lock_movement = false

	# Detección de pared (para re-engancharse si cae)
	var wall_dir = character.is_touching_wall()
	var input_dir = Input.get_axis("left", "right")
	
	# Solo permite engancharse si la velocidad vertical es hacia abajo y no estamos bloqueados
	if wall_dir != 0.0 and sign(input_dir) == sign(wall_dir) and character.velocity.y >= 0 and not character.lock_movement:
		if wall_slide_state:
			next_state = wall_slide_state
			return

	# Inercia de Dash Jump
	if is_dash_jump:
		ghost_timer -= delta
		if ghost_timer <= 0.0:
			_spawn_ghost()
			ghost_timer = ghost_interval
			
		character.velocity.x = move_toward(character.velocity.x, dash_jump_direction * (dash_jump_speed * 0.7), delta * 300)
		
		if character.velocity.y > -100:
			character.lock_movement = false

	# Cambio a caída cuando empieza a descender
	if character.velocity.y >= 0:
		character.lock_movement = false # Liberar bloqueo al empezar a caer libremente
		next_state = fall_state
		return

	if InputBuffer.has_action("light_attack") and air_light_attack1:
		next_state = air_light_attack1
	elif InputBuffer.has_action("heavy_attack") and air_heavy_finisher:
		next_state = air_heavy_finisher

func state_input(event: InputEvent):
	# Salto variable
	if event.is_action_released("jump") and character.velocity.y < 0:
		character.velocity.y *= 0.5

	# Doble salto
	if event.is_action_pressed("jump") and not has_double_jumped and double_jump_lock_timer <= 0:
		character.gravity_mult = 1
		character.lock_movement = false
		double_jump()
		playback.travel("jump_double")
		
	# Ataques aéreos
	if event.is_action_pressed("light_attack") and air_light_attack1 and not character.get("air_light_combo_used"):
		next_state = air_light_attack1
	elif event.is_action_pressed("heavy_attack") and air_heavy_finisher:
		next_state = air_heavy_finisher

func double_jump():
	character.velocity.y = double_jump_velocity
	has_double_jumped = true
	if character and character.has_method("play_sfx"):
		character.play_sfx("res://SFX/15_human_dash_1.wav", 1.68, -8.5)

func on_exit():
	is_dash_jump = false
	character.lock_movement = false
	ghost_timer = 0.0
	double_jump_lock_timer = 0.0
	if next_state == ground_state:
		has_double_jumped = false

func _spawn_ghost():
	if not character or not character.sprite:
		return

	var ghost = Sprite2D.new()
	ghost.texture = character.sprite.texture
	ghost.hframes = character.sprite.hframes
	ghost.vframes = character.sprite.vframes
	ghost.frame = character.sprite.frame
	ghost.flip_h = character.sprite.flip_h
	ghost.global_position = character.sprite.global_position
	# usamos global_scale para que respete la escala del personaje si la cambias
	ghost.global_scale = character.sprite.global_scale
	ghost.modulate = ghost_color
	
	character.get_tree().current_scene.add_child(ghost)
	
	var tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, ghost_fade_time)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_OUT)
	
	tween.tween_callback(ghost.queue_free)
