extends ProgressBar

@export var player: CharacterBody2D
var health_manager: HealthManager

func _ready() -> void:
	_configurar_estilo_barra()
	if player:
		setup(player)

func _configurar_estilo_barra() -> void:
	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.06, 0.14, 0.08, 0.65)
	estilo_fondo.border_color = Color(0.15, 0.35, 0.2, 0.8)
	estilo_fondo.set_border_width_all(2)
	estilo_fondo.set_corner_radius_all(4)
	
	var estilo_relleno := StyleBoxFlat.new()
	estilo_relleno.bg_color = Color(0.18, 0.82, 0.32, 0.78)
	estilo_relleno.border_color = Color(0.45, 0.95, 0.55, 0.85)
	estilo_relleno.set_border_width_all(2)
	estilo_relleno.set_corner_radius_all(4)
	
	add_theme_stylebox_override("background", estilo_fondo)
	add_theme_stylebox_override("fill", estilo_relleno)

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
