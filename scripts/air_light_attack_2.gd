extends State

class_name AirLightAttack2

@export var return_state: State
@export var ground_state: State
@export var air_light_attack3: State
@export var air_heavy_finisher: State
@export var return_animation_node: String = "fall"
@export var modifier: float
@export var target_vel: float

@export var attack_data: AttackData

var vertical_input: float
var horizontal_input: float
var safety_timer: float = 0.0

func on_enter():
	character.direction_locked = true
	playback.travel("attack_air_light2")
	character.lock_movement = true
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
			next_state = air_light_attack3
		elif InputBuffer.has_action("heavy_attack"):
			next_state = air_heavy_finisher
			
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_air_light2"):
		character.gravity_mult = 1
		next_state = return_state
		playback.travel(return_animation_node)
		
func alter_gravity(modifier: float):
	character.gravity_mult = modifier
	
func alter_velocity(new_velocity_x: float, new_velocity_y: float):
	var dir = -1 if character.sprite.flip_h else 1
	var final_velocity_x = new_velocity_x
	
	if character and character.has_node("FrontRayCast"):
		var ray = character.get_node("FrontRayCast")
		ray.target_position.x = abs(ray.target_position.x) * dir
		ray.force_raycast_update()
		
		if ray.is_colliding():
			var origin = ray.global_position.x
			var collision_point = ray.get_collision_point().x
			var distance = abs(collision_point - origin)
			
			# Si el enemigo está pegado (< 15px), recortamos el avance aéreo a un valor mínimo seguro
			if distance < 15.0:
				final_velocity_x = target_vel
			else:
				# Si hay espacio, permitimos un deslízate progresivo adaptado a la distancia disponible
				final_velocity_x = clamp(distance * 3.0, 60.0, new_velocity_x)
			
	character.velocity.x = final_velocity_x * dir
	character.velocity.y = new_velocity_y

func on_exit():
	set_cancel_window("all", false)
	character.direction_locked = false
	character.lock_movement = false
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = null
		hitbox.monitoring = false
