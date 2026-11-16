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
	# 0. limpiamos los enemigos restantes del nivel y los proyectiles (craneos del necromancer)
	limpiar_enemigos_y_proyectiles()
	
	# 1. bloqueamos los controles y esperamos a que toque el suelo para pasar a ground
	await llevar_player_a_ground(player)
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
	
	# volvemos a limpiar proyectiles por si alguno se disparo justo en el ultimo frame
	limpiar_enemigos_y_proyectiles()
	
	# 3. una vez la camara llego a la posicion de pelea, rellenamos con el muro
	if tilemap_layer:
		for y in range(fila_inicio_y, fila_fin_y + 1):
			var celda = Vector2i(columna_muro_x, y)
			tilemap_layer.set_cell(celda, tile_source_id, tile_atlas_coords)

	# 4. cambiamos a la musica del boss, devolvemos el control al jugador y activamos al boss
	var ui_manager = get_tree().current_scene.find_child("LevelUIManager", true, false)
	if ui_manager and ui_manager.has_method("cambiar_musica_boss"):
		ui_manager.cambiar_musica_boss()
	
	congelar_player(player, false)
	
	# si no se asigno en el inspector, buscamos al boss por grupo
	if not boss_node:
		boss_node = get_tree().get_first_node_in_group("boss")
	
	if boss_node and boss_node.has_method("activar_boss"):
		boss_node.activar_boss(player, float(x_inicio), float(x_inicio + 512))

func limpiar_enemigos_y_proyectiles() -> void:
	var escena = get_tree().current_scene
	if not escena:
		return
	
	if not boss_node:
		boss_node = get_tree().get_first_node_in_group("boss")
	
	# 1. Eliminar todos los proyectiles activos del necromancer
	for proj in get_tree().get_nodes_in_group("proyectil_enemigo"):
		if is_instance_valid(proj):
			proj.queue_free()
	
	# Respaldo: revisar hijos directos de la escena que usen projectile_skull.gd
	for child in escena.get_children():
		if is_instance_valid(child) and child.get_script() and child.get_script().resource_path.ends_with("projectile_skull.gd"):
			child.queue_free()
	
	# 2. Eliminar todos los enemigos comunes cargados en el contenedor "Enemigos"
	var contenedor_enemigos = escena.get_node_or_null("Enemigos")
	if contenedor_enemigos:
		for enemigo in contenedor_enemigos.get_children():
			if is_instance_valid(enemigo) and enemigo != boss_node and not enemigo.is_in_group("boss"):
				enemigo.queue_free()
	
	# 3. Respaldo por grupo "enemigos" (hurtboxes o nodos de enemigos sueltos fuera del boss)
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		if not is_instance_valid(nodo):
			continue
		var cuerpo = nodo.get_parent() if nodo is Area2D else nodo
		if is_instance_valid(cuerpo) and cuerpo != boss_node and not cuerpo.is_in_group("boss"):
			cuerpo.queue_free()

func llevar_player_a_ground(player: Node2D) -> void:
	if not player:
		return
	
	# apagamos inputs para que no pueda seguir atacando o haciendo dash
	player.set_process_unhandled_input(false)
	var state_machine = player.get_node_or_null("CharacterStateMachine")
	if state_machine:
		state_machine.set_process_input(false)
	
	if "lock_movement" in player:
		player.lock_movement = true
	
	# si entro saltando o cayendo, frenamos en x y esperamos a que pise el suelo
	if player is CharacterBody2D:
		player.velocity.x = 0.0
		while not player.is_on_floor():
			player.velocity.x = 0.0
			await get_tree().physics_frame
		player.velocity = Vector2.ZERO
	
	# forzamos el regreso al estado ground y animacion idle
	if state_machine and state_machine.has_method("force_interrupt"):
		state_machine.force_interrupt("Ground")
	
	var anim_tree = player.get_node_or_null("AnimationTree")
	if anim_tree:
		anim_tree.set("parameters/move/blend_position", 0.0)
		var playback = anim_tree.get("parameters/playback")
		if playback:
			playback.travel("move")
	
	# esperamos un frame para que se aplique visualmente el estado ground antes de mover la camara
	await get_tree().process_frame

func congelar_player(player: Node2D, congelar: bool) -> void:
	if not player:
		return
	
	if player is CharacterBody2D:
		player.velocity = Vector2.ZERO
	
	if "lock_movement" in player:
		player.lock_movement = congelar
	if "direction_locked" in player and not congelar:
		player.direction_locked = false
	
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