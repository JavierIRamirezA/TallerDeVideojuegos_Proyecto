extends EnemyBase

@onready var attack_hitbox = $AttackHitbox/CollisionShape2D
@export var run_speed: float = 150.0 # Más rápido que el ninja para aprovechar la animación RUN[cite: 23]

func _ready():
	super._ready() # llama al _ready de enemybase
	attack_hitbox.disabled = true
	if not anim.frame_changed.is_connected(_on_frame_changed):
		anim.frame_changed.connect(_on_frame_changed)
	if not anim.animation_finished.is_connected(_on_anim_finished):
		anim.animation_finished.connect(_on_anim_finished)

func process_state_machine(_delta):
	match current_state:
		State.IDLE:
			anim.play("idle") # Usa la animación IDLE[cite: 22]
			velocity.x = move_toward(velocity.x, 0, speed)
			
		State.CHASE:
			anim.play("run") # Ejecuta el ciclo de carrera de 16 frames[cite: 23]
			if player_ref:
				var direction = 1 if player_ref.global_position.x >= global_position.x else -1
				var distance = abs(player_ref.global_position.x - global_position.x)
				
				# Ajusta esta distancia al largo de la espada
				var attack_range = 50 
				
				# Voltear visualmente y ajustar la posición del hitbox de forma segura
				anim.flip_h = direction < 0
				attack_hitbox.position.x = abs(attack_hitbox.position.x) * direction
				
				if distance <= attack_range and is_on_floor():
					current_state = State.ATTACK
				else:
					velocity.x = direction * run_speed
					
		State.ATTACK:
			anim.play("attack")
			velocity.x = 0

func _on_frame_changed():
	# Activa el daño solo en el frame donde la espada se lanza (frame índice 5 de los 7 totales)[cite: 20]
	if current_state == State.ATTACK and anim.animation == "attack":
		attack_hitbox.disabled = (anim.frame != 5)

func _on_anim_finished():
	if current_state == State.ATTACK or current_state == State.HIT:
		attack_hitbox.disabled = true
		current_state = State.CHASE if player_ref else State.IDLE
	elif current_state == State.DEAD:
		queue_free()
