class_name Player
extends CharacterBody2D

@export var speed: float = 130.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var state_machine: CharacterStateMachine = $CharacterStateMachine
@onready var health: HealthManager = $HealthManager
@onready var wall_ray_left: RayCast2D = $WallRayLeft
@onready var wall_ray_right: RayCast2D = $WallRayRight
@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var front_ray_cast: RayCast2D = $FrontRayCast
@onready var player_hurtbox: Hurtbox = $PlayerHurtbox

var direction: Vector2 = Vector2.ZERO
var gravity_mult: float = 1.0
var lock_movement: bool = false
var direction_locked: bool = false
var last_attacker_position: Vector2 = Vector2.ZERO

# --- CONTADOR DE COMBO Y TEMPORIZADOR ---
var combo_count: int = 0
@export var combo_timeout: float = 2.5   
var combo_timer: float = 0.0
var step_timer: float = 0.0
const STEP_INTERVAL: float = 0.28
var _swing_sfx_player: AudioStreamPlayer = null
const SFX_PASOS: Array[String] = [
	"res://SFX/footstep_grass_000.ogg",
	"res://SFX/footstep_grass_001.ogg",
	"res://SFX/footstep_grass_002.ogg",
	"res://SFX/footstep_grass_003.ogg",
	"res://SFX/footstep_grass_004.ogg"
]

signal combo_updated(count: int, time_left: float)

func play_sfx(ruta: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer.new()
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = pitch
	sfx.volume_db = vol_db
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()

func play_swing_sfx(ruta: String, pitch: float = 1.0, vol_db: float = -3.5) -> void:
	if not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	if not _swing_sfx_player or not is_instance_valid(_swing_sfx_player):
		_swing_sfx_player = AudioStreamPlayer.new()
		_swing_sfx_player.bus = &"SFX"
		add_child(_swing_sfx_player)
	_swing_sfx_player.stop()
	_swing_sfx_player.stream = load(ruta)
	_swing_sfx_player.pitch_scale = pitch
	_swing_sfx_player.volume_db = vol_db
	_swing_sfx_player.play()

func cancel_swing_sfx() -> void:
	if _swing_sfx_player and is_instance_valid(_swing_sfx_player) and _swing_sfx_player.playing:
		_swing_sfx_player.stop()

func add_combo():
	combo_count += 1
	combo_timer = combo_timeout  
	emit_signal("combo_updated", combo_count, combo_timer)
	print("Combo actual: ", combo_count)

func reset_combo():
	combo_count = 0
	combo_timer = 0.0
	emit_signal("combo_updated", combo_count, combo_timer)
	print("¡Combo expirado o finalizado!")
# -----------------------------------------

var facing_direction: float:
	get:
		return -1.0 if sprite.flip_h else 1.0

func _ready():
	animation_tree.active = true
	health.died.connect(_on_player_died)
	health.health_changed.connect(_on_health_changed)
	
	# --- CONEXIÓN DE LA SEÑAL DE DAÑO ACEPTADO ---
	if health.has_signal("damage_accepted"):
		health.damage_accepted.connect(_on_damage_accepted)
	
	if health.has_signal("invulnerability_started"):
		health.invulnerability_started.connect(_on_invulnerability_started)
		health.invulnerability_ended.connect(_on_invulnerability_ended)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("light_attack"):
		InputBuffer.buffer_action("light_attack")
	elif event.is_action_pressed("heavy_attack"):
		InputBuffer.buffer_action("heavy_attack")

func _physics_process(delta: float) -> void:
	if combo_count > 0:
		combo_timer -= delta
		if combo_timer <= 0:
			reset_combo()
		else:
			emit_signal("combo_updated", combo_count, combo_timer)

	if not is_on_floor():
		velocity += get_gravity() * gravity_mult * delta
		
	direction = Input.get_vector("left", "right", "up", "down")
	
	if not lock_movement:
		var input_axis = Input.get_axis("left", "right")
		if input_axis != 0 && state_machine.check_if_can_move():
			if is_on_floor():
				velocity.x = input_axis * speed
			else:
				velocity.x = move_toward(velocity.x, input_axis * speed, speed * 0.12)
		else:
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0, speed * 0.5)
			else:
				velocity.x = move_toward(velocity.x, 0, speed * 0.04)
	elif state_machine and state_machine.current_state and state_machine.current_state.name == "Dead":
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0, speed * 0.5)
		else:
			velocity.x = move_toward(velocity.x, 0, speed * 0.04)
	
	move_and_slide()
	if state_machine and state_machine.current_state and state_machine.current_state.name == "Dead":
		return
	update_animation_parameters()
	update_facing()
	
	# Sonido de pasos al caminar/correr en el suelo
	if is_on_floor() and not lock_movement and abs(velocity.x) > 25.0 and state_machine and state_machine.current_state and state_machine.current_state.name == "Ground":
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = STEP_INTERVAL
			play_sfx(SFX_PASOS.pick_random(), randf_range(0.92, 1.08), -9.0)
	else:
		step_timer = 0.05

func update_animation_parameters():
	animation_tree.set("parameters/move/blend_position", direction.x)

func update_facing():
	if not direction_locked:
		if direction.x > 0:
			sprite.flip_h = false
		elif direction.x < 0:
			sprite.flip_h = true

	if attack_hitbox:
		attack_hitbox.scale.x = facing_direction
		
	if front_ray_cast:
		front_ray_cast.target_position.x = abs(front_ray_cast.target_position.x) * facing_direction

func is_touching_wall() -> float:
	if wall_ray_right and wall_ray_right.is_colliding():
		return 1.0
	elif wall_ray_left and wall_ray_left.is_colliding():
		return -1.0
	return 0.0
	
# --- GESTIÓN DE DAÑO, IFRAMES Y MUERTE ---

func _on_damage_accepted() -> void:
	if (state_machine and state_machine.current_state.name == "Dead") or (health and health.current_health <= 0):
		return

	# Apagamos la hitbox de ataque para cancelar el combo ofensivo al recibir daño
	if attack_hitbox:
		attack_hitbox.monitoring = false
		
	# Forzamos la interrupción al estado Hurt de manera limpia
	play_sfx("res://SFX/impactPlate_medium_000.ogg", randf_range(0.9, 1.05), -2.0)
	if state_machine:
		state_machine.force_interrupt("Hurt")
		print("¡Entrando al estado Hurt con éxito!")

func _on_health_changed(current: int, max_h: int) -> void:
	pass

func _on_invulnerability_started() -> void:
	if sprite:
		sprite.modulate = Color(5, 5, 5, 1)

func _on_invulnerability_ended() -> void:
	if sprite:
		sprite.modulate = Color(1, 1, 1, 1)

func take_damage(amount: float) -> void:
	if health:
		health.damage(int(amount))

func _on_player_died() -> void:
	if state_machine:
		state_machine.force_interrupt("Dead")
	lock_movement = true
	direction_locked = true
	velocity.x = 0.0
	if velocity.y < 0.0:
		velocity.y = 0.0
	set_process_input(false)
	set_process_unhandled_input(false)
