extends State

class_name HeavyLauncher


@export var return_state: State
@export var air_light_attack1: State
@export var air_finisher_attack: State
@export var return_animation_node: String = "fall"
@export var x_launching_velocity: float
@export var y_launching_velocity: float
@export var modifier: float

@export var attack_data: AttackData

var vertical_input: float
var horizontal_input: float
var safety_timer: float = 0.0

func on_enter():
	character.direction_locked = true
	character.lock_movement = true
	var dir: float = character.facing_direction
	character.velocity.x = character.compute_tracking_velocity_x(dir, 22.0, 30.0, 45.0, 165.0, 95.0, 64.0)
	playback.travel("attack_launcher")
	safety_timer = 0.9
	begin_attack_hitbox(attack_data)
		
func state_process(delta: float):
	character.apply_attack_braking(delta, 750.0, 20.0)

	safety_timer -= delta
	if safety_timer <= 0.0:
		character.gravity_mult = 1.0
		character.lock_movement = false
		next_state = return_state
		playback.travel(return_animation_node)
		return

	if can_combo_cancel:
		if InputBuffer.has_action("light_attack") and air_light_attack1:
			next_state = air_light_attack1
		elif InputBuffer.has_action("heavy_attack") and air_finisher_attack:
			next_state = air_finisher_attack

func _on_animation_tree_animation_finished(anim_name: StringName):
	if (anim_name == "attack_launcher"):
		character.gravity_mult = 1.0
		character.lock_movement = false
		next_state = return_state
		playback.travel(return_animation_node)

func launch():
	var dir: float = character.facing_direction
	var sy: float = maxf(absf(character.global_scale.y), 0.1)
	var target: Dictionary = character.find_tracking_target(125.0, 175.0)
	var launch_vy: float = y_launching_velocity
	if target.get("found", false) and float(target["dy"]) < -25.0 * sy:
		launch_vy = clampf(float(target["dy"]) * 4.5, -420.0 * sy, y_launching_velocity)
	character.velocity.x = character.compute_tracking_velocity_x(dir, 22.0, x_launching_velocity, 35.0, 145.0, 125.0, 175.0)
	character.velocity.y = launch_vy
	character.gravity_mult = modifier if modifier > 0.0 else 0.35

func on_exit():
	character.gravity_mult = 1.0
	character.lock_movement = false
	character.direction_locked = false
	set_cancel_window("all", false)
	end_attack_hitbox()
