extends Control


@export var player: CharacterBody2D  


@onready var combo_label: Label = $Label               

@onready var combo_progress: ProgressBar = $ProgressBar 


func _ready():

	if player:

		# Conectamos la señal del jugador

		player.connect("combo_updated", _on_combo_updated)

		

		if "combo_timeout" in player:

			combo_progress.max_value = player.combo_timeout

			

		visible = false 


func _on_combo_updated(count: int, time_left: float):

	if count > 0:

		visible = true

		combo_label.text = "Combo x" + str(count)

		combo_progress.value = time_left

	else:

		visible = false 
