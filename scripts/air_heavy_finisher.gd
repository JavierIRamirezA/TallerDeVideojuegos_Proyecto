extends State
 
class_name AirHeavyFinisher

@export var return_state: State
@export var return_animation_node: String = "fall"
@export var modifier: float

@export var attack_data: AttackData

func on_enter():
	character.direction_locked = true
	playback.travel("attack_finisher")
	character.velocity.y = 10
	character.gravity_mult = modifier
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = attack_data
	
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
