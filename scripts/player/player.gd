class_name Player
extends CharacterBody2D

@export var speed: float = 130.0

@export_group("Audio Daño y Muerte")
@export_file("*.wav", "*.mp3", "*.ogg") var sfx_dano_ruta: String = "res://SFX/impactPlate_medium_000.ogg"
@export_range(0.0, 5.0, 0.01, "suffix:s") var dano_sfx_inicio: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var dano_sfx_fin: float = 0.0
@export_file("*.wav", "*.mp3", "*.ogg") var sfx_muerte_ruta: String = "res://SFX/universfield-male-scream-121085-muerte.mp3"
@export_range(0.0, 5.0, 0.01, "suffix:s") var muerte_sfx_inicio: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var muerte_sfx_fin: float = 0.0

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
@export var combo_timeout: float = 1
var combo_timer: float = 0.0
var is_finisher_state: bool = false
var ultimo_input_heavy: bool = false
var _finisher_frame: int = -1
var air_light_combo_used: bool = false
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
signal combo_finished(final_count: int)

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

func play_sfx_recortado(ruta: String, inicio_seg: float, fin_seg: float, pitch: float = 1.0, vol_db: float = -2.0) -> void:
	if not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = pitch
	sfx.volume_db = vol_db
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play(maxf(inicio_seg, 0.0))
	if fin_seg > inicio_seg:
		get_tree().create_timer(fin_seg - maxf(inicio_seg, 0.0), true, false, true).timeout.connect(func():
			if is_instance_valid(sfx):
				sfx.stop()
				sfx.queue_free()
		)

func es_estado_finisher() -> bool:
	return state_machine != null and (state_machine.current_state is HeavyFinisher or state_machine.current_state is AirHeavyFinisher)

func add_combo():
	if _finisher_frame == Engine.get_process_frames():
		return
	
	# Si el combo anterior ya había terminado en FINISH!, empezar una cadena nueva desde 0
	if is_finisher_state:
		combo_count = 0
		is_finisher_state = false
	
	# Solo dispara FINISH! cuando el estado actual es realmente el finisher (no launcher ni gapcloser)
	if es_estado_finisher() and combo_count >= 1:
		trigger_finisher_combo()
		return
	
	ultimo_input_heavy = false
	combo_count += 1
	combo_timer = combo_timeout
	emit_signal("combo_updated", combo_count, combo_timer)

func trigger_finisher_combo():
	if _finisher_frame == Engine.get_process_frames():
		return
	if is_finisher_state:
		return
	
	_finisher_frame = Engine.get_process_frames()
	ultimo_input_heavy = false
	combo_count += 1
	is_finisher_state = true
	combo_timer = 2.8
	emit_signal("combo_finished", combo_count)

func reset_combo():
	combo_count = 0
	combo_timer = 0.0
	is_finisher_state = false
	ultimo_input_heavy = false
	emit_signal("combo_updated", combo_count, combo_timer)
# -----------------------------------------

var facing_direction: float:
	get:
		return -1.0 if sprite.flip_h else 1.0

func _ready():
	animation_tree.active = true
	health.died.connect(_on_player_died)
	health.health_changed.connect(_on_health_changed)
	
	if health.has_signal("damage_accepted"):
		health.damage_accepted.connect(_on_damage_accepted)
	
	if health.has_signal("invulnerability_started"):
		health.invulnerability_started.connect(_on_invulnerability_started)
		health.invulnerability_ended.connect(_on_invulnerability_ended)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("light_attack"):
		ultimo_input_heavy = false
		InputBuffer.buffer_action("light_attack")
	elif event.is_action_pressed("heavy_attack"):
		ultimo_input_heavy = true
		InputBuffer.buffer_action("heavy_attack")

func _physics_process(delta: float) -> void:
	if combo_count > 0:
		combo_timer -= delta
		if combo_timer <= 0:
			reset_combo()
		elif not is_finisher_state:
			emit_signal("combo_updated", combo_count, combo_timer)

	if not is_on_floor():
		velocity += get_gravity() * gravity_mult * delta
	elif not (state_machine and state_machine.current_state is AirLightAttack3):
		air_light_combo_used = false
		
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
		front_ray_cast.position.x = abs(front_ray_cast.position.x) * facing_direction
		front_ray_cast.target_position.x = abs(front_ray_cast.target_position.x) * facing_direction

func find_tracking_target(max_range_x: float = 105.0, max_range_y: float = 64.0) -> Dictionary:
	if not is_inside_tree():
		return {"found": false}
	var sx := maxf(absf(global_scale.x), 0.1)
	var sy := maxf(absf(global_scale.y), 0.1)
	var dir := facing_direction
	var origin := global_position + Vector2(0.0, 26.0 * sy)
	var best_dist := INF
	var best_result := {"found": false}
	var space_state := get_world_2d().direct_space_state if get_world_2d() else null

	for node in get_tree().get_nodes_in_group("enemy_hurtbox"):
		if not (node is Area2D) or not is_instance_valid(node):
			continue
		if node.has_method("esta_objetivo_activo") and not node.esta_objetivo_activo():
			continue
		var col := node.get_node_or_null("CollisionShape2D") as Node2D
		var target_pos: Vector2 = col.global_position if col else (node as Node2D).global_position
		var dx := (target_pos.x - origin.x) * dir
		var dy := target_pos.y - origin.y
		if dx < -10.0 * sx or dx > max_range_x * sx or absf(dy) > max_range_y * sy:
			continue
		if space_state:
			var query := PhysicsRayQueryParameters2D.create(origin, target_pos, 1)
			var wall_hit := space_state.intersect_ray(query)
			if not wall_hit.is_empty():
				continue
		var dist := maxf(dx, 0.0) + absf(dy) * 0.5
		if dist < best_dist:
			best_dist = dist
			best_result = {
				"found": true,
				"hurtbox": node,
				"dx": dx,
				"dy": dy,
				"pos": target_pos,
				"scale_x": sx,
				"scale_y": sy
			}
	return best_result

func compute_tracking_velocity_x(
	dir: float,
	ideal_stop_dist: float = 24.0,
	whiff_vel: float = 55.0,
	min_track_vel: float = 70.0,
	max_track_vel: float = 220.0,
	max_range_x: float = 105.0,
	max_range_y: float = 54.0
) -> float:
	var sx := maxf(absf(global_scale.x), 0.1)
	var target := find_tracking_target(max_range_x, max_range_y)
	if not target.get("found", false):
		return whiff_vel * sx * dir
	var gap := maxf(float(target["dx"]) - ideal_stop_dist * sx, 0.0)
	if gap <= 2.0 * sx:
		return 15.0 * sx * dir
	return clampf(gap * 6.5, min_track_vel * sx, max_track_vel * sx) * dir

func compute_air_tracking_velocity(
	dir: float,
	default_vx: float,
	default_vy: float,
	ideal_stop_dist: float = 24.0,
	max_range_x: float = 115.0,
	max_range_y: float = 95.0
) -> Vector2:
	var sx := maxf(absf(global_scale.x), 0.1)
	var sy := maxf(absf(global_scale.y), 0.1)
	var target := find_tracking_target(max_range_x, max_range_y)
	if not target.get("found", false):
		return Vector2(default_vx * sx * dir, default_vy * sy)
	var gap := maxf(float(target["dx"]) - ideal_stop_dist * sx, 0.0)
	var vx: float = 12.0 * sx * dir if gap <= 2.0 * sx else clampf(gap * 6.0, maxf(default_vx, 75.0) * sx, 220.0 * sx) * dir
	var dy: float = float(target["dy"])
	var vy := default_vy * sy
	if absf(dy) > 6.0 * sy:
		vy = clampf(dy * 5.0, -220.0 * sy, 130.0 * sy)
	return Vector2(vx, vy)

func apply_attack_braking(delta: float, decel: float = 750.0, stop_dist: float = 22.0) -> void:
	var sx := maxf(absf(global_scale.x), 0.1)
	var effective_decel := decel * sx
	var target := find_tracking_target(stop_dist + 16.0, 60.0)
	if target.get("found", false) and float(target["dx"]) <= stop_dist * sx:
		effective_decel *= 2.8
	velocity.x = move_toward(velocity.x, 0.0, effective_decel * delta)

func is_touching_wall() -> float:
	if wall_ray_right and wall_ray_right.is_colliding():
		return 1.0
	elif wall_ray_left and wall_ray_left.is_colliding():
		return -1.0
	return 0.0

func _on_damage_accepted() -> void:
	if (state_machine and state_machine.current_state.name == "Dead") or (health and health.current_health <= 0):
		return

	if attack_hitbox:
		attack_hitbox.monitoring = false
		
	play_sfx_recortado(sfx_dano_ruta, dano_sfx_inicio, dano_sfx_fin, randf_range(0.95, 1.05), -2.0)
	var hit_dir := signf(global_position.x - last_attacker_position.x)
	if hit_dir == 0.0:
		hit_dir = - facing_direction
	HitFeedback.trigger_hitstop(0.06, 0.05)
	HitFeedback.trigger_shake(5.5, 0.16, Vector2(hit_dir, 0.0))
	if get_tree() and get_tree().current_scene:
		HitFeedback.spawn_hit_spark(get_tree().current_scene, global_position + Vector2(0.0, 20.0), hit_dir, true)
	if state_machine:
		state_machine.force_interrupt("Hurt")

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
	play_sfx_recortado(sfx_muerte_ruta, muerte_sfx_inicio, muerte_sfx_fin, 1.0, -1.5)
	if state_machine:
		state_machine.force_interrupt("Dead")
	lock_movement = true
	direction_locked = true
	velocity.x = 0.0
	if velocity.y < 0.0:
		velocity.y = 0.0
	set_process_input(false)
	set_process_unhandled_input(false)
