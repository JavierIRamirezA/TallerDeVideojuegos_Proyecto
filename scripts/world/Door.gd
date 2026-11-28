extends Area2D

# (0, -1) norte/arriba | (0, 1) sur/abajo | (1, 0) este/derecha | (-1, 0) oeste/izquierda
@export var direction: Vector2 = Vector2.RIGHT

const ROOM_SIZE = Vector2(512, 288)
const TELEPORT_COOLDOWN_MS: int = 200

static var _ultimo_teletransporte_ms: int = 0

var is_open: bool = true

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not is_open or not _es_jugador(body):
		return
	
	var ahora := Time.get_ticks_msec()
	if ahora - _ultimo_teletransporte_ms < TELEPORT_COOLDOWN_MS:
		return
	_ultimo_teletransporte_ms = ahora
	
	call_deferred("cambiar_de_sala", body)

func _es_jugador(body: Node2D) -> bool:
	return body.is_in_group("player") or body.name.to_lower() == "player"

func cambiar_de_sala(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
	
	var dir := direction.round()
	var current_room_grid := (global_position / ROOM_SIZE).floor()
	var target_room_grid := (current_room_grid + dir).round()
	
	var level_gen := get_tree().get_first_node_in_group("level_generator")
	if level_gen != null and level_gen.has_method("has_room_at_grid"):
		if not level_gen.has_room_at_grid(target_room_grid):
			push_warning("No hay sala en la coordenada " + str(target_room_grid))
			return
	
	var current_room_origin := current_room_grid * ROOM_SIZE
	var target_room_origin := target_room_grid * ROOM_SIZE
	var local_pos := player.global_position - current_room_origin
	var margen_inferior := _calcular_margen_pies(player)
	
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
	
	var camera := RoomCameraRig.obtener_camara_de_sala(get_tree(), get_viewport(), player, ROOM_SIZE)
	if camera:
		camera.global_position = target_room_origin
		camera.reset_smoothing()

func _calcular_margen_pies(player: Node2D) -> float:
	var col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null and col.shape is RectangleShape2D:
		var rect := col.shape as RectangleShape2D
		return (col.position.y + rect.size.y * 0.5) * absf(player.global_scale.y) + 20.0
	return 52.0
