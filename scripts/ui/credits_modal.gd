class_name CreditsModal
extends ColorRect

var _centro: CenterContainer = null

static func crear_en(padre: Node, fuente: FontFile) -> CreditsModal:
	var modal := CreditsModal.new()
	padre.add_child(modal)
	modal.construir(fuente)
	return modal

func construir(fuente: FontFile) -> void:
	name = "PanelCreditos"
	color = Color(0.0, 0.0, 0.0, 0.88)
	visible = false
	UiStyle.configurar_fondo_completo(self)
	
	_centro = CenterContainer.new()
	add_child(_centro)
	UiStyle.configurar_fondo_completo(_centro)
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 480)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", UiStyle.crear_estilo_panel_modal(28.0, 24.0))
	_centro.add_child(panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)
	
	var lbl_titulo := Label.new()
	lbl_titulo.text = "CRÉDITOS DE CONTENIDO BASE"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_color_override("font_color", UiStyle.COLOR_TITULO_DORADO)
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
	lbl_texto.text = CreditsData.obtener_texto_creditos()
	scroll.add_child(lbl_texto)
	
	var btn_cerrar := Button.new()
	btn_cerrar.name = "BtnCerrarCreditos"
	btn_cerrar.text = "VOLVER"
	btn_cerrar.custom_minimum_size = Vector2(240, 44)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if fuente:
		btn_cerrar.add_theme_font_override("font", fuente)
		btn_cerrar.add_theme_font_size_override("font_size", 24)
	btn_cerrar.pressed.connect(func(): visible = false)
	vbox.add_child(btn_cerrar)
	
	visibility_changed.connect(func():
		if visible:
			UiStyle.configurar_fondo_completo(self)
			if _centro:
				UiStyle.configurar_fondo_completo(_centro)
	)
