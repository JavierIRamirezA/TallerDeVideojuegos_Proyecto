extends State

class_name GroundDash

@export var ground_state: State
@export var air_state: State
@export var jump_state: State # Asigna aquí tu JumpState en el inspector

@export_group("Dash Settings")
@export var dash_speed: float = 550.0
@export var dash_duration: float = 0.35
@export var dash_animation: String = "dash"

@export_group("Efecto Estela (Mega Man Zero)")
@export var ghost_interval: float = 0.04 # Frecuencia con la que aparece cada sombra
@export var ghost_color: Color = Color(0.2, 0.6, 1.0, 0.6) # Tinte azul brillante
@export var ghost_fade_time: float = 0.2 # Tiempo que tarda en desaparecer la sombra

var dash_timer: float = 0.0
var dash_direction: float = 0.0
var ghost_timer: float = 0.0

func on_enter():
	character.lock_movement = true
	
	# 1. Obtener dirección del input o la orientación actual del personaje
	dash_direction = Input.get_axis("left", "right")
	if dash_direction == 0:
		dash_direction = character.facing_direction
		
	dash_timer = dash_duration
	ghost_timer = 0.0
	
	# Primera sombra al arrancar
	_spawn_ghost()
	playback.travel(dash_animation)

func state_process(delta: float):
	dash_timer -= delta
	ghost_timer -= delta
	
	# Generar sombras periódicamente
	if ghost_timer <= 0.0:
		_spawn_ghost()
		ghost_timer = ghost_interval

	# Cancelaciones del dash (tiempo agotado o soltar botón)
	if dash_timer <= 0.0 or Input.is_action_just_released("dash"):
		next_state = ground_state
		return

	# Si cae de una plataforma sin saltar
	if not character.is_on_floor():
		next_state = air_state
		return

	# Cancelación por cambio brusco de dirección
	var current_input = Input.get_axis("left", "right")
	if current_input != 0 and sign(current_input) != sign(dash_direction):
		next_state = ground_state
		return

	# Aplicar velocidad fija de dash en tierra
	character.velocity.x = dash_direction * dash_speed

func state_input(event: InputEvent):
	# Si presionas saltar durante el dash (Dash Jump)
	if event.is_action_pressed("jump"):
		if jump_state and jump_state.has_method("setup_dash_jump"):
			jump_state.setup_dash_jump(dash_direction, dash_speed)
		next_state = jump_state

func on_exit():
	character.lock_movement = false
	dash_timer = 0.0

# --- logica de la estela ---
func _spawn_ghost():
	if not character or not character.sprite:
		return

	# crear la sombra copiando el sprite del personaje
	var ghost = Sprite2D.new()
	ghost.texture = character.sprite.texture
	ghost.hframes = character.sprite.hframes
	ghost.vframes = character.sprite.vframes
	ghost.frame = character.sprite.frame
	ghost.flip_h = character.sprite.flip_h
	ghost.global_position = character.sprite.global_position
	# usamos global_scale para que herede la escala del player aunque la cambies a 0.5
	ghost.global_scale = character.sprite.global_scale
	ghost.modulate = ghost_color
	
	# anadir al arbol de escenas principal
	character.get_tree().current_scene.add_child(ghost)
	
	# animacion de desvanecimiento con tween
	var tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, ghost_fade_time)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_OUT)
	
	tween.tween_callback(ghost.queue_free)
