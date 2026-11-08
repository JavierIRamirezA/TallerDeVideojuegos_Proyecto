# EnemyHurtbox.gd (Se lo pones al Area2D Hurtbox del enemigo)
class_name EnemyHurtbox
extends Area2D

@export var enemy: CharacterBody2D # Referencia al script principal del enemigo

func _ready() -> void:
	# Conectar la señal cuando un Area entra en esta Hurtbox
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_hitbox"):
		if area is AttackHitbox and area.current_attack:
			var attack: AttackData = area.current_attack
			
			var facing_dir = 1 if enemy.global_position.x > area.global_position.x else -1
			var knockback_vector = Vector2(
				attack.knockback_force_x * facing_dir, 
				attack.knockback_force_y
			)
			
			# --- AÑADE ESTE PRINT ---
			print("Hurtbox enviando gravedad: ", attack.enemy_gravity_multiplier)
			
			enemy.take_damage(
				attack.damage, 
				knockback_vector, 
				attack.enemy_gravity_multiplier 
			)
