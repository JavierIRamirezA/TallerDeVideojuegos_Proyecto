class_name AudioSettings
extends RefCounted

const BUS_BASE_LINEAR := {
	"Master": 1.0,
	"Music": 0.65,
	"SFX": 0.95,
}

static var _initialized: bool = false

static func _obtener_base_bus(nombre_bus: String) -> float:
	return float(BUS_BASE_LINEAR.get(nombre_bus, 1.0))

static func asegurar_buses() -> void:
	if _initialized:
		return
	_initialized = true
	
	if AudioServer.get_bus_index("Music") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(idx, linear_to_db(_obtener_base_bus("Music")))
		
	if AudioServer.get_bus_index("SFX") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(idx, linear_to_db(_obtener_base_bus("SFX")))

static func reproducir_musica_menu(tree: SceneTree, ruta_musica: String = MusicController.RUTA_MUSICA_MENU, volumen_db: float = -8.0) -> void:
	MusicController.reproducir_menu(tree, ruta_musica, volumen_db)

static func detener_musica_menu() -> void:
	MusicController.detener_menu()

static func obtener_volumen_bus(nombre_bus: String) -> float:
	asegurar_buses()
	var idx := AudioServer.get_bus_index(nombre_bus)
	if idx == -1:
		return 1.0
	if AudioServer.is_bus_mute(idx):
		return 0.0
	var base := _obtener_base_bus(nombre_bus)
	if base <= 0.001:
		return 1.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)) / base, 0.0, 1.0)

static func cambiar_volumen_bus(nombre_bus: String, valor_lineal: float) -> void:
	asegurar_buses()
	var idx := AudioServer.get_bus_index(nombre_bus)
	if idx == -1:
		return
	var v := clampf(valor_lineal, 0.0, 1.0)
	if v <= 0.001:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(v * _obtener_base_bus(nombre_bus)))

static func crear_panel_volumen(padre: Node, fuente: FontFile) -> Control:
	asegurar_buses()
	var modal := VolumeModal.new()
	padre.add_child(modal)
	modal.construir(fuente)
	return modal
