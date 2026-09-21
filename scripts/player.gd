extends CharacterBody2D


# ============================================================
# MOVIMIENTO
# ============================================================

var SPEED = 200
var JUMP_VELOCITY = -200
var DOUBLE_JUMP_VELOCITY = -200
var GRAVITY = 1000


# ============================================================
# DASH
# ============================================================

var DASH_SPEED = 500
var DASH_TIME = 0.15

var dash_timer = 0.0
var is_dashing = false

# Dash aéreo disponible desde el inicio
var can_air_dash = true

var dash_cooldown = 0.5
var dash_cd_timer = 0.0


# ============================================================
# SALTO
# ============================================================

var has_double_jumped = false


# ============================================================
# ANIMACIÓN
# ============================================================

var is_double_jump_anim_playing = false


# ============================================================
# COMBATE
# ============================================================

var is_attacking = false
var attack_queued = false

# Dirección bloqueada durante el ataque
var attack_dir = 1

var combo_step = 0


# ============================================================
# NODOS
# ============================================================

@onready var sprite = $AnimatedSprite2D
@onready var melee_hitbox = $MeleeHitbox
@onready var laser_hitbox = $LaserHitbox


# ============================================================
# FÍSICA PRINCIPAL
# ============================================================

func _physics_process(delta):

	# --------------------------------------------------------
	# COOLDOWN DEL DASH
	# --------------------------------------------------------

	if dash_cd_timer > 0:
		dash_cd_timer -= delta


	# --------------------------------------------------------
	# DASH ACTIVO
	# --------------------------------------------------------

	if is_dashing:

		dash_timer -= delta

		if dash_timer <= 0:
			is_dashing = false
			sprite.modulate = Color(1, 1, 1)

		move_and_slide()
		update_animation()
		return


	# --------------------------------------------------------
	# GRAVEDAD
	# --------------------------------------------------------

	if not is_on_floor():

		if velocity.y < 0:
			velocity.y += GRAVITY * delta
		else:
			velocity.y += GRAVITY * 1.3 * delta

	else:

		has_double_jumped = false
		is_double_jump_anim_playing = false


	# --------------------------------------------------------
	# SALTO / DOBLE SALTO
	# --------------------------------------------------------

	if Input.is_action_just_pressed("jump"):

		if is_on_floor():
			jump()

		elif not has_double_jumped:
			double_jump()


	# --------------------------------------------------------
	# MOVIMIENTO HORIZONTAL
	# --------------------------------------------------------

	var dir = Input.get_axis("ui_left", "ui_right")

	if is_on_floor():

		if dir != 0:

			velocity.x = dir * SPEED * 0.5

			# No girar durante un ataque
			if not is_attacking:
				sprite.flip_h = dir < 0

		else:

			velocity.x = move_toward(
				velocity.x,
				0,
				SPEED
			)

	else:

		velocity.x = move_toward(
			velocity.x,
			dir * SPEED * 0.6,
			10
		)


	# --------------------------------------------------------
	# DASH
	# --------------------------------------------------------

	if Input.is_action_just_pressed("dash"):

		if not is_attacking and dash_cd_timer <= 0:

			# Dash terrestre o aéreo
			if is_on_floor() or can_air_dash:
				start_dash()


	# --------------------------------------------------------
	# MELEE
	# --------------------------------------------------------

	if Input.is_action_just_pressed("melee"):

		if is_attacking:

			# Siempre se puede encadenar el combo
			attack_queued = true

		else:

			melee_attack()


	# --------------------------------------------------------
	# RANGED / HEAVY ATTACK
	# --------------------------------------------------------

	if Input.is_action_just_pressed("shoot"):

		if not is_attacking:
			shoot()


	# --------------------------------------------------------
	# APLICAR MOVIMIENTO
	# --------------------------------------------------------

	move_and_slide()

	update_animation()


# ============================================================
# SALTOS
# ============================================================

func jump():

	velocity.y = JUMP_VELOCITY


func double_jump():

	velocity.y = DOUBLE_JUMP_VELOCITY

	has_double_jumped = true

	# Si posteriormente quieres una animación específica:
	#
	# is_double_jump_anim_playing = true
	# sprite.play("double_jump")


# ============================================================
# DASH
# ============================================================

func start_dash():

	is_dashing = true

	dash_timer = DASH_TIME
	dash_cd_timer = dash_cooldown

	# Dirección según hacia dónde mira el personaje
	velocity.x = DASH_SPEED if not sprite.flip_h else -DASH_SPEED

	# Efecto visual
	sprite.modulate = Color(2, 2, 2)


# ============================================================
# MELEE
# ============================================================

func melee_attack():

	is_attacking = true
	attack_queued = false
	combo_step = 1

	# Bloquear dirección del combo
	attack_dir = -1 if sprite.flip_h else 1


	while combo_step <= 3:

		# ----------------------------------------------------
		# SELECCIONAR ANIMACIÓN
		# ----------------------------------------------------

		var animation_name = "attack_" + str(combo_step)

		sprite.play(animation_name)


		# ----------------------------------------------------
		# HITBOX
		# ----------------------------------------------------

		melee_hitbox.position.x = 20 * attack_dir
		melee_hitbox.monitoring = true

		await get_tree().create_timer(0.1).timeout

		melee_hitbox.monitoring = false


		# ----------------------------------------------------
		# ESPERAR FIN DE LA ANIMACIÓN
		# ----------------------------------------------------

		await sprite.animation_finished


		# ----------------------------------------------------
		# COMPROBAR SI SE QUIERE CONTINUAR
		# ----------------------------------------------------

		if not attack_queued:
			break

		attack_queued = false
		combo_step += 1


	# --------------------------------------------------------
	# TERMINAR COMBO
	# --------------------------------------------------------

	combo_step = 0
	is_attacking = false

	update_animation()



# ============================================================
# RANGED / HEAVY ATTACK
# ============================================================

func shoot():

	is_attacking = true

	# Bloquear dirección del ataque
	attack_dir = -1 if sprite.flip_h else 1

	laser_hitbox.position.x = 30 * attack_dir

	# Reproducir animación
	sprite.play("heavy_attack")


	# --------------------------------------------------------
	# CARGA
	# --------------------------------------------------------

	await get_tree().create_timer(1.0).timeout


	# --------------------------------------------------------
	# HITBOX ACTIVO
	# --------------------------------------------------------

	laser_hitbox.monitoring = true

	await get_tree().create_timer(0.1).timeout

	laser_hitbox.monitoring = false


	# --------------------------------------------------------
	# FINAL DEL ATAQUE
	# --------------------------------------------------------

	is_attacking = false

	# Volver a una animación normal inmediatamente
	update_animation()




# ============================================================
# ANIMACIONES
# ============================================================

func update_animation():

	# --------------------------------------------------------
	# DASH
	# --------------------------------------------------------

	if is_dashing:

		if is_on_floor():
			sprite.play("run")
		else:
			sprite.play("jump")

		return


	# --------------------------------------------------------
	# ATAQUE
	# --------------------------------------------------------

	if is_attacking:
		return


	# --------------------------------------------------------
	# AIRE
	# --------------------------------------------------------

	if not is_on_floor():

		if is_double_jump_anim_playing:

			if sprite.animation != "double_jump":
				is_double_jump_anim_playing = false

			else:
				return


		if velocity.y < 0:

			if sprite.animation != "jump":
				sprite.play("jump")

		else:

			if sprite.animation != "fall":
				sprite.play("fall")

		return


	# --------------------------------------------------------
	# SUELO
	# --------------------------------------------------------

	if abs(velocity.x) > 1:

		sprite.play("run")

	else:

		sprite.play("idle")


# ============================================================
# MELEE HITBOX
# ============================================================

func _on_melee_hitbox_body_entered(body: Node2D) -> void:

	pass
