class_name PlayerStateHurt
extends State

@export var ground_state: State
@export var fall_state: State
@export var hurt_duration: float = 0.25
@export var knockback_force: float = 250.0 # Fuerza del empuje lateral

var timer: float = 0.0

func on_enter() -> void:
	super.on_enter()
	can_move = false
	timer = hurt_duration
	
	if playback:
		playback.travel("hurt")
	
	if character:
		# Empujar al jugador hacia atrás según la dirección en la que esté mirando
		# (Si mira a la derecha, el golpe lo empuja a la izquierda, y viceversa)
		var knockback_dir = -character.facing_direction if "facing_direction" in character else -1.0
		if knockback_dir == 0: knockback_dir = -1.0 # Por si acaso
		
		character.velocity.x = knockback_dir * knockback_force
		
		# Opcional: un pequeño salto vertical al recibir el golpe
		character.velocity.y = -100.0 

func state_process(delta: float) -> void:
	timer -= delta
	
	# Opcional: Hacer que el knockback vaya perdiendo fuerza gradualmente (fricción)
	if character:
		character.velocity.x = move_toward(character.velocity.x, 0, 500 * delta)
	
	if timer <= 0:
		if character and character.is_on_floor():
			next_state = ground_state
		else:
			next_state = fall_state

func on_exit() -> void:
	super.on_exit()
	can_move = true
