extends CanvasLayer

@export_file("*.tscn") var escena_menu: String = "res://scenes/menus/main_menu.tscn"
@export var limite_caida_y: float = 600.0
@export var tamano_botones: Vector2 = Vector2(320, 48)
@export var fuente: FontFile = preload("res://Fuentes/PressStart2P-Regular.ttf")

@export var panel_pausa: Control
@export var panel_muerte: Control

var jugador_muerto: bool = false
var panel_volumen: Control = null
var controlador_musica: MusicController = null
var detector_caida: FallDetector = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	get_tree().paused = false
	AudioSettings.asegurar_buses()
	MusicController.detener_menu()
	
	_inicializar_componentes()
	_configurar_paneles_ui()
	panel_volumen = AudioSettings.crear_panel_volumen(self, fuente)
	if panel_volumen and not panel_volumen.visibility_changed.is_connected(_actualizar_cursor_mouse):
		panel_volumen.visibility_changed.connect(_actualizar_cursor_mouse)
	
	_actualizar_cursor_mouse()
	controlador_musica.reproducir_nivel()
	SceneTransition.animar_entrada(self)

func _inicializar_componentes() -> void:
	controlador_musica = MusicController.new()
	controlador_musica.name = "MusicController"
	add_child(controlador_musica)
	
	detector_caida = FallDetector.new()
	detector_caida.name = "FallDetector"
	detector_caida.limite_caida_y = limite_caida_y
	detector_caida.jugador_cayo_al_vacio.connect(_on_jugador_cayo_al_vacio)
	detector_caida.jugador_murio_en_combate.connect(_on_jugador_murio_en_combate)
	add_child(detector_caida)

func cambiar_musica_boss() -> void:
	if controlador_musica:
		controlador_musica.cambiar_a_boss()

func _configurar_paneles_ui() -> void:
	if not panel_pausa:
		panel_pausa = find_child("PanelPausa", true, false) as Control
	if not panel_muerte:
		panel_muerte = find_child("PanelMuerte", true, false) as Control
	
	if panel_pausa:
		panel_pausa.visible = false
		LevelOverlayPanel.conectar_existente(
			panel_pausa, true, tamano_botones, fuente,
			_on_btn_reanudar_pressed, _on_btn_reiniciar_pressed,
			_on_btn_volumen_pressed, _on_btn_menu_pressed
		)
	else:
		var pausa_creada := LevelOverlayPanel.crear_en(
			self, "PanelPausa", "JUEGO EN PAUSA",
			"Presiona Reanudar o ESC para continuar la partida.",
			true, tamano_botones, fuente
		)
		pausa_creada.reanudar_solicitado.connect(_on_btn_reanudar_pressed)
		pausa_creada.reiniciar_solicitado.connect(_on_btn_reiniciar_pressed)
		pausa_creada.volumen_solicitado.connect(_on_btn_volumen_pressed)
		pausa_creada.menu_solicitado.connect(_on_btn_menu_pressed)
		panel_pausa = pausa_creada
	
	if panel_muerte:
		panel_muerte.visible = false
		LevelOverlayPanel.conectar_existente(
			panel_muerte, false, tamano_botones, fuente,
			_on_btn_reanudar_pressed, _on_btn_reiniciar_pressed,
			_on_btn_volumen_pressed, _on_btn_menu_pressed
		)
	else:
		var muerte_creada := LevelOverlayPanel.crear_en(
			self, "PanelMuerte", "HAS CAÍDO EN COMBATE",
			"No lograste alcanzar el santuario interior.\n¡Inténtalo de nuevo!",
			false, tamano_botones, fuente
		)
		muerte_creada.reiniciar_solicitado.connect(_on_btn_reiniciar_pressed)
		muerte_creada.menu_solicitado.connect(_on_btn_menu_pressed)
		panel_muerte = muerte_creada

func _unhandled_input(event: InputEvent) -> void:
	if jugador_muerto:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if panel_volumen and panel_volumen.visible:
				panel_volumen.visible = false
				get_viewport().set_input_as_handled()
				return
			alternar_pausa()

func _actualizar_cursor_mouse() -> void:
	var ui_activa: bool = (
		get_tree().paused
		or jugador_muerto
		or (panel_pausa != null and panel_pausa.visible)
		or (panel_muerte != null and panel_muerte.visible)
		or (panel_volumen != null and panel_volumen.visible)
	)
	CursorManager.actualizar_segun_ui(ui_activa)

func alternar_pausa() -> void:
	var nuevo_estado: bool = not get_tree().paused
	get_tree().paused = nuevo_estado
	if not nuevo_estado and panel_volumen:
		panel_volumen.visible = false
	if panel_pausa:
		panel_pausa.visible = nuevo_estado
	_actualizar_cursor_mouse()

func _on_btn_volumen_pressed() -> void:
	if panel_volumen:
		panel_volumen.visible = true
	_actualizar_cursor_mouse()

func _on_jugador_cayo_al_vacio(_p: Node2D) -> void:
	jugador_muerto = true
	mostrar_menu_muerte()

func _on_jugador_murio_en_combate() -> void:
	if jugador_muerto:
		return
	jugador_muerto = true
	await get_tree().create_timer(1.2).timeout
	mostrar_menu_muerte()

func mostrar_menu_muerte() -> void:
	if panel_pausa:
		panel_pausa.visible = false
	if panel_muerte:
		panel_muerte.visible = true
	get_tree().paused = true
	_actualizar_cursor_mouse()

func _on_btn_reanudar_pressed() -> void:
	get_tree().paused = false
	if panel_pausa:
		panel_pausa.visible = false
	_actualizar_cursor_mouse()

func _on_btn_reiniciar_pressed() -> void:
	get_tree().paused = false
	CursorManager.ocultar_gameplay()
	get_tree().reload_current_scene()

func _on_btn_menu_pressed() -> void:
	get_tree().paused = false
	CursorManager.mostrar_ui()
	if ResourceLoader.exists(escena_menu):
		get_tree().change_scene_to_file(escena_menu)
