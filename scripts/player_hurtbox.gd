class_name Hurtbox
extends Area2D

signal damaged(amount: int)

@export var health_component: HealthManager

func _ready() -> void:
	monitorable = false
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("hitbox"):
		var damage_to_deal = 10
		
		if "damage" in area:
			damage_to_deal = area.damage
			
		if health_component:
			# CORRECCIÓN: Llamamos a 'damage' que es el método real de tu HealthManager
			health_component.damage(damage_to_deal)
			
		damaged.emit(damage_to_deal)
		print("¡Golpe recibido! Daño: ", damage_to_deal)
