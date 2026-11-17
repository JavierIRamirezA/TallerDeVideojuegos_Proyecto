extends Node

# ruta a la escena de instrucciones que se abre antes de jugar
@export_file("*.tscn") var escena_instrucciones: String = "res://scenes/instructions_screen.tscn"

# tamano base para que todos los botones se vean iguales y centrados
@export var tamano_botones: Vector2 = Vector2(360, 42)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

# referencias opcionales a los botones (si no los arrastras en el inspector los busca por nombre)
@export var btn_jugar: Button
@export var selector_resolucion: Button
@export var btn_volumen: Button
@export var btn_creditos: Button
@export var btn_salir: Button

var popup_resolucion: PopupMenu
var panel_resolucion: Control
var panel_creditos: Control
var panel_volumen: Control
var en_transicion: bool = false

func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioSettings.asegurar_buses()
	
	if not btn_jugar:
		btn_jugar = find_child("BtnJugar", true, false) as Button
	if not selector_resolucion:
		selector_resolucion = find_child("SelectorResolucion", true, false) as Button
		if not selector_resolucion:
			selector_resolucion = find_child("BtnResolucion", true, false) as Button
	if not btn_volumen:
		btn_volumen = find_child("BtnVolumen", true, false) as Button
	if not btn_creditos:
		btn_creditos = find_child("BtnCreditos", true, false) as Button
	if not btn_salir:
		btn_salir = find_child("BtnSalir", true, false) as Button
	
	# Si no existia BtnVolumen en la escena, lo creamos automaticamente
	if not btn_volumen and btn_salir and btn_salir.get_parent():
		btn_volumen = Button.new()
		btn_volumen.name = "BtnVolumen"
		btn_volumen.text = "VOLUMEN"
		btn_volumen.add_theme_font_size_override("font_size", 24)
		var parent_box = btn_salir.get_parent()
		parent_box.add_child(btn_volumen)
		parent_box.move_child(btn_volumen, btn_salir.get_index())
	
	# Si no existia BtnCreditos en la escena, lo creamos automaticamente antes de BtnSalir
	if not btn_creditos and btn_salir and btn_salir.get_parent():
		btn_creditos = Button.new()
		btn_creditos.name = "BtnCreditos"
		btn_creditos.text = "CRÉDITOS"
		btn_creditos.add_theme_font_size_override("font_size", 24)
		var parent_box = btn_salir.get_parent()
		parent_box.add_child(btn_creditos)
		parent_box.move_child(btn_creditos, btn_salir.get_index())
	
	if selector_resolucion:
		configurar_boton_resolucion()
	
	# aplicamos la fuente primero y calculamos el ancho comun para que todos midan exactamente lo mismo
	var botones: Array[Button] = [btn_jugar, selector_resolucion, btn_volumen, btn_creditos, btn_salir]
	for btn in botones:
		if btn and fuente:
			btn.add_theme_font_override("font", fuente)
	
	igualar_ancho_botones(botones)
	
	# ocultamos el label suelto de creditos si existia en la esquina
	var creditos_lbl = find_child("CreditosBase", true, false) as Label
	if creditos_lbl:
		creditos_lbl.visible = false
	
	crear_panel_creditos()
	var capa_ui: Node = find_child("CanvasLayer", true, false)
	if not capa_ui:
		capa_ui = self
	panel_volumen = AudioSettings.crear_panel_volumen(capa_ui, fuente)
	
	if btn_jugar and not btn_jugar.pressed.is_connected(_on_btn_jugar_pressed):
		btn_jugar.pressed.connect(_on_btn_jugar_pressed)
	
	if btn_volumen and not btn_volumen.pressed.is_connected(_on_btn_volumen_pressed):
		btn_volumen.pressed.connect(_on_btn_volumen_pressed)
	
	if btn_creditos and not btn_creditos.pressed.is_connected(_on_btn_creditos_pressed):
		btn_creditos.pressed.connect(_on_btn_creditos_pressed)
	
	if btn_salir and not btn_salir.pressed.is_connected(_on_btn_salir_pressed):
		btn_salir.pressed.connect(_on_btn_salir_pressed)
	
	iniciar_musica_menu()
	animar_entrada_escena()

func iniciar_musica_menu() -> void:
	var reproductor := find_child("AudioStreamPlayer2D", true, false)
	if reproductor is AudioStreamPlayer2D and reproductor.playing:
		reproductor.stop()
	AudioSettings.reproducir_musica_menu(get_tree())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if panel_resolucion and panel_resolucion.visible:
				panel_resolucion.visible = false
				get_viewport().set_input_as_handled()
			elif panel_volumen and panel_volumen.visible:
				panel_volumen.visible = false
				get_viewport().set_input_as_handled()
			elif panel_creditos and panel_creditos.visible:
				panel_creditos.visible = false
				get_viewport().set_input_as_handled()

func igualar_ancho_botones(botones: Array[Button]) -> void:
	var ancho_comun: float = tamano_botones.x
	for btn in botones:
		if btn:
			btn.custom_minimum_size = Vector2.ZERO
			btn.reset_size()
			ancho_comun = max(ancho_comun, btn.get_combined_minimum_size().x + 24.0)
	
	for btn in botones:
		if btn:
			btn.custom_minimum_size = Vector2(ancho_comun, tamano_botones.y)
			btn.size = Vector2(ancho_comun, tamano_botones.y)
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER

func configurar_boton_resolucion() -> void:
	if selector_resolucion is OptionButton:
		var opt: OptionButton = selector_resolucion as OptionButton
		opt.fit_to_longest_item = false
		opt.clear()
		opt.add_item("960 x 540 (ventana)")
		opt.add_item("1280 x 720 (hd)")
		opt.add_item("1920 x 1080 (full hd)")
		opt.add_item("pantalla completa")
		opt.add_theme_icon_override("arrow", ImageTexture.new())
		opt.add_theme_constant_override("arrow_margin", 0)
		opt.add_theme_constant_override("h_separation", 0)
		opt.text = "RESOLUCIÓN"
		opt.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var popup: PopupMenu = opt.get_popup()
		if popup:
			if fuente:
				popup.add_theme_font_override("font", fuente)
				popup.add_theme_font_size_override("font_size", 16)
			if not popup.popup_hide.is_connected(_refrescar_botones_menu):
				popup.popup_hide.connect(_refrescar_botones_menu)
		if not opt.item_selected.is_connected(_on_resolucion_seleccionada):
			opt.item_selected.connect(_on_resolucion_seleccionada)
		if not opt.pressed.is_connected(_mantener_texto_resolucion):
			opt.pressed.connect(_mantener_texto_resolucion)
	else:
		selector_resolucion.text = "RESOLUCIÓN"
		_crear_panel_resolucion()
		if not selector_resolucion.pressed.is_connected(_mostrar_popup_resolucion):
			selector_resolucion.pressed.connect(_mostrar_popup_resolucion)

func _crear_panel_resolucion() -> void:
	if panel_resolucion:
		return
	var capa_ui: Node = find_child("CanvasLayer", true, false)
	if not capa_ui:
		capa_ui = self
	
	var fondo := ColorRect.new()
	fondo.name = "PanelResolucion"
	fondo.color = Color(0.0, 0.0, 0.0, 0.88)
	fondo.visible = false
	capa_ui.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fondo.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	var centro := CenterContainer.new()
	fondo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	centro.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 360)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.08, 0.08, 0.11, 0.96)
	estilo_panel.border_color = Color(0.85, 0.65, 0.25, 1.0)
	estilo_panel.set_border_width_all(3)
	estilo_panel.set_corner_radius_all(8)
	estilo_panel.content_margin_left = 28
	estilo_panel.content_margin_right = 28
	estilo_panel.content_margin_top = 24
	estilo_panel.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", estilo_panel)
	centro.add_child(panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	
	var lbl_titulo := Label.new()
	lbl_titulo.text = "RESOLUCIÓN DE PANTALLA"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	if fuente:
		lbl_titulo.add_theme_font_override("font", fuente)
	lbl_titulo.add_theme_font_size_override("font_size", 20)
	vbox.add_child(lbl_titulo)
	
	var opciones: Array[String] = [
		"960 x 540 (Ventana)",
		"1280 x 720 (HD)",
		"1920 x 1080 (Full HD)",
		"Pantalla Completa"
	]
	for i in opciones.size():
		var btn_op := Button.new()
		btn_op.text = opciones[i]
		btn_op.custom_minimum_size = Vector2(460, 44)
		btn_op.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_op.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if fuente:
			btn_op.add_theme_font_override("font", fuente)
		btn_op.add_theme_font_size_override("font_size", 16)
		btn_op.pressed.connect(func():
			fondo.visible = false
			_on_resolucion_seleccionada(i)
		)
		vbox.add_child(btn_op)
	
	var btn_cerrar := Button.new()
	btn_cerrar.text = "VOLVER"
	btn_cerrar.custom_minimum_size = Vector2(240, 44)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if fuente:
		btn_cerrar.add_theme_font_override("font", fuente)
		btn_cerrar.add_theme_font_size_override("font_size", 20)
	btn_cerrar.pressed.connect(func(): fondo.visible = false)
	vbox.add_child(btn_cerrar)
	
	panel_resolucion = fondo

func _mostrar_popup_resolucion() -> void:
	if panel_resolucion:
		panel_resolucion.visible = true
	elif popup_resolucion and selector_resolucion:
		var rect: Rect2 = selector_resolucion.get_global_rect()
		popup_resolucion.position = Vector2i(int(rect.position.x), int(rect.position.y + rect.size.y))
		popup_resolucion.size = Vector2i(int(rect.size.x), 0)
		popup_resolucion.popup()

func _refrescar_botones_menu() -> void:
	for btn in [btn_jugar, selector_resolucion, btn_volumen, btn_creditos, btn_salir]:
		if btn:
			btn.queue_redraw()

func _mantener_texto_resolucion() -> void:
	if selector_resolucion:
		selector_resolucion.text = "RESOLUCIÓN"

func _on_btn_volumen_pressed() -> void:
	if panel_volumen:
		panel_volumen.visible = true

func _on_btn_creditos_pressed() -> void:
	if panel_creditos:
		panel_creditos.visible = true

func _on_btn_cerrar_creditos_pressed() -> void:
	if panel_creditos:
		panel_creditos.visible = false

func crear_panel_creditos() -> void:
	var capa_ui: Node = find_child("CanvasLayer", true, false)
	if not capa_ui:
		capa_ui = self
	
	var fondo := ColorRect.new()
	fondo.name = "PanelCreditos"
	fondo.color = Color(0.0, 0.0, 0.0, 0.88)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.visible = false
	capa_ui.add_child(fondo)
	panel_creditos = fondo
	
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.add_child(centro)
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 480)
	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.08, 0.08, 0.11, 0.96)
	estilo_panel.border_color = Color(0.85, 0.65, 0.25, 1.0)
	estilo_panel.set_border_width_all(3)
	estilo_panel.set_corner_radius_all(8)
	estilo_panel.content_margin_left = 28
	estilo_panel.content_margin_right = 28
	estilo_panel.content_margin_top = 24
	estilo_panel.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", estilo_panel)
	centro.add_child(panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)
	
	var lbl_titulo := Label.new()
	lbl_titulo.text = "CRÉDITOS DE CONTENIDO BASE"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	if fuente:
		lbl_titulo.add_theme_font_override("font", fuente)
	lbl_titulo.add_theme_font_size_override("font_size", 24)
	vbox.add_child(lbl_titulo)
	
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(800, 330)
	vbox.add_child(scroll)
	
	var lbl_texto := Label.new()
	lbl_texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fuente:
		lbl_texto.add_theme_font_override("font", fuente)
	lbl_texto.add_theme_font_size_override("font_size", 16)
	lbl_texto.add_theme_constant_override("line_spacing", 6)
	lbl_texto.text = (
		"PERSONAJE JUGABLE Y COMBATE BASE\n" +
		"- Prototype Character (Base, Hero & Melee) -\n" +
		"CraftPix.net\n\n" +
		"ENEMIGOS Y JEFE FINAL\n" +
		"- Boss Ninja, Yellow Ninja & Samurai Swordsman -\n" +
		"Packs de Sprites 2D Pixel Art (CraftPix / Itch.io)\n" +
		"- Necromancer Enemy Sprite Sheet -\n" +
		"CreativeKind (creativekind.itch.io)\n" +
		"- Evil Wizard -\n" +
		"Luizmelo (luizmelo.itch.io)\n" +
		"- Training Dummy Sprite -\n" +
		"Pack 2D Pixel Art Training Dummy\n\n" +
		"ESCENARIOS, TILESETS Y FONDOS PARALLAX\n" +
		"- Legacy-Fantasy: High Forest 2.0 -\n" +
		"Anokolisa (anokolisa.itch.io)\n" +
		"- Bamboo Forest & Mountain Temple Parallax -\n" +
		"Fondos multicapa 640x360 Pixel Art\n" +
		"- Prototype 2D Platformer 32x32 Pixel Tileset -\n" +
		"CraftPix.net\n\n" +
		"MÚSICA\n" +
		"- Sakuya2 (Menú Principal, Controles y Victoria) -\n" +
		"PeriTune (peritune.com - CC BY 4.0)\n" +
		"- 18 - Prairie 4 (Música del Nivel) -\n" +
		"Pista de música de nivel\n" +
		"- 18. Seven Strikes (Loop) (Jefe Final) -\n" +
		"Pista de combate contra jefe\n\n" +
		"EFECTOS DE SONIDO (SFX)\n" +
		"- Impact Sounds (Pasos e impactos) -\n" +
		"Kenney (www.kenney.nl - Licencia CC0)\n" +
		"- Fantasy / RPG Combat SFX (Espada, dash e impacto) -\n" +
		"Leohpaz (itch.io)\n" +
		"- Blade, Katana & Melee Combat SFX -\n" +
		"Cortes de katana, teletransporte, golpes y whoosh\n\n" +
		"INTERFAZ DE USUARIO (UI) Y TIPOGRAFÍA\n" +
		"- Input Prompts Pixel (1.0) -\n" +
		"Kenney (www.kenney.nl - Licencia CC0)\n" +
		"- Complete UI Essential Pack Free -\n" +
		"Crusenho Agus Hennihuno (crusenho.itch.io - CC BY 4.0)\n" +
		"- Fuente: Press Start 2P -\n" +
		"CodeMan38 (Google Fonts - Open Font License)"
	)
	scroll.add_child(lbl_texto)
	
	var btn_cerrar := Button.new()
	btn_cerrar.name = "BtnCerrarCreditos"
	btn_cerrar.text = "VOLVER"
	btn_cerrar.custom_minimum_size = Vector2(240, 44)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if fuente:
		btn_cerrar.add_theme_font_override("font", fuente)
		btn_cerrar.add_theme_font_size_override("font_size", 24)
	btn_cerrar.pressed.connect(_on_btn_cerrar_creditos_pressed)
	vbox.add_child(btn_cerrar)

func animar_entrada_escena() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	
	var rect := ColorRect.new()
	rect.color = Color(0.0, 0.0, 0.0, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(rect)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.size = Vector2(1920, 1080)
	
	var tween := create_tween()
	tween.tween_property(rect, "color:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	capa.queue_free()

func transicion_con_carga(ruta_escena: String, texto_carga: String = "CARGANDO...") -> void:
	if en_transicion or not ResourceLoader.exists(ruta_escena):
		return
	en_transicion = true
	
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	
	var fondo := ColorRect.new()
	fondo.color = Color(0.0, 0.0, 0.0, 0.0)
	capa.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var lbl := Label.new()
	lbl.text = texto_carga
	lbl.modulate.a = 0.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	if fuente:
		lbl.add_theme_font_override("font", fuente)
	lbl.add_theme_font_size_override("font_size", 20)
	fondo.add_child(lbl)
	lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lbl.offset_right = -28.0
	lbl.offset_bottom = -24.0
	
	# 1. Oscurecimiento continuo hasta negro total (1.0) y aparicion del texto de carga
	var tween := create_tween().set_parallel(true)
	tween.tween_property(fondo, "color:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(lbl, "modulate:a", 1.0, 0.3).set_delay(0.1)
	await tween.finished
	
	# 2. Breve pantalla de carga sobre negro solido
	await get_tree().create_timer(0.45).timeout
	
	# 3. Desvanecemos el texto antes de cambiar la escena para que el corte sea 100% negro limpio
	var tween_salida := create_tween()
	tween_salida.tween_property(lbl, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween_salida.finished
	
	get_tree().change_scene_to_file(ruta_escena)

func _on_btn_jugar_pressed() -> void:
	transicion_con_carga(escena_instrucciones, "CARGANDO CONTROLES...")

func _on_btn_salir_pressed() -> void:
	get_tree().quit()

func _on_resolucion_seleccionada(index: int) -> void:
	# En Godot 4.4+, si el juego corre incrustado dentro de la pestaña Game del editor,
	# el editor bloquea DisplayServer.window_set_size.
	if Engine.has_method("is_embedded_in_editor") and Engine.call("is_embedded_in_editor"):
		push_warning("Para redimensionar la ventana con F5, desactiva 'Embed Game on Next Play' en la pestaña Game del editor de Godot.")
		if selector_resolucion:
			selector_resolucion.text = "RESOLUCIÓN"
			selector_resolucion.set_deferred("text", "RESOLUCIÓN")
		return

	match index:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_size(Vector2i(960, 540))
			_centrar_ventana(Vector2i(960, 540))
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_size(Vector2i(1280, 720))
			_centrar_ventana(Vector2i(1280, 720))
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_size(Vector2i(1920, 1080))
			_centrar_ventana(Vector2i(1920, 1080))
		3:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	
	# nos aseguramos de que el boton siga diciendo resolucion despues de elegir una opcion
	if selector_resolucion:
		selector_resolucion.text = "RESOLUCIÓN"
		selector_resolucion.set_deferred("text", "RESOLUCIÓN")

func _centrar_ventana(tamano: Vector2i) -> void:
	var screen_id: int = DisplayServer.window_get_current_screen()
	var screen_rect: Rect2i = DisplayServer.screen_get_usable_rect(screen_id)
	var pos: Vector2i = screen_rect.position + (screen_rect.size - tamano) / 2
	DisplayServer.window_set_position(pos)
