class_name PlayerStateDead
extends State

# Usamos on_enter (coincide con CharacterStateMachine)
func on_enter() -> void:
	super.on_enter()
	can_move = false
	
	# Reproducir animación de muerte (asegúrate de que en el AnimationTree se llame "Death" o "death")
	if playback:
		playback.travel("death")
	
	# Detener movimiento horizontal (permitiendo caer por gravedad al piso) y apagar la hurtbox
	if character:
		character.velocity.x = 0.0
		if character.velocity.y < 0.0:
			character.velocity.y = 0.0
		var hurtbox_shape = character.get_node_or_null("PlayerHurtbox/CollisionShape2D")
		if hurtbox_shape:
			hurtbox_shape.set_deferred("disabled", true)
		
	print("El jugador ha entrado en estado DEAD permanentemente.")
