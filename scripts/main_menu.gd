extends Node

# ruta a la escena de instrucciones que se abre antes de jugar
@export_file("*.tscn") var escena_instrucciones: String = "res://scenes/instructions_screen.tscn"

# referencias opcionales a los botones (si no los arrastras en el inspector los busca por nombre)
@export var btn_jugar: Button
@export var selector_resolucion: OptionButton
@export var btn_salir: Button

func _ready() -> void:
	if not btn_jugar:
		btn_jugar = find_child("BtnJugar", true, false) as Button
	if not selector_resolucion:
		selector_resolucion = find_child("SelectorResolucion", true, false) as OptionButton
	if not btn_salir:
		btn_salir = find_child("BtnSalir", true, false) as Button
	
	if btn_jugar and not btn_jugar.pressed.is_connected(_on_btn_jugar_pressed):
		btn_jugar.pressed.connect(_on_btn_jugar_pressed)
	
	if btn_salir and not btn_salir.pressed.is_connected(_on_btn_salir_pressed):
		btn_salir.pressed.connect(_on_btn_salir_pressed)
	
	if selector_resolucion:
		# si no le pusiste opciones en el inspector las rellena solo
		if selector_resolucion.item_count == 0:
			selector_resolucion.add_item("960 x 540 (ventana)")
			selector_resolucion.add_item("1280 x 720 (hd)")
			selector_resolucion.add_item("1920 x 1080 (full hd)")
			selector_resolucion.add_item("pantalla completa")
		if not selector_resolucion.item_selected.is_connected(_on_resolucion_seleccionada):
			selector_resolucion.item_selected.connect(_on_resolucion_seleccionada)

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

