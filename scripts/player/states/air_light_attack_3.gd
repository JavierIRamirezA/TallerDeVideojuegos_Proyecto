extends State

class_name AirLightAttack3

@export var return_state: State
@export var ground_state: State
@export var air_heavy_finisher: State
@export var return_animation_node: String = "fall"
@export var modifier: float
@export var target_vel: float

@export var attack_data: AttackData
@export var gravedad_caida_sin_finisher: float = 2.1
@export var recuperacion_extra_sin_finisher: float = 0.32

var vertical_input: float
var horizontal_input: float
var safety_timer: float = 0.0
var _en_recuperacion: bool = false
var _recovery_timer: float = 0.0

func on_enter():
	_en_recuperacion = false
	_recovery_timer = 0.0
	character.direction_locked = true
	playback.start("attack_air_light3", true)
	character.lock_movement = true
	safety_timer = 0.7 + recuperacion_extra_sin_finisher
	begin_attack_hitbox(attack_data)

func state_process(delta: float):
	character.apply_attack_braking(delta, 520.0, 22.0)
	if character.is_on_floor():
		character.gravity_mult = 1
		character.air_light_combo_used = false
		next_state = ground_state
		return

	if _en_recuperacion:
		character.gravity_mult = gravedad_caida_sin_finisher
		_recovery_timer -= delta
		if _recovery_timer <= 0.0:
			next_state = return_state
			playback.travel(return_animation_node)
		return

	safety_timer -= delta
	if safety_timer <= 0:
		_iniciar_caida_pesada()
		return
	
	if try_air_jump_cancel(null, return_state):
		return

	if can_combo_cancel:
		if InputBuffer.has_action("heavy_attack"):
			next_state = air_heavy_finisher

func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_air_light3"):
		if next_state != null:
			return
		if next_state != air_heavy_finisher:
			_iniciar_caida_pesada()

func _iniciar_caida_pesada() -> void:
	_en_recuperacion = true
	_recovery_timer = recuperacion_extra_sin_finisher
	set_cancel_window("all", false)
	end_attack_hitbox()
	character.air_light_combo_used = true
	character.gravity_mult = gravedad_caida_sin_finisher
	playback.travel(return_animation_node)
		
func alter_gravity(modifier: float):
	if not _en_recuperacion:
		character.gravity_mult = modifier
	
func alter_velocity(new_velocity_x: float, new_velocity_y: float):
	var vel: Vector2 = character.compute_air_tracking_velocity(character.facing_direction, new_velocity_x, new_velocity_y)
	character.velocity.x = vel.x
	character.velocity.y = vel.y
		
func on_exit():
	_en_recuperacion = false
	character.gravity_mult = 1.0
	set_cancel_window("all", false)
	character.direction_locked = false
	character.lock_movement = false
	if next_state != air_heavy_finisher and not character.is_on_floor():
		character.air_light_combo_used = true
		character.gravity_mult = gravedad_caida_sin_finisher
	if ground_state and next_state == ground_state:
		character.gravity_mult = 1.0
		character.air_light_combo_used = false
		playback.travel("move")
	end_attack_hitbox()
