extends State

class_name GroundAttackState

@export var return_state: State
@export var return_animation_node: String = "move"
@export var attack_light1: String = "attack_light1"
@export var attack_light2: String = "attack_light2"
@export var attack_light3: String = "attack_light3"

@onready var timer: Timer = $Timer

func on_enter():
		playback.travel("attack_light1")
	
	
func state_input(event: InputEvent):
	if(event.is_action_pressed("light_attack")):
		timer.start()
	
#func _on_animation_tree_animation_finished(anim_name: StringName):
	#if(anim_name == "attack_light1"):
		#if(timer.is_stopped()):
			#next_state = return_state
			#playback.travel(return_animation_node)
		#else:
			#playback.travel("attack_light2")
	#if(anim_name == "attack_light2"):
		#if(timer.is_stopped()):
			#next_state = return_state
			#playback.travel(return_animation_node)
		#else:
			#playback.travel("attack_light3")
	#if(anim_name == "attack_light3"):
		#next_state = return_state
		#playback.travel(return_animation_node)
	


	
