# AttackData.gd
class_name AttackData
extends Resource

@export var damage: float = 10.0
@export var knockback_force_x: float = 200.0
@export var knockback_force_y: float = -100.0
@export var hitstun_duration: float = 0.15

# NUEVO: Multiplicador de gravedad para el enemigo al recibir este ataque
@export_range(0.0, 1.0) var enemy_gravity_multiplier: float = 1.0
