extends State

class_name HeavyGapCloser

@export var return_state: State
@export var return_animation_node: String = "move"
@export var advancing_velocity: float
@export var stop_distance: float = 24.0

@export var attack_data: AttackData

var dir: int
var is_advancing: bool = false
var safety_timer: float = 0.0

func on_enter():
	character.direction_locked = true
	playback.travel("heavy_gapcloser")
	character.lock_movement = true
	dir = -1 if character.sprite.flip_h else 1
	safety_timer = 1.0
	begin_attack_hitbox(attack_data)

func state_process(delta: float):
	if is_advancing:
		var sx: float = maxf(absf(character.global_scale.x), 0.1)
		var target: Dictionary = character.find_tracking_target(stop_distance + 18.0, 64.0)
		if character.is_on_wall() or (target.get("found", false) and float(target["dx"]) <= stop_distance * sx):
			is_advancing = false
			character.velocity.x = 0.0
		elif target.get("found", false):
			var gap := maxf(float(target["dx"]) - stop_distance * sx, 0.0)
			var clamped_speed := minf(advancing_velocity, maxf(gap * 20.0, 45.0))
			character.velocity.x = clamped_speed * dir
		else:
			character.velocity.x = advancing_velocity * dir
	else:
		character.apply_attack_braking(delta, 900.0, stop_distance)

	safety_timer -= delta
	if safety_timer <= 0.0:
		character.lock_movement = false
		next_state = return_state
		playback.travel(return_animation_node)

func _on_animation_tree_animation_finished(anim_name: StringName):
	if (anim_name == "heavy_gapcloser"):
		character.lock_movement = false
		next_state = return_state
		playback.travel(return_animation_node)

func advance():
	dir = -1 if character.sprite.flip_h else 1
	var sx: float = maxf(absf(character.global_scale.x), 0.1)
	var target: Dictionary = character.find_tracking_target(stop_distance + 4.0, 64.0)
	if character.is_on_wall() or (target.get("found", false) and float(target["dx"]) <= stop_distance * sx):
		is_advancing = false
		character.velocity.x = 0.0
		return
	is_advancing = true
	character.velocity.x = advancing_velocity * dir

func brake():
	is_advancing = false
	character.velocity.x = 0.0

func on_exit():
	is_advancing = false
	character.lock_movement = false
	character.direction_locked = false
	set_cancel_window("all", false)
	end_attack_hitbox()
