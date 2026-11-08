extends Area2D

# en el inspector de cada puerta poner:
# (0, -1) norte/arriba | (0, 1) sur/abajo | (1, 0) este/derecha | (-1, 0) oeste/izquierda
@export var direction: Vector2 = Vector2.RIGHT

const ROOM_SIZE = Vector2(512, 288)
const TELEPORT_COOLDOWN_MS: int = 200

static var _ultimo_teletransporte_ms: int = 0

var is_open: bool = true # abierta por defecto porque aun no hay enemigos

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	print("algo toco la puerta: ", body.name)
	if not is_open or not _es_jugador(body):
		return
	
	# pequeño cooldown para que no rebote entre dos puertas seguidas
	var ahora := Time.get_ticks_msec()
	if ahora - _ultimo_teletransporte_ms < TELEPORT_COOLDOWN_MS:
		return
	_ultimo_teletransporte_ms = ahora
	
	print("teletransportando a la sala en direccion: ", direction)
	# esperamos a que termine el frame de fisicas antes de mover al player
	call_deferred("cambiar_de_sala", body)

func _es_jugador(body: Node2D) -> bool:
	return body.is_in_group("player") or body.name.to_lower() == "player"

func cambiar_de_sala(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
	
	var dir := direction.round()
	var current_room_grid := (global_position / ROOM_SIZE).floor()
	var target_room_grid := (current_room_grid + dir).round()
	
	# revisamos si de verdad hay una sala creada en esa direccion
	var level_gen := get_tree().get_first_node_in_group("level_generator")
	if level_gen != null and level_gen.has_method("has_room_at_grid"):
		if not level_gen.has_room_at_grid(target_room_grid):
			push_warning("no hay sala en la coordenada " + str(target_room_grid))
			return
	
	var current_room_origin := current_room_grid * ROOM_SIZE
	var target_room_origin := target_room_grid * ROOM_SIZE
	var local_pos := player.global_position - current_room_origin
	
	# calculamos la altura de los pies segun la escala que tenga el player
	var margen_inferior: float = 52.0
	var col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null and col.shape is RectangleShape2D:
		var rect := col.shape as RectangleShape2D
		margen_inferior = (col.position.y + rect.size.y * 0.5) * absf(player.global_scale.y) + 20.0
	
	# movemos al jugador dentro de la nueva sala
	# si entra por arriba o abajo lo dejamos en x = 200 para que pise suelo firme y no caiga por el hueco del centro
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
	
	# movemos la camara a la esquina de la sala nueva
	var camera := _obtener_camara_de_sala(player)
	if camera:
		camera.global_position = target_room_origin
		camera.reset_smoothing()

func _obtener_camara_de_sala(player: Node2D) -> Camera2D:
	# apagamos la camara del player si la tiene prendida para que no mueva la pantalla al caminar
	for nodo in player.find_children("*", "Camera2D", true, false):
		if nodo is Camera2D:
			nodo.enabled = false
	
	# buscamos la camara fija del mundo principal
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
