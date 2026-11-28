class_name HUD
extends CanvasLayer

@export var player: Player

@onready var health_bar: ProgressBar = find_child("HealthBar", true, false) as ProgressBar
@onready var combo_ui: Control = find_child("Control", true, false) as Control

func _ready() -> void:
	if not player:
		player = get_tree().get_first_node_in_group("player") as Player
	if not player and get_parent():
		player = get_parent().find_child("Player", true, false) as Player
	
	if not player:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group("player") as Player
		if not player and get_tree().current_scene:
			player = get_tree().current_scene.find_child("Player", true, false) as Player
	
	if player:
		if health_bar and health_bar.has_method("setup"):
			health_bar.setup(player)
		if combo_ui and combo_ui.has_method("setup"):
			combo_ui.setup(player)
