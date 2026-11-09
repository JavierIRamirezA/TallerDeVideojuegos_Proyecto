extends Area2D

var speed: float = 400.0
var direction: int = 1
var damage: int = 25

func _physics_process(delta):
	position.x += speed * direction * delta

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
