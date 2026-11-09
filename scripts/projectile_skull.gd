extends Area2D

var speed: float = 500.0
var direction: Vector2 = Vector2.RIGHT

func _physics_process(delta):
	position += direction * speed * delta

func _on_body_entered(body):
	if body.is_in_group("player"):
		# Aquí irá el código de daño futuro
		queue_free()

func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()
