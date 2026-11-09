extends ProgressBar

@export var player: CharacterBody2D  # Arrastra tu nodo Player aquí

var health_manager: HealthManager

func _ready() -> void:
	if player:
		health_manager = player.get_node_or_null("HealthManager")
		if health_manager:
			# Configuramos los valores iniciales de inmediato
			max_value = health_manager.max_health
			value = health_manager.current_health
			
			# Conectamos la señal por si acaso
			if not health_manager.health_changed.is_connected(_on_health_changed):
				health_manager.health_changed.connect(_on_health_changed)

# Usamos _process temporalmente para asegurar que si la señal falla, la barra lea la vida real al instante
func _process(_delta: float) -> void:
	if health_manager:
		max_value = health_manager.max_health
		value = health_manager.current_health

func _on_health_changed(current_health: int, max_health: int) -> void:
	max_value = max_health
	value = current_health
