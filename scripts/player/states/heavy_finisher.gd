extends State

class_name HeavyFinisher

@export var return_state: State
@export var return_animation_node: String = "move"

@export var attack_data: AttackData
@export var base_damage: float = 22.0      # Daño base
@export var damage_per_combo: float = 7.0  # Daño extra por cada golpe previo

var active_attack_data: AttackData
var safety_timer: float = 0.0

func on_enter():
	next_state = null
	character.direction_locked = true
	character.lock_movement = true
	var dir: float = character.facing_direction
	character.velocity.x = character.compute_tracking_velocity_x(dir, 24.0, 50.0, 75.0, 200.0, 105.0, 64.0)
	playback.stop()
	playback.start("attack_finisher", true)
	var anim_tree := character.get_node_or_null("AnimationTree") as AnimationTree
	if anim_tree:
		anim_tree.advance(0.0)
	safety_timer = 0.9
	
	# Duplicamos y escalamos el daño en base al combo actual
	if attack_data:
		active_attack_data = attack_data.duplicate()
		active_attack_data.is_finisher = true
		
		var current_combo = 0
		if character and "combo_count" in character:
			current_combo = character.combo_count
			
		active_attack_data.damage = base_damage + (current_combo * damage_per_combo)
		active_attack_data.hitstop_duration += minf(current_combo * 0.008, 0.04)
		active_attack_data.shake_intensity += minf(current_combo * 0.6, 3.5)
		print("¡Finisher Terrestre! Daño escalado a: ", active_attack_data.damage)
	
	begin_attack_hitbox(active_attack_data)

func state_process(delta: float):
	if safety_timer > 0.65 and playback.get_current_node() != "attack_finisher":
		playback.start("attack_finisher", true)
	character.apply_attack_braking(delta, 720.0, 22.0)
	safety_timer -= delta
	if safety_timer <= 0.0:
		next_state = return_state
		playback.travel(return_animation_node)
	
func _on_animation_tree_animation_finished(anim_name: StringName):
	if(anim_name == "attack_finisher"):
		if safety_timer > 0.75:
			return
		next_state = return_state
		playback.travel(return_animation_node)
		
func on_exit():
	character.lock_movement = false
	character.direction_locked = false
	set_cancel_window("all", false)
	end_attack_hitbox()
	
	# Reiniciamos el combo al terminar el finisher (salvo si el HUD está mostrando FINISH!)
	if character and character.has_method("reset_combo") and not character.get("is_finisher_state"):
		character.reset_combo()
