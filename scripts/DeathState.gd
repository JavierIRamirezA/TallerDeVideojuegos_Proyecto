class_name PlayerStateDead
extends State

# Usamos on_enter (coincide con CharacterStateMachine)
func on_enter() -> void:
	super.on_enter()
	
	# Reproducir animación de muerte (asegúrate de que en el AnimationTree se llame "Death" o "death")
	if playback:
		playback.travel("death")
	
	# Detener movimiento y apagar la hurtbox para que no reciba más daño
	if character:
		character.velocity = Vector2.ZERO
		var hurtbox_shape = character.get_node_or_null("PlayerHurtbox/CollisionShape2D")
		if hurtbox_shape:
			hurtbox_shape.set_deferred("disabled", true)
		
	print("El jugador ha entrado en estado DEAD permanentemente.")
