class_name DisplaySettings
extends RefCounted

const OPCIONES_RESOLUCION: Array[String] = [
	"960 x 540 (Ventana)",
	"1280 x 720 (HD)",
	"1920 x 1080 (Full HD)",
	"Pantalla Completa"
]

static func aplicar_resolucion(index: int) -> bool:
	if Engine.has_method("is_embedded_in_editor") and Engine.call("is_embedded_in_editor"):
		push_warning("Para redimensionar la ventana con F5, desactiva 'Embed Game on Next Play' en la pestaña Game del editor de Godot.")
		return false

	match index:
		0:
			_aplicar_ventana(Vector2i(960, 540))
		1:
			_aplicar_ventana(Vector2i(1280, 720))
		2:
			_aplicar_ventana(Vector2i(1920, 1080))
		3:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	return true

static func _aplicar_ventana(tamano: Vector2i) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_size(tamano)
	centrar_ventana(tamano)

static func centrar_ventana(tamano: Vector2i) -> void:
	var screen_id: int = DisplayServer.window_get_current_screen()
	var screen_rect: Rect2i = DisplayServer.screen_get_usable_rect(screen_id)
	var offset := Vector2i(int((screen_rect.size.x - tamano.x) * 0.5), int((screen_rect.size.y - tamano.y) * 0.5))
	DisplayServer.window_set_position(screen_rect.position + offset)
