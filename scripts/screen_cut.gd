extends Area2D

@onready var anim = $AnimatedSprite2D
@onready var col = $CollisionShape2D

func _ready():
	col.disabled = true
	anim.play("default") # Animación que avisa, corta y desaparece
	anim.animation_finished.connect(queue_free)
	
	# El daño se activa a la mitad de la animación (ajústalo con un Timer o AnimationPlayer)
	await get_tree().create_timer(0.4).timeout
	col.disabled = false 

func _on_body_entered(body):
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(30)
