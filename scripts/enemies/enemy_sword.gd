# enemy_sword.gd
extends EnemyBase

@onready var attack_hitbox = $AttackHitbox/CollisionShape2D
@export var run_speed: float = 150.0 # Más rápido que el ninja para aprovechar la animación RUN

func _ready():
	super._ready() # Llama al _ready de EnemyBase (inicializa vida, timers, etc.)
	attack_hitbox.disabled = true
	
	if not anim.frame_changed.is_connected(_on_frame_changed):
		anim.frame_changed.connect(_on_frame_changed)
	if not anim.animation_finished.is_connected(_on_anim_finished):
		anim.animation_finished.connect(_on_anim_finished)

func process_state_machine(_delta):
	# Si está recibiendo un golpe (HIT) o muerto (DEAD), dejamos que EnemyBase controle el flujo físico
	if current_state == State.HIT or current_state == State.DEAD:
		velocity.x = move_toward(velocity.x, 0, 400 * _delta)
		return

	match current_state:
		State.IDLE:
			anim.play("idle")
			velocity.x = move_toward(velocity.x, 0, speed)
			
			# Si detecta al jugador y está en el suelo, empieza a perseguir
			if player_ref and is_on_floor():
				current_state = State.CHASE
			
		State.CHASE:
			anim.play("run")
			if player_ref:
				var direction = 1 if player_ref.global_position.x >= global_position.x else -1
				var distance = abs(player_ref.global_position.x - global_position.x)
				var attack_range = 40
				
				# IMPORTANTE: Solo permitimos flipear y avanzar si está en el suelo.
				# Esto evita que el sprite "baile" o rote loco en medio de un combo aéreo.
				if is_on_floor():
					anim.flip_h = direction < 0
					attack_hitbox.position.x = abs(attack_hitbox.position.x) * direction
					
					if distance <= attack_range:
						current_state = State.ATTACK
					else:
						velocity.x = direction * run_speed
				else:
					# Si está volando por un launcher o knockback, frenamos la IA horizontal
					velocity.x = move_toward(velocity.x, 0, 200 * _delta)
					
		State.ATTACK:
			anim.play("attack")
			velocity.x = 0

func _on_frame_changed():
	# Activa el daño solo en el frame donde la espada se lanza (frame índice 5 de los 7 totales)
	if current_state == State.ATTACK and anim.animation == "attack":
		attack_hitbox.disabled = (anim.frame != 5)
		if anim.frame == 5:
			play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", randf_range(0.95, 1.08), -2.5)

func _on_anim_finished():
	if current_state == State.ATTACK or current_state == State.HIT:
		attack_hitbox.disabled = true
		
		# Solo vuelve a la persecución si ya aterrizó. Si sigue en el aire, pasa a IDLE/caída.
		if is_on_floor():
			current_state = State.CHASE if player_ref else State.IDLE
		else:
			current_state = State.IDLE
			
	elif current_state == State.DEAD and anim.animation == "death":
		queue_free()
