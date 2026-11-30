class_name EnemyHitbox
extends Area2D

@export var damage: int = 30 # Definimos la variable que tu hurtbox busca

func _ready() -> void:
	# Nos aseguramos de añadirla al grupo que exige la hurtbox por código
	add_to_group("hitbox")
	
	# Configuración recomendada para una Hitbox ofensiva
	monitoring = false
	monitorable = true
