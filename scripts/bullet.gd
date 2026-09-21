extends Area2D

var speed = 250
var direction = Vector2.RIGHT

func _process(delta):
	position += direction * speed * delta

func _on_body_entered(body):
	if body.has_method("take_damage"):
		body.take_damage(1)
	queue_free()
