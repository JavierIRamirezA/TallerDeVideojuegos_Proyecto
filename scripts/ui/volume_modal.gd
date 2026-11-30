class_name VolumeModal
extends ColorRect

var _centro: CenterContainer = null

func construir(fuente: FontFile) -> void:
	name = "PanelVolumen"
	color = Color(0.0, 0.0, 0.0, 0.88)
	visible = false
	UiStyle.configurar_fondo_completo(self)
	
	_centro = CenterContainer.new()
	add_child(_centro)
	UiStyle.configurar_fondo_completo(_centro)
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 380)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", UiStyle.crear_estilo_panel_modal(32.0, 28.0))
	_centro.add_child(panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 22)
	panel.add_child(vbox)
	
	var lbl_titulo := Label.new()
	lbl_titulo.text = "OPCIONES DE VOLUMEN"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_color_override("font_color", UiStyle.COLOR_TITULO_DORADO)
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
	btn_cerrar.pressed.connect(func(): visible = false)
	vbox.add_child(btn_cerrar)
	
	visibility_changed.connect(_sincronizar_al_mostrar)

func _sincronizar_al_mostrar() -> void:
	if not visible:
		return
	UiStyle.configurar_fondo_completo(self)
	if _centro:
		UiStyle.configurar_fondo_completo(_centro)
	for slider_node in find_children("*", "HSlider", true, false):
		var bus_meta: String = slider_node.get_meta("bus_name", "")
		if bus_meta != "":
			slider_node.set_value_no_signal(AudioSettings.obtener_volumen_bus(bus_meta) * 100.0)
			var lbl_pct = slider_node.get_meta("label_pct", null) as Label
			if lbl_pct:
				lbl_pct.text = "%d%%" % int(round(slider_node.value))

func _agregar_fila_slider(contenedor: VBoxContainer, texto: String, nombre_bus: String, fuente: FontFile) -> void:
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
	
	var valor_inicial: float = AudioSettings.obtener_volumen_bus(nombre_bus) * 100.0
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
		AudioSettings.cambiar_volumen_bus(nombre_bus, nuevo_valor / 100.0)
	)
	fila_vbox.add_child(slider)
