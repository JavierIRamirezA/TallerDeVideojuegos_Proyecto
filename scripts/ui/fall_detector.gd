class_name FallDetector
extends Node

signal jugador_cayo_al_vacio(player: Node2D)
signal jugador_murio_en_combate

@export var limite_caida_y: float = 600.0

var player: Node2D = null
var _bloqueado: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	buscar_y_conectar_player()

func buscar_y_conectar_player() -> void:
	player = get_tree().get_first_node_in_group("player") as Node2D
	if not player:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		player = get_tree().get_first_node_in_group("player") as Node2D
	
	_conectar_salud(player)

func _conectar_salud(p: Node2D) -> void:
	if not p:
		return
	var health_node = p.get_node_or_null("HealthManager")
	if health_node and health_node.has_signal("died"):
		if not health_node.died.is_connected(_on_health_died):
			health_node.died.connect(_on_health_died)

func _physics_process(_delta: float) -> void:
	if _bloqueado:
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node2D
		_conectar_salud(player)
		return
	if player.global_position.y > limite_caida_y:
		_bloqueado = true
		if player.has_method("_on_player_died"):
			player._on_player_died()
		jugador_cayo_al_vacio.emit(player)

func _on_health_died() -> void:
	if _bloqueado:
		return
	_bloqueado = true
	jugador_murio_en_combate.emit()
