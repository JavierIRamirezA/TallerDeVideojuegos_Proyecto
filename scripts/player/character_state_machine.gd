extends Node

class_name CharacterStateMachine

@export var current_state: State
@export var animation_tree: AnimationTree
@export var character: CharacterBody2D

var states: Array[State]

func _ready():
	for child in get_children():
		if (child is State):
			states.append(child)
			
			child.character = character
			child.playback = animation_tree["parameters/playback"]
		else:
			push_warning("Child " + child.name + " is not a State for CharacterStateMachine")

func _physics_process(delta):
	if (current_state.next_state != null):
		switch_states(current_state.next_state)
	
	current_state.state_process(delta)
			
func check_if_can_move():
	return current_state.can_move
	
func switch_states(new_state: State):
	if (current_state != null):
		current_state.on_exit()
		current_state.next_state = null
	
	current_state = new_state
	_reproducir_sfx_estado(current_state.name)
	
	current_state.on_enter()

func _reproducir_sfx_estado(nombre_estado: String) -> void:
	if not character:
		return
	var hitbox := character.get_node_or_null("AttackHitbox") as AttackHitbox
	match nombre_estado:
		"Jump":
			if character.has_method("play_sfx"):
				character.play_sfx("res://SFX/15_human_dash_1.wav", 1.25, -5.5)
		"GroundDash":
			if character.has_method("play_sfx"):
				character.play_sfx("res://SFX/MOVEActv_Medium_HA_WHOOSH_17.wav", 0.92, -3.0)
		"LightAttack1", "AirLightAttack1":
			if hitbox:
				hitbox.preparar_whiff("res://SFX/Blade Swing Noise Slice 02.wav", 1.12, -3.5)
		"LightAttack2", "AirLightAttack2":
			if hitbox:
				hitbox.preparar_whiff("res://SFX/Blade Swing Noise Slice 02.wav", 1.24, -3.5)
		"LightAttack3", "AirLightAttack3":
			if hitbox:
				hitbox.preparar_whiff("res://SFX/Blade Swing Noise Slice 02.wav", 0.96, -2.5)
		"HeavyLauncher", "HeavyGapCloser", "HeavyFinisher", "AirHeavyFinisher", "AirDiveKick":
			if hitbox:
				hitbox.preparar_whiff("res://SFX/MOVEActv_Medium_HA_WHOOSH_17.wav", 0.85, -2.0)
		_:
			if hitbox:
				hitbox.limpiar_whiff()
	
func _input(event: InputEvent):
	current_state.state_input(event)


# ==========================================
# NUEVA FUNCIÓN DE INTERRUPCIÓN GLOBAL
# ==========================================
func force_interrupt(state_name: String):
	if current_state and current_state.name == "Dead":
		return

	var target_state: State = null
	
	for s in states:
		if s.name.to_lower() == state_name.to_lower():
			target_state = s
			break
			
	if target_state == null:
		push_warning("El estado '" + state_name + "' no existe.")
		return

	if current_state != null:
		current_state.on_exit()
		current_state.next_state = null
	
	current_state = target_state
	current_state.on_enter()
	
	# --- AÑADE ESTE PRINT DE DEPURACIÓN ---
	print("¡INTERRUPCIÓN EXITOSA! Nuevo estado actual es: ", current_state.name)
