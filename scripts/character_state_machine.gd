extends Node

class_name CharacterStateMachine

@export var current_state : State
@export var animation_tree : AnimationTree
@export var character : CharacterBody2D

var states : Array[State]

func _ready():
	for child in get_children():
		if (child is State):
			states.append(child)
			
			child.character = character
			child.playback = animation_tree["parameters/playback"]
		else:
			push_warning("Child " + child.name + " is not a State for CharacterStateMachine")

func _physics_process(delta):
	if(current_state.next_state != null):
		switch_states(current_state.next_state)
	
	current_state.state_process(delta)
			
func check_if_can_move():
	return current_state.can_move
	
func switch_states(new_state: State):
	if(current_state != null):
		current_state.on_exit()
		current_state.next_state = null
	
	current_state = new_state
	
	current_state.on_enter()
	
func _input(event: InputEvent):
	current_state.state_input(event)


# ==========================================
# NUEVA FUNCIÓN DE INTERRUPCIÓN GLOBAL
# ==========================================
func force_interrupt(state_name: String):
	if current_state and current_state.name == "Dead":
		return

	var target_state : State = null
	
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
