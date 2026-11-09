class_name HealthManager
extends Node

signal health_changed(current_health: int, max_health: int)
signal died
signal invulnerability_started
signal invulnerability_ended
signal damage_accepted # <--- Nueva señal para cuando el daño entra de verdad

@export var max_health: int = 100
@onready var current_health: int = max_health

@export var iframe_duration: float = 0.5 
var invulnerable: bool = false

func damage(amount: int) -> void:
	if invulnerable:
		return
		
	current_health = max(0, current_health - amount)
	print("¡Daño recibido! Vida restante: ", current_health)
	
	health_changed.emit(current_health, max_health)
	damage_accepted.emit() # <--- Avisamos que el daño fue aceptado con éxito
	
	if current_health <= 0:
		died.emit()
	else:
		trigger_iframes()

func trigger_iframes() -> void:
	invulnerable = true
	invulnerability_started.emit()
	
	await get_tree().create_timer(iframe_duration).timeout	
	
	invulnerable = false
	invulnerability_ended.emit()
