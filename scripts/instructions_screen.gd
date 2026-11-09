extends Node

# ruta al nivel principal y al menu por si quiere volver atras
@export_file("*.tscn") var escena_nivel: String = "res://scenes/level.tscn"
@export_file("*.tscn") var escena_menu: String = "res://scenes/main_menu.tscn"

@export var btn_comenzar: Button
@export var btn_volver: Button

func _ready() -> void:
	if not btn_comenzar:
		btn_comenzar = find_child("BtnComenzar", true, false) as Button
	if not btn_volver:
		btn_volver = find_child("BtnVolver", true, false) as Button
	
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

