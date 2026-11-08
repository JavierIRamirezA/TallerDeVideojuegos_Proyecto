# AttackHitbox.gd (Se lo pones al nodo Area2D llamado AttackHitbox)
class_name AttackHitbox
extends Area2D

@export var current_attack: AttackData

func _ready():
	# Desactivar la hitbox al iniciar para que no hiera antes de tiempo
	# Añadir al grupo para que los enemigos lo reconozcan fácilmente
	add_to_group("player_hitbox")

# Función para activar/desactivar desde la animación
func enable_hitbox():
	monitorable = true

func disable_hitbox():
	monitorable = false
