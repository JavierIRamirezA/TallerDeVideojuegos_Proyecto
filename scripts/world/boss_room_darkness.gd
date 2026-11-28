extends CanvasModulate

@export var player: Node2D
@export var x_inicio_penumbra: float = 2400.0
@export var x_entrada_sala: float = 3100.0

@export var color_normal: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var color_entrada_boss: Color = Color(0.55, 0.55, 0.65, 1.0)
@export var color_fase_2: Color = Color(0.22, 0.20, 0.30, 1.0)

var en_combate_boss: bool = false
var _tween_luz: Tween = null

func _ready() -> void:
	add_to_group("luz_boss")
	if not player:
		player = get_tree().get_first_node_in_group("player") as Node2D

func _process(_delta: float) -> void:
	if en_combate_boss or not player:
		return
	var t: float = clampf(inverse_lerp(x_inicio_penumbra, x_entrada_sala, player.global_position.x), 0.0, 1.0)
	color = color_normal.lerp(color_entrada_boss, t)

func activar_fase_1() -> void:
	en_combate_boss = true
	_transicionar_luz(color_entrada_boss, 0.8)

func activar_fase_2() -> void:
	en_combate_boss = true
	_transicionar_luz(color_fase_2, 1.2)

func restaurar_luz() -> void:
	en_combate_boss = true
	_transicionar_luz(color_normal, 1.4)

func _transicionar_luz(destino: Color, duracion: float) -> void:
	if _tween_luz and _tween_luz.is_valid():
		_tween_luz.kill()
	_tween_luz = create_tween()
	_tween_luz.tween_property(self, "color", destino, duracion).set_trans(Tween.TRANS_SINE)