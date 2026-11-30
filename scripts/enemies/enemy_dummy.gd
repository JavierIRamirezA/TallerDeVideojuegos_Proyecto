# enemy_dummy.gd
extends CharacterBody2D

@export var max_health: float = 500.0
var current_health: float

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var gravity_multiplier: float = 1.0
var float_timer: Timer

# NUEVO: Un pequeño margen para ignorar el suelo justo al recibir un lanzamiento
var air_grace_period: float = 0.0

func _ready() -> void:
	current_health = max_health
	
	float_timer = Timer.new()
	float_timer.one_shot = true
	float_timer.wait_time = 0.28
	float_timer.timeout.connect(_on_float_timer_timeout)
	add_child(float_timer)

func _physics_process(delta: float) -> void:
	# Reducir el tiempo de gracia si está activo
	if air_grace_period > 0:
		air_grace_period -= delta

	# Si no está en el suelo (O si está en periodo de gracia tras un lanzamiento)
	if not is_on_floor() or air_grace_period > 0:
		velocity.y += gravity * gravity_multiplier * delta
	else:
		# Solo si realmente está en el suelo y sin gracia activa, reseteamos
		gravity_multiplier = 1.0
		if float_timer.is_stopped() == false:
			float_timer.stop()
		
		velocity.x = move_toward(velocity.x, 0, 600 * delta)

	move_and_slide()

func take_damage(amount: float, knockback_vector: Vector2, new_gravity_mult: float = 1.0) -> bool:
	if current_health <= 0.0:
		return false
	current_health -= amount
	print("Enemigo RECIBIÓ gravedad: ", new_gravity_mult)
	
	velocity = knockback_vector
	gravity_multiplier = new_gravity_mult
	
	# Si el ataque va hacia arriba (Launcher desde el suelo)
	if knockback_vector.y < 0:
		global_position.y -= 4.0        # Lo sacamos a la fuerza del suelo
		air_grace_period = 0.15         # Le damos 0.15 segundos de "inmunidad" al is_on_floor()
	
	if new_gravity_mult < 1.0:
		float_timer.start()
	else:
		float_timer.stop()
	
	if current_health <= 0:
		die()
	return true

func _on_float_timer_timeout() -> void:
	gravity_multiplier = 1.0
	print("Ventana de combo aéreo terminada.")

func die() -> void:
	print("Enemigo derrotado")
	queue_free()
