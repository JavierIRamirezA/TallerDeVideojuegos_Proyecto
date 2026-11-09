class_name PlayerStats
extends Resource

@export var max_health: float = 100.0
var current_health: float

func init() -> void:
	current_health = max_health
