class_name PlayerCutsceneLock
extends Node

static func llevar_a_ground(tree: SceneTree, player: Node2D) -> void:
	if not tree or not player:
		return
	
	player.set_process_unhandled_input(false)
	var state_machine = player.get_node_or_null("CharacterStateMachine")
	if state_machine:
		state_machine.set_process_input(false)
	
	if "lock_movement" in player:
		player.lock_movement = true
	
	if player is CharacterBody2D:
		player.velocity.x = 0.0
		while is_instance_valid(player) and not player.is_on_floor():
			player.velocity.x = 0.0
			await tree.physics_frame
		if is_instance_valid(player):
			player.velocity = Vector2.ZERO
	
	if state_machine and state_machine.has_method("force_interrupt"):
		state_machine.force_interrupt("Ground")
	
	var anim_tree = player.get_node_or_null("AnimationTree")
	if anim_tree:
		anim_tree.set("parameters/move/blend_position", 0.0)
		var playback = anim_tree.get("parameters/playback")
		if playback:
			playback.travel("move")
	
	await tree.process_frame

static func establecer_congelamiento(player: Node2D, congelar: bool) -> void:
	if not player:
		return
	
	if player is CharacterBody2D:
		player.velocity = Vector2.ZERO
	
	if "lock_movement" in player:
		player.lock_movement = congelar
	if "direction_locked" in player and not congelar:
		player.direction_locked = false
	
	player.set_physics_process(not congelar)
	player.set_process_unhandled_input(not congelar)
	
	var anim_tree = player.get_node_or_null("AnimationTree")
	if anim_tree and congelar:
		anim_tree.set("parameters/move/blend_position", 0.0)
	
	var state_machine = player.get_node_or_null("CharacterStateMachine")
	if state_machine:
		state_machine.set_physics_process(not congelar)
		state_machine.set_process_input(not congelar)
