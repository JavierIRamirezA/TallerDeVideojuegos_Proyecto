class_name EnemyHurtbox
extends Area2D

@export var enemy: CharacterBody2D

# Candados para evitar multi-hits por físicas sin romper los launchers ni el gap closer
var last_attack_received: AttackData = null
var _last_swing_id: int = -1
var is_invulnerable: bool = false
var _enemy_sprite: CanvasItem = null
var _base_sprite_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	add_to_group("enemy_hurtbox")
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	_enemy_sprite = _resolver_sprite_enemigo()
	if _enemy_sprite is Node2D:
		_base_sprite_scale = (_enemy_sprite as Node2D).scale

func esta_objetivo_activo() -> bool:
	if not is_instance_valid(enemy):
		return false
	if "is_dead" in enemy and enemy.is_dead:
		return false
	if "is_invulnerable" in enemy and enemy.is_invulnerable:
		return false
	if "current_state" in enemy and "State" in enemy:
		if enemy.current_state == enemy.State.DEAD:
			return false
	if "current_health" in enemy and enemy.current_health <= 0:
		return false
	return true

func receive_attack(attack: AttackData, hitbox: Area2D) -> void:
	if not enemy or not esta_objetivo_activo():
		return
	var swing_id: int = int(hitbox.get("swing_id")) if (hitbox and "swing_id" in hitbox) else -1
	if swing_id > 0 and _last_swing_id == swing_id:
		return
	# Respaldo para ataques sin swing_id
	if is_invulnerable and last_attack_received == attack:
		return

	# 1. Calcular knockback y enviar daño/launcher al enemigo
	var facing_dir := 1 if enemy.global_position.x > hitbox.global_position.x else -1
	var knockback_vector := Vector2(
		attack.knockback_force_x * facing_dir, 
		attack.knockback_force_y
	)
	var gravity_mult := attack.enemy_gravity_multiplier
	if attack.is_launcher:
		var attacker := hitbox.owner as CharacterBody2D if hitbox and hitbox.owner is CharacterBody2D else null
		if attacker:
			var dy := enemy.global_position.y - attacker.global_position.y
			if dy < -60.0 and not enemy.is_on_floor():
				knockback_vector = Vector2(15.0 * facing_dir, 0.0)
				gravity_mult = 0.0
			else:
				var factor := clampf((-attacker.velocity.y - 80.0) / 190.0, 0.0, 1.0)
				var kb_y := lerpf(0.0, attack.knockback_force_y, factor)
				var kb_x := lerpf(15.0, attack.knockback_force_x, factor) * facing_dir
				knockback_vector = Vector2(kb_x, kb_y)
				if factor <= 0.25:
					gravity_mult = 0.0
	
	var hit_aplicado: Variant = enemy.take_damage(
		attack.damage, 
		knockback_vector, 
		gravity_mult 
	)
	if hit_aplicado is bool and not hit_aplicado:
		return

	# Activamos el bloqueo para este swing específico solo si el golpe entró
	is_invulnerable = true
	last_attack_received = attack
	if swing_id > 0:
		_last_swing_id = swing_id
	if hitbox and hitbox.has_method("registrar_impacto"):
		hitbox.registrar_impacto(self)

	# 2. Registrar el combo en el jugador estrictamente una vez
	if hitbox and hitbox.owner and hitbox.owner.has_method("add_combo"):
		hitbox.owner.add_combo()

	_reproducir_sfx_impacto(attack)
	_disparar_feedback_impacto(attack, hitbox, facing_dir)

	# 3. Limpiamos la inmunidad cuando termine la duración típica del ataque (0.3s)
	# permitiendo que el siguiente combo o ataque normal sí entre sin problemas.
	get_tree().create_timer(0.3).timeout.connect(func():
		if last_attack_received == attack:
			is_invulnerable = false
			last_attack_received = null
	)

func _resolver_sprite_enemigo() -> CanvasItem:
	if not enemy:
		return null
	for ruta in ["AnimatedSprite2D", "Pivot/AnimatedSprite2D", "Sprite2D"]:
		var nodo := enemy.get_node_or_null(ruta)
		if nodo is CanvasItem:
			return nodo as CanvasItem
	return null

func _altura_sobre_suelo() -> float:
	if not is_instance_valid(enemy) or enemy.is_on_floor():
		return 0.0
	var space_state := get_world_2d().direct_space_state if get_world_2d() else null
	if space_state:
		var query := PhysicsRayQueryParameters2D.create(enemy.global_position, enemy.global_position + Vector2(0.0, 130.0), 1)
		var floor_hit := space_state.intersect_ray(query)
		if not floor_hit.is_empty():
			return maxf(floor_hit["position"].y - enemy.global_position.y, 0.0)
	return 130.0

func _es_enemigo_aereo() -> bool:
	if not is_instance_valid(enemy):
		return false
	if "float_amplitude" in enemy:
		return true
	if enemy.is_on_floor():
		return false
	var space_state := get_world_2d().direct_space_state if get_world_2d() else null
	if space_state:
		var query := PhysicsRayQueryParameters2D.create(enemy.global_position, enemy.global_position + Vector2(0.0, 45.0), 1)
		var floor_hit := space_state.intersect_ray(query)
		if not floor_hit.is_empty():
			return false
	return true

func _disparar_feedback_impacto(attack: AttackData, hitbox: Area2D, facing_dir: int) -> void:
	var es_pesado: bool = attack.knockback_force_y < 0.0 or attack.damage >= 12.0 or attack.hitstop_duration >= 0.07
	HitFeedback.trigger_hitstop(attack.hitstop_duration)
	HitFeedback.trigger_shake(attack.shake_intensity, attack.shake_duration, Vector2(facing_dir, 0.0))

	if is_instance_valid(_enemy_sprite):
		var squash := Vector2(1.24, 0.8) if es_pesado else Vector2(1.15, 0.88)
		HitFeedback.flash_and_squash(_enemy_sprite, _base_sprite_scale, Color(4.5, 4.5, 4.5, 1.0), squash, 0.1)

	if get_tree() and get_tree().current_scene:
		var punto_impacto := _calcular_punto_impacto(hitbox)
		HitFeedback.spawn_hit_spark(get_tree().current_scene, punto_impacto, float(facing_dir), es_pesado)

func _calcular_punto_impacto(hitbox: Area2D) -> Vector2:
	var hurtbox_col := get_node_or_null("CollisionShape2D") as Node2D
	var pos_hurtbox := hurtbox_col.global_position if hurtbox_col else global_position
	if hitbox:
		var hitbox_col := hitbox.get_node_or_null("CollisionShape2D") as Node2D
		var pos_hitbox := hitbox_col.global_position if hitbox_col else hitbox.global_position
		return (pos_hurtbox + pos_hitbox) * 0.5
	return pos_hurtbox

func _reproducir_sfx_impacto(attack: AttackData) -> void:
	var ruta_sfx: String = "res://SFX/HIT_SLAP_07.wav"
	var pitch: float = randf_range(0.94, 1.08)
	var vol_db: float = -3.0
	if attack.knockback_force_y < 0.0 or attack.damage >= 12.0:
		ruta_sfx = "res://SFX/PUNCH_DESIGNED_HEAVY_86.wav"
		pitch = randf_range(0.95, 1.05)
		vol_db = -1.5
	else:
		var golpes_ligeros: Array[String] = [
			"res://SFX/HIT_SLAP_07.wav",
			"res://SFX/PUNCH_PERCUSSIVE_HEAVY_08.wav",
			"res://SFX/PUNCH_PERCUSSIVE_HEAVY_09.wav"
		]
		ruta_sfx = golpes_ligeros.pick_random()
	if ResourceLoader.exists(ruta_sfx) and get_tree().current_scene:
		AudioSettings.asegurar_buses()
		var sfx := AudioStreamPlayer.new()
		sfx.bus = &"SFX"
		sfx.stream = load(ruta_sfx)
		sfx.pitch_scale = pitch
		sfx.volume_db = vol_db
		get_tree().current_scene.add_child(sfx)
		sfx.finished.connect(sfx.queue_free)
		sfx.play()

func _on_area_entered(area: Area2D) -> void:
	# Este puente asegura compatibilidad si entra por señal pura de área
	if area.is_in_group("player_hitbox") and area is AttackHitbox and area.current_attack:
		receive_attack(area.current_attack, area)
