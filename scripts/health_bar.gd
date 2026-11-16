extends ProgressBar

@export var player: CharacterBody2D
var health_manager: HealthManager

func _ready() -> void:
	if player:
		setup(player)

func setup(p: CharacterBody2D) -> void:
	player = p
	health_manager = player.get_node_or_null("HealthManager")
	if health_manager:
		max_value = health_manager.max_health
		value = health_manager.current_health
		
		if not health_manager.health_changed.is_connected(_on_health_changed):
			health_manager.health_changed.connect(_on_health_changed)

func _on_health_changed(current_health: int, max_health: int) -> void:
	max_value = max_health
	value = current_health
