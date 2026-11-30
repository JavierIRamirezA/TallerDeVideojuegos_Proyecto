class_name UiStyle
extends RefCounted

const COLOR_TITULO_DORADO := Color(1.0, 0.84, 0.35, 1.0)
const COLOR_BORDE_DORADO := Color(0.85, 0.65, 0.25, 1.0)
const COLOR_FONDO_MODAL := Color(0.08, 0.08, 0.11, 0.96)

static func crear_estilo_panel_modal(margen_h: float = 28.0, margen_v: float = 24.0) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COLOR_FONDO_MODAL
	estilo.border_color = COLOR_BORDE_DORADO
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = margen_h
	estilo.content_margin_right = margen_h
	estilo.content_margin_top = margen_v
	estilo.content_margin_bottom = margen_v
	return estilo

static func configurar_fondo_completo(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH
	control.grow_vertical = Control.GROW_DIRECTION_BOTH

static func igualar_ancho_botones(botones: Array[Button], tamano_base: Vector2, margen_extra: float = 24.0) -> void:
	var ancho_comun: float = tamano_base.x
	for btn in botones:
		if btn:
			btn.custom_minimum_size = Vector2.ZERO
			btn.reset_size()
			ancho_comun = max(ancho_comun, btn.get_combined_minimum_size().x + margen_extra)
	
	for btn in botones:
		if btn:
			btn.custom_minimum_size = Vector2(ancho_comun, tamano_base.y)
			btn.size = Vector2(ancho_comun, tamano_base.y)
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
