extends Node

# ruta al nivel principal y al menu por si quiere volver atras
@export_file("*.tscn") var escena_nivel: String = "res://Salas/NivelHorizontal.tscn"
@export_file("*.tscn") var escena_menu: String = "res://scenes/main_menu.tscn"
@export var tamano_botones: Vector2 = Vector2(260, 56)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

@export var btn_comenzar: Button
@export var btn_volver: Button

func _ready() -> void:
	get_tree().paused = false
	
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

func _on_btn_comenzar_pressed() -> void:
	if ResourceLoader.exists(escena_nivel):
		get_tree().change_scene_to_file(escena_nivel)

func _on_btn_volver_pressed() -> void:
	if ResourceLoader.exists(escena_menu):
		get_tree().change_scene_to_file(escena_menu)
