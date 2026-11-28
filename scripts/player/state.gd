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
