class_name LevelOverlayPanel
extends ColorRect

signal reanudar_solicitado
signal reiniciar_solicitado
signal volumen_solicitado
signal menu_solicitado

static func crear_en(
	padre: Node,
	nombre: String,
	titulo_txt: String,
	subtitulo_txt: String,
	incluir_pausa_opciones: bool,
	tamano_botones: Vector2,
	fuente: FontFile
) -> LevelOverlayPanel:
	var panel := LevelOverlayPanel.new()
	padre.add_child(panel)
	panel.construir(nombre, titulo_txt, subtitulo_txt, incluir_pausa_opciones, tamano_botones, fuente)
	return panel

func construir(
	nombre: String,
	titulo_txt: String,
	subtitulo_txt: String,
	incluir_pausa_opciones: bool,
	tamano_botones: Vector2,
	fuente: FontFile
) -> void:
	name = nombre
	color = Color(0.0, 0.0, 0.0, 0.72)
	visible = false
	UiStyle.configurar_fondo_completo(self)
	
	var centro := CenterContainer.new()
	add_child(centro)
	UiStyle.configurar_fondo_completo(centro)
	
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
	
	var botones: Array[Button] = []
	if incluir_pausa_opciones:
		botones.append(_crear_boton(vbox, "BtnReanudar", "REANUDAR", fuente, func(): reanudar_solicitado.emit()))
	
	botones.append(_crear_boton(vbox, "BtnReiniciar", "REINTENTAR NIVEL", fuente, func(): reiniciar_solicitado.emit()))
	
	if incluir_pausa_opciones:
		botones.append(_crear_boton(vbox, "BtnVolumen", "VOLUMEN", fuente, func(): volumen_solicitado.emit()))
	
	botones.append(_crear_boton(vbox, "BtnMenu", "MENÚ PRINCIPAL", fuente, func(): menu_solicitado.emit()))
	
	UiStyle.igualar_ancho_botones(botones, tamano_botones, 28.0)

static func conectar_existente(
	contenedor: Control,
	es_pausa: bool,
	tamano_botones: Vector2,
	fuente: FontFile,
	on_reanudar: Callable,
	on_reiniciar: Callable,
	on_volumen: Callable,
	on_menu: Callable
) -> void:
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
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			if fuente:
				btn.add_theme_font_override("font", fuente)
				btn.add_theme_font_size_override("font_size", 24)
	UiStyle.igualar_ancho_botones(botones, tamano_botones, 28.0)
	
	if es_pausa and btn_reanudar and not btn_reanudar.pressed.is_connected(on_reanudar):
		btn_reanudar.pressed.connect(on_reanudar)
	if btn_reiniciar and not btn_reiniciar.pressed.is_connected(on_reiniciar):
		btn_reiniciar.pressed.connect(on_reiniciar)
	if es_pausa and btn_volumen and not btn_volumen.pressed.is_connected(on_volumen):
		btn_volumen.pressed.connect(on_volumen)
	if btn_menu and not btn_menu.pressed.is_connected(on_menu):
		btn_menu.pressed.connect(on_menu)

func _crear_boton(vbox: VBoxContainer, nombre_nodo: String, texto: String, fuente: FontFile, accion: Callable) -> Button:
	var btn := Button.new()
	btn.name = nombre_nodo
	btn.text = texto
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fuente:
		btn.add_theme_font_override("font", fuente)
		btn.add_theme_font_size_override("font_size", 24)
	btn.pressed.connect(accion)
	vbox.add_child(btn)
	return btn
