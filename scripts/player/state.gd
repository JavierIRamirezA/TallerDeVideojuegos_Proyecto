extends Node

class_name State

@export var can_move: bool = true
var can_combo_cancel: bool = false
var can_jump_cancel: bool = false
var can_dash_cancel: bool = false

var character : CharacterBody2D
var playback : AnimationNodeStateMachinePlayback
var next_state: State

func state_process(delta):
	pass
		
func state_input(event: InputEvent):
	pass

func on_enter():
	set_cancel_window("all", false)
	
func on_exit():
	set_cancel_window("all", false)

func begin_attack_hitbox(attack_data: AttackData) -> void:
	InputBuffer.clear_combat_actions()
	if character and character.has_node("AttackHitbox"):
		var hitbox := character.get_node("AttackHitbox")
		if hitbox.has_method("enable_hitbox"):
			hitbox.enable_hitbox(attack_data)
		else:
			hitbox.current_attack = attack_data
			hitbox.monitoring = true

func end_attack_hitbox() -> void:
	if character and character.has_node("AttackHitbox"):
		var hitbox := character.get_node("AttackHitbox")
		if hitbox.has_method("disable_hitbox"):
			hitbox.disable_hitbox()
		else:
			hitbox.current_attack = null
			hitbox.monitoring = false

func resolve_heavy_ground_branch(heavy_launcher: State, heavy_gapcloser: State, heavy_finisher: State) -> State:
	var vertical_input := Input.get_axis("up", "down")
	var horizontal_input := Input.get_axis("left", "right")
	if vertical_input < 0.0 and heavy_launcher:
		return heavy_launcher
	elif horizontal_input != 0.0 and horizontal_input == character.facing_direction and heavy_gapcloser:
		return heavy_gapcloser
	return heavy_finisher

func try_ground_jump_cancel(jump_state: State = null) -> bool:
	if not (can_jump_cancel or can_combo_cancel):
		return false
	if not (Input.is_action_just_pressed("jump") or InputBuffer.has_action("jump")):
		return false
	var target_jump: State = jump_state
	if not target_jump and character and character.state_machine:
		target_jump = character.state_machine.get_node_or_null("Jump") as State
	if target_jump:
		next_state = target_jump
		return true
	return false

func try_air_jump_cancel(jump_state: State = null, fall_state: State = null) -> bool:
	if not (can_jump_cancel or can_combo_cancel):
		return false
	if not (Input.is_action_just_pressed("jump") or InputBuffer.has_action("jump")):
		return false
	var target_jump: State = jump_state
	if not target_jump and character and character.state_machine:
		target_jump = character.state_machine.get_node_or_null("Jump") as State
	if not target_jump:
		return false
	if "has_double_jumped" in target_jump and target_jump.has_double_jumped:
		return false
	if fall_state and "has_double_jumped" in fall_state and fall_state.has_double_jumped:
		return false
	character.gravity_mult = 1.0
	character.lock_movement = false
	if "air_light_combo_used" in character:
		character.air_light_combo_used = false
	if fall_state and "has_double_jumped" in fall_state:
		fall_state.has_double_jumped = true
	if "entering_from_jump_cancel" in target_jump:
		target_jump.entering_from_jump_cancel = true
	next_state = target_jump
	return true

	
func set_cancel_window(type: String, status: bool) -> void:
	match type:
		"combo":
			can_combo_cancel = status
		"jump":
			can_jump_cancel = status
		"dash":
			can_dash_cancel = status
		"all":
			can_combo_cancel = status
			can_jump_cancel = status
			can_dash_cancel = status
