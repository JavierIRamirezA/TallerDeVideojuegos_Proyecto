# enemy_base.gd
class_name EnemyBase
extends CharacterBody2D

enum State {
	IDLE, CHASE, ATTACK, HIT, DEAD, SPECIAL,
	APPROACH, RETREAT, COMBO, PUNISHABLE,
	TELEPORT_OUT, TELEPORT_IN, JUMP_ATTACK,
	DASH_WINDUP, DASH_ATTACK, PROJECTILE_ATTACK,
	DESPERATION, HURT
}
var current_state = State.IDLE

@export var speed: float = 100.0
@export var max_health: int = 100
var current_health: int

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var player_ref: Node2D = null

@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") if has_node("AnimatedSprite2D") else get_node_or_null("Pivot/AnimatedSprite2D")

# --- NUEVAS VARIABLES DE FÍSICAS Y COMBATE (Sistema Dummy) ---
var gravity_multiplier: float = 1.0
var float_timer: Timer
var air_grace_period: float = 0.0
# -------------------------------------------------------------

func _ready():
	current_health = max_health
	
	# Configuramos el temporizador para flotación aérea de combos
	float_timer = Timer.new()
	float_timer.one_shot = true
	float_timer.wait_time = 0.28
	float_timer.timeout.connect(_on_float_timer_timeout)
	add_child(float_timer)

func _physics_process(delta):
	# Si está muerto, solo permitimos que caiga por gravedad y se deslice hasta tocar el suelo
	if current_state == State.DEAD:
		if not is_on_floor():
			velocity.y += gravity * gravity_multiplier * delta
			velocity.x = move_toward(velocity.x, 0, 200 * delta)
			move_and_slide()
		return
		
	# Reducir el tiempo de gracia si está activo
	if air_grace_period > 0:
		air_grace_period -= delta

	# Si no está en el suelo o está en periodo de gracia tras un lanzamiento vertical
	if not is_on_floor() or air_grace_period > 0:
		velocity.y += gravity * gravity_multiplier * delta
		
		# --- BLOQUEO DE MOVIMIENTO PROPIO EN EL AIRE ---
		# Mientras esté en el aire, anulamos la velocidad horizontal propia (IA/persecución)
		# para que no "camine" mágicamente en el aire, respetando el knockback o inercia del golpe.
		velocity.x = move_toward(velocity.x, 0, 200 * delta)
	else:
		gravity_multiplier = 1.0
		if not float_timer.is_stopped():
			float_timer.stop()
		
		# Si está en estado HIT o recibiendo fricción en el suelo, desaceleramos suavemente
		if current_state == State.HIT:
			velocity.x = move_toward(velocity.x, 0, 600 * delta)

	# Llama a la máquina de estados que los enemigos hijos sobreescribirán
	# (Nota: los hijos que evalúen State.CHASE en el aire no podrán aplicar run_speed 
	# gracias a que acabamos de bloquear la velocidad o puedes condicionarlo en los hijos)
	process_state_machine(delta)
	move_and_slide()

# Función virtual para ser sobreescrita por los hijos
func process_state_machine(_delta):
	pass

# Función unificada de daño (Soporta knockbacks, launchers y gravedad variable)
func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, gravity_mult: float = 1.0) -> bool:
	if current_state == State.DEAD:
		return false
	
	current_health -= int(amount)
	
	# Aplicamos físicas de impacto y multiplicador de gravedad
	if knockback != Vector2.ZERO:
		velocity = knockback
	gravity_multiplier = gravity_mult
	
	# Si el ataque es un launcher hacia arriba (desde el suelo)
	if knockback.y < 0:
		global_position.y -= 4.0 # Lo sacamos a la fuerza del suelo
		air_grace_period = 0.15 # Le damos inmunidad temporal al is_on_floor()
	
	# Manejo del temporizador de flotación aérea
	if gravity_mult < 1.0:
		float_timer.start()
	else:
		float_timer.stop()
	
	if current_health <= 0:
		current_state = State.DEAD
		_desactivar_colisiones_muerte()
		play_enemy_death_sfx("res://SFX/universfield-character-fall-impact-352287-enemies.mp3", randf_range(0.95, 1.05), -2.5)
		if anim and anim.sprite_frames and anim.sprite_frames.has_animation("death"):
			anim.play("death")
		else:
			if anim and anim.sprite_frames and anim.sprite_frames.has_animation("hit"):
				anim.stop()
				anim.play("hit")
			var tw := create_tween()
			tw.tween_property(self, "modulate:a", 0.0, 1.0)
			tw.tween_callback(queue_free)
	else:
		current_state = State.HIT
		if anim.sprite_frames and anim.sprite_frames.has_animation("hit"):
			anim.play("hit")
	return true

func _desactivar_colisiones_muerte() -> void:
	for ruta in ["AttackHitbox/CollisionShape2D", "Hurtbox/CollisionShape2D"]:
		var col := get_node_or_null(ruta) as CollisionShape2D
		if col:
			col.set_deferred("disabled", true)

func _on_float_timer_timeout() -> void:
	gravity_multiplier = 1.0

func play_enemy_sfx(ruta: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer2D.new()
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = pitch
	sfx.volume_db = vol_db
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()

func play_enemy_death_sfx(ruta: String, pitch: float = 1.0, vol_db: float = -2.5) -> void:
	if not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer2D.new()
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = pitch
	sfx.volume_db = vol_db + 6
	sfx.global_position = global_position
	var parent_node: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	parent_node.add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()

func _on_player_detector_body_entered(body):
	if body.is_in_group("player"):
		player_ref = body
		if current_state != State.DEAD and current_state != State.HIT:
			current_state = State.CHASE
