class_name PlayerStateHurt
extends State

@export var ground_state: State
@export var fall_state: State
@export var hurt_duration: float = 0.25
@export var knockback_force: float = 250.0 # Fuerza del empuje lateral

var timer: float = 0.0

func on_enter() -> void:
	super.on_enter()
	character.gravity_mult = 1
	character.velocity.x = 0
	can_move = false
	timer = hurt_duration
	
	if playback:
		playback.travel("hurt")
	
<<<<<<< Updated upstream
	if character:
		var knockback_dir = 1.0
		
		# Verificamos si el jugador registró la posición del atacante
		if "last_attacker_position" in character and character.last_attacker_position != Vector2.ZERO:
			# Si el jugador está a la izquierda del atacante, el golpe lo empuja a la IZQUIERDA (-1)
			# Si el jugador está a la derecha del atacante, el golpe lo empuja a la DERECHA (1)
			if character.global_position.x < character.last_attacker_position.x:
				knockback_dir = -1.0
			else:
				knockback_dir = 1.0
			
			# Reiniciamos la posición para que el siguiente golpe se calcule limpio
			character.last_attacker_position = Vector2.ZERO
		else:
			# Respaldo si no hay atacante registrado: usa hacia dónde mira el sprite
			knockback_dir = -character.facing_direction if "facing_direction" in character else -1.0
		
		# Aplicamos el knockback físico
		character.velocity.x = knockback_dir * knockback_force
		
		# Pequeño salto vertical al recibir el impacto
		character.velocity.y = -100.0
=======
	if not character:
		return
		
	character.gravity_mult = 1.0
	var knockback_dir := _calculate_knockback_direction()
	
	character.velocity.x = knockback_dir * knockback_force
	character.velocity.y = -100.0
>>>>>>> Stashed changes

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
	character.gravity_mult = 1
	character.velocity.x = 0
	can_move = true
