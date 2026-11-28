extends Control

@export var player: CharacterBody2D
@onready var combo_label: Label = $Label
@onready var combo_progress: ProgressBar = $ProgressBar

func _ready() -> void:
	visible = false
	if player:
		setup(player)

func setup(p: CharacterBody2D) -> void:
	player = p
	if not player:
		return
	if not player.combo_updated.is_connected(_on_combo_updated):
		player.combo_updated.connect(_on_combo_updated)
	if "combo_timeout" in player:
		combo_progress.max_value = player.combo_timeout

func _on_combo_updated(count: int, time_left: float) -> void:
	if count > 0:
		visible = true
		combo_label.text = "Combo x" + str(count)
		combo_progress.value = time_left
	else:
		visible = false
