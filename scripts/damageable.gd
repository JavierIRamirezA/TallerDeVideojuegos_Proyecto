extends Node

class_name Damageable

@export var health : int = 1

func hit(damage : int):
	health -= damage
	
	if(health <= 0):
		get_parent().queue_free()
