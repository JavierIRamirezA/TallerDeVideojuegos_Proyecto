class_name RoomCameraRig
extends RefCounted

static func configurar_camara_inicial(escena: Node, room_size: Vector2) -> void:
	if escena == null:
		return
	
	var player := escena.get_node_or_null("Player") as Node2D
	if player != null:
		player.add_to_group("player")
		var col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col != null:
			col.one_way_collision = false
		desactivar_camaras_hijas(player)
	
	for nodo in escena.get_children():
		if nodo is Camera2D:
			nodo.enabled = true
			if player != null:
				var start_grid := (player.global_position / room_size).floor()
				nodo.global_position = start_grid * room_size
			else:
				nodo.global_position = Vector2.ZERO
			nodo.make_current()
			nodo.reset_smoothing()
			break

static func desactivar_camaras_hijas(player: Node2D) -> void:
	if not player:
		return
	for nodo in player.find_children("*", "Camera2D", true, false):
		if nodo is Camera2D:
			nodo.enabled = false

static func obtener_camara_de_sala(tree: SceneTree, viewport: Viewport, player: Node2D, room_size: Vector2) -> Camera2D:
	desactivar_camaras_hijas(player)
	
	if tree and tree.current_scene != null:
		for nodo in tree.current_scene.find_children("*", "Camera2D", true, false):
			if nodo is Camera2D and (not player or not player.is_ancestor_of(nodo)):
				nodo.enabled = true
				nodo.make_current()
				return nodo
	
	var fallback := viewport.get_camera_2d() if viewport else null
	if fallback != null and player and player.is_ancestor_of(fallback):
		fallback.top_level = true
		fallback.offset = room_size * 0.5
	return fallback
