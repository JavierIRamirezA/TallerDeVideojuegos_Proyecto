class_name EnemyBase
extends CharacterBody2D

enum State { IDLE, CHASE, ATTACK, HIT, DEAD, SPECIAL }
var current_state = State.IDLE

@export var speed: float = 100.0
@export var max_health: int = 100
var current_health: int = max_health

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var player_ref: Node2D = null

@onready var anim = $AnimatedSprite2D

func _ready():
	current_health = max_health
	# Conectamos la señal de la animación por código de forma segura
	if not anim.animation_finished.is_connected(_on_anim_finished):
		anim.animation_finished.connect(_on_anim_finished)

func _physics_process(delta):
	# 1. Aplicar gravedad SIEMPRE primero
	if not is_on_floor():
		velocity.y += gravity * delta

	# 2. Si está recibiendo daño o muerto, dejamos que caiga y cortamos la lógica
	if current_state == State.DEAD or current_state == State.HIT:
		move_and_slide() 
		return
		
	# Llama a la máquina de estados que los enemigos hijos sobreescribirán
	process_state_machine(delta)
	move_and_slide()

# Función virtual para ser sobreescrita por los hijos
func process_state_machine(_delta):
	pass

# Esta es la función que llama la espada de tu jugador
func take_damage(amount: int):
	if current_state == State.DEAD:
		return 

	current_health -= amount
	
	if current_health <= 0:
		current_state = State.DEAD
		anim.play("death")
		velocity.x = 0 # Frenarlo en seco
		$CollisionShape2D.set_deferred("disabled", true) # Apaga el cuerpo físico
	else:
		current_state = State.HIT
		anim.play("hit")
		velocity.x = 0

func _on_player_detector_body_entered(body):
	if body.is_in_group("player"):
		player_ref = body
		current_state = State.CHASE

# 3. Transiciones al terminar animaciones universales
func _on_anim_finished():
	if current_state == State.DEAD:
		queue_free() # Borra al enemigo de la memoria RAM y del nivel
	elif current_state == State.HIT:
		# Si sobrevive, vuelve a perseguir (o a quedarse quieto)
		current_state = State.CHASE if player_ref else State.IDLE
