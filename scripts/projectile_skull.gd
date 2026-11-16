extends Area2D

var speed: float = 500.0
var direction: Vector2 = Vector2.RIGHT
var damage: int = 15

func _ready():
	add_to_group("proyectil_enemigo")

func _physics_process(delta):
	position += direction * speed * delta

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		elif body.has_node("HealthManager"):
			var hm = body.get_node("HealthManager")
			if hm.has_method("take_damage"):
				hm.take_damage(damage)
		queue_free()

func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()
