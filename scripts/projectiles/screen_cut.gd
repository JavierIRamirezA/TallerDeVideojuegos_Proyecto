extends Area2D

@export var damage: int = 30

@onready var anim = $AnimatedSprite2D
@onready var col = $CollisionShape2D

func _ready():
	add_to_group("hitbox")
	add_to_group("proyectil_enemigo")
	monitoring = true
	monitorable = true
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	col.disabled = true
	anim.play("default") # Animación que avisa, corta y desaparece
	anim.animation_finished.connect(queue_free)
	
	# El daño se activa a la mitad de la animación (ajústalo con un Timer o AnimationPlayer)
	await get_tree().create_timer(0.4).timeout
	if not is_inside_tree() or not is_instance_valid(col):
		return
	col.disabled = false

func _on_body_entered(body):
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(30)
		if "last_attacker_position" in body:
			body.last_attacker_position = global_position
		body.take_damage(damage)
		col.set_deferred("disabled", true)

func _on_area_entered(area: Area2D) -> void:
	if area is Hurtbox or area.name == "PlayerHurtbox":
		col.set_deferred("disabled", true)
