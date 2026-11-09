extends State

class_name LightAttack2

@export var return_state: State
@export var light_attack3: State
@export var heavy_launcher: State
@export var heavy_gapcloser: State
@export var heavy_finisher: State
@export var return_animation_node: String = "move"
@export var target_vel: float


@export var attack_data: AttackData

var vertical_input: float
var horizontal_input: float
var safety_timer: float = 0.0

func on_enter():
	character.lock_movement = true
	var dir = -1 if character.sprite.flip_h else 1
	
	# Impulse por defecto
	var base_velocity = 50.0
	var target_vel_x = base_velocity
	
	if character and character.has_node("FrontRayCast"):
		var ray = character.get_node("FrontRayCast")
		ray.target_position.x = abs(ray.target_position.x) * dir
		ray.force_raycast_update()
		
		if ray.is_colliding():
			# Calculamos el punto de colisión para darle exactamente el impulso necesario
			var origin = ray.global_position.x
			var collision_point = ray.get_collision_point().x
			var distance = abs(collision_point - origin)
			
			# Si está extremadamente pegado (< 15px), usamos baja velocidad. 
			# Si hay espacio libre, aumentamos la velocidad proporcionalmente.
			if distance < 15.0:
				target_vel_x = target_vel
			else:
				target_vel_x = clamp(distance * 4.0, 75.0, base_velocity)
			
	character.velocity.x = target_vel_x * dir
	character.direction_locked = true
	playback.travel("attack_light2")
	safety_timer = 0.6
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = attack_data
		hitbox.monitoring = true
	
func state_process(delta: float):
	safety_timer -= delta
	if safety_timer <= 0:
		next_state = return_state
		playback.travel(return_animation_node)
		return

	if can_combo_cancel:
		if InputBuffer.has_action("light_attack"):
			next_state = light_attack3
		elif InputBuffer.has_action("heavy_attack"):
			vertical_input = Input.get_axis("up", "down")
			horizontal_input = Input.get_axis("left", "right")
		
			if vertical_input < 0:
				next_state = heavy_launcher
			elif horizontal_input != 0 and horizontal_input == character.facing_direction:
				next_state = heavy_gapcloser
			else:
				next_state = heavy_finisher

func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_light2"):
		next_state = return_state
		playback.travel(return_animation_node)
		
func on_exit():
	character.lock_movement = false
	character.direction_locked = false
	set_cancel_window("all", false)
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = null
		hitbox.monitoring = false
