extends Node

# ruta a la escena de instrucciones que se abre antes de jugar
@export_file("*.tscn") var escena_instrucciones: String = "res://scenes/instructions_screen.tscn"

# tamano base para que todos los botones se vean iguales y centrados
@export var tamano_botones: Vector2 = Vector2(360, 52)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

# referencias opcionales a los botones (si no los arrastras en el inspector los busca por nombre)
@export var btn_jugar: Button
@export var selector_resolucion: Button
@export var btn_salir: Button

var popup_resolucion: PopupMenu

func _ready() -> void:
	get_tree().paused = false
	
	if not btn_jugar:
		btn_jugar = find_child("BtnJugar", true, false) as Button
	if not selector_resolucion:
		selector_resolucion = find_child("SelectorResolucion", true, false) as Button
		if not selector_resolucion:
			selector_resolucion = find_child("BtnResolucion", true, false) as Button
	if not btn_salir:
		btn_salir = find_child("BtnSalir", true, false) as Button
	
	if selector_resolucion:
		configurar_boton_resolucion()
	
	# aplicamos la fuente primero y calculamos el ancho comun para que los 3 midan exactamente lo mismo
	var botones: Array[Button] = [btn_jugar, selector_resolucion, btn_salir]
	for btn in botones:
		if btn and fuente:
			btn.add_theme_font_override("font", fuente)
	
	igualar_ancho_botones(botones)
	
	# aplicamos tambien la fuente al label de creditos si existe
	var creditos = find_child("CreditosBase", true, false) as Label
	if creditos and fuente:
		creditos.add_theme_font_override("font", fuente)
	
	if btn_jugar and not btn_jugar.pressed.is_connected(_on_btn_jugar_pressed):
		btn_jugar.pressed.connect(_on_btn_jugar_pressed)
	
	if btn_salir and not btn_salir.pressed.is_connected(_on_btn_salir_pressed):
		btn_salir.pressed.connect(_on_btn_salir_pressed)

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
	# si es un optionbutton desactivamos fit_to_longest_item para que no tome el ancho de las opciones largas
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
		if popup and fuente:
			popup.add_theme_font_override("font", fuente)
			popup.add_theme_font_size_override("font_size", 16)
		if not opt.item_selected.is_connected(_on_resolucion_seleccionada):
			opt.item_selected.connect(_on_resolucion_seleccionada)
		if not opt.pressed.is_connected(_mantener_texto_resolucion):
			opt.pressed.connect(_mantener_texto_resolucion)
	else:
		# si es un button normal o menubutton creamos un menu desplegable al hacer clic
		selector_resolucion.text = "RESOLUCIÓN"
		popup_resolucion = PopupMenu.new()
		if fuente:
			popup_resolucion.add_theme_font_override("font", fuente)
			popup_resolucion.add_theme_font_size_override("font_size", 16)
		popup_resolucion.add_item("960 x 540 (ventana)", 0)
		popup_resolucion.add_item("1280 x 720 (hd)", 1)
		popup_resolucion.add_item("1920 x 1080 (full hd)", 2)
		popup_resolucion.add_item("pantalla completa", 3)
		selector_resolucion.add_child(popup_resolucion)
		popup_resolucion.id_pressed.connect(_on_resolucion_seleccionada)
		if not selector_resolucion.pressed.is_connected(_mostrar_popup_resolucion):
			selector_resolucion.pressed.connect(_mostrar_popup_resolucion)

func _mostrar_popup_resolucion() -> void:
	if popup_resolucion and selector_resolucion:
		var rect: Rect2 = selector_resolucion.get_global_rect()
		popup_resolucion.position = Vector2i(int(rect.position.x), int(rect.position.y + rect.size.y))
		popup_resolucion.size = Vector2i(int(rect.size.x), 0)
		popup_resolucion.popup()

func _mantener_texto_resolucion() -> void:
	if selector_resolucion:
		selector_resolucion.text = "RESOLUCIÓN"

func _on_btn_jugar_pressed() -> void:
	if ResourceLoader.exists(escena_instrucciones):
		get_tree().change_scene_to_file(escena_instrucciones)

func _on_btn_salir_pressed() -> void:
	get_tree().quit()

func _on_resolucion_seleccionada(index: int) -> void:
	match index:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(Vector2i(960, 540))
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(Vector2i(1280, 720))
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(Vector2i(1920, 1080))
		3:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	
	# nos aseguramos de que el boton siga diciendo resolucion despues de elegir una opcion
	if selector_resolucion:
		selector_resolucion.text = "RESOLUCIÓN"
		selector_resolucion.set_deferred("text", "RESOLUCIÓN")
