extends State

class_name AirLightAttack1

@export var return_state: State
@export var ground_state: State
@export var air_light_attack2: State
@export var air_heavy_finisher: State
@export var return_animation_node: String = "fall"
@export var modifier: float

@export var attack_data: AttackData

var vertical_input: float
var horizontal_input: float
var safety_timer: float = 0.0

func on_enter():
	character.direction_locked = true
	playback.travel("attack_air_light1")
	safety_timer = 0.6
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = attack_data
		hitbox.monitoring = true
	
func state_process(delta: float):
	if character.is_on_floor():
		character.gravity_mult = 1
		next_state = ground_state
		return

	safety_timer -= delta
	if safety_timer <= 0:
		character.gravity_mult = 1
		next_state = return_state
		playback.travel(return_animation_node)
		return

	if can_combo_cancel:
		if InputBuffer.has_action("light_attack"):
			next_state = air_light_attack2
		elif InputBuffer.has_action("heavy_attack"):
			next_state = air_heavy_finisher

func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_air_light1"):
		character.gravity_mult = 1
		next_state = return_state
		playback.travel(return_animation_node)
		
func alter_gravity(modifier: float):
	character.gravity_mult = modifier
	
func alter_velocity(new_velocity_x: float, new_velocity_y: float):
	character.velocity.x = new_velocity_x
	character.velocity.y = new_velocity_y
	
func on_exit():
	character.direction_locked = false
	set_cancel_window("all", false)
	
	if next_state and next_state.has_method("on_enter") and ground_state and next_state == ground_state:
		playback.travel("move")
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = null
		hitbox.monitoring = false
