class_name SfxPlayer
extends Node

static func reproducir_global(padre: Node, ruta: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if not padre or not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer.new()
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = pitch
	sfx.volume_db = vol_db
	padre.add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()

static func reproducir_2d(padre: Node, ruta: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if not padre or not ResourceLoader.exists(ruta):
		return
	AudioSettings.asegurar_buses()
	var sfx := AudioStreamPlayer2D.new()
	sfx.bus = &"SFX"
	sfx.stream = load(ruta)
	sfx.pitch_scale = pitch
	sfx.volume_db = vol_db
	padre.add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()
