extends Area2D

@export var camara_player: Camera2D
@export var tilemap_layer: TileMapLayer
@export var boss_node: Node2D

# limites de la sala del boss en pixeles
@export var x_inicio: int = 3072
@export var y_inicio: int = 288
@export var duracion_transicion: float = 0.8

# coordenadas de celda (en tiles) donde se va a crear el muro
# por ejemplo, x = 192 y y desde 26 hasta 31
@export var columna_muro_x: int = 192
@export var fila_inicio_y: int = 26
@export var fila_fin_y: int = 31

# datos del tile en el tileset (source_id y posicion en el atlas)
@export var tile_source_id: int = 1
@export var tile_atlas_coords: Vector2i = Vector2i(0, 2)

var activado: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if activado or not body.is_in_group("player"):
		return
	
	activado = true
	iniciar_sala_boss(body)

func iniciar_sala_boss(player: Node2D) -> void:
	# 1. dejamos fijo al personaje mientras se mueve la camara
	congelar_player(player, true)
	
	# 2. movemos los limites de la camara suavemente hasta la arena de 512x288
	if camara_player:
		# obtenemos el centro actual de lo que se ve en pantalla para que no de un tiron brusco
		var centro_actual: Vector2 = camara_player.get_screen_center_position()
		camara_player.limit_left = int(centro_actual.x - 256.0)
		camara_player.limit_right = int(centro_actual.x + 256.0)
		camara_player.limit_top = int(centro_actual.y - 144.0)
		camara_player.limit_bottom = int(centro_actual.y + 144.0)
		
		var tween: Tween = create_tween().set_parallel(true)
		tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(camara_player, "limit_left", x_inicio, duracion_transicion)
		tween.tween_property(camara_player, "limit_right", x_inicio + 512, duracion_transicion)
		tween.tween_property(camara_player, "limit_top", y_inicio, duracion_transicion)
		tween.tween_property(camara_player, "limit_bottom", y_inicio + 288, duracion_transicion)
		
		# esperamos a que la camara termine de moverse antes de poner el muro
		await tween.finished
	
	# 3. una vez la camara llego a la posicion de pelea, rellenamos con el muro
	if tilemap_layer:
		for y in range(fila_inicio_y, fila_fin_y + 1):
			var celda = Vector2i(columna_muro_x, y)
			tilemap_layer.set_cell(celda, tile_source_id, tile_atlas_coords)

	# 4. devolvemos el control al jugador y activamos al boss
	congelar_player(player, false)
	
	# si no se asigno en el inspector, buscamos al boss por grupo
	if not boss_node:
		boss_node = get_tree().get_first_node_in_group("boss")
	
	if boss_node and boss_node.has_method("activar_boss"):
		boss_node.activar_boss(player, float(x_inicio), float(x_inicio + 512))

func congelar_player(player: Node2D, congelar: bool) -> void:
	if not player:
		return
	
	if player is CharacterBody2D:
		player.velocity = Vector2.ZERO
	
	# pausamos o reactivamos el movimiento y los inputs sin modificar player.gd
	player.set_physics_process(not congelar)
	player.set_process_unhandled_input(not congelar)
	
	# ponemos la animacion en idle para que no se quede corriendo en el lugar
	var anim_tree = player.get_node_or_null("AnimationTree")
	if anim_tree and congelar:
		anim_tree.set("parameters/move/blend_position", 0.0)
	
	var state_machine = player.get_node_or_null("CharacterStateMachine")
	if state_machine:
		state_machine.set_physics_process(not congelar)
		state_machine.set_process_input(not congelar)