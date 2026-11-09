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

	# 3. Limpiamos la inmunidad cuando termine la duración típica del ataque (0.3s)
	# permitiendo que el siguiente combo o ataque normal sí entre sin problemas.
	get_tree().create_timer(0.3).timeout.connect(func():
		if last_attack_received == attack:
			is_invulnerable = false
			last_attack_received = null
	)

func _on_area_entered(area: Area2D) -> void:
	# Este puente asegura compatibilidad si entra por señal pura de área
	if area.is_in_group("player_hitbox") and area is AttackHitbox and area.current_attack:
		receive_attack(area.current_attack, area)
