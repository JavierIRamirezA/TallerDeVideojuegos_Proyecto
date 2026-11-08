extends Node2D

const ROOM_SIZE = Vector2(512, 288) #tamaño de tiles en sala, 32x18 tiles de 16x16
const ROOM_SIZE = Vector2(512, 288) # tamaño de tiles en sala, 32x18 tiles de 16x16

#primera fase: generar mapa conceptual o cuadricula logica y luego instanciar escenas visuales
# primera fase: generar mapa conceptual o cuadricula logica y luego instanciar escenas visuales
var max_rooms = 15
var room_grid = {} #Diccionario para guardar posiciones
var room_grid = {} # diccionario para guardar posiciones
var directions = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]

func _ready() -> void:
	add_to_group("level_generator")
	randomize()#seed aleatoria en cada run
	randomize() # seed aleatoria en cada run
	generate_layout()
	call_deferred("_configurar_camara_de_escenario")

func generate_layout():
	room_grid.clear()
	var current_pos = Vector2.ZERO
	room_grid[current_pos] = true #sala inicial
	room_grid[current_pos] = true # sala inicial
	
	var rooms_created = 1
	while rooms_created < max_rooms:
		#direccion al azar
		# direccion al azar
		var step = directions.pick_random()
		current_pos = (current_pos + step).round()
		
		#Si no existe la sala en la coordenada, se crea
		# si no existe la sala en la coordenada, se crea
		if not room_grid.has(current_pos):
			room_grid[current_pos] = true
			rooms_created += 1
			
	spawn_room_scenes()
	
#segunda fase: seleccion de escena correcta, cada sala con un codigo basado en las puertas,
#revisando vecinos de cada celda y cargando la sala exacta
# segunda fase: seleccion de escena correcta, cada sala con un codigo basado en las puertas,
# revisando vecinos de cada celda y cargando la sala exacta

func spawn_room_scenes():
	for pos in room_grid.keys():
		var doors = get_required_doors(pos) #Devuelve array tipo ["N", "S"]
		var room_scene = load_matching_scene(doors) #Carga el archivo de sala correspondiente
		var doors = get_required_doors(pos) # devuelve array tipo ["N", "S"]
		var room_scene = load_matching_scene(doors) # carga el archivo de sala correspondiente
		
		if room_scene != null:
			var room_instance = room_scene.instantiate()
			room_instance.position = pos * ROOM_SIZE
			add_child(room_instance)
			_sincronizar_puertas_y_muros(room_instance, doors)


func has_room_at_grid(grid_pos: Vector2) -> bool:
	return room_grid.has(grid_pos.round())


func get_required_doors(pos: Vector2) -> Array:
	var doors = []
	var grid_pos = pos.round()
	if room_grid.has(grid_pos + Vector2.UP): doors.append("N")
	if room_grid.has(grid_pos + Vector2.DOWN): doors.append("S")
	if room_grid.has(grid_pos + Vector2.RIGHT): doors.append("E")
	if room_grid.has(grid_pos + Vector2.LEFT): doors.append("W")
	return doors

func load_matching_scene(doors:Array) -> PackedScene:
	#se ordena el array alfabeticamente para que el nombre sea predecible
	# se ordena el array alfabeticamente para que el nombre sea predecible
	var sorted_doors = doors.duplicate()
	sorted_doors.sort()
	
	#Se costruye el nombre de la escena
	# se construye el nombre de la escena
	var file_name = "Room"
	for door in sorted_doors:
		file_name += "_" + door
	
	# Buscar tanto en res://Salas/ como en res://scenes/ (donde están guardadas actualmente las salas)
	# buscamos en la carpeta de salas y tambien en scenes por si quedaron ahi
	var folders = ["res://Salas/", "res://scenes/"]
	
	#Buscar variaciones a y b
	# buscar variaciones a y b
	var variations: Array[String] = []
	for folder in folders:
		for suffix in ["_a", "_b"]:
			var var_path = folder + file_name + suffix + ".tscn"
			if ResourceLoader.exists(var_path):
				variations.append(var_path)
	
	if variations.size() > 0:
		return load(variations.pick_random())
	
	#Definir ruta a la carpeta donde se guardaran los niveles
	# definir ruta a la carpeta donde se guardan los niveles
	for folder in folders:
		var path = folder + file_name + ".tscn"
		if ResourceLoader.exists(path):
			return load(path)

	push_warning("No se encontró la sala " + file_name + ".tscn en res://Salas/ ni en res://scenes/. Cargando Room_Default y cerrando puertas sin vecino.")
	#Crear sala generica para que generador no colapse
	push_warning("no se encontro la sala " + file_name + ".tscn, cargando sala por defecto")
	# crear sala generica para que el generador no colapse
	return load("res://scenes/Room_Default.tscn")


# Si se carga Room_Default (o una sala con puertas de más), elimina las puertas
# hacia direcciones donde no hay sala vecina y sella los huecos con tiles sólidos.
# si se carga la sala por defecto o sobran puertas, borramos las que no tienen vecino
# y tapamos los huecos con bloques solidos para que el player no se caiga al vacio
func _sincronizar_puertas_y_muros(room_instance: Node2D, required_doors: Array) -> void:
	for child in room_instance.get_children():
		if child is Area2D and "direction" in child:
			var code := _direccion_a_codigo(child.direction)
			if code != "" and not required_doors.has(code):
				child.is_open = false
				child.queue_free()
	
	var tilemap := room_instance.get_node_or_null("TileMapLayer") as TileMapLayer
	if tilemap == null:
		return
	
	# Sellado de huecos para direcciones sin sala vecina usando tiles sólidos del source_id = 1
	# tapamos los huecos de las direcciones que no tienen salida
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


func _requiere_tile_solido_muro(tilemap: TileMapLayer, cell: Vector2i) -> bool:
	if tilemap.get_cell_source_id(cell) == -1:
		return true
	var tile_data := tilemap.get_cell_tile_data(cell)
	if tile_data == null or tile_data.get_collision_polygons_count(0) == 0:
		return true
	# Los tiles con one_way en paredes laterales/techo permiten que el jugador los atraviese y caiga al vacío
	# si el tile tiene one_way en una pared lateral el player lo atraviesa caminando
	if tile_data.is_collision_polygon_one_way(0, 0):
		return true
	return false


func _requiere_tile_suelo(tilemap: TileMapLayer, cell: Vector2i) -> bool:
	if tilemap.get_cell_source_id(cell) == -1:
		return true
	var tile_data := tilemap.get_cell_tile_data(cell)
	return tile_data == null or tile_data.get_collision_polygons_count(0) == 0


func _direccion_a_codigo(dir: Vector2) -> String:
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


# Desactiva en tiempo de ejecución cualquier Camera2D hija de Player (sin tocar player.tscn ni player.gd)
# y activa la Camera2D fija del escenario (MundoPrincipal).
# apagamos la camara del player al iniciar para usar solo la camara fija del escenario
func _configurar_camara_de_escenario() -> void:
	var escena := get_parent()
	if escena == null:
		return
	
	var player := escena.get_node_or_null("Player") as Node2D
	if player != null:
		player.add_to_group("player")
		var col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col != null:
			col.one_way_collision = false
		for nodo in player.find_children("*", "Camera2D", true, false):
			if nodo is Camera2D:
				nodo.enabled = false
	
	for nodo in escena.get_children():
		if nodo is Camera2D:
			nodo.enabled = true
			if player != null:
				var start_grid := (player.global_position / ROOM_SIZE).floor()
				nodo.global_position = start_grid * ROOM_SIZE
			else:
				nodo.global_position = Vector2.ZERO
			nodo.make_current()
			nodo.reset_smoothing()
			break
