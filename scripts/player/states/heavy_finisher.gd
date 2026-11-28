extends State

class_name HeavyFinisher

@export var return_state: State
@export var return_animation_node: String = "move"

@export var attack_data: AttackData
@export var base_damage: float = 10.0      # Daño base
@export var damage_per_combo: float = 5.0  # Daño extra por cada golpe previo

var active_attack_data: AttackData

func on_enter():
	character.direction_locked = true
	playback.travel("attack_finisher")
	
	# Duplicamos y escalamos el daño en base al combo actual
	if attack_data:
		active_attack_data = attack_data.duplicate()
		
		var current_combo = 0
		if character and "combo_count" in character:
			current_combo = character.combo_count
			
		active_attack_data.damage = base_damage + (current_combo * damage_per_combo)
		print("¡Finisher Terrestre! Daño escalado a: ", active_attack_data.damage)
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = active_attack_data
	
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_finisher"):
		next_state = return_state
		playback.travel(return_animation_node)

func on_exit():
	character.direction_locked = false
	set_cancel_window("all", false)
	
	# Reiniciamos el combo al terminar el finisher
	if character and character.has_method("reset_combo"):
		character.reset_combo()
