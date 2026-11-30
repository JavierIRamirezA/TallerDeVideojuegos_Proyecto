extends State

class_name LightAttack1

@export var return_state: State
@export var light_attack2: State
@export var heavy_launcher: State
@export var heavy_gapcloser: State
@export var heavy_finisher: State
@export var return_animation_node: String = "move"

@export var attack_data: AttackData

var vertical_input: float
var horizontal_input: float
var safety_timer: float = 0.0 # <-- NUEVO: Temporizador de respaldo

func on_enter():
	var input_axis := Input.get_axis("left", "right")
	if input_axis != 0.0:
		character.sprite.flip_h = input_axis < 0.0
		character.update_facing()

	character.lock_movement = true
	character.direction_locked = true
	var dir: float = character.facing_direction
	character.velocity.x = character.compute_tracking_velocity_x(dir, 24.0, 45.0, 65.0, 190.0, 95.0, 64.0)

	playback.travel("attack_light1")
	safety_timer = 0.6 # Duración máxima estimada de seguridad (ajústala según tu animación)
	begin_attack_hitbox(attack_data)
	
func state_process(delta: float):
	character.apply_attack_braking(delta, 700.0, 22.0)

	# Seguridad por si la señal de animación falla
	safety_timer -= delta
	if safety_timer <= 0:
		if next_state != null:
			return
		next_state = return_state
		playback.travel(return_animation_node)
		return

	if try_ground_jump_cancel():
		return

	if can_combo_cancel:
		if InputBuffer.has_action("light_attack"):
			next_state = light_attack2
		elif InputBuffer.has_action("heavy_attack"):
			next_state = resolve_heavy_ground_branch(heavy_launcher, heavy_gapcloser, heavy_finisher)

func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_light1"):
		if next_state != null:
			return
		next_state = return_state
		playback.travel(return_animation_node)
		
func on_exit():
	character.lock_movement = false
	character.direction_locked = false
	set_cancel_window("all", false)
	end_attack_hitbox()
