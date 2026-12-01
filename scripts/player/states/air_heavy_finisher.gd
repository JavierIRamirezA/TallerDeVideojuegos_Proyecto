extends State
 
class_name AirHeavyFinisher

@export var return_state: State
@export var return_animation_node: String = "fall"
@export var modifier: float

@export var attack_data: AttackData
@export var base_damage: float = 25.0
@export var damage_per_combo: float = 8.0

var active_attack_data: AttackData
var safety_timer: float = 0.0
var windup_track_timer: float = 0.0

func on_enter():
	next_state = null
	character.direction_locked = true
	character.lock_movement = true
	playback.stop()
	playback.start("attack_finisher", true)
	var anim_tree := character.get_node_or_null("AnimationTree") as AnimationTree
	if anim_tree:
		anim_tree.advance(0.0)
	character.velocity.y = 10
	character.gravity_mult = modifier
	safety_timer = 0.85
	windup_track_timer = 0.36
	
	if attack_data:
		active_attack_data = attack_data.duplicate()
		active_attack_data.is_finisher = true
		
		var current_combo = 0
		if character and "combo_count" in character:
			current_combo = character.combo_count
			
		active_attack_data.damage = base_damage + (current_combo * damage_per_combo)
		active_attack_data.hitstop_duration += minf(current_combo * 0.008, 0.04)
		active_attack_data.shake_intensity += minf(current_combo * 0.6, 3.5)
		print("¡Finisher Aéreo! Daño escalado a: ", active_attack_data.damage)
	
	begin_attack_hitbox(active_attack_data)

func state_process(delta: float):
	if safety_timer > 0.60 and playback.get_current_node() != "attack_finisher":
		playback.start("attack_finisher", true)
	if windup_track_timer > 0.0:
		windup_track_timer -= delta
		var desired: Vector2 = character.compute_air_tracking_velocity(character.facing_direction, 0.0, 0.0, 22.0, 165.0, 115.0)
		character.velocity.x = move_toward(character.velocity.x, desired.x, 1400.0 * delta)
		character.velocity.y = move_toward(character.velocity.y, desired.y, 900.0 * delta)
	else:
		character.apply_attack_braking(delta, 520.0, 22.0)
	if character.is_on_floor():
		character.gravity_mult = 1.0
		next_state = return_state
		return
	safety_timer -= delta
	if safety_timer <= 0.0:
		character.gravity_mult = 1.0
		next_state = return_state
		playback.travel(return_animation_node)
	
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_finisher"):
		if safety_timer > 0.70:
			return
		character.gravity_mult = 1
		next_state = return_state
		playback.travel(return_animation_node)
		
func alter_gravity(new_modifier: float):
	if character and character.state_machine and character.state_machine.current_state == self:
		character.gravity_mult = new_modifier
	
func alter_velocity(new_velocity_x: float, new_velocity_y: float):
	if character and character.state_machine and character.state_machine.current_state == self:
		var vel: Vector2 = character.compute_air_tracking_velocity(character.facing_direction, new_velocity_x, new_velocity_y, 22.0, 165.0, 115.0)
		character.velocity.x = vel.x
		character.velocity.y = vel.y
		
func on_exit():
	set_cancel_window("all", false)
	character.gravity_mult = 1.0
	character.lock_movement = false
	character.direction_locked = false
	end_attack_hitbox()
	
	if character and character.has_method("reset_combo") and not character.get("is_finisher_state"):
		character.reset_combo()
