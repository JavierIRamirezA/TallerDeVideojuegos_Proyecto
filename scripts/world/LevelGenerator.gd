extends Node2D

const ROOM_SIZE = Vector2(512, 288)
const FOLDERS_SALAS: Array[String] = ["res://Salas/", "res://scenes/"]

var max_rooms: int = 15
var room_grid: Dictionary = {}
var directions: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]

func _ready() -> void:
	add_to_group("level_generator")
	randomize()
	generate_layout()
	call_deferred("_configurar_camara_de_escenario")

func generate_layout() -> void:
	room_grid.clear()
	var current_pos := Vector2.ZERO
	room_grid[current_pos] = true
	
	var rooms_created := 1
	while rooms_created < max_rooms:
		var step: Vector2 = directions.pick_random()
		current_pos = (current_pos + step).round()
		if not room_grid.has(current_pos):
			room_grid[current_pos] = true
			rooms_created += 1
	
	spawn_room_scenes()

func spawn_room_scenes() -> void:
	for pos in room_grid.keys():
		var doors := get_required_doors(pos)
		var room_scene := load_matching_scene(doors)
		if room_scene != null:
			var room_instance := room_scene.instantiate() as Node2D
			room_instance.position = pos * ROOM_SIZE
			add_child(room_instance)
			RoomSealer.sincronizar_puertas_y_muros(room_instance, doors)

func has_room_at_grid(grid_pos: Vector2) -> bool:
	return room_grid.has(grid_pos.round())

func get_required_doors(pos: Vector2) -> Array:
	var doors := []
	var grid_pos := pos.round()
	if room_grid.has(grid_pos + Vector2.UP):
		doors.append("N")
	if room_grid.has(grid_pos + Vector2.DOWN):
		doors.append("S")
	if room_grid.has(grid_pos + Vector2.RIGHT):
		doors.append("E")
	if room_grid.has(grid_pos + Vector2.LEFT):
		doors.append("W")
	return doors

func load_matching_scene(doors: Array) -> PackedScene:
	var sorted_doors := doors.duplicate()
	sorted_doors.sort()
	
	var file_name := "Room"
	for door in sorted_doors:
		file_name += "_" + door
	
	var variations: Array[String] = []
	for folder: String in FOLDERS_SALAS:
		for suffix: String in ["_a", "_b"]:
			var var_path: String = folder + file_name + suffix + ".tscn"
			if ResourceLoader.exists(var_path):
				variations.append(var_path)
	if variations.size() > 0:
		return load(variations.pick_random())
	
	for folder: String in FOLDERS_SALAS:
		var path: String = folder + file_name + ".tscn"
		if ResourceLoader.exists(path):
			return load(path)

	push_warning("No se encontró la sala " + file_name + ".tscn en res://Salas/ ni en res://scenes/. Cargando Room_Default y cerrando puertas sin vecino.")
	return load("res://scenes/Room_Default.tscn")

func _configurar_camara_de_escenario() -> void:
	RoomCameraRig.configurar_camara_inicial(get_parent(), ROOM_SIZE)
