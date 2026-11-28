extends Node

@export_file("*.tscn") var escena_instrucciones: String = "res://scenes/menus/instructions_screen.tscn"
@export var tamano_botones: Vector2 = Vector2(360, 42)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

@export var btn_jugar: Button
@export var selector_resolucion: Button
@export var btn_volumen: Button
@export var btn_creditos: Button
@export var btn_salir: Button

var panel_resolucion: Control
var panel_creditos: Control
var panel_volumen: Control
var en_transicion: bool = false

func _ready() -> void:
	get_tree().paused = false
	CursorManager.mostrar_ui()
	AudioSettings.asegurar_buses()
	
	_resolver_botones()
	_asegurar_botones_opcionales()
	
	var capa_ui: Node = find_child("CanvasLayer", true, false)
	if not capa_ui:
		capa_ui = self
	
	if selector_resolucion:
		_configurar_boton_resolucion(capa_ui)
	
	var botones: Array[Button] = [btn_jugar, selector_resolucion, btn_volumen, btn_creditos, btn_salir]
	for btn in botones:
		if btn and fuente:
			btn.add_theme_font_override("font", fuente)
	UiStyle.igualar_ancho_botones(botones, tamano_botones, 24.0)
	
	var creditos_lbl = find_child("CreditosBase", true, false) as Label
	if creditos_lbl:
		creditos_lbl.visible = false
	
	panel_creditos = CreditsModal.crear_en(capa_ui, fuente)
	panel_volumen = AudioSettings.crear_panel_volumen(capa_ui, fuente)
	
	_conectar_botones()
	_iniciar_musica_menu()
	SceneTransition.animar_entrada(self)

func _resolver_botones() -> void:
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

func _asegurar_botones_opcionales() -> void:
	if not btn_salir or not btn_salir.get_parent():
		return
	var parent_box = btn_salir.get_parent()
	if not btn_volumen:
		btn_volumen = Button.new()
		btn_volumen.name = "BtnVolumen"
		btn_volumen.text = "VOLUMEN"
		btn_volumen.add_theme_font_size_override("font_size", 24)
		parent_box.add_child(btn_volumen)
		parent_box.move_child(btn_volumen, btn_salir.get_index())
	if not btn_creditos:
		btn_creditos = Button.new()
		btn_creditos.name = "BtnCreditos"
		btn_creditos.text = "CRÉDITOS"
		btn_creditos.add_theme_font_size_override("font_size", 24)
		parent_box.add_child(btn_creditos)
		parent_box.move_child(btn_creditos, btn_salir.get_index())

func _conectar_botones() -> void:
	if btn_jugar and not btn_jugar.pressed.is_connected(_on_btn_jugar_pressed):
		btn_jugar.pressed.connect(_on_btn_jugar_pressed)
	if btn_volumen and not btn_volumen.pressed.is_connected(_on_btn_volumen_pressed):
		btn_volumen.pressed.connect(_on_btn_volumen_pressed)
	if btn_creditos and not btn_creditos.pressed.is_connected(_on_btn_creditos_pressed):
		btn_creditos.pressed.connect(_on_btn_creditos_pressed)
	if btn_salir and not btn_salir.pressed.is_connected(_on_btn_salir_pressed):
		btn_salir.pressed.connect(_on_btn_salir_pressed)

func _iniciar_musica_menu() -> void:
	var reproductor := find_child("AudioStreamPlayer2D", true, false)
	if reproductor is AudioStreamPlayer2D and reproductor.playing:
		reproductor.stop()
	MusicController.reproducir_menu(get_tree())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		for panel in [panel_resolucion, panel_volumen, panel_creditos]:
			if panel and panel.visible:
				panel.visible = false
				get_viewport().set_input_as_handled()
				return

func _configurar_boton_resolucion(capa_ui: Node) -> void:
	if selector_resolucion is OptionButton:
		var opt := selector_resolucion as OptionButton
		opt.fit_to_longest_item = false
		opt.clear()
		for texto in DisplaySettings.OPCIONES_RESOLUCION:
			opt.add_item(texto.to_lower())
		opt.add_theme_icon_override("arrow", ImageTexture.new())
		opt.add_theme_constant_override("arrow_margin", 0)
		opt.add_theme_constant_override("h_separation", 0)
		opt.text = "RESOLUCIÓN"
		opt.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var popup := opt.get_popup()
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
		var modal := ResolutionModal.crear_en(capa_ui, fuente)
		modal.resolucion_seleccionada.connect(_on_resolucion_seleccionada)
		panel_resolucion = modal
		if not selector_resolucion.pressed.is_connected(_mostrar_panel_resolucion):
			selector_resolucion.pressed.connect(_mostrar_panel_resolucion)

func _mostrar_panel_resolucion() -> void:
	if panel_resolucion:
		panel_resolucion.visible = true

func _mantener_texto_resolucion() -> void:
	if selector_resolucion:
		selector_resolucion.text = "RESOLUCIÓN"

func _refrescar_botones_menu() -> void:
	for btn in [btn_jugar, selector_resolucion, btn_volumen, btn_creditos, btn_salir]:
		if btn:
			btn.queue_redraw()

func _on_resolucion_seleccionada(index: int) -> void:
	DisplaySettings.aplicar_resolucion(index)
	if selector_resolucion:
		selector_resolucion.text = "RESOLUCIÓN"
		selector_resolucion.set_deferred("text", "RESOLUCIÓN")
	_refrescar_botones_menu()

func _on_btn_volumen_pressed() -> void:
	if panel_volumen:
		panel_volumen.visible = true

func _on_btn_creditos_pressed() -> void:
	if panel_creditos:
		panel_creditos.visible = true

func _on_btn_jugar_pressed() -> void:
	if en_transicion:
		return
	en_transicion = true
	SceneTransition.cambiar_con_carga(self, escena_instrucciones, "CARGANDO CONTROLES...", fuente)

func _on_btn_salir_pressed() -> void:
	get_tree().quit()
