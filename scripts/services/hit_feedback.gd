extends Node

## Servicio global de feedback de impacto: hitstop, screen shake, flash/squash y chispas.

var _hitstop_token: int = 0
var _hitstop_end_msec: int = 0

var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _last_cam: Camera2D = null
var _last_shake_offset: Vector2 = Vector2.ZERO
var _last_tick_usec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_tick_usec = Time.get_ticks_usec()


func trigger_hitstop(duration: float = 0.04, slow_scale: float = 0.05) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return

	var now_msec := Time.get_ticks_msec()
	var requested_end := now_msec + int(round(duration * 1000.0))
	if Engine.time_scale < 1.0 and requested_end <= _hitstop_end_msec:
		return

	_hitstop_end_msec = requested_end
	_hitstop_token += 1
	var token := _hitstop_token
	Engine.time_scale = clampf(slow_scale, 0.0, 1.0)

	await get_tree().create_timer(duration, true, false, true).timeout
	if is_inside_tree() and token == _hitstop_token:
		Engine.time_scale = 1.0
		_hitstop_end_msec = 0


func trigger_shake(intensity: float = 3.0, duration: float = 0.12, direction: Vector2 = Vector2.ZERO) -> void:
	if intensity <= 0.0 or duration <= 0.0:
		return

	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(_shake_duration, duration)
	_shake_timer = maxf(_shake_timer, duration)
	if direction != Vector2.ZERO:
		_shake_dir = direction.normalized()


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_delta := clampf(float(now_usec - _last_tick_usec) / 1_000_000.0, 0.0, 0.1)
	_last_tick_usec = now_usec

	var viewport := get_viewport()
	var cam := viewport.get_camera_2d() if viewport else null
	if _last_cam != cam and is_instance_valid(_last_cam):
		_last_cam.offset -= _last_shake_offset
		_last_shake_offset = Vector2.ZERO
	_last_cam = cam

	if not is_instance_valid(cam):
		return

	# Restauramos el offset base de la sala antes de aplicar el shake del frame actual
	cam.offset -= _last_shake_offset
	_last_shake_offset = Vector2.ZERO

	if _shake_timer > 0.0:
		_shake_timer = maxf(_shake_timer - real_delta, 0.0)
		var progress := _shake_timer / maxf(_shake_duration, 0.001)
		var current_amp := _shake_intensity * progress

		var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * current_amp
		var directional_kick := _shake_dir * (current_amp * 0.55 * progress)
		_last_shake_offset = jitter + directional_kick
		cam.offset += _last_shake_offset
	else:
		_shake_intensity = 0.0
		_shake_duration = 0.0
		_shake_dir = Vector2.ZERO


func flash_and_squash(
	target: CanvasItem,
	base_scale: Vector2,
	flash_color: Color = Color(4.5, 4.5, 4.5, 1.0),
	squash_mult: Vector2 = Vector2(1.18, 0.85),
	duration: float = 0.1
) -> void:
	if not is_instance_valid(target):
		return

	if target.has_meta(&"_hit_fx_tween"):
		var prev_tween = target.get_meta(&"_hit_fx_tween")
		if prev_tween is Tween and prev_tween.is_valid():
			prev_tween.kill()

	target.modulate = flash_color
	target.scale = Vector2(base_scale.x * squash_mult.x, base_scale.y * squash_mult.y)

	var tween := target.create_tween().set_ignore_time_scale(true).set_parallel(true)
	tween.tween_property(target, "modulate", Color.WHITE, duration)
	tween.tween_property(target, "scale", base_scale, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	target.set_meta(&"_hit_fx_tween", tween)


func spawn_hit_spark(parent: Node, world_pos: Vector2, hit_dir: float = 1.0, heavy: bool = false) -> void:
	if not is_instance_valid(parent):
		return

	var particles := CPUParticles2D.new()
	particles.global_position = world_pos
	particles.z_index = 25
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 14 if heavy else 8
	particles.lifetime = 0.22 if heavy else 0.15
	particles.direction = Vector2(hit_dir if hit_dir != 0.0 else 1.0, -0.3)
	particles.spread = 75.0 if heavy else 55.0
	particles.gravity = Vector2(0.0, 260.0)
	particles.initial_velocity_min = 95.0 if heavy else 65.0
	particles.initial_velocity_max = 190.0 if heavy else 130.0
	particles.scale_amount_min = 2.2 if heavy else 1.6
	particles.scale_amount_max = 4.0 if heavy else 2.8
	particles.color = Color(1.0, 0.86, 0.35, 1.0) if heavy else Color(1.0, 0.96, 0.78, 1.0)
	parent.add_child(particles)
	particles.finished.connect(particles.queue_free)
	particles.emitting = true

	var flash := Polygon2D.new()
	flash.global_position = world_pos
	flash.z_index = 26
	flash.rotation = randf_range(-0.45, 0.45)
	var rx := 14.0 if heavy else 9.0
	var ry := 4.5 if heavy else 3.0
	flash.polygon = PackedVector2Array([
		Vector2(-rx, 0.0),
		Vector2(0.0, -ry),
		Vector2(rx, 0.0),
		Vector2(0.0, ry)
	])
	flash.color = Color(1.0, 0.95, 0.65, 0.95) if heavy else Color(1.0, 1.0, 1.0, 0.9)
	parent.add_child(flash)

	var tween := flash.create_tween().set_ignore_time_scale(true).set_parallel(true)
	tween.tween_property(flash, "scale", Vector2(1.35, 0.5), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(flash, "modulate:a", 0.0, 0.09)
	tween.chain().tween_callback(flash.queue_free)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(_last_cam):
		_last_cam.offset -= _last_shake_offset
		_last_shake_offset = Vector2.ZERO
