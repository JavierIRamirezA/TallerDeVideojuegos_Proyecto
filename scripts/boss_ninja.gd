extends CharacterBody2D

# --- ESTADOS DEL JEFE ---
enum State {
	IDLE, APPROACH, RETREAT, 
	COMBO, PUNISHABLE,
	TELEPORT_OUT, TELEPORT_IN,
	JUMP_ATTACK, DASH_WINDUP, DASH_ATTACK, PROJECTILE_ATTACK, 
	DESPERATION, HURT, DEAD
}
var current_state = State.IDLE

# --- CONFIGURACIÓN ---
@export var speed: float = 200.0
@export var dash_speed: float = 600.0
@export var max_health: int = 500
# limites de la arena del jefe (3072 a 3584 con un margen para que no choque la pared)
@export var arena_center_x: float = 3328.0
@export var arena_min_x: float = 3104.0
@export var arena_max_x: float = 3552.0
@export var slash_scene: PackedScene      # proyectil de corte
@export var screen_cut_scene: PackedScene # proyectil del desperation
# bandera para que no se mueva hasta que entre a la sala
@export var activo: bool = false
# escena de victoria que se carga al derrotar al jefe
@export_file("*.tscn") var escena_victoria: String = "res://scenes/victory_screen.tscn"

# --- VARIABLES INTERNAS ---
var current_health: int = max_health
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var player_ref: Node2D = null
var facing_direction: int = -1
var desperation_triggered: bool = false
var teleport_target_pos: Vector2 = Vector2.ZERO
var combo_step: int = 0
var next_state_after_teleport = State.IDLE

# --- REFERENCIAS A NODOS ---
@onready var anim_player = $AnimationPlayer # Agregamos esto
@onready var anim_tree = $AnimationTree
@onready var playback = anim_tree.get("parameters/playback") # El viajero del AnimationTree
@onready var pivot = $Pivot
@onready var combo_timer = $ComboTimer
@onready var desperation_timer = $DesperationTimer
@onready var hitbox_col = $Pivot/BossHitbox/CollisionShape2D

func _ready():
	add_to_group("boss")
	# si tenia valores viejos guardados de la plantilla se corrigen a la sala real
	if arena_max_x <= 1000.0:
		arena_min_x = 3104.0
		arena_max_x = 3552.0
		arena_center_x = 3328.0
	
	current_health = max_health
	combo_timer.timeout.connect(_on_combo_timeout)
	desperation_timer.timeout.connect(_end_desperation)
	$Pivot/BossHitbox.body_entered.connect(_on_sword_hit)

func _physics_process(delta):
	# si el boss todavia no esta activo se queda quieto en idle esperando que se cierre la puerta
	if not activo:
		if not is_on_floor():
			velocity.y += gravity * delta
		else:
			velocity.x = 0
			playback.travel("idle")
		move_and_slide()
		return

	if current_state in [State.DEAD, State.DESPERATION]:
		move_and_slide()
		return
		
	if not is_on_floor() and current_state != State.TELEPORT_OUT:
		velocity.y += gravity * delta

	if facing_direction != 0 and current_state not in [State.HURT, State.DEAD]:
		pivot.scale.x = facing_direction

	match current_state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0, speed)
			if not is_on_floor():
				if velocity.y < 0:
					playback.travel("jumping") # Si es lanzado hacia arriba
				elif velocity.y > 10.0:
					playback.travel("falling") # Si cae
			else:
				playback.travel("idle")
				if is_on_floor(): 
					decide_next_action()
			
		State.APPROACH:
			# 1. Gestión de animaciones en el aire
			if not is_on_floor():
				if velocity.y < 0:
					playback.travel("jumping") # Ascendiendo
				elif velocity.y > 10.0:
					playback.travel("falling") # Cayendo
			else:
				playback.travel("move")
				
				# ¡NUEVO! Si está tocando el suelo y choca con un muro, salta
				if is_on_wall():
					velocity.y = -500.0 # Ajusta este valor si necesitas que salte más alto
				
			# 2. Movimiento hacia el jugador
			if player_ref:
				facing_direction = sign(player_ref.global_position.x - global_position.x)
				if facing_direction == 0: facing_direction = 1
				velocity.x = facing_direction * speed
				
				# 3. Iniciar combo si está a rango
				if abs(player_ref.global_position.x - global_position.x) < 40 and is_on_floor():
					start_combo()
					
		State.DASH_WINDUP:
			velocity.x = move_toward(velocity.x, 0, speed) # Se queda quieto mientras concentra
			
		State.DASH_ATTACK:
			velocity.x = facing_direction * dash_speed
			# Si choca contra la pared durante la embestida, la cancela
			if is_on_wall():
				end_action()
		
		State.JUMP_ATTACK:
			# Cambia dinámicamente entre animación de salto y caída
			if velocity.y < 0:
				playback.travel("jumping")
			else:
				playback.travel("falling")
				
			# Termina el ataque cuando toca el suelo
			if is_on_floor() and velocity.y >= 0:
				end_action()

	move_and_slide()

# Función auxiliar para comprobar si una animación específica se está reproduciendo
func _is_animation_playing(anim_name: String) -> bool:
	return playback.get_current_node() == anim_name
# --- IA Y DECISIONES ---
func decide_next_action():
	if not player_ref: return
	
	var distance = abs(player_ref.global_position.x - global_position.x)
	var rand = randf()
	
	# Tu círculo azul mide aprox 160px. Todo debe ocurrir dentro de ese rango.
	if distance > 100:
		if rand < 0.4: start_projectile_attack()
		elif rand < 0.7: start_dash_attack()
		else: start_teleport("behind")
	elif distance > 45: # Si está a media distancia
		if rand < 0.5: start_jump_attack()
		else: current_state = State.APPROACH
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
	# Si esquivas y te alejas a más de 65px, el jefe falla y cancela el combo
	if distance > 65:
		end_action()
		return
		
	# Continúa el combo de forma limpia y directa
	if combo_step == 1:
		combo_step = 2
		playback.travel("attack2")
	elif combo_step == 2:
		combo_step = 3
		playback.travel("attack3")

func _on_combo_timeout():
	if current_state == State.PUNISHABLE:
		current_state = State.IDLE # Ahora sí, vuelve a tomar decisiones
func end_action():
	hitbox_col.set_deferred("disabled", true)
	playback.travel("idle")
	
	# Si el jugador está en la arena, el jefe hace una pequeña pausa para no "spamear" ataques
	if player_ref:
		current_state = State.PUNISHABLE
		combo_timer.start(0.5) # Medio segundo de enfriamiento obligatorio
	else:
		current_state = State.IDLE

# --- ATAQUES ESPECIALES ---
func start_jump_attack():
	current_state = State.JUMP_ATTACK
	velocity.y = -500.0 # Salto
	playback.travel("jumping")
	if player_ref:
		facing_direction = sign(player_ref.global_position.x - global_position.x)
		velocity.x = facing_direction * (speed * 1.5)

func start_dash_attack():
	current_state = State.DASH_WINDUP # Primero se prepara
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

# --- TELETRANSPORE ---
func start_teleport(type: String, mid_combo: bool = false):
	current_state = State.TELEPORT_OUT
	velocity = Vector2.ZERO
	hitbox_col.set_deferred("disabled", true)
	
	# el fix: sin el guion bajo
	playback.travel("teleport1") 
	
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
		
	# aseguramos que no se salga nunca de los limites de la sala del boss
	teleport_target_pos.x = clamp(teleport_target_pos.x, arena_min_x, arena_max_x)
	next_state_after_teleport = State.COMBO if mid_combo else State.IDLE

# --- DESPERATION MOVE ---
func trigger_desperation():
	desperation_triggered = true
	current_state = State.DESPERATION
	hitbox_col.set_deferred("disabled", true)
	
	# Sube flotando al centro
	global_position = Vector2(arena_center_x, global_position.y - 150)
	velocity = Vector2.ZERO
	playback.travel("defend") 
	
	desperation_timer.start(6.0) # Dura 6 segundos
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

# --- SISTEMA DE DAÑO ---
func _on_sword_hit(body):
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(20)

func take_damage(amount: float, _knockback: Vector2 = Vector2.ZERO, _gravity_mult: float = 1.0) -> void:
	# frames de invulnerabilidad
	if current_state in [State.TELEPORT_OUT, State.TELEPORT_IN, State.DESPERATION, State.DEAD]:
		return
		
	# solo el tercer golpe (punishable), idle y approach son interrumpibles
	var interruptible = current_state in [State.IDLE, State.APPROACH, State.PUNISHABLE, State.RETREAT]
	current_health -= int(amount)
	
	if current_health <= (max_health * 0.3) and not desperation_triggered:
		trigger_desperation()
		return
		
	if current_health <= 0:
		current_state = State.DEAD
		velocity = Vector2.ZERO
		$CollisionShape2D.set_deferred("disabled", true)
		playback.travel("falling") # animacion de muerte
		# esperamos un par de segundos para que se vea caer al boss y pasamos a la pantalla de victoria
		await get_tree().create_timer(2.0).timeout
		if ResourceLoader.exists(escena_victoria):
			get_tree().change_scene_to_file(escena_victoria)
	elif interruptible:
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
		# solo persigue al jugador si ya se activo la pelea de la sala
		if activo and current_state == State.IDLE:
			current_state = State.APPROACH
			
# Esta función será llamada directamente por el AnimationPlayer al final de los ataques
func animation_event_finished():
	if current_state == State.COMBO:
		evaluate_combo_continuation()
	elif current_state == State.TELEPORT_OUT:
		global_position = teleport_target_pos
		current_state = State.TELEPORT_IN
		
		# EL FIX: Sin el guion bajo
		playback.travel("teleport2") 
		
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
	if body.is_in_group("player"):
		player_ref = null # Borra al jugador de su memoria
		# Si solo lo estaba persiguiendo o mirando, vuelve a relajarse
		if current_state in [State.APPROACH, State.IDLE]:
			end_action()
