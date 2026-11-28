class_name ResolutionModal
extends ColorRect

signal resolucion_seleccionada(index: int)

var _centro: CenterContainer = null

static func crear_en(padre: Node, fuente: FontFile) -> ResolutionModal:
	var modal := ResolutionModal.new()
	padre.add_child(modal)
	modal.construir(fuente)
	return modal

func construir(fuente: FontFile) -> void:
	name = "PanelResolucion"
	color = Color(0.0, 0.0, 0.0, 0.88)
	visible = false
	UiStyle.configurar_fondo_completo(self)
	
	_centro = CenterContainer.new()
	add_child(_centro)
	UiStyle.configurar_fondo_completo(_centro)
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 360)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", UiStyle.crear_estilo_panel_modal(28.0, 24.0))
	_centro.add_child(panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	
	var lbl_titulo := Label.new()
	lbl_titulo.text = "RESOLUCIÓN DE PANTALLA"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_color_override("font_color", UiStyle.COLOR_TITULO_DORADO)
	if fuente:
		lbl_titulo.add_theme_font_override("font", fuente)
	lbl_titulo.add_theme_font_size_override("font_size", 20)
	vbox.add_child(lbl_titulo)
	
	for i in DisplaySettings.OPCIONES_RESOLUCION.size():
		var btn_op := Button.new()
		btn_op.text = DisplaySettings.OPCIONES_RESOLUCION[i]
		btn_op.custom_minimum_size = Vector2(460, 44)
		btn_op.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_op.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if fuente:
			btn_op.add_theme_font_override("font", fuente)
		btn_op.add_theme_font_size_override("font_size", 16)
		btn_op.pressed.connect(func():
			visible = false
			resolucion_seleccionada.emit(i)
		)
		vbox.add_child(btn_op)
	
	var btn_cerrar := Button.new()
	btn_cerrar.text = "VOLVER"
	btn_cerrar.custom_minimum_size = Vector2(240, 44)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if fuente:
		btn_cerrar.add_theme_font_override("font", fuente)
		btn_cerrar.add_theme_font_size_override("font_size", 20)
	btn_cerrar.pressed.connect(func(): visible = false)
	vbox.add_child(btn_cerrar)
	
	visibility_changed.connect(func():
		if visible:
			UiStyle.configurar_fondo_completo(self)
			if _centro:
				UiStyle.configurar_fondo_completo(_centro)
	)
