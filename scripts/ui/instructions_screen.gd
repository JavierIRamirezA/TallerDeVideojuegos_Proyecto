extends Node

@export_file("*.tscn") var escena_nivel: String = "res://Salas/NivelHorizontal.tscn"
@export_file("*.tscn") var escena_menu: String = "res://scenes/menus/main_menu.tscn"
@export var tamano_botones: Vector2 = Vector2(260, 56)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

@export var btn_comenzar: Button
@export var btn_volver: Button

var en_transicion: bool = false

func _ready() -> void:
	get_tree().paused = false
	CursorManager.mostrar_ui()
	
	if not btn_comenzar:
		btn_comenzar = find_child("BtnComenzar", true, false) as Button
	if not btn_volver:
		btn_volver = find_child("BtnVolver", true, false) as Button
	
	for btn in [btn_comenzar, btn_volver]:
		if btn:
			btn.custom_minimum_size = tamano_botones
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			if fuente:
				btn.add_theme_font_override("font", fuente)
	
	if btn_comenzar and not btn_comenzar.pressed.is_connected(_on_btn_comenzar_pressed):
		btn_comenzar.pressed.connect(_on_btn_comenzar_pressed)
	if btn_volver and not btn_volver.pressed.is_connected(_on_btn_volver_pressed):
		btn_volver.pressed.connect(_on_btn_volver_pressed)
	
	_iniciar_musica_menu()
	SceneTransition.animar_entrada(self)

func _iniciar_musica_menu() -> void:
	var reproductor := find_child("AudioStreamPlayer2D", true, false)
	if reproductor is AudioStreamPlayer2D and reproductor.playing:
		reproductor.stop()
	MusicController.reproducir_menu(get_tree())

func _on_btn_comenzar_pressed() -> void:
	if en_transicion:
		return
	en_transicion = true
	MusicController.detener_menu()
	SceneTransition.cambiar_con_carga(self, escena_nivel, "CARGANDO PARTIDA...", fuente)

func _on_btn_volver_pressed() -> void:
	if en_transicion:
		return
	en_transicion = true
	SceneTransition.cambiar_con_carga(self, escena_menu, "VOLVIENDO AL MENÚ...", fuente)
