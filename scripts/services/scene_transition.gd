class_name SceneTransition
extends CanvasLayer

static func animar_entrada(padre: Node, duracion: float = 0.4) -> void:
	if not padre:
		return
	var transicion := SceneTransition.new()
	transicion.layer = 100
	padre.add_child(transicion)
	await transicion._ejecutar_fade_in(duracion)
	if is_instance_valid(transicion):
		transicion.queue_free()

static func cambiar_con_carga(padre: Node, ruta_escena: String, texto_carga: String = "CARGANDO...", fuente: FontFile = null) -> void:
	if not padre or not ResourceLoader.exists(ruta_escena):
		return
	var transicion := SceneTransition.new()
	transicion.layer = 100
	padre.add_child(transicion)
	await transicion._ejecutar_salida_con_carga(ruta_escena, texto_carga, fuente)

func _ejecutar_fade_in(duracion: float) -> void:
	var rect := ColorRect.new()
	rect.color = Color(0.0, 0.0, 0.0, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var tween := create_tween()
	tween.tween_property(rect, "color:a", 0.0, duracion).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished

func _ejecutar_salida_con_carga(ruta_escena: String, texto_carga: String, fuente: FontFile) -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.0, 0.0, 0.0, 0.0)
	add_child(fondo)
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
	
	var tween := create_tween().set_parallel(true)
	tween.tween_property(fondo, "color:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(lbl, "modulate:a", 1.0, 0.3).set_delay(0.1)
	await tween.finished
	
	await get_tree().create_timer(0.45).timeout
	
	var tween_salida := create_tween()
	tween_salida.tween_property(lbl, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween_salida.finished
	
	get_tree().change_scene_to_file(ruta_escena)
