extends Area2D

@export var camara_player: Camera2D
@export var tilemap_layer: TileMapLayer
@export var boss_node: Node2D

@export var x_inicio: int = 3072
@export var y_inicio: int = 288
@export var duracion_transicion: float = 0.8

@export var columna_muro_x: int = 192
@export var fila_inicio_y: int = 26
@export var fila_fin_y: int = 31

@export var tile_source_id: int = 1
@export var tile_atlas_coords: Vector2i = Vector2i(0, 2)

var activado: bool = false

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if activado or not body.is_in_group("player"):
		return
	activado = true
	iniciar_sala_boss(body)

func iniciar_sala_boss(player: Node2D) -> void:
	ArenaCleaner.limpiar_enemigos_y_proyectiles(get_tree(), boss_node)
	
	await PlayerCutsceneLock.llevar_a_ground(get_tree(), player)
	PlayerCutsceneLock.establecer_congelamiento(player, true)
	
	await _transicionar_camara_a_arena()
	
	ArenaCleaner.limpiar_enemigos_y_proyectiles(get_tree(), boss_node)
	_sellar_muro_entrada()
	_activar_musica_y_jefe(player)

func _transicionar_camara_a_arena() -> void:
	if not camara_player:
		return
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
	await tween.finished

func _sellar_muro_entrada() -> void:
	if not tilemap_layer:
		return
	for y in range(fila_inicio_y, fila_fin_y + 1):
		tilemap_layer.set_cell(Vector2i(columna_muro_x, y), tile_source_id, tile_atlas_coords)

func _activar_musica_y_jefe(player: Node2D) -> void:
	get_tree().call_group("luz_boss", "activar_fase_1")
	var ui_manager = get_tree().current_scene.find_child("LevelUIManager", true, false)
	if ui_manager and ui_manager.has_method("cambiar_musica_boss"):
		ui_manager.cambiar_musica_boss()
	
	PlayerCutsceneLock.establecer_congelamiento(player, false)
	
	if not boss_node:
		boss_node = get_tree().get_first_node_in_group("boss") as Node2D
	if boss_node and boss_node.has_method("activar_boss"):
		boss_node.activar_boss(player, float(x_inicio), float(x_inicio + 512), float(y_inicio))
