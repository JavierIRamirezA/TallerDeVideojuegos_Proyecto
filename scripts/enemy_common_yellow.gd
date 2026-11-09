extends EnemyBase

@export var jump_velocity: float = -350.0
@export var jump_forward_boost: float = 180.0
var can_jump_over: bool = true

@onready var jump_cooldown = $JumpCooldown
@onready var attack_hitbox = $AttackHitbox/CollisionShape2D

func _ready():
	super._ready() # llama al _ready de la clase padre
	attack_hitbox.disabled = true
	if not anim.frame_changed.is_connected(_on_frame_changed):
		anim.frame_changed.connect(_on_frame_changed)
	if not anim.animation_finished.is_connected(_on_anim_finished):
		anim.animation_finished.connect(_on_anim_finished)

func process_state_machine(_delta):
	match current_state:
		State.IDLE:
			anim.play("idle")
			velocity.x = move_toward(velocity.x, 0, speed)
			
		State.CHASE:
			anim.play("walk")
			if player_ref:
				# 1. Dirección estricta (nunca será 0) para evitar bugs al superponerse
				var direction = 1 if player_ref.global_position.x >= global_position.x else -1
				var distance = abs(player_ref.global_position.x - global_position.x)
				
				# 2. Configurar rangos adecuados para la lanza larga
				var attack_range = 75 # Aumentamos esto (antes era 30) para que guarde distancia
				var jump_range = 120  # Distancia a la que decide saltar por encima
				
				# 3. Orientar sprite y Hitbox MIENTRAS persigue, para que esté listo al atacar
				anim.flip_h = direction < 0

				# Multiplica el valor absoluto de la posición X por 1 (derecha) o -1 (izquierda)
				attack_hitbox.position.x = abs(attack_hitbox.position.x) * direction
				
				# 4. Máquina de decisiones de combate
				if distance <= attack_range and is_on_floor():
					# Si está a distancia de lanza, ataca y no avanza más
					current_state = State.ATTACK
				elif distance > attack_range and distance < jump_range and can_jump_over and is_on_floor():
					# Si está a media distancia, intenta el salto de encerrona
					execute_jump_over(direction)
				else:
					# Si está lejos, sigue caminando hacia el jugador
					velocity.x = direction * speed
					
		State.ATTACK:
			anim.play("attack")
			velocity.x = 0
			# Ya no calculamos la dirección aquí, porque se fijó correctamente en CHASE
					
		State.SPECIAL: # Usamos SPECIAL para el salto
			if is_on_floor() and velocity.y >= 0:
				current_state = State.CHASE
				can_jump_over = false
				jump_cooldown.start()

func execute_jump_over(dir: float):
	current_state = State.SPECIAL
	velocity.y = jump_velocity
	velocity.x = dir * jump_forward_boost

func _on_frame_changed():
	if current_state == State.ATTACK and anim.animation == "attack":
		# Activa el hitbox solo en el último frame del impulso (frame 3)
		attack_hitbox.disabled = (anim.frame != 3)

func _on_anim_finished():
	if current_state == State.ATTACK or current_state == State.HIT:
		attack_hitbox.disabled = true
		current_state = State.CHASE if player_ref else State.IDLE
	elif current_state == State.DEAD:
		queue_free()

func _on_jump_cooldown_timeout():
	can_jump_over = true
