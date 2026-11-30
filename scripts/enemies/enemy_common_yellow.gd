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
	# Si está en HIT o DEAD, dejamos que EnemyBase controle las físicas de impacto/muerte
	if current_state == State.HIT or current_state == State.DEAD:
		velocity.x = move_toward(velocity.x, 0, 400 * _delta)
		return

	match current_state:
		State.IDLE:
			anim.play("idle")
			velocity.x = move_toward(velocity.x, 0, speed)
			
			if player_ref and is_on_floor():
				current_state = State.CHASE
			
		State.CHASE:
			anim.play("walk")
			if player_ref:
				var direction = 1 if player_ref.global_position.x >= global_position.x else -1
				var distance = abs(player_ref.global_position.x - global_position.x)
				
				var attack_range = 60 
				var jump_range = 120  
				
				# IMPORTANTE: Solo permitimos flipear, avanzar o saltar si está en el suelo.
				# Esto evita que el sprite "baile" o rote erráticamente en el aire tras un golpe o launcher.
				if is_on_floor():
					anim.flip_h = direction < 0
					attack_hitbox.position.x = abs(attack_hitbox.position.x) * direction
					
					if distance <= attack_range:
						current_state = State.ATTACK
					elif distance > attack_range and distance < jump_range and can_jump_over:
						execute_jump_over(direction)
					else:
						velocity.x = direction * speed
				else:
					# Si está en el aire por un golpe/launcher, frenamos su IA horizontal suavemente
					velocity.x = move_toward(velocity.x, 0, 200 * _delta)
					
		State.ATTACK:
			anim.play("attack")
			velocity.x = 0
				
		State.SPECIAL: # Usamos SPECIAL para el salto de encerrona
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
		# Activa el hitbox solo en el frame del impacto (frame 7)
		attack_hitbox.disabled = (anim.frame != 7)
		if anim.frame == 7:
			play_enemy_sfx("res://SFX/07_human_atk_sword_2.wav", randf_range(0.95, 1.1), -4.0)

func _on_anim_finished():
	if current_state == State.ATTACK or current_state == State.HIT:
		attack_hitbox.disabled = true
		
		# Solo vuelve a CHASE si ya aterrizó. Si sigue volando, se mantiene en IDLE/caída.
		if is_on_floor():
			current_state = State.CHASE if player_ref else State.IDLE
		else:
			current_state = State.IDLE
			
	elif current_state == State.DEAD and anim.animation == "death":
		queue_free()

func _on_jump_cooldown_timeout():
	can_jump_over = true
