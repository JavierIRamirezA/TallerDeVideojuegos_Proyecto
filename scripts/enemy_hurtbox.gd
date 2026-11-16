class_name EnemyHurtbox
extends Area2D

@export var enemy: CharacterBody2D

# Candados para evitar multi-hits por físicas sin romper los launchers ni el gap closer
var last_attack_received: AttackData = null
var is_invulnerable: bool = false

func _ready() -> void:
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)

func receive_attack(attack: AttackData, hitbox: Area2D) -> void:
	# Si estamos en ventana de inmunidad por el mismo ataque, lo ignoramos por completo
	if is_invulnerable and last_attack_received == attack:
		return

	# Activamos el bloqueo para este swing específico
	is_invulnerable = true
	last_attack_received = attack

	# 1. Registrar el combo en el jugador estrictamente una vez
	if hitbox and hitbox.owner and hitbox.owner.has_method("add_combo"):
		hitbox.owner.add_combo()

	# 2. Calcular knockback y enviar daño/launcher al enemigo
	var facing_dir = 1 if enemy.global_position.x > hitbox.global_position.x else -1
	var knockback_vector = Vector2(
		attack.knockback_force_x * facing_dir, 
		attack.knockback_force_y
	)
	
	enemy.take_damage(
		attack.damage, 
		knockback_vector, 
		attack.enemy_gravity_multiplier 
	)
	_reproducir_sfx_impacto(attack)

	# 3. Limpiamos la inmunidad cuando termine la duración típica del ataque (0.3s)
	# permitiendo que el siguiente combo o ataque normal sí entre sin problemas.
	get_tree().create_timer(0.3).timeout.connect(func():
		if last_attack_received == attack:
			is_invulnerable = false
			last_attack_received = null
	)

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
