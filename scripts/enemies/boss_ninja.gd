extends EnemyBase

# --- CONFIGURACIÓN ---
@export var dash_speed: float = 1000.0
@export var dash_windup_duration: float = 0.50
@export var teleport_contact_damage: int = 25
@export var boss_max_health: int = 750 # Vida específica del jefe

@export_group("Audio Teletransporte")
@export_range(0.0, 3.0, 0.01, "suffix:s") var tp_sfx_inicio_salida: float = 0.0
@export_range(0.0, 3.0, 0.01, "suffix:s") var tp_sfx_fin_salida: float = 0.0
@export_range(0.0, 3.0, 0.01, "suffix:s") var tp_sfx_inicio_entrada: float = 0.0
@export_range(0.0, 3.0, 0.01, "suffix:s") var tp_sfx_fin_entrada: float = 0.0

@export_group("Audio Ataques")
@export_range(0.0, 3.0, 0.01, "suffix:s") var dash_sfx_inicio: float = 0.0
@export_range(0.0, 3.0, 0.01, "suffix:s") var dash_sfx_fin: float = 0.0
@export_range(0.0, 3.0, 0.01, "suffix:s") var proj_sfx_inicio: float = 0.0
@export_range(0.0, 3.0, 0.01, "suffix:s") var proj_sfx_fin: float = 0.0

@export_group("Audio Muerte")
@export_range(0.0, 6.0, 0.01, "suffix:s") var muerte_sfx_inicio: float = 0.0
@export_range(0.0, 6.0, 0.01, "suffix:s") var muerte_sfx_fin: float = 0.0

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
@export var max_hits_before_invuln: int = 15 # Golpes seguidos antes de activar escudo/escape
@export var max_damage_before_invuln: float = 100.0 # Daño seguido antes de activar invulnerabilidad
@export var invuln_duration: float = 4.0 # Segundos de invulnerabilidad
@export var combo_reset_delay: float = 2.2 # Tiempo sin recibir golpes para reiniciar contador

# --- VARIABLES INTERNAS ---
var facing_direction: int = -1
var desperation_triggered: bool = false
var teleport_target_pos: Vector2 = Vector2.ZERO
var combo_step: int = 0
var next_state_after_teleport = State.IDLE
var dash_attack_timer: float = 0.0
var dash_ghost_timer: float = 0.0
var projectile_windup_timer: float = 0.0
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

# Referencias seguras a la barra de vida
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
				if facing_direction == 0:
					facing_direction = 1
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
			if anim_tree:
				anim_tree.advance(delta * 1.2)
			dash_windup_timer -= delta * 2.5
			if dash_windup_timer <= 0.0:
				_iniciar_dash_attack()
			
		State.DASH_ATTACK:
			velocity.x = facing_direction * dash_speed
			dash_attack_timer -= delta
			dash_ghost_timer -= delta
			if anim:
				anim.animation = &"attack1"
				anim.frame = 3
				anim.offset = Vector2(23.6, -3.415)
			if dash_ghost_timer <= 0.0:
				_spawn_dash_ghost()
				dash_ghost_timer = 0.04
			if (is_on_wall() and dash_attack_timer < 0.45) or dash_attack_timer <= 0.0:
				end_action()

		State.PROJECTILE_ATTACK:
			velocity.x = move_toward(velocity.x, 0, speed)
			if projectile_windup_timer > 0.0:
				projectile_windup_timer -= delta
				if anim:
					anim.frame = 1
			elif not projectile_spawned and anim and anim.animation == &"attack2" and anim.frame >= 3:
				_disparar_proyectil()
		
		State.JUMP_ATTACK:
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
		if current_state in [State.DASH_ATTACK, State.JUMP_ATTACK]:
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
	var pixel_font: Font = null
	var font_path := "res://Fuentes/PressStart2P-Regular.ttf"
	if ResourceLoader.exists(font_path):
		pixel_font = load(font_path) as Font
	
	if bar_box:
		bar_box.offset_left = -220.0
		bar_box.offset_right = 220.0
		bar_box.offset_top = 12.0
		bar_box.add_theme_constant_override("separation", 6)
		
		var lbl_nombre = bar_box.get_node_or_null("BossName") as Label
		if lbl_nombre:
			lbl_nombre.text = "SHADOW NINJA"
			if pixel_font:
				lbl_nombre.add_theme_font_override("font", pixel_font)
			lbl_nombre.add_theme_font_size_override("font_size", 18)
			lbl_nombre.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
			lbl_nombre.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
			lbl_nombre.add_theme_constant_override("outline_size", 7)
			lbl_nombre.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
			lbl_nombre.add_theme_constant_override("shadow_offset_x", 3)
			lbl_nombre.add_theme_constant_override("shadow_offset_y", 3)
			
			# Shader de degradado escalonado de 4 bandas (idéntico al estilo de COMBO)
			var title_shader := Shader.new()
			title_shader.code = """
shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.95, 0.65, 1.0, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.55, 0.12, 0.88, 1.0);
uniform float text_height = 20.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec4 tex_col = texture(TEXTURE, UV);
	// Mantener el contorno y la sombra negros intactos
	if (COLOR.r < 0.25 && COLOR.g < 0.25 && COLOR.b < 0.25) {
		COLOR = vec4(COLOR.rgb, tex_col.a * COLOR.a);
	} else {
		float t = clamp(local_pos.y / max(text_height, 1.0), 0.0, 1.0);
		float band = floor(t * 4.0) / 3.0;
		vec3 grad = mix(top_color.rgb, bottom_color.rgb, band);
		COLOR = vec4(grad, tex_col.a * COLOR.a);
	}
}
"""
			var title_mat := ShaderMaterial.new()
			title_mat.shader = title_shader
			lbl_nombre.material = title_mat
	
	health_bar.custom_minimum_size = Vector2(440, 18)
	
	# Contorno negro puro + sombra desplazada arcade
	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.05, 0.05, 0.08, 0.55)
	estilo_fondo.border_color = Color(0.0, 0.0, 0.0, 1.0)
	estilo_fondo.set_border_width_all(2)
	estilo_fondo.set_corner_radius_all(0)
	estilo_fondo.shadow_color = Color(0.0, 0.0, 0.0, 0.75)
	estilo_fondo.shadow_size = 1
	estilo_fondo.shadow_offset = Vector2(2, 2)
	
	var estilo_relleno := StyleBoxFlat.new()
	estilo_relleno.bg_color = Color(0.75, 0.25, 1.0, 1.0)
	estilo_relleno.border_color = Color(0.0, 0.0, 0.0, 1.0)
	estilo_relleno.set_border_width_all(2)
	estilo_relleno.set_corner_radius_all(0)
	
	health_bar.add_theme_stylebox_override("background", estilo_fondo)
	health_bar.add_theme_stylebox_override("fill", estilo_relleno)
	
	var boss_shader := Shader.new()
	boss_shader.code = """
shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.85, 0.35, 1.0, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.38, 0.06, 0.68, 1.0);
uniform vec4 pulse_color : source_color = vec4(1.0, 0.85, 1.0, 1.0);
uniform float bar_height = 18.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float max_c = max(COLOR.r, max(COLOR.g, COLOR.b));
	if (max_c < 0.03) {
		COLOR = vec4(0.0, 0.0, 0.0, COLOR.a);
	} else if (max_c < 0.15) {
		COLOR = vec4(0.05, 0.05, 0.08, 0.55);
	} else {
		float t = clamp(local_pos.y / max(bar_height, 1.0), 0.0, 1.0);
		float band = floor(t * 4.0) / 3.0;
		vec3 col = mix(top_color.rgb, bottom_color.rgb, band);
		
		if (local_pos.y < 4.5) {
			col = mix(col, pulse_color.rgb, 0.35);
		}
		
		float px = floor(local_pos.x / 3.0) * 3.0;
		float py = floor(local_pos.y / 3.0) * 3.0;
		float wave = sin((px - TIME * 85.0 + py * 1.4) * 0.08);
		if (wave > 0.78) {
			col = mix(col, pulse_color.rgb, 0.45);
		}
		
		COLOR = vec4(col, COLOR.a);
	}
}
"""
	var shader_mat := ShaderMaterial.new()
	shader_mat.shader = boss_shader
	health_bar.material = shader_mat

# --- IA Y DECISIONES (Todos los ataques integrados) ---
func decide_next_action():
	if not player_ref:
		return
	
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
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0:
			facing_direction = 1
	if anim_tree and not anim_tree.active:
		anim_tree.active = true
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
	if facing_direction == 0:
		facing_direction = 1
	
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
	if hitbox_col:
		hitbox_col.disabled = false
	var jump_vy: float = -450.0
	if player_ref:
		var height_diff := maxf(global_position.y - player_ref.global_position.y, 0.0)
		jump_vy = clampf(-340.0 - height_diff * 2.2, -620.0, -340.0)
	velocity.y = jump_vy
	if anim_tree and not anim_tree.active:
		anim_tree.active = true
	playback.start("attack2", true)
	anim_tree.advance(0.0)
	play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", 1.08, -2.5)
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0:
			facing_direction = 1
		velocity.x = facing_direction * (speed * 1.5)

func _spawn_dash_ghost() -> void:
	if not anim or not anim.sprite_frames or not get_tree().current_scene:
		return
	var tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	if not tex:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.offset = anim.offset
	ghost.flip_h = anim.flip_h
	ghost.global_position = anim.global_position
	ghost.global_scale = anim.global_scale
	ghost.modulate = Color(0.65, 0.2, 1.0, 0.65)
	get_tree().current_scene.add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ghost.queue_free)

func start_dash_attack():
	current_state = State.DASH_WINDUP
	dash_windup_timer = dash_windup_duration
	hitbox_col.disabled = true
	velocity.x = 0
	if anim_tree and not anim_tree.active:
		anim_tree.active = true
	playback.start("defend", true)
	anim_tree.advance(0.0)
	play_enemy_sfx("res://SFX/Blade Metal Impact Recoil 01.wav", 1.0, -3.0)
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0:
			facing_direction = 1

func start_projectile_attack():
	current_state = State.PROJECTILE_ATTACK
	velocity.x = 0
	projectile_spawned = false
	projectile_windup_timer = 0.75
	hitbox_col.disabled = true
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		if facing_direction == 0:
			facing_direction = 1
	if anim_tree and not anim_tree.active:
		anim_tree.active = true
	playback.start("attack2", true)
	anim_tree.advance(0.0)

func _disparar_proyectil() -> void:
	if projectile_spawned:
		return
	projectile_spawned = true
	_reproducir_sfx_recortado("res://SFX/wind-slash-sfx_A-Jesse Nicasio Sample Focus projectile attack.wav", proj_sfx_inicio, proj_sfx_fin, 1.0, -2.0)
	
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
	_reproducir_sfx_recortado("res://SFX/dragon-studio-whoosh-effect-405447-teleport.mp3", tp_sfx_inicio_salida, tp_sfx_fin_salida, 0.95, -3.5)
	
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
	
	# Cambia barra y título del jefe a rojo carmesí y oro durante el ultimate
	if health_bar and health_bar.material is ShaderMaterial:
		var mat := health_bar.material as ShaderMaterial
		mat.set_shader_parameter("top_color", Color(1.0, 0.32, 0.22, 1.0))
		mat.set_shader_parameter("bottom_color", Color(0.58, 0.04, 0.12, 1.0))
		mat.set_shader_parameter("pulse_color", Color(1.0, 0.9, 0.45, 1.0))
	
	var lbl_nombre = health_bar.get_parent().get_node_or_null("BossName") as Label if health_bar else null
	if lbl_nombre and lbl_nombre.material is ShaderMaterial:
		var t_mat := lbl_nombre.material as ShaderMaterial
		t_mat.set_shader_parameter("top_color", Color(1.0, 0.85, 0.25, 1.0))
		t_mat.set_shader_parameter("bottom_color", Color(0.92, 0.12, 0.18, 1.0))
	
	var hover_y := clampf(arena_floor_y - 140.0, arena_top_y + 64.0, arena_floor_y - 60.0)
	global_position = Vector2(arena_center_x, hover_y)
	velocity = Vector2.ZERO
	if anim_tree and not anim_tree.active:
		anim_tree.active = true
	playback.start("defend", true)
	anim_tree.advance(0.0)
	
	desperation_timer.start(6.65)
	await get_tree().create_timer(0.65).timeout
	if current_state == State.DESPERATION:
		spawn_screen_cuts()

func spawn_screen_cuts():
	if current_state != State.DESPERATION:
		return
	
	if screen_cut_scene and player_ref:
		for _i in range(2):
			var cut = screen_cut_scene.instantiate()
			var target_x = clamp(player_ref.global_position.x + randf_range(-160.0, 160.0), arena_min_x + 24.0, arena_max_x - 24.0)
			var target_y = clamp(player_ref.global_position.y + randf_range(-65.0, 25.0), arena_top_y + 40.0, arena_floor_y - 10.0)
			cut.global_position = Vector2(target_x, target_y)
			cut.add_to_group("cortes_desperation")
			get_tree().current_scene.add_child(cut)
		play_enemy_sfx("res://SFX/Blade Slash Short 01.wav", randf_range(0.95, 1.2), -4.0)
	
	await get_tree().create_timer(0.42).timeout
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
	if current_state == State.DEAD:
		return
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
	
	var combo_limit_reached = (combo_hits_received >= max_hits_before_invuln) or (combo_damage_received >= max_damage_before_invuln)
	
	# Fase Desperation al bajar del 30% de vida
	if current_health <= (max_health * 0.3) and not desperation_triggered and current_health > 0:
		combo_hits_received = 0
		combo_damage_received = 0.0
		trigger_desperation()
		return true
		
	if current_health <= 0:
		_ejecutar_muerte()
		return true
	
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
		return true
	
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
	
	# Siempre es interrumpible (sin super armadura); el anti-combo sigue controlando el escape
	current_state = State.HURT
	hurt_stun_timer = 0.35
	combo_timer.stop()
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
	
	_reproducir_sfx_muerte_boss("res://SFX/phatphrogstudio-monster-demon-voice-death-defeat-scream-582531-boss.mp3", muerte_sfx_inicio, muerte_sfx_fin, 1.0, -1.0)
	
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
		_reproducir_sfx_recortado("res://SFX/dragon-studio-whoosh-effect-405447-teleport.mp3", tp_sfx_inicio_entrada, tp_sfx_fin_entrada, 1.15, -4.0)
		_verificar_dano_contacto_teleport()
	elif current_state == State.TELEPORT_IN:
		_orientar_hacia_jugador()
		if player_ref:
			var dist_x := absf(player_ref.global_position.x - global_position.x)
			var height_diff := global_position.y - player_ref.global_position.y
			if height_diff > 45.0 and dist_x < 120.0:
				start_jump_attack()
			elif dist_x <= 50.0:
				start_combo()
			elif dist_x <= 150.0:
				start_dash_attack()
			else:
				start_projectile_attack()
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
	_reproducir_sfx_recortado("res://SFX/WHSH_Rasterloom_SlowHeavy_01-dash-attack.wav", dash_sfx_inicio, dash_sfx_fin, 0.95, -1.5)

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

func _reproducir_sfx_recortado(ruta: String, inicio_seg: float, fin_seg: float, pitch: float = 1.0, vol_db: float = -3.5) -> void:
	if not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer2D.new()
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = pitch
	sfx.volume_db = vol_db
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play(maxf(inicio_seg, 0.0))
	if fin_seg > inicio_seg:
		get_tree().create_timer(fin_seg - maxf(inicio_seg, 0.0)).timeout.connect(func():
			if is_instance_valid(sfx):
				sfx.stop()
				sfx.queue_free()
		)

func _reproducir_sfx_muerte_boss(ruta: String, inicio_seg: float, fin_seg: float, pitch: float = 1.0, vol_db: float = -1.0) -> void:
	if not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = pitch
	sfx.volume_db = vol_db
	get_tree().root.add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play(maxf(inicio_seg, 0.0))
	if fin_seg > inicio_seg:
		get_tree().create_timer(fin_seg - maxf(inicio_seg, 0.0), true, false, true).timeout.connect(func():
			if is_instance_valid(sfx):
				sfx.stop()
				sfx.queue_free()
		)

func _on_player_detector_body_exited(body):
	if body.is_in_group("player") and not activo:
		player_ref = null
		if current_state in [State.APPROACH, State.IDLE]:
			end_action()
