class_name RoomSealer
extends RefCounted

static func sincronizar_puertas_y_muros(room_instance: Node2D, required_doors: Array) -> void:
	for child in room_instance.get_children():
		if child is Area2D and "direction" in child:
			var code := direccion_a_codigo(child.direction)
			if code != "" and not required_doors.has(code):
				child.is_open = false
				child.queue_free()
	
	var tilemap := room_instance.get_node_or_null("TileMapLayer") as TileMapLayer
	if tilemap == null:
		return
	
	if not required_doors.has("N"):
		for x in [14, 15, 16, 17]:
			var cell := Vector2i(x, 0)
			if _requiere_tile_solido_muro(tilemap, cell):
				tilemap.set_cell(cell, 1, Vector2i(1, 3))
	
	if not required_doors.has("S"):
		for x in [14, 15, 16, 17]:
			var cell := Vector2i(x, 17)
			if _requiere_tile_suelo(tilemap, cell):
				tilemap.set_cell(cell, 1, Vector2i(1, 1))
	
	if not required_doors.has("E"):
		for y in [7, 8, 9, 10]:
			var cell := Vector2i(31, y)
			if _requiere_tile_solido_muro(tilemap, cell):
				tilemap.set_cell(cell, 1, Vector2i(0, 2))
	
	if not required_doors.has("W"):
		for y in [7, 8, 9, 10]:
			var cell := Vector2i(0, y)
			if _requiere_tile_solido_muro(tilemap, cell):
				tilemap.set_cell(cell, 1, Vector2i(2, 2))

static func direccion_a_codigo(dir: Vector2) -> String:
	var d := dir.round()
	if d == Vector2.UP:
		return "N"
	elif d == Vector2.DOWN:
		return "S"
	elif d == Vector2.RIGHT:
		return "E"
	elif d == Vector2.LEFT:
		return "W"
	return ""

static func _requiere_tile_solido_muro(tilemap: TileMapLayer, cell: Vector2i) -> bool:
	if tilemap.get_cell_source_id(cell) == -1:
		return true
	var tile_data := tilemap.get_cell_tile_data(cell)
	if tile_data == null or tile_data.get_collision_polygons_count(0) == 0:
		return true
	if tile_data.is_collision_polygon_one_way(0, 0):
		return true
	return false

static func _requiere_tile_suelo(tilemap: TileMapLayer, cell: Vector2i) -> bool:
	if tilemap.get_cell_source_id(cell) == -1:
		return true
	var tile_data := tilemap.get_cell_tile_data(cell)
	return tile_data == null or tile_data.get_collision_polygons_count(0) == 0
