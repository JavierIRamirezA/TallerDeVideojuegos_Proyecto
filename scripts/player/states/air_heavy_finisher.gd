extends State
 
class_name AirHeavyFinisher

@export var return_state: State
@export var return_animation_node: String = "fall"
@export var modifier: float

@export var attack_data: AttackData
@export var base_damage: float = 12.0
@export var damage_per_combo: float = 6.0

var active_attack_data: AttackData

func on_enter():
	character.direction_locked = true
	playback.travel("attack_finisher")
	character.velocity.y = 10
	character.gravity_mult = modifier
	
	if attack_data:
		active_attack_data = attack_data.duplicate()
		
		var current_combo = 0
		if character and "combo_count" in character:
			current_combo = character.combo_count
			
		active_attack_data.damage = base_damage + (current_combo * damage_per_combo)
		print("¡Finisher Aéreo! Daño escalado a: ", active_attack_data.damage)
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = active_attack_data
	
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_finisher"):
		character.gravity_mult = 1
		next_state = return_state
		playback.travel(return_animation_node)
		
func alter_gravity(modifier: float):
	character.gravity_mult = modifier
	
func alter_velocity(new_velocity_x: float, new_velocity_y: float):
	character.velocity.x = new_velocity_x
	character.velocity.y = new_velocity_y
		
func on_exit():
	set_cancel_window("all", false)
	character.direction_locked = false
	
	if character and character.has_method("reset_combo"):
		character.reset_combo()
