extends EnemyBase

# --- CONFIGURACIÓN ---
@export var dash_speed: float = 1000.0
@export var dash_windup_duration: float = 0.40
@export var teleport_contact_damage: int = 15
@export var boss_max_health: int = 750 # Vida específica del jefe

# Límites de la arena del jefe
@export var arena_center_x: float = 3328.0
@export var arena_min_x: float = 3104.0
@export var arena_max_x: float = 3552.0
var arena_top_y: float = 0.0
var arena_floor_y: float = 250.0
@export var slash_scene: PackedScene # Proyectil de corte
@export var screen_cut_scene: PackedScene # Proyectil del desperation
@export var activo: bool = false
@export_file("*.tscn") var escena_victoria: String = "res://scenes/menus/victory_screen.tscn"

# --- SISTEMA ANTI-COMBO E INVULNERABILIDAD ---
@export_group("Anti-Combo")
@export var max_hits_before_invuln: int = 12 # Golpes seguidos antes de activar escudo/escape
@export var max_damage_before_invuln: float = 85.0 # Daño seguido antes de activar invulnerabilidad
@export var invuln_duration: float = 5.0 # Segundos de invulnerabilidad
@export var combo_reset_delay: float = 2.2 # Tiempo sin recibir golpes para reiniciar contador

# --- VARIABLES INTERNAS ---
var facing_direction: int = -1
var desperation_triggered: bool = false
var teleport_target_pos: Vector2 = Vector2.ZERO
var combo_step: int = 0
var next_state_after_teleport = State.IDLE
var dash_attack_timer: float = 0.0
var dash_windup_timer: float = 0.0
var projectile_spawned: bool = false
var _teleport_contact_hit: bool = false

# Variables de control anti-combo
var is_invulnerable: bool = false
var invuln_timer: float = 0.0
var combo_hits_received: int = 0
var combo_damage_received: float = 0.0
var combo_reset_timer: float = 0.0
var hurt_stun_timer: float = 0.0

# --- REFERENCIAS A NODOS ---
@onready var anim_player = $AnimationPlayer
@onready var anim_tree = $AnimationTree
@onready var playback = anim_tree.get("parameters/playback")
@onready var pivot = $Pivot
@onready var combo_timer = $ComboTimer
@onready var desperation_timer = $DesperationTimer
@onready var hitbox_col = $Pivot/BossHitbox/CollisionShape2D

# Referencias seguras a la barra de vida (no crashea si aún no agregas los nodos UI)
@onready var boss_hud = get_node_or_null("BossHUD")
@onready var health_bar = get_node_or_null("BossHUD/Container/BarBox/BossHealthBar")

func _ready():
	max_health = boss_max_health
	arena_floor_y = global_position.y
	arena_top_y = maxf(0.0, arena_floor_y - 250.0)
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
		arena_min_x = 3104.0
		arena_max_x = 3552.0
		arena_center_x = 3328.0
	
	# Inicializar Barra de Vida
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current_health
		_configurar_estilo_barra_vida()
	if boss_hud:
		boss_hud.visible = activo
	
	combo_timer.timeout.connect(_on_combo_timeout)
	desperation_timer.timeout.connect(_end_desperation)
	$Pivot/BossHitbox.body_entered.connect(_on_sword_hit)
	if hitbox_col:
		hitbox_col.disabled = true

func _physics_process(delta):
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
	if not activo:
		if hitbox_col:
			hitbox_col.disabled = true
		if not is_on_floor() or air_grace_period > 0:
			velocity.y += gravity * gravity_multiplier * delta
		else:
			velocity.x = 0
			playback.travel("idle")
		move_and_slide()
		return

	if current_state in [State.DEAD, State.DESPERATION]:
		if hitbox_col:
			hitbox_col.disabled = true
		move_and_slide()
		return
		
	# Aplicar gravedad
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
			velocity.x = move_toward(velocity.x, 0, speed)
			
			# Respaldo de detección por si el jugador perdió/recuperó colisión dentro del área
			if not player_ref and $PlayerDetector.has_overlapping_bodies():
				for body in $PlayerDetector.get_overlapping_bodies():
					if body.is_in_group("player"):
						player_ref = body
						break
				
			if not is_on_floor():
				if velocity.y < 0:
					playback.travel("jumping")
				elif velocity.y > 10.0:
					playback.travel("falling")
			else:
				playback.travel("idle")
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
				
				var dist_x = abs(player_ref.global_position.x - global_position.x)
				var height_diff = global_position.y - player_ref.global_position.y
				
				if is_on_floor():
					# Si el jugador está elevado sobre una plataforma/obstáculo, salta a atacarlo
					if dist_x < 70 and height_diff > 45:
						start_jump_attack()
					elif dist_x < 38:
						start_combo()
					
		State.DASH_WINDUP:
			velocity.x = move_toward(velocity.x, 0, speed)
			dash_windup_timer -= delta
			if dash_windup_timer <= 0.0:
				_iniciar_dash_attack()

		State.TELEPORT_IN:
			_verificar_dano_contacto_teleport()
			dash_windup_timer -= delta
			if dash_windup_timer <= 0.0:
				_iniciar_dash_attack()
			
		State.DASH_ATTACK:
			velocity.x = facing_direction * dash_speed
			dash_attack_timer -= delta
			if anim:
				anim.animation = &"attack1"
				anim.frame = 3
				anim.offset = Vector2(23.6, -3.415)
			if (is_on_wall() and dash_attack_timer < 0.45) or dash_attack_timer <= 0.0:
				end_action()

		State.PROJECTILE_ATTACK:
			velocity.x = move_toward(velocity.x, 0, speed)
			if not projectile_spawned and anim and anim.animation == &"attack2" and anim.frame >= 3:
				_disparar_proyectil()
		
		State.JUMP_ATTACK:
			if velocity.y < 0:
				playback.travel("jumping")
			else:
				playback.travel("falling")
				
			if is_on_floor() and velocity.y >= 0:
				end_action()

		State.HURT:
			hurt_stun_timer -= delta
			if not is_on_floor() or air_grace_period > 0:
				# Mientras esté en el aire no puede recuperarse ni actuar
				hurt_stun_timer = max(hurt_stun_timer, 0.15)
				velocity.x = move_toward(velocity.x, 0, 200 * delta)
				if velocity.y > 10.0 and hurt_stun_timer <= 0.16:
					playback.travel("falling")
			else:
				velocity.x = move_toward(velocity.x, 0, 600 * delta)
				if hurt_stun_timer <= 0.0:
					end_action()

	_actualizar_sincronizacion_hitbox()
	move_and_slide()
	if activo:
		global_position.x = clampf(global_position.x, arena_min_x, arena_max_x)
		if global_position.y < arena_top_y + 24.0:
			global_position.y = arena_top_y + 24.0
			velocity.y = maxf(velocity.y, 0.0)

func _actualizar_sincronizacion_hitbox() -> void:
	if not hitbox_col:
		return
	var debe_estar_activa := false
	if activo:
		if current_state == State.DASH_ATTACK:
			debe_estar_activa = true
		elif current_state == State.COMBO and anim:
			if anim.animation in [&"attack1", &"attack2", &"attack3"] and anim.frame in [3, 4]:
				debe_estar_activa = true
	hitbox_col.disabled = not debe_estar_activa

func _is_animation_playing(anim_name: String) -> bool:
	return playback.get_current_node() == anim_name

func _configurar_estilo_barra_vida() -> void:
	if not health_bar:
		return
	var bar_box = health_bar.get_parent() as Control
	if bar_box:
		bar_box.offset_left = -280.0
		bar_box.offset_right = 280.0
		var lbl_nombre = bar_box.get_node_or_null("BossName") as Label
		if lbl_nombre:
			lbl_nombre.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
			lbl_nombre.add_theme_constant_override("outline_size", 4)
	
	health_bar.custom_minimum_size = Vector2(560, 22)
	
	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.1, 0.05, 0.15, 0.92)
	estilo_fondo.border_color = Color(0.22, 0.08, 0.32, 1.0)
	estilo_fondo.set_border_width_all(3)
	estilo_fondo.set_corner_radius_all(4)
	
	var estilo_relleno := StyleBoxFlat.new()
	estilo_relleno.bg_color = Color(0.62, 0.18, 0.88, 1.0)
	estilo_relleno.border_color = Color(0.82, 0.45, 1.0, 1.0)
	estilo_relleno.set_border_width_all(2)
	estilo_relleno.set_corner_radius_all(4)
	
	health_bar.add_theme_stylebox_override("background", estilo_fondo)
	health_bar.add_theme_stylebox_override("fill", estilo_relleno)

# --- IA Y DECISIONES (Todos los ataques integrados) ---
func decide_next_action():
	if not player_ref: return
	
	var distance = abs(player_ref.global_position.x - global_position.x)
	var height_diff = global_position.y - player_ref.global_position.y
	var rand = randf()
	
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
			start_teleport("behind", true)
	elif distance > 42:
		if rand < 0.35:
			start_jump_attack()
		elif rand < 0.55:
			start_projectile_attack()
		else:
			current_state = State.APPROACH
	else:
		start_combo()

# --- COMBOS INTELIGENTES ---
func start_combo():
	velocity.x = 0
	combo_step = 1
	current_state = State.COMBO
	hitbox_col.disabled = true
	playback.start("attack1", true)
	anim_tree.advance(0.0)
	play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", 0.95, -2.5)

func evaluate_combo_continuation():
	if combo_step == 3:
		current_state = State.PUNISHABLE
		hitbox_col.disabled = true
		hitbox_col.set_deferred("disabled", true)
		playback.start("idle", true)
		anim_tree.advance(0.0)
		combo_timer.start(1.1)
		return

	if not player_ref:
		end_action()
		return
		
	facing_direction = sign(player_ref.global_position.x - global_position.x)
	if facing_direction == 0: facing_direction = 1
	
	var distance = abs(player_ref.global_position.x - global_position.x)
	if distance > 60:
		end_action()
		return
		
	if combo_step == 1:
		combo_step = 2
		hitbox_col.disabled = true
		playback.start("attack2", true)
		anim_tree.advance(0.0)
		play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", 1.08, -2.5)
	elif combo_step == 2:
		combo_step = 3
		hitbox_col.disabled = true
		playback.start("attack3", true)
		anim_tree.advance(0.0)
		play_enemy_sfx("res://SFX/Blade Swing Noise Slice 02.wav", 1.0, -2.0)

func _on_combo_timeout():
	if current_state == State.PUNISHABLE:
		current_state = State.IDLE

func end_action():
	hitbox_col.disabled = true
	hitbox_col.set_deferred("disabled", true)
	if anim_tree and not anim_tree.active:
		anim_tree.active = true
	playback.start("idle", true)
	anim_tree.advance(0.0)
	
	if player_ref:
		current_state = State.PUNISHABLE
		combo_timer.start(0.45)
	else:
		current_state = State.IDLE

# --- ATAQUES ESPECIALES ---
func start_jump_attack():
	current_state = State.JUMP_ATTACK
	hitbox_col.disabled = true
	velocity.y = -500.0
	playback.travel("jumping")
	play_enemy_sfx("res://SFX/MOVEActv_Medium_HA_WHOOSH_17.wav", 1.15, -3.5)
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0: facing_direction = 1
		velocity.x = facing_direction * (speed * 1.5)

func start_dash_attack():
	current_state = State.DASH_WINDUP
	dash_windup_timer = dash_windup_duration
	hitbox_col.disabled = true
	velocity.x = 0
	playback.start("defend", true)
	anim_tree.advance(0.0)
	play_enemy_sfx("res://SFX/Blade Metal Impact Recoil 01.wav", 1.0, -3.0)
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0: facing_direction = 1

func start_projectile_attack():
	current_state = State.PROJECTILE_ATTACK
	velocity.x = 0
	projectile_spawned = false
	hitbox_col.disabled = true
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0: facing_direction = 1
	playback.start("attack2", true)
	anim_tree.advance(0.0)

func _disparar_proyectil() -> void:
	if projectile_spawned:
		return
	projectile_spawned = true
	play_enemy_sfx("res://SFX/Blade Swing Noise Slice 02.wav", 1.05, -2.5)
	
	if slash_scene:
		var slash = slash_scene.instantiate()
		slash.global_position = global_position + Vector2(32 * facing_direction, -6)
		if "direction" in slash:
			slash.direction = facing_direction
		get_tree().current_scene.add_child(slash)

# --- TELETRANSPORTE ---
func start_teleport(type: String, mid_combo: bool = false):
	current_state = State.TELEPORT_OUT
	velocity = Vector2.ZERO
	hitbox_col.disabled = true
	hitbox_col.set_deferred("disabled", true)
	if anim_tree and not anim_tree.active:
		anim_tree.active = true
	playback.start("teleport1", true)
	anim_tree.advance(0.0)
	play_enemy_sfx("res://SFX/15_human_dash_1.wav", 0.72, -3.5)
	
	teleport_target_pos = global_position
	if player_ref:
		var dir_to_player = sign(player_ref.global_position.x - global_position.x)
		if dir_to_player == 0:
			dir_to_player = 1
		if type == "behind":
			teleport_target_pos = Vector2(player_ref.global_position.x + dir_to_player * 40.0, global_position.y)
		elif type == "front":
			teleport_target_pos = Vector2(player_ref.global_position.x - dir_to_player * 40.0, global_position.y)
	
	if type == "retreat":
		teleport_target_pos.x = arena_max_x - 40.0 if global_position.x < arena_center_x else arena_min_x + 40.0
		teleport_target_pos.y = arena_floor_y
		
	teleport_target_pos.x = clampf(teleport_target_pos.x, arena_min_x + 12.0, arena_max_x - 12.0)
	teleport_target_pos.y = clampf(teleport_target_pos.y, arena_top_y + 48.0, arena_floor_y)
	next_state_after_teleport = State.COMBO if mid_combo else State.IDLE

# --- DESPERATION MOVE ---
func trigger_desperation():
	get_tree().call_group("luz_boss", "activar_fase_2")
	desperation_triggered = true
	current_state = State.DESPERATION
	hitbox_col.disabled = true
	hitbox_col.set_deferred("disabled", true)
	activate_invulnerability(6.0)
	
	var hover_y := clampf(arena_floor_y - 140.0, arena_top_y + 64.0, arena_floor_y - 60.0)
	global_position = Vector2(arena_center_x, hover_y)
	velocity = Vector2.ZERO
	if anim_tree and not anim_tree.active:
		anim_tree.active = true
	playback.start("defend", true)
	anim_tree.advance(0.0)
	
	desperation_timer.start(6.0)
	spawn_screen_cuts()

func spawn_screen_cuts():
	if current_state != State.DESPERATION: return
	
	if screen_cut_scene and player_ref:
		var cut = screen_cut_scene.instantiate()
		var random_offset = Vector2(randf_range(-150, 150), randf_range(-100, 100))
		cut.global_position = player_ref.global_position + random_offset
		cut.add_to_group("cortes_desperation")
		get_tree().current_scene.add_child(cut)
		play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", randf_range(0.95, 1.2), -4.0)
	
	await get_tree().create_timer(0.4).timeout
	if current_state == State.DESPERATION:
		spawn_screen_cuts()

func _limpiar_cortes_desperation() -> void:
	for corte in get_tree().get_nodes_in_group("cortes_desperation"):
		if is_instance_valid(corte):
			corte.queue_free()
	var escena := get_tree().current_scene
	if escena:
		for hijo in escena.get_children():
			if is_instance_valid(hijo) and hijo.get_script():
				var ruta: String = hijo.get_script().resource_path
				if ruta.ends_with("screen_cut.gd") or ruta.ends_with("projectile_slash.gd"):
					hijo.queue_free()

func _end_desperation():
	if current_state == State.DEAD: return
	end_action()

# --- SISTEMA DE DAÑO, BARRA DE VIDA Y ANTI-COMBO ---
func activate_invulnerability(duration: float = invuln_duration):
	is_invulnerable = true
	invuln_timer = duration

func _on_sword_hit(body):
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(20)

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, gravity_mult: float = 1.0) -> bool:
	# Ignorar daño si está invulnerable, teletransportándose, en ultimate o muerto
	if is_invulnerable or current_state in [State.TELEPORT_OUT, State.TELEPORT_IN, State.DESPERATION, State.DEAD]:
		return false
		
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
		trigger_desperation()
		return true
		
	if current_health <= 0:
		_ejecutar_muerte()
	elif combo_limit_reached:
		# Rompe el combo del jugador teletransportándose lejos con invulnerabilidad activa
		gravity_multiplier = 1.0
		air_grace_period = 0.0
		if float_timer:
			float_timer.stop()
		start_teleport("retreat", false)
	else:
		# Siempre es interrumpible (sin super armadura); el anti-combo sigue controlando el escape
		current_state = State.HURT
		hurt_stun_timer = 0.35
		combo_timer.stop()
		hitbox_col.disabled = true
		hitbox_col.set_deferred("disabled", true)
		if anim_tree and not anim_tree.active:
			anim_tree.active = true
		playback.start("hurt", true)
		anim_tree.advance(0.0)
	return true
	
func _ejecutar_muerte() -> void:
	get_tree().call_group("luz_boss", "restaurar_luz")
	current_state = State.DEAD
	is_invulnerable = false
	pivot.modulate = Color(1, 1, 1, 1)
	velocity = Vector2.ZERO
	
	_limpiar_cortes_desperation()
	desperation_timer.stop()
	combo_timer.stop()
	
	hitbox_col.disabled = true
	hitbox_col.set_deferred("disabled", true)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if has_node("Hurtbox/CollisionShape2D"):
		$Hurtbox/CollisionShape2D.set_deferred("disabled", true)
	if boss_hud:
		boss_hud.visible = false
	
	# Desactivamos el AnimationTree para controlar manualmente la secuencia visual de muerte
	anim_tree.active = false
	if anim_player.has_animation("hurt"):
		anim_player.play("hurt")
	elif anim:
		anim.play("hurt")
	
	play_enemy_sfx("res://SFX/Blade Metal Impact Recoil 01.wav", 0.75, -1.0)
	
	# Espera a que termine la animación de golpe y lo deja arrodillado en el último frame mientras se desvanece
	await get_tree().create_timer(0.35).timeout
	if anim_player.is_playing():
		anim_player.pause()
	if anim:
		anim.pause()
		anim.frame = 2
	
	var tween = create_tween()
	tween.tween_property(pivot, "modulate:a", 0.0, 1.4)
	await tween.finished
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ResourceLoader.exists(escena_victoria):
		get_tree().change_scene_to_file(escena_victoria)
	else:
		queue_free()

# --- DETECCIÓN Y ACTIVACIÓN DEL JEFE ---
func activar_boss(p_ref: Node2D = null, x_min: float = -1.0, x_max: float = -1.0, y_min: float = -1.0) -> void:
	if x_min > 0 and x_max > 0:
		arena_min_x = x_min + 32.0
		arena_max_x = x_max - 32.0
		arena_center_x = (x_min + x_max) * 0.5
	if y_min >= 0.0:
		arena_top_y = y_min
	if is_on_floor():
		arena_floor_y = global_position.y

	activo = true
	if boss_hud:
		boss_hud.visible = true
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current_health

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
		_teleport_contact_hit = false
		_orientar_hacia_jugador()
		hitbox_col.disabled = true
		playback.start("teleport2", true)
		anim_tree.advance(0.0)
		play_enemy_sfx("res://SFX/15_human_dash_1.wav", 1.35, -5.5)
		_verificar_dano_contacto_teleport()
	elif current_state == State.TELEPORT_IN:
		if next_state_after_teleport == State.COMBO:
			_orientar_hacia_jugador()
			current_state = State.COMBO
			combo_step = 1
			hitbox_col.disabled = true
			playback.start("attack1", true)
			anim_tree.advance(0.0)
			play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", 0.95, -2.5)
		else:
			end_action()
	elif current_state == State.DASH_WINDUP:
		call_deferred("_iniciar_dash_attack")
	elif current_state == State.PROJECTILE_ATTACK:
		if not projectile_spawned:
			_disparar_proyectil()
		end_action()
	elif current_state == State.HURT:
		if not is_on_floor() or air_grace_period > 0:
			playback.travel("falling")

func _iniciar_dash_attack() -> void:
	if current_state != State.DASH_WINDUP:
		return
	current_state = State.DASH_ATTACK
	dash_attack_timer = 0.5
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0:
			facing_direction = 1
	pivot.scale.x = facing_direction
	# Pausamos AnimationTree durante la arremetida para que no desactive la hitbox ni reinicie el frame
	if anim_tree:
		anim_tree.active = false
	if anim:
		anim.animation = &"attack1"
		anim.frame = 3
		anim.offset = Vector2(23.6, -3.415)
	hitbox_col.disabled = false
	play_enemy_sfx("res://SFX/MOVEActv_Medium_HA_WHOOSH_17.wav", 0.68, -1.0)

func _orientar_hacia_jugador() -> void:
	if player_ref:
		var dx: float = player_ref.global_position.x - global_position.x
		facing_direction = -1 if dx < 0.0 else 1
		if pivot:
			pivot.scale.x = facing_direction

func _verificar_dano_contacto_teleport() -> void:
	if _teleport_contact_hit or not player_ref or not is_instance_valid(player_ref):
		return
	var dx: float = absf(player_ref.global_position.x - global_position.x)
	var dy: float = absf((player_ref.global_position.y + 31.0) - global_position.y)
	if dx <= 25.0 and dy <= 20.0 and player_ref.has_method("take_damage"):
		_teleport_contact_hit = true
		if "last_attacker_position" in player_ref:
			player_ref.last_attacker_position = global_position
		player_ref.take_damage(teleport_contact_damage)

func _on_player_detector_body_exited(body):
	if body.is_in_group("player") and not activo:
		player_ref = null
		if current_state in [State.APPROACH, State.IDLE]:
			end_action()
