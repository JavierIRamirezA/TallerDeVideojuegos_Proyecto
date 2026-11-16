extends EnemyBase

# --- CONFIGURACIÓN ---
@export var dash_speed: float = 600.0
@export var boss_max_health: int = 500

# Límites de la arena del jefe
@export var arena_center_x: float = 3328.0
@export var arena_min_x: float = 3104.0
@export var arena_max_x: float = 3552.0
@export var slash_scene: PackedScene
@export var screen_cut_scene: PackedScene
@export var activo: bool = false
@export_file("*.tscn") var escena_victoria: String = "res://scenes/victory_screen.tscn"

# --- SISTEMA ANTI-COMBO E INVULNERABILIDAD ---
@export_group("Anti-Combo")
@export var max_hits_before_invuln: int = 4
@export var max_damage_before_invuln: float = 65.0
@export var invuln_duration: float = 3.0
@export var combo_reset_delay: float = 2.0

# --- VARIABLES INTERNAS ---
var facing_direction: int = -1
var desperation_triggered: bool = false
var teleport_target_pos: Vector2 = Vector2.ZERO
var combo_step: int = 0
var next_state_after_teleport = State.IDLE
var dash_attack_timer: float = 0.0
var projectile_spawned: bool = false
var arena_floor_y: float = 0.0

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

@onready var boss_hud = get_node_or_null("BossHUD")
@onready var health_bar = get_node_or_null("BossHUD/Container/BarBox/BossHealthBar")

func _ready():
	max_health = boss_max_health
	super._ready()
	
	add_to_group("boss")
	arena_floor_y = global_position.y
	
	if get_tree().current_scene:
		activo = get_tree().current_scene.find_child("TriggerBoss", true, false) == null
	
	if global_position.x < 2000.0 and arena_min_x > 2000.0:
		arena_min_x = global_position.x - 600.0
		arena_max_x = global_position.x + 200.0
		arena_center_x = (arena_min_x + arena_max_x) * 0.5
	elif arena_max_x <= 1000.0:
		arena_min_x = 3104.0
		arena_max_x = 3552.0
		arena_center_x = 3328.0
	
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
	if current_state == State.DEAD:
		return

	if is_on_floor():
		arena_floor_y = global_position.y

	# Gestión de invulnerabilidad y parpadeo
	if is_invulnerable:
		invuln_timer -= delta
		pivot.modulate = Color(0.6, 0.9, 1.0, 0.45) if Engine.get_frames_drawn() % 6 < 3 else Color(1, 1, 1, 0.85)
		if invuln_timer <= 0.0:
			is_invulnerable = false
			pivot.modulate = Color(1, 1, 1, 1)

	if combo_reset_timer > 0.0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0.0:
			combo_hits_received = 0
			combo_damage_received = 0.0

	if air_grace_period > 0:
		air_grace_period -= delta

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

	if current_state == State.DESPERATION:
		if hitbox_col:
			hitbox_col.disabled = true
		velocity = Vector2.ZERO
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

	if facing_direction != 0 and current_state != State.HURT:
		pivot.scale.x = facing_direction

	match current_state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0, speed)
			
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
					if dist_x < 75 and height_diff > 50:
						start_jump_attack()
					elif dist_x <= 58:
						start_combo()
					
		State.DASH_WINDUP:
			velocity.x = move_toward(velocity.x, 0, speed)
			
		State.DASH_ATTACK:
			velocity.x = facing_direction * dash_speed
			dash_attack_timer -= delta
			if anim:
				anim.animation = &"attack1"
				anim.frame = 3
				anim.offset = Vector2(23.6, -3.415)
			if is_on_wall() or dash_attack_timer <= 0.0:
				end_action()

		State.PROJECTILE_ATTACK:
			velocity.x = move_toward(velocity.x, 0, speed)
			if not projectile_spawned and anim and anim.animation == &"attack2" and anim.frame >= 3:
				_disparar_slash()
		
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

func _actualizar_sincronizacion_hitbox() -> void:
	if not hitbox_col:
		return
	var debe_estar_activa := false
	if activo and current_state != State.DEAD:
		if current_state == State.DASH_ATTACK:
			debe_estar_activa = true
		elif current_state == State.COMBO and anim:
			if anim.animation in [&"attack1", &"attack2", &"attack3"] and anim.frame in [3, 4]:
				debe_estar_activa = true
	hitbox_col.disabled = not debe_estar_activa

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

# --- IA Y DECISIONES ---
func decide_next_action():
	if not player_ref: return
	
	var distance = abs(player_ref.global_position.x - global_position.x)
	var height_diff = global_position.y - player_ref.global_position.y
	var rand = randf()
	
	# Si el jugador está saltando justo encima
	if height_diff > 55 and distance < 95:
		start_jump_attack()
		return
	
	# Rango de espada (<= 65 px): SIEMPRE ejecuta el combo de 3 cortes
	if distance <= 65:
		start_combo()
	# Rango medio (66 a 170 px): Corre directo hacia ti para pegarte combo (75% de las veces)
	elif distance <= 170:
		if rand < 0.75:
			current_state = State.APPROACH
		elif rand < 0.90:
			start_dash_attack()
		else:
			start_jump_attack()
	# Rango lejano (> 170 px): Lanza slash, hace dash o se teletransporta directo a atacarte
	else:
		if rand < 0.45:
			start_projectile_attack()
		elif rand < 0.80:
			start_dash_attack()
		else:
			start_teleport("behind", true)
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
	if current_state == State.DEAD:
		return
	hitbox_col.disabled = true
	hitbox_col.set_deferred("disabled", true)
	playback.start("idle", true)
	anim_tree.advance(0.0)
	
	if player_ref:
		current_state = State.PUNISHABLE
		combo_timer.start(0.45)
	else:
		current_state = State.IDLE

# --- ATAQUES ESPECIALES (SLASH A DISTANCIA) ---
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

func _disparar_slash() -> void:
	if projectile_spawned:
		return
	projectile_spawned = true
	play_enemy_sfx("res://SFX/Blade Swing Noise Slice 02.wav", 1.05, -2.5)
	if slash_scene:
		var slash = slash_scene.instantiate()
		slash.global_position = global_position + Vector2(28 * facing_direction, -4)
		if "direction" in slash:
			slash.direction = facing_direction
		get_tree().current_scene.add_child(slash)

# --- TELETRANSPORTE ---
func start_teleport(type: String, mid_combo: bool = false):
	current_state = State.TELEPORT_OUT
	velocity = Vector2.ZERO
	hitbox_col.disabled = true
	hitbox_col.set_deferred("disabled", true)
	playback.start("teleport1", true)
	anim_tree.advance(0.0)
	play_enemy_sfx("res://SFX/Blade Recall Magic 02.wav", 1.0, -3.5)
	
	teleport_target_pos = global_position
	if player_ref:
		var dir_to_player = sign(player_ref.global_position.x - global_position.x)
		if dir_to_player == 0:
			dir_to_player = 1
		if type == "behind":
			teleport_target_pos = Vector2(player_ref.global_position.x - dir_to_player * 36.0, arena_floor_y)
		elif type == "front":
			teleport_target_pos = Vector2(player_ref.global_position.x + dir_to_player * 36.0, arena_floor_y)
	
	if type == "retreat":
		teleport_target_pos.x = arena_max_x - 40.0 if global_position.x < arena_center_x else arena_min_x + 40.0
		teleport_target_pos.y = arena_floor_y
		
	teleport_target_pos.x = clamp(teleport_target_pos.x, arena_min_x, arena_max_x)
	next_state_after_teleport = State.COMBO if mid_combo else State.IDLE
# --- DESPERATION MOVE (CON AVISO Y LIMPIEZA AL TERMINAR) ---
func trigger_desperation():
	desperation_triggered = true
	current_state = State.DESPERATION
	hitbox_col.set_deferred("disabled", true)
	activate_invulnerability(6.0)
	
	# Flota en el centro superior de la arena visible
	global_position = Vector2(arena_center_x, arena_floor_y - 110.0)
	velocity = Vector2.ZERO
	playback.start("defend", true)
	anim_tree.advance(0.0)
	play_enemy_sfx("res://SFX/Blade Recall Magic 02.wav", 0.85, -1.5)
	
	desperation_timer.start(6.0)
	spawn_screen_cuts()

func spawn_screen_cuts():
	if current_state != State.DESPERATION:
		return
	
	if screen_cut_scene and player_ref:
		var cut = screen_cut_scene.instantiate()
		# Targetea el centro del cuerpo del jugador (con ligera desviación en X para poder esquivar)
		var target_x = clamp(player_ref.global_position.x + randf_range(-45.0, 45.0), arena_min_x + 30.0, arena_max_x - 30.0)
		var target_y = player_ref.global_position.y - 18.0
		cut.global_position = Vector2(target_x, target_y)
		get_tree().current_scene.add_child(cut)
		play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", randf_range(0.95, 1.2), -4.0)
	
	await get_tree().create_timer(0.55).timeout
	if current_state == State.DESPERATION:
		spawn_screen_cuts()

func _limpiar_cortes_desperation() -> void:
	for cut in get_tree().get_nodes_in_group("boss_screen_cuts"):
		if is_instance_valid(cut):
			cut.queue_free()

func _end_desperation():
	_limpiar_cortes_desperation()
	if current_state == State.DEAD:
		return
	is_invulnerable = false
	pivot.modulate = Color(1, 1, 1, 1)
	# Baja al suelo en el centro antes de retomar el combate
	global_position = Vector2(arena_center_x, arena_floor_y)
	end_action()

# --- SISTEMA DE DAÑO, MUERTE, BARRA DE VIDA Y ANTI-COMBO ---
func activate_invulnerability(duration: float = invuln_duration):
	is_invulnerable = true
	invuln_timer = duration

func _on_sword_hit(body):
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(20)

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, gravity_mult: float = 1.0) -> void:
	# Si está invulnerable, en teletransporte, en ultimate o muerto, ignora daño y knockback (hiper-armadura)
	if is_invulnerable or current_state in [State.TELEPORT_OUT, State.TELEPORT_IN, State.DESPERATION, State.DEAD]:
		return
		
	current_health = max(0, current_health - int(amount))
	
	if health_bar:
		health_bar.value = current_health
	
	# Acumula golpes y daño recibido en la ráfaga actual
	combo_hits_received += 1
	combo_damage_received += amount
	combo_reset_timer = combo_reset_delay
	
	var combo_limit_reached = (combo_hits_received >= max_hits_before_invuln) or (combo_damage_received >= max_damage_before_invuln)
	
	# Si bajó del 30% de vida, entra directo a Desperation con invulnerabilidad
	if current_health <= (max_health * 0.3) and not desperation_triggered and current_health > 0:
		combo_hits_received = 0
		combo_damage_received = 0.0
		trigger_desperation()
		return
		
	if current_health <= 0:
		_ejecutar_muerte()
		return

	if combo_limit_reached:
		# Reinicia contadores y activa invulnerabilidad con hiper-armadura
		combo_hits_received = 0
		combo_damage_received = 0.0
		activate_invulnerability(invuln_duration)
		
		# Cancela cualquier aturdimiento o gravedad flotante para contraatacar al instante
		velocity = Vector2.ZERO
		gravity_multiplier = 1.0
		air_grace_period = 0.0
		combo_timer.stop()
		if float_timer:
			float_timer.stop()
			
		if player_ref:
			facing_direction = sign(player_ref.global_position.x - global_position.x)
			if facing_direction == 0:
				facing_direction = 1
		
		# 35% probabilidad de TP ofensivo a tu espalda; 65% de golpearte ahí mismo siendo invulnerable
		if randf() < 0.35:
			start_teleport("behind", true)
		elif not is_on_floor() or (player_ref and (global_position.y - player_ref.global_position.y) > 45.0):
			start_jump_attack()
		else:
			start_combo()
		return

	# Si aún no llega al límite del combo, aplica knockback normal y estado HURT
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

	current_state = State.HURT
	hurt_stun_timer = 0.35
	combo_timer.stop()
	hitbox_col.disabled = true
	hitbox_col.set_deferred("disabled", true)
	playback.start("hurt", true)
	anim_tree.advance(0.0)
	
func _ejecutar_muerte() -> void:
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
	
	if ResourceLoader.exists(escena_victoria):
		get_tree().change_scene_to_file(escena_victoria)
	else:
		queue_free()

# --- DETECCIÓN Y ACTIVACIÓN DEL JEFE ---
func activar_boss(p_ref: Node2D = null, x_min: float = -1.0, x_max: float = -1.0) -> void:
	if x_min > 0 and x_max > 0:
		arena_min_x = x_min + 32.0
		arena_max_x = x_max - 32.0
		arena_center_x = (x_min + x_max) * 0.5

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
	if current_state == State.DEAD:
		return
	if current_state == State.COMBO:
		evaluate_combo_continuation()
	elif current_state == State.TELEPORT_OUT:
		global_position = teleport_target_pos
		current_state = State.TELEPORT_IN
		hitbox_col.disabled = true
		playback.start("teleport2", true)
		anim_tree.advance(0.0)
	elif current_state == State.TELEPORT_IN:
		if next_state_after_teleport == State.COMBO:
			current_state = State.COMBO
			combo_step = 1
			hitbox_col.disabled = true
			playback.start("attack1", true)
			anim_tree.advance(0.0)
			play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", 0.95, -2.5)
		else:
			end_action()
	elif current_state == State.DASH_WINDUP:
		current_state = State.DASH_ATTACK
		dash_attack_timer = 0.5
		if player_ref:
			facing_direction = sign(player_ref.global_position.x - global_position.x)
			if facing_direction == 0: facing_direction = 1
		playback.start("attack1", true)
		anim_tree.advance(0.5)
		if anim:
			anim.animation = &"attack1"
			anim.frame = 3
			anim.offset = Vector2(23.6, -3.415)
		hitbox_col.disabled = false
		play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", 1.12, -1.5)
	elif current_state == State.PROJECTILE_ATTACK:
		if not projectile_spawned:
			_disparar_slash()
		end_action()
	elif current_state == State.HURT:
		if not is_on_floor() or air_grace_period > 0:
			playback.travel("falling")

func _on_player_detector_body_exited(body):
	if body.is_in_group("player") and not activo:
		player_ref = null
		if current_state in [State.APPROACH, State.IDLE]:
			end_action()
