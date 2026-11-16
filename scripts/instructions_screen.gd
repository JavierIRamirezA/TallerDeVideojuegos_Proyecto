extends Node

# ruta al nivel principal y al menu por si quiere volver atras
@export_file("*.tscn") var escena_nivel: String = "res://Salas/NivelHorizontal.tscn"
@export_file("*.tscn") var escena_menu: String = "res://scenes/main_menu.tscn"
@export var tamano_botones: Vector2 = Vector2(260, 56)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

@export var btn_comenzar: Button
@export var btn_volver: Button

var en_transicion: bool = false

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
	
	iniciar_musica_menu()
	animar_entrada_escena()

func iniciar_musica_menu() -> void:
	AudioSettings.asegurar_buses()
	var ruta_musica := "res://Musica/PerituneMaterial_Sakuya2 - menuprincipal.mp3"
	if not ResourceLoader.exists(ruta_musica):
		return
	var reproductor := find_child("AudioStreamPlayer2D", true, false)
	var stream = load(ruta_musica)
	if stream is AudioStreamMP3:
		stream.loop = true
	if reproductor is AudioStreamPlayer2D:
		reproductor.bus = &"Music"
		reproductor.stream = stream
		reproductor.volume_db = -8.0
		reproductor.play()
	else:
		var player_musica := AudioStreamPlayer.new()
		player_musica.bus = &"Music"
		player_musica.stream = stream
		player_musica.volume_db = -8.0
		add_child(player_musica)
		player_musica.play()

func animar_entrada_escena() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	
	var rect := ColorRect.new()
	rect.color = Color(0.0, 0.0, 0.0, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(rect)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.size = Vector2(1920, 1080)
	
	var tween := create_tween()
	tween.tween_property(rect, "color:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	capa.queue_free()

func transicion_con_carga(ruta_escena: String, texto_carga: String = "CARGANDO...") -> void:
	if en_transicion or not ResourceLoader.exists(ruta_escena):
		return
	en_transicion = true
	
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	
	var fondo := ColorRect.new()
	fondo.color = Color(0.0, 0.0, 0.0, 0.0)
	capa.add_child(fondo)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.size = Vector2(1920, 1080)
	
	var centro := CenterContainer.new()
	fondo.add_child(centro)
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	var lbl := Label.new()
	lbl.text = texto_carga
	lbl.modulate.a = 0.0
	if fuente:
		lbl.add_theme_font_override("font", fuente)
	lbl.add_theme_font_size_override("font_size", 24)
	centro.add_child(lbl)
	
	# 1. Oscurecimiento continuo hasta negro total (1.0) y aparicion del texto de carga
	var tween := create_tween().set_parallel(true)
	tween.tween_property(fondo, "color:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(lbl, "modulate:a", 1.0, 0.3).set_delay(0.1)
	await tween.finished
	
	# 2. Breve espera de carga sobre negro solido
	await get_tree().create_timer(0.45).timeout
	
	# 3. Desvanecemos el texto antes de cambiar de escena para que el corte sea 100% negro limpio
	var tween_salida := create_tween()
	tween_salida.tween_property(lbl, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween_salida.finished
	
	get_tree().change_scene_to_file(ruta_escena)

func _on_btn_comenzar_pressed() -> void:
	transicion_con_carga(escena_nivel, "CARGANDO PARTIDA...")

func _on_btn_volver_pressed() -> void:
	transicion_con_carga(escena_menu, "VOLVIENDO AL MENÚ...")
