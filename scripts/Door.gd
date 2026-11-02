extends Area2D

# En el Inspector de cada puerta, pon:
# (0, -1) para Norte/Arriba | (0, 1) para Sur/Abajo | (1, 0) para Este/Derecha | (-1, 0) para Oeste/Izquierda
@export var direction: Vector2 = Vector2.RIGHT

const ROOM_SIZE = Vector2(512, 288)
const TELEPORT_COOLDOWN_MS: int = 200

static var _ultimo_teletransporte_ms: int = 0

var is_open: bool = true # Abierta por defecto porque aún no hay enemigos

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	print("Algo tocó la puerta: ", body.name)
	if not is_open or not _es_jugador(body):
		return
	
	# Cooldown para evitar doble activación o rebote inmediato al cruzar entre dos puertas
	var ahora := Time.get_ticks_msec()
	if ahora - _ultimo_teletransporte_ms < TELEPORT_COOLDOWN_MS:
		return
	_ultimo_teletransporte_ms = ahora
	
	print("¡Teletransportando a la sala en dirección: ", direction, "!")
	# Diferir el teletransporte fuera del paso de físicas actual
	call_deferred("cambiar_de_sala", body)

func _es_jugador(body: Node2D) -> bool:
	return body.is_in_group("player") or body.name.to_lower() == "player"

func cambiar_de_sala(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
	
	var dir := direction.round()
	var current_room_grid := (global_position / ROOM_SIZE).floor()
	var target_room_grid := (current_room_grid + dir).round()
	
	# Verificar que exista una sala generada en la celda destino antes de teletransportar
	var level_gen := get_tree().get_first_node_in_group("level_generator")
	if level_gen != null and level_gen.has_method("has_room_at_grid"):
		if not level_gen.has_room_at_grid(target_room_grid):
			push_warning("Puerta bloqueada: no existe sala en la celda " + str(target_room_grid))
			return
	
	var current_room_origin := current_room_grid * ROOM_SIZE
	var target_room_origin := target_room_grid * ROOM_SIZE
	var local_pos := player.global_position - current_room_origin
	
	# Calcular margen inferior según la colisión y escala del jugador
	var margen_inferior: float = 52.0
	var col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null and col.shape is RectangleShape2D:
		var rect := col.shape as RectangleShape2D
		margen_inferior = (col.position.y + rect.size.y * 0.5) * absf(player.global_scale.y) + 20.0
	
	# 1. Posicionar al jugador dentro de la sala destino:
	# En puertas verticales (Norte/Sur) se coloca en x = 200 (suelo firme junto al hueco central 224..288)
	# para evitar que al subir por Norte caiga inmediatamente por el hueco Sur de regreso a la misma sala.
	if dir.x > 0:
		player.global_position = target_room_origin + Vector2(48.0, clampf(local_pos.y, 40.0, ROOM_SIZE.y - margen_inferior))
	elif dir.x < 0:
		player.global_position = target_room_origin + Vector2(ROOM_SIZE.x - 48.0, clampf(local_pos.y, 40.0, ROOM_SIZE.y - margen_inferior))
	elif dir.y < 0:
		player.global_position = target_room_origin + Vector2(200.0, ROOM_SIZE.y - margen_inferior)
		if player is CharacterBody2D:
			player.velocity = Vector2.ZERO
	elif dir.y > 0:
		player.global_position = target_room_origin + Vector2(200.0, 48.0)
		if player is CharacterBody2D:
			player.velocity.y = 0.0
	
	# 2. Alinear la cámara de escenario exactamente al origen de la nueva sala
	var camera := _obtener_camara_de_sala(player)
	if camera:
		camera.global_position = target_room_origin
		camera.reset_smoothing()

func _obtener_camara_de_sala(player: Node2D) -> Camera2D:
	# Si Player tiene una Camera2D hija activa, se desactiva para que no arrastre la vista al caminar
	for nodo in player.find_children("*", "Camera2D", true, false):
		if nodo is Camera2D:
			nodo.enabled = false
	
	# Buscar la Camera2D fija de la escena (MundoPrincipal/Camera2D)
	var escena := get_tree().current_scene
	if escena != null:
		for nodo in escena.find_children("*", "Camera2D", true, false):
			if nodo is Camera2D and not player.is_ancestor_of(nodo):
				nodo.enabled = true
				nodo.make_current()
				return nodo
	
	var fallback := get_viewport().get_camera_2d()
	if fallback != null and player.is_ancestor_of(fallback):
		fallback.top_level = true
		fallback.offset = ROOM_SIZE * 0.5
	return fallback
