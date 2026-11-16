extends Area2D

var speed: float = 400.0
var direction: int = 1
var damage: int = 25

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

func _ready() -> void:
	add_to_group("hitbox")
	add_to_group("proyectil_enemigo")
	monitoring = true
	monitorable = true
	if sprite:
		sprite.flip_h = (direction < 0)
		sprite.play("default")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	get_tree().create_timer(4.0).timeout.connect(queue_free)

func _physics_process(delta):
	position.x += speed * direction * delta

func _on_body_entered(body):
	if body.is_in_group("player"):
		if "last_attacker_position" in body:
			body.last_attacker_position = global_position
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area is Hurtbox or area.name == "PlayerHurtbox":
		call_deferred("queue_free")
