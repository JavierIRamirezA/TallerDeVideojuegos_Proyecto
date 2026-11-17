extends Node

# rutas para volver a jugar el nivel o regresar al menu principal
@export_file("*.tscn") var escena_nivel: String = "res://Salas/NivelHorizontal.tscn"
@export_file("*.tscn") var escena_menu: String = "res://scenes/main_menu.tscn"
@export var tamano_botones: Vector2 = Vector2(260, 56)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

@export var btn_reintentar: Button
@export var btn_menu: Button

func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if not btn_reintentar:
		btn_reintentar = find_child("BtnReintentar", true, false) as Button
	if not btn_menu:
		btn_menu = find_child("BtnMenu", true, false) as Button
	
	for btn in [btn_reintentar, btn_menu]:
		if btn:
			btn.custom_minimum_size = tamano_botones
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			if fuente:
				btn.add_theme_font_override("font", fuente)
	
	if btn_reintentar and not btn_reintentar.pressed.is_connected(_on_btn_reintentar_pressed):
		btn_reintentar.pressed.connect(_on_btn_reintentar_pressed)
	
	if btn_menu and not btn_menu.pressed.is_connected(_on_btn_menu_pressed):
		btn_menu.pressed.connect(_on_btn_menu_pressed)
	
	iniciar_musica_victoria()

func iniciar_musica_victoria() -> void:
	var reproductor := find_child("AudioStreamPlayer2D", true, false)
	if reproductor is AudioStreamPlayer2D and reproductor.playing:
		reproductor.stop()
	AudioSettings.reproducir_musica_menu(get_tree())

func _on_btn_reintentar_pressed() -> void:
	AudioSettings.detener_musica_menu()
	if ResourceLoader.exists(escena_nivel):
		get_tree().change_scene_to_file(escena_nivel)

func _on_btn_menu_pressed() -> void:
	if ResourceLoader.exists(escena_menu):
		get_tree().change_scene_to_file(escena_menu)
