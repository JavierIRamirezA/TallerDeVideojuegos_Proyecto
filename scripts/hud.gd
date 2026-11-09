class_name HUD
extends CanvasLayer

@export var player: Player

# Referencias actualizadas según la estructura con contenedores
@onready var health_bar: ProgressBar = $MarginContainer/VBoxContainer/HealthBar
@onready var combo_ui: Control = $MarginContainer/VBoxContainer/ComboUI

func _ready() -> void:
	# Opcional pero recomendado: si el ComboUI no tiene el player asignado en el inspector, se lo pasamos por código
	if player and "player" in combo_ui and combo_ui.player == null:
		combo_ui.player = player

	if player and player.health:
		# Configurar y conectar la barra de vida inicial
		health_bar.max_value = player.health.max_health
		health_bar.value = player.health.current_health
		
		# Conectar la señal de cambio de vida del HealthManager
		player.health.health_changed.connect(_on_health_changed)

func _on_health_changed(current_health: int, max_health: int) -> void:
	health_bar.max_value = max_health
	health_bar.value = current_health
