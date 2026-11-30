class_name MusicController
extends Node

const RUTA_MUSICA_MENU := "res://Musica/PerituneMaterial_Sakuya2 - menuprincipal.mp3"
const RUTA_MUSICA_NIVEL := "res://Musica/18-Prairie4-nivel.mp3"
const RUTA_MUSICA_BOSS := "res://Musica/18. Seven Strikes (Loop)-boss.mp3"

static var _menu_music_player: AudioStreamPlayer = null

var _reproductor_nivel: AudioStreamPlayer = null

static func reproducir_menu(tree: SceneTree, ruta_musica: String = RUTA_MUSICA_MENU, volumen_db: float = -8.0) -> void:
	AudioSettings.asegurar_buses()
	if not tree or not tree.root or not ResourceLoader.exists(ruta_musica):
		return
	if not is_instance_valid(_menu_music_player):
		_menu_music_player = AudioStreamPlayer.new()
		_menu_music_player.name = "MusicaMenuPersistente"
		_menu_music_player.bus = &"Music"
		_menu_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_menu_music_player)
	var stream = load(ruta_musica)
	if stream is AudioStreamMP3:
		stream.loop = true
	_menu_music_player.volume_db = volumen_db
	if _menu_music_player.stream != stream or not _menu_music_player.playing:
		_menu_music_player.stream = stream
		if _menu_music_player.is_inside_tree():
			_menu_music_player.play()
		else:
			_menu_music_player.tree_entered.connect(func():
				if is_instance_valid(_menu_music_player) and not _menu_music_player.playing:
					_menu_music_player.play()
			, CONNECT_ONE_SHOT)

static func detener_menu() -> void:
	if is_instance_valid(_menu_music_player) and _menu_music_player.playing:
		_menu_music_player.stop()

func reproducir_nivel(ruta_musica: String = RUTA_MUSICA_NIVEL, volumen_db: float = -13.0) -> void:
	_reproducir_stream(ruta_musica, volumen_db)

func cambiar_a_boss(ruta_boss: String = RUTA_MUSICA_BOSS, volumen_db: float = -8.0) -> void:
	_reproducir_stream(ruta_boss, volumen_db)

func _reproducir_stream(ruta: String, volumen_db: float) -> void:
	AudioSettings.asegurar_buses()
	if not ResourceLoader.exists(ruta):
		return
	var stream = load(ruta)
	if stream is AudioStreamMP3:
		stream.loop = true
	if not _reproductor_nivel:
		_reproductor_nivel = AudioStreamPlayer.new()
		_reproductor_nivel.name = "MusicaNivel"
		_reproductor_nivel.bus = &"Music"
		_reproductor_nivel.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(_reproductor_nivel)
	_reproductor_nivel.stream = stream
	_reproductor_nivel.volume_db = volumen_db
	_reproductor_nivel.play()
