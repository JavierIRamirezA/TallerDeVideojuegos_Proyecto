extends CanvasLayer

# ruta al menu principal para salir desde pausa o pantalla de muerte
@export_file("*.tscn") var escena_menu: String = "res://scenes/main_menu.tscn"

# altura en pixeles a partir de la cual se considera que el jugador cayo al vacio (tu mapa mide 576 de alto)
@export var limite_caida_y: float = 600.0
@export var tamano_botones: Vector2 = Vector2(320, 48)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

# referencias opcionales por si creas los paneles manualmente en el editor
@export var panel_pausa: Control
@export var panel_muerte: Control

var player: Node2D = null
var jugador_muerto: bool = false
var reproductor_musica: AudioStreamPlayer = null
var panel_volumen: Control = null

func _ready() -> void:
	# importante para que este menu siga funcionando cuando el arbol este en pausa
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	get_tree().paused = false
	AudioSettings.asegurar_buses()
	AudioSettings.detener_musica_menu()
	
	configurar_ui()
	panel_volumen = AudioSettings.crear_panel_volumen(self, fuente)
	if panel_volumen and not panel_volumen.visibility_changed.is_connected(_actualizar_cursor_mouse):
		panel_volumen.visibility_changed.connect(_actualizar_cursor_mouse)
	_actualizar_cursor_mouse()
	buscar_y_conectar_player()
	iniciar_musica_nivel()
	animar_entrada_nivel()

func iniciar_musica_nivel() -> void:
	var ruta_musica := "res://Musica/18-Prairie4-nivel.mp3"
	if not ResourceLoader.exists(ruta_musica):
		return
	var stream = load(ruta_musica)
	if stream is AudioStreamMP3:
		stream.loop = true
	reproductor_musica = AudioStreamPlayer.new()
	reproductor_musica.name = "MusicaNivel"
	reproductor_musica.bus = &"Music"
	reproductor_musica.process_mode = Node.PROCESS_MODE_PAUSABLE
	reproductor_musica.stream = stream
	reproductor_musica.volume_db = -13.0
	add_child(reproductor_musica)
	reproductor_musica.play()

func cambiar_musica_boss() -> void:
	var ruta_boss := "res://Musica/18. Seven Strikes (Loop)-boss.mp3"
	if not ResourceLoader.exists(ruta_boss):
		return
	var stream = load(ruta_boss)
	if stream is AudioStreamMP3:
		stream.loop = true
	if not reproductor_musica:
		reproductor_musica = AudioStreamPlayer.new()
		reproductor_musica.name = "MusicaNivel"
		reproductor_musica.bus = &"Music"
		reproductor_musica.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(reproductor_musica)
	reproductor_musica.stream = stream
	reproductor_musica.volume_db = -8.0
	reproductor_musica.play()

func animar_entrada_nivel() -> void:
	var rect := ColorRect.new()
	rect.color = Color(0.0, 0.0, 0.0, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.size = Vector2(1920, 1080)
	
	var tween := create_tween()
	tween.tween_property(rect, "color:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	rect.queue_free()

func buscar_y_conectar_player() -> void:
	player = get_tree().get_first_node_in_group("player") as Node2D
	if not player:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group("player") as Node2D
	
	if player:
		var health_node = player.get_node_or_null("HealthManager")
		if health_node and health_node.has_signal("died"):
			if not health_node.died.is_connected(_on_player_died):
				health_node.died.connect(_on_player_died)

func _physics_process(_delta: float) -> void:
	if jugador_muerto:
		return
	
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node2D
		return
	
	# si el personaje se cae por debajo del nivel activamos la muerte inmediatamente
	if player.global_position.y > limite_caida_y:
		jugador_muerto = true
		if player.has_method("_on_player_died"):
			player._on_player_died()
		mostrar_menu_muerte()

func _unhandled_input(event: InputEvent) -> void:
	if jugador_muerto:
		return
	
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if panel_volumen and panel_volumen.visible:
				panel_volumen.visible = false
				get_viewport().set_input_as_handled()
				return
			alternar_pausa()

func _actualizar_cursor_mouse() -> void:
	var ui_activa: bool = (
		get_tree().paused
		or jugador_muerto
		or (panel_pausa != null and panel_pausa.visible)
		or (panel_muerte != null and panel_muerte.visible)
		or (panel_volumen != null and panel_volumen.visible)
	)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ui_activa else Input.MOUSE_MODE_HIDDEN

func alternar_pausa() -> void:
	var nuevo_estado: bool = not get_tree().paused
	get_tree().paused = nuevo_estado
	if not nuevo_estado and panel_volumen:
		panel_volumen.visible = false
	if panel_pausa:
		panel_pausa.visible = nuevo_estado
	_actualizar_cursor_mouse()

func _on_btn_volumen_pressed() -> void:
	if panel_volumen:
		panel_volumen.visible = true
	_actualizar_cursor_mouse()

func _on_player_died() -> void:
	if jugador_muerto:
		return
	jugador_muerto = true
	# esperamos un momento para que se alcance a ver la animacion de muerte del personaje
	await get_tree().create_timer(1.2).timeout
	mostrar_menu_muerte()

func mostrar_menu_muerte() -> void:
	if panel_pausa:
		panel_pausa.visible = false
	if panel_muerte:
		panel_muerte.visible = true
	get_tree().paused = true
	_actualizar_cursor_mouse()

func _on_btn_reanudar_pressed() -> void:
	get_tree().paused = false
	if panel_pausa:
		panel_pausa.visible = false
	_actualizar_cursor_mouse()

func _on_btn_reiniciar_pressed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().reload_current_scene()

func _on_btn_menu_pressed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ResourceLoader.exists(escena_menu):
		get_tree().change_scene_to_file(escena_menu)

func configurar_ui() -> void:
	if not panel_pausa:
		panel_pausa = find_child("PanelPausa", true, false) as Control
	if not panel_muerte:
		panel_muerte = find_child("PanelMuerte", true, false) as Control
	
	# si ya creaste los paneles en el editor conectamos sus botones, y si no existen los arma por codigo
	if panel_pausa:
		panel_pausa.visible = false
		conectar_botones_existentes(panel_pausa, true)
	else:
		panel_pausa = crear_panel_menu(
			"PanelPausa",
			"JUEGO EN PAUSA",
			"Presiona Reanudar o ESC para continuar la partida.",
			true
		)
	
	if panel_muerte:
		panel_muerte.visible = false
		conectar_botones_existentes(panel_muerte, false)
	else:
		panel_muerte = crear_panel_menu(
			"PanelMuerte",
			"HAS CAÍDO EN COMBATE",
			"No lograste alcanzar el santuario interior.\n¡Inténtalo de nuevo!",
			false
		)

func conectar_botones_existentes(contenedor: Control, es_pausa: bool) -> void:
	var btn_reanudar = contenedor.find_child("BtnReanudar", true, false) as Button
	var btn_reiniciar = contenedor.find_child("BtnReiniciar", true, false) as Button
	if not btn_reiniciar:
		btn_reiniciar = contenedor.find_child("BtnReintentar", true, false) as Button
	var btn_volumen = contenedor.find_child("BtnVolumen", true, false) as Button
	var btn_menu = contenedor.find_child("BtnMenu", true, false) as Button
	
	if es_pausa and not btn_volumen and btn_menu and btn_menu.get_parent():
		btn_volumen = Button.new()
		btn_volumen.name = "BtnVolumen"
		btn_volumen.text = "VOLUMEN"
		var parent_box = btn_menu.get_parent()
		parent_box.add_child(btn_volumen)
		parent_box.move_child(btn_volumen, btn_menu.get_index())
	
	var botones: Array[Button] = [btn_reanudar, btn_reiniciar, btn_volumen, btn_menu]
	for btn in botones:
		if btn:
			btn.custom_minimum_size = tamano_botones
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			if fuente:
				btn.add_theme_font_override("font", fuente)
				btn.add_theme_font_size_override("font_size", 24)
	_igualar_ancho_botones(botones)
	
	if es_pausa and btn_reanudar and not btn_reanudar.pressed.is_connected(_on_btn_reanudar_pressed):
		btn_reanudar.pressed.connect(_on_btn_reanudar_pressed)
	if btn_reiniciar and not btn_reiniciar.pressed.is_connected(_on_btn_reiniciar_pressed):
		btn_reiniciar.pressed.connect(_on_btn_reiniciar_pressed)
	if es_pausa and btn_volumen and not btn_volumen.pressed.is_connected(_on_btn_volumen_pressed):
		btn_volumen.pressed.connect(_on_btn_volumen_pressed)
	if btn_menu and not btn_menu.pressed.is_connected(_on_btn_menu_pressed):
		btn_menu.pressed.connect(_on_btn_menu_pressed)

func crear_panel_menu(nombre: String, titulo_txt: String, subtitulo_txt: String, incluir_reanudar: bool) -> Control:
	var fondo := ColorRect.new()
	fondo.name = nombre
	fondo.color = Color(0.0, 0.0, 0.0, 0.72)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.visible = false
	add_child(fondo)
	
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.add_child(centro)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	centro.add_child(vbox)
	
	var lbl_titulo := Label.new()
	lbl_titulo.text = titulo_txt
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fuente:
		lbl_titulo.add_theme_font_override("font", fuente)
	lbl_titulo.add_theme_font_size_override("font_size", 32)
	vbox.add_child(lbl_titulo)
	
	var lbl_sub := Label.new()
	lbl_sub.text = subtitulo_txt
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.custom_minimum_size = Vector2(720, 0)
	if fuente:
		lbl_sub.add_theme_font_override("font", fuente)
	lbl_sub.add_theme_font_size_override("font_size", 16)
	lbl_sub.add_theme_constant_override("line_spacing", 8)
	vbox.add_child(lbl_sub)
	
	var botones_creados: Array[Button] = []
	if incluir_reanudar:
		var btn_reanudar := Button.new()
		btn_reanudar.name = "BtnReanudar"
		btn_reanudar.text = "REANUDAR"
		btn_reanudar.custom_minimum_size = tamano_botones
		btn_reanudar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_reanudar.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if fuente:
			btn_reanudar.add_theme_font_override("font", fuente)
			btn_reanudar.add_theme_font_size_override("font_size", 24)
		btn_reanudar.pressed.connect(_on_btn_reanudar_pressed)
		vbox.add_child(btn_reanudar)
		botones_creados.append(btn_reanudar)
	
	var btn_reiniciar := Button.new()
	btn_reiniciar.name = "BtnReiniciar"
	btn_reiniciar.text = "REINTENTAR NIVEL"
	btn_reiniciar.custom_minimum_size = tamano_botones
	btn_reiniciar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_reiniciar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fuente:
		btn_reiniciar.add_theme_font_override("font", fuente)
		btn_reiniciar.add_theme_font_size_override("font_size", 24)
	btn_reiniciar.pressed.connect(_on_btn_reiniciar_pressed)
	vbox.add_child(btn_reiniciar)
	botones_creados.append(btn_reiniciar)
	
	if incluir_reanudar:
		var btn_volumen := Button.new()
		btn_volumen.name = "BtnVolumen"
		btn_volumen.text = "VOLUMEN"
		btn_volumen.custom_minimum_size = tamano_botones
		btn_volumen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_volumen.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if fuente:
			btn_volumen.add_theme_font_override("font", fuente)
			btn_volumen.add_theme_font_size_override("font_size", 24)
		btn_volumen.pressed.connect(_on_btn_volumen_pressed)
		vbox.add_child(btn_volumen)
		botones_creados.append(btn_volumen)
	
	var btn_menu := Button.new()
	btn_menu.name = "BtnMenu"
	btn_menu.text = "MENÚ PRINCIPAL"
	btn_menu.custom_minimum_size = tamano_botones
	btn_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_menu.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fuente:
		btn_menu.add_theme_font_override("font", fuente)
		btn_menu.add_theme_font_size_override("font_size", 24)
	btn_menu.pressed.connect(_on_btn_menu_pressed)
	vbox.add_child(btn_menu)
	botones_creados.append(btn_menu)
	
	_igualar_ancho_botones(botones_creados)
	return fondo

func _igualar_ancho_botones(botones: Array[Button]) -> void:
	var ancho_comun: float = tamano_botones.x
	for btn in botones:
		if btn:
			btn.custom_minimum_size = Vector2.ZERO
			btn.reset_size()
			ancho_comun = max(ancho_comun, btn.get_combined_minimum_size().x + 28.0)
	for btn in botones:
		if btn:
			btn.custom_minimum_size = Vector2(ancho_comun, tamano_botones.y)
			btn.size = Vector2(ancho_comun, tamano_botones.y)
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
