class_name AttackHitbox
extends Area2D

@export var current_attack: AttackData

func _ready() -> void:
	add_to_group("player_hitbox")
	if not is_connected("area_entered", _on_area_entered):
		connect("area_entered", _on_area_entered)
	monitoring = false

func enable_hitbox() -> void:
	monitoring = true

func disable_hitbox() -> void:
	monitoring = false

func _on_area_entered(area: Area2D) -> void:
	if not monitoring:
		return
		
	if area.is_in_group("enemy_hurtbox") or area.name.to_lower().contains("hurtbox"):
		if area.has_method("receive_attack") and current_attack:
			area.receive_attack(current_attack, self) # Le pasamos también nuestra referencia
