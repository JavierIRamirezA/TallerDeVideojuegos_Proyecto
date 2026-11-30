extends CharacterBody2D

@export var speed: float = 60.0
@export var float_speed: float = 4.0
@export var float_amplitude: float = 25.0
@export var attack_distance: float = 150.0 # Mantiene esta distancia con el jugador
@export var skull_scene: PackedScene # Escena del proyectil (cráneo)
@export var max_health: int = 50

var current_health: int = 50
var is_dead: bool = false
var is_hit: bool = false # NUEVO: Control de estado de impacto/hitstun
var player_ref: Node2D = null
var is_attacking: bool = false
var time_passed: float = 0.0

@onready var anim = $AnimatedSprite2D
@onready var attack_timer = $AttackTimer
@onready var shoot_pos = $ShootPosition

func _ready():
	current_health = max_health
	anim.animation_finished.connect(_on_anim_finished)
	anim.frame_changed.connect(_on_frame_changed)
	attack_timer.timeout.connect(_on_attack_timer_timeout)

func _physics_process(delta):
	if is_dead:
		move_and_slide()
		return
		
	time_passed += delta

	# NUEVO: Si está en estado de impacto (HIT), dejamos que el knockback actúe y frene con fricción
	if is_hit:
		velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
		move_and_slide()
		return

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
			if anim.sprite_frames and anim.sprite_frames.has_animation("fly"):
				anim.play("fly")
	else:
		velocity = velocity.move_toward(Vector2.ZERO, speed * delta * 5.0)
		velocity.y += sin(time_passed * float_speed) * (float_amplitude * 0.5)
		if not is_attacking:
			if anim.sprite_frames and anim.sprite_frames.has_animation("idle"):
				anim.play("idle")

	move_and_slide()

func _on_player_detector_body_entered(body):
	if body.is_in_group("player"):
		player_ref = body
		if not is_dead and not is_hit:
			attack_timer.start()

func _on_attack_timer_timeout():
	if player_ref and not is_dead and not is_hit:
		is_attacking = true
		var attacks = ["attack_1", "attack_2", "attack_3"]
		var chosen_attack = attacks.pick_random()
		if anim.sprite_frames and anim.sprite_frames.has_animation(chosen_attack):
			anim.play(chosen_attack)

func _on_frame_changed():
	if is_attacking and anim.animation.begins_with("attack") and anim.frame == 4:
		shoot()

func shoot():
	if skull_scene and player_ref:
		var skull = skull_scene.instantiate()
		skull.direction = shoot_pos.global_position.direction_to(player_ref.global_position)
		skull.global_position = shoot_pos.global_position
		get_tree().current_scene.add_child(skull)
		if ResourceLoader.exists("res://SFX/Blade Recall Magic 02.wav"):
			AudioSettings.asegurar_buses()
			var sfx := AudioStreamPlayer2D.new()
			sfx.bus = &"SFX"
			sfx.stream = load("res://SFX/Blade Recall Magic 02.wav")
			sfx.pitch_scale = randf_range(1.1, 1.25)
			sfx.volume_db = -5.0
			add_child(sfx)
			sfx.finished.connect(sfx.queue_free)
			sfx.play()

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, gravity_mult: float = 1.0) -> bool:
	if is_dead:
		return false
		
	current_health -= int(amount)
	
	# Interrumpimos cualquier ataque en curso al recibir daño
	is_attacking = false
	attack_timer.stop()
	
	# Activamos el estado de impacto para permitir que el knockback mueva al enemigo
	is_hit = true
	if knockback != Vector2.ZERO:
		velocity = knockback
	
	# Si el ataque tiene un componente vertical (launcher), puedes usar gravedad temporal si lo deseas
	# (los enemigos voladores pueden ignorarla o usar una fracción reducida si se desea)
	
	if current_health <= 0:
		is_dead = true
		is_hit = false
		attack_timer.stop()
		_reproducir_sfx_muerte()
		if has_node("CollisionShape2D"):
			$CollisionShape2D.set_deferred("disabled", true)
		if anim.sprite_frames and anim.sprite_frames.has_animation("death"):
			anim.play("death")
		else:
			queue_free()
	else:
		if anim.sprite_frames and anim.sprite_frames.has_animation("hit"):
			anim.play("hit")
	return true

func _on_anim_finished():
	if is_dead:
		queue_free()
		return
	if anim.animation == "hit" and not is_dead:
		is_hit = false # Finaliza el aturdimiento y devuelve el control a la IA
		if player_ref:
			if anim.sprite_frames and anim.sprite_frames.has_animation("fly"):
				anim.play("fly")
				attack_timer.start()
		else:
			if anim.sprite_frames and anim.sprite_frames.has_animation("idle"):
				anim.play("idle")
	elif anim.animation.begins_with("attack"):
		is_attacking = false

func _reproducir_sfx_muerte() -> void:
	var ruta := "res://SFX/universfield-character-fall-impact-352287-enemies.mp3"
	if not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer2D.new()
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = randf_range(0.95, 1.05)
	sfx.volume_db = -2.5
	sfx.global_position = global_position
	var parent_node: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	parent_node.add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()
