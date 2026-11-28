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
	character.direction_locked = true
	playback.travel("attack_light1")
	safety_timer = 0.6 # Duración máxima estimada de seguridad (ajústala según tu animación)
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = attack_data
		hitbox.monitoring = true
	
func state_process(delta: float):
	# Seguridad por si la señal de animación falla
	safety_timer -= delta
	if safety_timer <= 0:
		next_state = return_state
		playback.travel(return_animation_node)
		return

	if can_combo_cancel:
		if InputBuffer.has_action("light_attack"):
			next_state = light_attack2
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
	if(anim_name == "attack_light1"):
		next_state = return_state
		playback.travel(return_animation_node)
		
func on_exit():
	character.direction_locked = false
	set_cancel_window("all", false)
	
	if character and character.has_node("AttackHitbox"):
		var hitbox = character.get_node("AttackHitbox")
		hitbox.current_attack = null
		hitbox.monitoring = false
