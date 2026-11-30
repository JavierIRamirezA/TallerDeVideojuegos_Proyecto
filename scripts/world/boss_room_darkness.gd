extends Node

# Oscurece el escenario al máximo y los personajes en menor proporción (configurable desde el Inspector).
@export var player: Node2D
@export var rutas_nodos_oscurecer: Array[NodePath] = []
@export var rutas_nodos_personajes: Array[NodePath] = []
@export_range(0.0, 1.0, 0.05) var factor_oscurecimiento_personajes: float = 0.45
@export var x_inicio_penumbra: float = 2400.0
@export var x_entrada_sala: float = 3100.0

@export var color_normal: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var color_entrada_boss: Color = Color(0.70, 0.72, 0.85, 1.0)
@export var color_fase_2: Color = Color(0.45, 0.47, 0.65, 1.0)

var en_combate_boss: bool = false
var _tween_luz: Tween = null
var _color_actual: Color = Color(1, 1, 1, 1)
var _nodos: Array[CanvasItem] = []
var _nodos_personajes: Array[CanvasItem] = []

func _ready() -> void:
	add_to_group("luz_boss")
	if not player:
		player = get_tree().get_first_node_in_group("player") as Node2D
	_nodos = _resolver_nodos(rutas_nodos_oscurecer)
	_nodos_personajes = _resolver_nodos(rutas_nodos_personajes)
	_color_actual = color_normal

func _resolver_nodos(rutas: Array[NodePath]) -> Array[CanvasItem]:
	var lista: Array[CanvasItem] = []
	for ruta in rutas:
		var nodo := get_node_or_null(ruta) as CanvasItem
		if nodo:
			lista.append(nodo)
	return lista

func _process(_delta: float) -> void:
	if en_combate_boss or not player:
		return
	var t: float = clampf(inverse_lerp(x_inicio_penumbra, x_entrada_sala, player.global_position.x), 0.0, 1.0)
	_aplicar(color_normal.lerp(color_entrada_boss, t))

func activar_fase_1() -> void:
	en_combate_boss = true
	_ir_a(color_entrada_boss, 0.8)

func activar_fase_2() -> void:
	en_combate_boss = true
	_ir_a(color_fase_2, 1.2)

func restaurar_luz() -> void:
	en_combate_boss = true
	_ir_a(color_normal, 1.4)

func _ir_a(destino: Color, duracion: float) -> void:
	if _tween_luz and _tween_luz.is_valid():
		_tween_luz.kill()
	_tween_luz = create_tween()
	_tween_luz.tween_method(_aplicar, _color_actual, destino, duracion).set_trans(Tween.TRANS_SINE)

func _aplicar(c: Color) -> void:
	_color_actual = c
	for n in _nodos:
		if is_instance_valid(n):
			n.modulate = c
	var c_personaje: Color = color_normal.lerp(c, factor_oscurecimiento_personajes)
	for p in _nodos_personajes:
		if is_instance_valid(p):
			p.modulate = c_personaje
	var lum_normal: float = color_normal.get_luminance()
	var lum_fase2: float = color_fase_2.get_luminance()
	var t_oscuridad: float = 0.0
	if not is_equal_approx(lum_normal, lum_fase2):
		t_oscuridad = clampf(inverse_lerp(lum_normal, lum_fase2, c.get_luminance()), 0.0, 1.0)
	get_tree().call_group("halos_personaje", "actualizar_oscuridad", t_oscuridad)
