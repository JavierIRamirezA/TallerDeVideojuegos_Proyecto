extends Area2D

func _on_body_entered(body):
	if body.has_method("apply_next_sacrifice"):
		body.apply_next_sacrifice()
		queue_free()
