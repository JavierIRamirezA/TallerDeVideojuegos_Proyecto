class_name AudioSettings
extends RefCounted

const BUS_BASE_LINEAR := {
	"Master": 1.0,
	"Music": 0.65,
	"SFX": 0.95,
}

static var _initialized: bool = false
static var _menu_music_player: AudioStreamPlayer = null

static func _obtener_base_bus(nombre_bus: String) -> float:
	return float(BUS_BASE_LINEAR.get(nombre_bus, 1.0))

static func asegurar_buses() -> void:
	if _initialized:
		return
	_initialized = true
	
	if AudioServer.get_bus_index("Music") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")
		# 100% del slider equivale a este nivel base para que la musica no tape los efectos
		AudioServer.set_bus_volume_db(idx, linear_to_db(_obtener_base_bus("Music")))
		
	if AudioServer.get_bus_index("SFX") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(idx, linear_to_db(_obtener_base_bus("SFX")))

static func reproducir_musica_menu(tree: SceneTree, ruta_musica: String = "res://Musica/PerituneMaterial_Sakuya2 - menuprincipal.mp3", volumen_db: float = -8.0) -> void:
	asegurar_buses()
	if not tree or not tree.root or not ResourceLoader.exists(ruta_musica):
		return
	if not is_instance_valid(_menu_music_player):
		_menu_music_player = AudioStreamPlayer.new()
		_menu_music_player.name = "MusicaMenuPersistente"
		_menu_music_player.bus = &"Music"
		_menu_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_menu_music_player)
	var stream = load(ruta_musica)
	if stream is AudioStreamMP3:
		stream.loop = true
	_menu_music_player.volume_db = volumen_db
	if _menu_music_player.stream != stream or not _menu_music_player.playing:
		_menu_music_player.stream = stream
		if _menu_music_player.is_inside_tree():
			_menu_music_player.play()
		else:
			_menu_music_player.tree_entered.connect(func():
				if is_instance_valid(_menu_music_player) and not _menu_music_player.playing:
					_menu_music_player.play()
			, CONNECT_ONE_SHOT)

static func detener_musica_menu() -> void:
	if is_instance_valid(_menu_music_player) and _menu_music_player.playing:
		_menu_music_player.stop()

static func obtener_volumen_bus(nombre_bus: String) -> float:
	asegurar_buses()
	var idx := AudioServer.get_bus_index(nombre_bus)
	if idx == -1:
		return 1.0
	if AudioServer.is_bus_mute(idx):
		return 0.0
	var base := _obtener_base_bus(nombre_bus)
	if base <= 0.001:
		return 1.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)) / base, 0.0, 1.0)

static func cambiar_volumen_bus(nombre_bus: String, valor_lineal: float) -> void:
	asegurar_buses()
	var idx := AudioServer.get_bus_index(nombre_bus)
	if idx == -1:
		return
	var v := clampf(valor_lineal, 0.0, 1.0)
	if v <= 0.001:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(v * _obtener_base_bus(nombre_bus)))

static func crear_panel_volumen(padre: Node, fuente: FontFile) -> Control:
	asegurar_buses()
	
	var fondo := ColorRect.new()
	fondo.name = "PanelVolumen"
	fondo.color = Color(0.0, 0.0, 0.0, 0.88)
	fondo.visible = false
	padre.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fondo.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	var centro := CenterContainer.new()
	fondo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	centro.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 380)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.08, 0.08, 0.11, 0.96)
	estilo_panel.border_color = Color(0.85, 0.65, 0.25, 1.0)
	estilo_panel.set_border_width_all(3)
	estilo_panel.set_corner_radius_all(8)
	estilo_panel.content_margin_left = 32
	estilo_panel.content_margin_right = 32
	estilo_panel.content_margin_top = 28
	estilo_panel.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", estilo_panel)
	centro.add_child(panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 22)
	panel.add_child(vbox)
	
	var lbl_titulo := Label.new()
	lbl_titulo.text = "OPCIONES DE VOLUMEN"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	if fuente:
		lbl_titulo.add_theme_font_override("font", fuente)
	lbl_titulo.add_theme_font_size_override("font_size", 22)
	vbox.add_child(lbl_titulo)
	
	_agregar_fila_slider(vbox, "VOLUMEN GENERAL", "Master", fuente)
	_agregar_fila_slider(vbox, "VOLUMEN MÚSICA", "Music", fuente)
	_agregar_fila_slider(vbox, "EFECTOS DE SONIDO", "SFX", fuente)
	
	var btn_cerrar := Button.new()
	btn_cerrar.name = "BtnCerrarVolumen"
	btn_cerrar.text = "VOLVER"
	btn_cerrar.custom_minimum_size = Vector2(240, 44)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if fuente:
		btn_cerrar.add_theme_font_override("font", fuente)
		btn_cerrar.add_theme_font_size_override("font_size", 20)
	btn_cerrar.pressed.connect(func(): fondo.visible = false)
	vbox.add_child(btn_cerrar)
	
	# Sincronizar sliders y centrado cada vez que se muestra el panel
	fondo.visibility_changed.connect(func():
		if fondo.visible:
			fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			for slider_node in fondo.find_children("*", "HSlider", true, false):
				var bus_meta: String = slider_node.get_meta("bus_name", "")
				if bus_meta != "":
					slider_node.set_value_no_signal(obtener_volumen_bus(bus_meta) * 100.0)
					var lbl_pct = slider_node.get_meta("label_pct", null) as Label
					if lbl_pct:
						lbl_pct.text = "%d%%" % int(round(slider_node.value))
	)
	
	return fondo

static func _agregar_fila_slider(contenedor: VBoxContainer, texto: String, nombre_bus: String, fuente: FontFile) -> void:
	var fila_vbox := VBoxContainer.new()
	fila_vbox.add_theme_constant_override("separation", 8)
	contenedor.add_child(fila_vbox)
	
	var header := HBoxContainer.new()
	fila_vbox.add_child(header)
	
	var lbl_nombre := Label.new()
	lbl_nombre.text = texto
	lbl_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if fuente:
		lbl_nombre.add_theme_font_override("font", fuente)
	lbl_nombre.add_theme_font_size_override("font_size", 14)
	header.add_child(lbl_nombre)
	
	var valor_inicial: float = obtener_volumen_bus(nombre_bus) * 100.0
	var lbl_valor := Label.new()
	lbl_valor.text = "%d%%" % int(round(valor_inicial))
	lbl_valor.custom_minimum_size = Vector2(72, 0)
	lbl_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if fuente:
		lbl_valor.add_theme_font_override("font", fuente)
	lbl_valor.add_theme_font_size_override("font_size", 14)
	header.add_child(lbl_valor)
	
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = valor_inicial
	slider.custom_minimum_size = Vector2(560, 24)
	slider.set_meta("bus_name", nombre_bus)
	slider.set_meta("label_pct", lbl_valor)
	slider.value_changed.connect(func(nuevo_valor: float):
		lbl_valor.text = "%d%%" % int(round(nuevo_valor))
		cambiar_volumen_bus(nombre_bus, nuevo_valor / 100.0)
	)
	fila_vbox.add_child(slider)
