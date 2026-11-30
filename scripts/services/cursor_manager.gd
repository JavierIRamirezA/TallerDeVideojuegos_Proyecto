class_name CursorManager
extends RefCounted

static func mostrar_ui() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

static func ocultar_gameplay() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

static func actualizar_segun_ui(ui_activa: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ui_activa else Input.MOUSE_MODE_HIDDEN
