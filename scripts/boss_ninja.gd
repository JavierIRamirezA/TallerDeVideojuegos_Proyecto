extends EnemyBase

# --- CONFIGURACIÓN ---
@export var dash_speed: float = 600.0
@export var boss_max_health: int = 500 # Vida específica del jefe

# Límites de la arena del jefe
@export var arena_center_x: float = 3328.0
@export var arena_min_x: float = 3104.0
@export var arena_max_x: float = 3552.0
<<<<<<< Updated upstream
@export var slash_scene: PackedScene      # Proyectil de corte
=======
@export var slash_scene: PackedScene # Proyectil de corte
>>>>>>> Stashed changes
@export var screen_cut_scene: PackedScene # Proyectil del desperation
@export var activo: bool = false
@export_file("*.tscn") var escena_victoria: String = "res://scenes/victory_screen.tscn"

# --- VARIABLES INTERNAS ---
var facing_direction: int = -1
var desperation_triggered: bool = false
var teleport_target_pos: Vector2 = Vector2.ZERO
var combo_step: int = 0
var next_state_after_teleport = State.IDLE

# --- REFERENCIAS A NODOS ---
@onready var anim_player = $AnimationPlayer
@onready var anim_tree = $AnimationTree
@onready var playback = anim_tree.get("parameters/playback")
@onready var pivot = $Pivot
@onready var combo_timer = $ComboTimer
@onready var desperation_timer = $DesperationTimer
@onready var hitbox_col = $Pivot/BossHitbox/CollisionShape2D

func _ready():
<<<<<<< Updated upstream
	max_health = boss_max_health # Asignamos la vida del jefe a la variable base de EnemyBase[cite: 7]
	super._ready()              # Inicializa la vida y el float_timer heredados[cite: 7]
	
	add_to_group("boss")
	if arena_max_x <= 1000.0:
=======
	max_health = boss_max_health
	super._ready()
	
	add_to_group("boss")
	
	# Si el nivel tiene un TriggerBoss para iniciar la pelea, empezamos inactivos hasta cruzarlo
	if get_tree().current_scene:
		activo = get_tree().current_scene.find_child("TriggerBoss", true, false) == null
	
	# Respaldo automático de límites de arena si se prueba fuera de la sala final
	if global_position.x < 2000.0 and arena_min_x > 2000.0:
		arena_min_x = global_position.x - 600.0
		arena_max_x = global_position.x + 200.0
		arena_center_x = (arena_min_x + arena_max_x) * 0.5
	elif arena_max_x <= 1000.0:
>>>>>>> Stashed changes
		arena_min_x = 3104.0
		arena_max_x = 3552.0
		arena_center_x = 3328.0
	
<<<<<<< Updated upstream
=======
	# Inicializar Barra de Vida
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current_health
	if boss_hud:
		boss_hud.visible = activo
	
>>>>>>> Stashed changes
	combo_timer.timeout.connect(_on_combo_timeout)
	desperation_timer.timeout.connect(_end_desperation)
	$Pivot/BossHitbox.body_entered.connect(_on_sword_hit)

func _physics_process(delta):
<<<<<<< Updated upstream
	# Reducir el tiempo de gracia aéreo si está activo (sistema heredado de EnemyBase)[cite: 7]
	if air_grace_period > 0:
		air_grace_period -= delta

	# Si el boss todavía no está activo, se queda quieto esperando
=======
	# Gestión de invulnerabilidad y efecto visual de parpadeo
	if is_invulnerable:
		invuln_timer -= delta
		pivot.modulate = Color(0.6, 0.9, 1.0, 0.45) if Engine.get_frames_drawn() % 6 < 3 else Color(1, 1, 1, 0.85)
		if invuln_timer <= 0.0:
			is_invulnerable = false
			pivot.modulate = Color(1, 1, 1, 1)

	# Reiniciar contador de combo recibido si el jugador dejó de pegarle
	if combo_reset_timer > 0.0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0.0:
			combo_hits_received = 0
			combo_damage_received = 0.0

	# Reducir el tiempo de gracia aéreo si está activo
	if air_grace_period > 0:
		air_grace_period -= delta

	# Si el boss todavía no está activo, espera quieto
>>>>>>> Stashed changes
	if not activo:
		if not is_on_floor() or air_grace_period > 0:
			velocity.y += gravity * gravity_multiplier * delta
		else:
			velocity.x = 0
			playback.travel("idle")
		move_and_slide()
		return

	if current_state in [State.DEAD, State.DESPERATION]:
		move_and_slide()
		return
		
<<<<<<< Updated upstream
	# Aplicar gravedad con soporte para gravedad variable y launchers[cite: 7]
=======
	# Aplicar gravedad
>>>>>>> Stashed changes
	if (not is_on_floor() or air_grace_period > 0) and current_state != State.TELEPORT_OUT:
		velocity.y += gravity * gravity_multiplier * delta
	else:
		if is_on_floor():
			gravity_multiplier = 1.0
			if float_timer and not float_timer.is_stopped():
				float_timer.stop()

	if facing_direction != 0 and current_state not in [State.HURT, State.DEAD]:
		pivot.scale.x = facing_direction

	match current_state:
		State.IDLE:
<<<<<<< Updated upstream
			if current_state == State.HURT and is_on_floor():
				velocity.x = move_toward(velocity.x, 0, 600 * delta)
			else:
				velocity.x = move_toward(velocity.x, 0, speed)
=======
			velocity.x = move_toward(velocity.x, 0, speed)
			
			# Respaldo de detección por si el jugador perdió/recuperó colisión dentro del área
			if not player_ref and $PlayerDetector.has_overlapping_bodies():
				for body in $PlayerDetector.get_overlapping_bodies():
					if body.is_in_group("player"):
						player_ref = body
						break
>>>>>>> Stashed changes
				
			if not is_on_floor():
				if velocity.y < 0:
					playback.travel("jumping")
				elif velocity.y > 10.0:
					playback.travel("falling")
			else:
				playback.travel("idle")
				if is_on_floor(): 
					decide_next_action()
			
		State.APPROACH:
			if not is_on_floor():
				if velocity.y < 0:
					playback.travel("jumping")
				elif velocity.y > 10.0:
					playback.travel("falling")
			else:
				playback.travel("move")
				if is_on_wall():
					velocity.y = -500.0
				
			if player_ref:
				facing_direction = sign(player_ref.global_position.x - global_position.x)
				if facing_direction == 0: facing_direction = 1
				velocity.x = facing_direction * speed
				
<<<<<<< Updated upstream
				if abs(player_ref.global_position.x - global_position.x) < 40 and is_on_floor():
					start_combo()
=======
				var dist_x = abs(player_ref.global_position.x - global_position.x)
				var height_diff = global_position.y - player_ref.global_position.y
				
				if is_on_floor():
					# Si el jugador está elevado sobre una plataforma/obstáculo, salta a atacarlo
					if dist_x < 70 and height_diff > 45:
						start_jump_attack()
					elif dist_x < 38:
						start_combo()
>>>>>>> Stashed changes
					
		State.DASH_WINDUP:
			velocity.x = move_toward(velocity.x, 0, speed)
			
		State.DASH_ATTACK:
			velocity.x = facing_direction * dash_speed
			if is_on_wall():
				end_action()
		
		State.JUMP_ATTACK:
			if velocity.y < 0:
				playback.travel("jumping")
			else:
				playback.travel("falling")
				
			if is_on_floor() and velocity.y >= 0:
				end_action()

		State.HURT:
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0, 600 * delta)

	move_and_slide()

func _is_animation_playing(anim_name: String) -> bool:
	return playback.get_current_node() == anim_name

<<<<<<< Updated upstream
# --- IA Y DECISIONES ---
=======
# --- IA Y DECISIONES (Todos los ataques integrados) ---
>>>>>>> Stashed changes
func decide_next_action():
	if not player_ref: return
	
	var distance = abs(player_ref.global_position.x - global_position.x)
	var rand = randf()
	
<<<<<<< Updated upstream
	if distance > 100:
		if rand < 0.4: start_projectile_attack()
		elif rand < 0.7: start_dash_attack()
		else: start_teleport("behind")
	elif distance > 45:
		if rand < 0.5: start_jump_attack()
		else: current_state = State.APPROACH
=======
	# Si el jugador está en el aire o sobre algo alto cerca del jefe
	if height_diff > 50 and distance < 110:
		start_jump_attack()
		return
	
	if distance > 105:
		if rand < 0.35:
			start_projectile_attack()
		elif rand < 0.65:
			start_dash_attack()
		else:
			# 50% de probabilidad de aparecer detrás y atacar al instante
			start_teleport("behind", randf() < 0.5)
	elif distance > 42:
		if rand < 0.35:
			start_jump_attack()
		elif rand < 0.55:
			start_projectile_attack()
		else:
			current_state = State.APPROACH
>>>>>>> Stashed changes
	else:
		start_combo()

# --- COMBOS INTELIGENTES ---
func start_combo():
	velocity.x = 0
	combo_step = 1
	current_state = State.COMBO
	playback.travel("attack1")

func evaluate_combo_continuation():
	if combo_step == 3:
		current_state = State.PUNISHABLE
		hitbox_col.set_deferred("disabled", true)
		playback.travel("idle")
		combo_timer.start(1.2)
		return

	if not player_ref:
		end_action()
		return
		
	facing_direction = sign(player_ref.global_position.x - global_position.x)
	if facing_direction == 0: facing_direction = 1
	
	var distance = abs(player_ref.global_position.x - global_position.x)
<<<<<<< Updated upstream
	if distance > 65:
=======
	if distance > 60:
>>>>>>> Stashed changes
		end_action()
		return
		
	if combo_step == 1:
		combo_step = 2
		playback.travel("attack2")
	elif combo_step == 2:
		combo_step = 3
		playback.travel("attack3")

func _on_combo_timeout():
	if current_state == State.PUNISHABLE:
		current_state = State.IDLE

func end_action():
	hitbox_col.set_deferred("disabled", true)
	playback.travel("idle")
	
	if player_ref:
		current_state = State.PUNISHABLE
<<<<<<< Updated upstream
		combo_timer.start(0.5)
=======
		combo_timer.start(0.45)
>>>>>>> Stashed changes
	else:
		current_state = State.IDLE

# --- ATAQUES ESPECIALES ---
func start_jump_attack():
	current_state = State.JUMP_ATTACK
	velocity.y = -500.0
	playback.travel("jumping")
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		velocity.x = facing_direction * (speed * 1.5)

func start_dash_attack():
	current_state = State.DASH_WINDUP
	velocity.x = 0
	playback.travel("defend")
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)

func start_projectile_attack():
	current_state = State.PROJECTILE_ATTACK
	velocity.x = 0
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
	playback.travel("attack2") 
	
	if slash_scene:
		var slash = slash_scene.instantiate()
		slash.global_position = global_position + Vector2(50 * facing_direction, -20)
		slash.direction = facing_direction
		get_tree().current_scene.add_child(slash)

# --- TELETRANSPORTE ---
func start_teleport(type: String, mid_combo: bool = false):
	current_state = State.TELEPORT_OUT
	velocity = Vector2.ZERO
	hitbox_col.set_deferred("disabled", true)
<<<<<<< Updated upstream
	
	playback.travel("teleport1") 
=======
	playback.travel("teleport1")
>>>>>>> Stashed changes
	
	teleport_target_pos = global_position
	if player_ref:
		var dir_to_player = sign(player_ref.global_position.x - global_position.x)
		if dir_to_player == 0:
			dir_to_player = 1
		if type == "behind":
			teleport_target_pos = Vector2(player_ref.global_position.x - dir_to_player * 80.0, global_position.y)
		elif type == "front":
			teleport_target_pos = Vector2(player_ref.global_position.x + dir_to_player * 80.0, global_position.y)
	
	if type == "retreat":
		teleport_target_pos.x = arena_max_x if global_position.x < arena_center_x else arena_min_x
		teleport_target_pos.y = global_position.y
		
	teleport_target_pos.x = clamp(teleport_target_pos.x, arena_min_x, arena_max_x)
	next_state_after_teleport = State.COMBO if mid_combo else State.IDLE

# --- DESPERATION MOVE ---
func trigger_desperation():
	desperation_triggered = true
	current_state = State.DESPERATION
	hitbox_col.set_deferred("disabled", true)
	
<<<<<<< Updated upstream
	global_position = Vector2(arena_center_x, global_position.y - 150)
=======
	global_position = Vector2(arena_center_x, global_position.y - 140)
>>>>>>> Stashed changes
	velocity = Vector2.ZERO
	playback.travel("defend") 
	
	desperation_timer.start(6.0)
	spawn_screen_cuts()

func spawn_screen_cuts():
	if current_state != State.DESPERATION: return
	
	if screen_cut_scene and player_ref:
		var cut = screen_cut_scene.instantiate()
		var random_offset = Vector2(randf_range(-150, 150), randf_range(-100, 100))
		cut.global_position = player_ref.global_position + random_offset
		get_tree().current_scene.add_child(cut)
	
	await get_tree().create_timer(0.4).timeout
	if current_state == State.DESPERATION:
		spawn_screen_cuts()

func _end_desperation():
	if current_state == State.DEAD: return
	end_action()

<<<<<<< Updated upstream
# --- SISTEMA DE DAÑO (Sincronizado con EnemyBase) ---
=======
# --- SISTEMA DE DAÑO, BARRA DE VIDA Y ANTI-COMBO ---
func activate_invulnerability(duration: float = invuln_duration):
	is_invulnerable = true
	invuln_timer = duration

>>>>>>> Stashed changes
func _on_sword_hit(body):
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(20)

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, gravity_mult: float = 1.0) -> void:
<<<<<<< Updated upstream
	# Frames de invulnerabilidad
	if current_state in [State.TELEPORT_OUT, State.TELEPORT_IN, State.DESPERATION, State.DEAD]:
		return
		
	current_health -= int(amount)
	
	# Aplicamos los vectores de knockback y gravedad modificada del sistema de combate[cite: 7]
	if knockback != Vector2.ZERO:
		velocity = knockback
	gravity_multiplier = gravity_mult
	
	# Si recibe un launcher hacia arriba
	if knockback.y < 0:
		global_position.y -= 4.0
		air_grace_period = 0.15
		
	if gravity_mult < 1.0:
		float_timer.start()
	else:
		float_timer.stop()
	
	if current_health <= (max_health * 0.3) and not desperation_triggered:
=======
	# Ignorar daño si está invulnerable, teletransportándose, en ultimate o muerto
	if is_invulnerable or current_state in [State.TELEPORT_OUT, State.TELEPORT_IN, State.DESPERATION, State.DEAD]:
		return
		
	current_health = max(0, current_health - int(amount))
	
	# Actualizar Barra de Vida en pantalla
	if health_bar:
		health_bar.value = current_health
	
	# Acumular daño y golpes seguidos para el sistema anti-stunlock
	combo_hits_received += 1
	combo_damage_received += amount
	combo_reset_timer = combo_reset_delay
	
	# Verificar si llegó al límite de combo recibido -> activa invulnerabilidad y escapa
	var combo_limit_reached = (combo_hits_received >= max_hits_before_invuln) or (combo_damage_received >= max_damage_before_invuln)
	if combo_limit_reached:
		combo_hits_received = 0
		combo_damage_received = 0.0
		activate_invulnerability(invuln_duration)
	
	# Aplicar knockback solo si no activó el escape por anti-combo
	if not combo_limit_reached:
		if knockback != Vector2.ZERO:
			velocity = knockback
		gravity_multiplier = gravity_mult
		
		if knockback.y < 0:
			global_position.y -= 4.0
			air_grace_period = 0.15
			
		if gravity_mult < 1.0:
			float_timer.start()
		else:
			float_timer.stop()
	
	# Fase Desperation al bajar del 30% de vida
	if current_health <= (max_health * 0.3) and not desperation_triggered and current_health > 0:
>>>>>>> Stashed changes
		trigger_desperation()
		return
		
	if current_health <= 0:
		current_state = State.DEAD
		velocity = Vector2.ZERO
<<<<<<< Updated upstream
=======
		hitbox_col.set_deferred("disabled", true)
>>>>>>> Stashed changes
		if has_node("CollisionShape2D"):
			$CollisionShape2D.set_deferred("disabled", true)
		playback.travel("falling")
		await get_tree().create_timer(2.0).timeout
		if ResourceLoader.exists(escena_victoria):
			get_tree().change_scene_to_file(escena_victoria)
	else:
		var interruptible = current_state in [State.IDLE, State.APPROACH, State.PUNISHABLE, State.RETREAT]
		if interruptible:
			current_state = State.HURT
			velocity.x = 0
			playback.travel("hurt")

# --- DETECCIÓN DEL JUGADOR ---
func activar_boss(p_ref: Node2D = null, x_min: float = -1.0, x_max: float = -1.0) -> void:
	if x_min > 0 and x_max > 0:
		arena_min_x = x_min + 32.0
		arena_max_x = x_max - 32.0
		arena_center_x = (x_min + x_max) * 0.5

	activo = true
	if p_ref:
		player_ref = p_ref
	elif not player_ref:
		player_ref = get_tree().get_first_node_in_group("player")
	
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0:
			facing_direction = -1
		current_state = State.APPROACH
	else:
		current_state = State.IDLE

func _on_player_detector_body_entered(body):
	if body.is_in_group("player"):
		player_ref = body
		if activo and current_state == State.IDLE:
			current_state = State.APPROACH
			
func animation_event_finished():
	if current_state == State.COMBO:
		evaluate_combo_continuation()
	elif current_state == State.TELEPORT_OUT:
		global_position = teleport_target_pos
		current_state = State.TELEPORT_IN
<<<<<<< Updated upstream
		playback.travel("teleport2") 
=======
		playback.travel("teleport2")
>>>>>>> Stashed changes
	elif current_state == State.TELEPORT_IN:
		if next_state_after_teleport == State.COMBO:
			current_state = State.COMBO
			evaluate_combo_continuation()
		else:
			end_action()
	elif current_state == State.DASH_WINDUP:
		current_state = State.DASH_ATTACK
		playback.travel("attack1") 
	elif current_state in [State.DASH_ATTACK, State.PROJECTILE_ATTACK, State.HURT]:
		end_action()

func _on_player_detector_body_exited(body):
<<<<<<< Updated upstream
	if body.is_in_group("player"):
=======
	if body.is_in_group("player") and not activo:
>>>>>>> Stashed changes
		player_ref = null
		if current_state in [State.APPROACH, State.IDLE]:
			end_action()
