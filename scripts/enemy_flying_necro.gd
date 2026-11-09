extends CharacterBody2D

@export var speed: float = 60.0
@export var float_speed: float = 4.0
@export var float_amplitude: float = 25.0
@export var attack_distance: float = 150.0 # Mantiene esta distancia con el jugador
@export var skull_scene: PackedScene # Te pedirá la escena en el Inspector
@export var max_health: int = 50

var current_health: int = 50
var is_dead: bool = false
var player_ref: Node2D = null
var is_attacking: bool = false
var time_passed: float = 0.0

@onready var anim = $AnimatedSprite2D
@onready var attack_timer = $AttackTimer
@onready var shoot_pos = $ShootPosition

func _ready():
	current_health = max_health
	anim.animation_finished.connect(_on_anim_finished)
	anim.frame_changed.connect(_on_frame_changed) # Detectará los frames del ataque
	attack_timer.timeout.connect(_on_attack_timer_timeout)

func _physics_process(delta):
	if is_dead:
		move_and_slide()
		return
		
	time_passed += delta

	if player_ref:
		var distance = global_position.distance_to(player_ref.global_position)
		var target_velocity = Vector2.ZERO
		
		# 1. Lógica para guardar distancia: solo avanza si está muy lejos
		if distance > attack_distance:
			var direction = global_position.direction_to(player_ref.global_position)
			target_velocity = direction * speed
			
		# 2. La levitación ocurre siempre, incluso si está detenido atacando
		target_velocity.y += sin(time_passed * float_speed) * float_amplitude
		velocity = target_velocity
		
		# 3. Orientar visualmente al enemigo y al Marker2D del disparo
		var dir_x = sign(player_ref.global_position.x - global_position.x)
		if dir_x != 0:
			anim.flip_h = dir_x < 0
			shoot_pos.position.x = abs(shoot_pos.position.x) * dir_x
			
		if not is_attacking:
			anim.play("fly")
	else:
		velocity = velocity.move_toward(Vector2.ZERO, speed * delta * 5.0)
		velocity.y += sin(time_passed * float_speed) * (float_amplitude * 0.5)
		if not is_attacking:
			anim.play("idle")

	move_and_slide()

func _on_player_detector_body_entered(body):
	if body.is_in_group("player"):
		player_ref = body
		attack_timer.start()

func _on_attack_timer_timeout():
	if player_ref:
		is_attacking = true
		var attacks = ["attack_1", "attack_2", "attack_3"]
		anim.play(attacks.pick_random())

func _on_frame_changed():
	# Modifica el '4' por el número de frame exacto donde el báculo brilla/lanza
	if is_attacking and anim.animation.begins_with("attack") and anim.frame == 4:
		shoot()

func shoot():
	if skull_scene and player_ref:
		var skull = skull_scene.instantiate()
		
		# Apunta el cráneo directamente hacia el jugador
		skull.direction = shoot_pos.global_position.direction_to(player_ref.global_position)
		skull.global_position = shoot_pos.global_position
		
		# Se añade como hijo del Nivel, NO del enemigo, para que vuele independiente
		get_tree().current_scene.add_child(skull)

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, _gravity_mult: float = 1.0) -> void:
	if is_dead:
		return
	current_health -= int(amount)
	if knockback != Vector2.ZERO:
		velocity = knockback
	if current_health <= 0:
		is_dead = true
		anim.play("death")
		attack_timer.stop()
		if has_node("CollisionShape2D"):
			$CollisionShape2D.set_deferred("disabled", true)
		await anim.animation_finished
		queue_free()
	else:
		anim.play("hit")

func _on_anim_finished():
	if anim.animation == "hit" and not is_dead:
		if player_ref:
			anim.play("fly")
		else:
			anim.play("idle")
	elif anim.animation.begins_with("attack"):
		is_attacking = false
