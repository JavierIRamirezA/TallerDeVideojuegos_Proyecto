extends Control

@export var player: CharacterBody2D
@onready var combo_label: RichTextLabel = $Label
@onready var combo_progress: ProgressBar = $ProgressBar

const BORDER_PX := 2

var ultimo_combo: int = 0
var en_finisher: bool = false
var punch_tween: Tween
var shake_tween: Tween
var container_base_pos: Vector2 = Vector2.ZERO
var base_pos_registrada: bool = false
var grad_material: ShaderMaterial
var bar_gradient: Gradient

func _ready() -> void:
	visible = false
	clip_contents = false
	
	if combo_label:
		combo_label.bbcode_enabled = true
		combo_label.clip_contents = false
		if combo_label.material is ShaderMaterial:
			grad_material = combo_label.material as ShaderMaterial
	
	_configurar_barra_pixel()
	
	if player:
		setup(player)

func _configurar_barra_pixel() -> void:
	if not combo_progress:
		return
	combo_progress.show_percentage = false
	combo_progress.custom_minimum_size = Vector2(185, 12)
	combo_progress.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.05, 0.05, 0.08, 0.55)
	bg_style.border_color = Color(0.0, 0.0, 0.0, 1.0)
	bg_style.set_border_width_all(BORDER_PX)
	bg_style.set_corner_radius_all(0)
	bg_style.shadow_color = Color(0.0, 0.0, 0.0, 0.75)
	bg_style.shadow_size = 1
	bg_style.shadow_offset = Vector2(2, 2)
	combo_progress.add_theme_stylebox_override("background", bg_style)
	
	bar_gradient = Gradient.new()
	bar_gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	bar_gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	bar_gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0),
		Color(0.78, 0.95, 1.0),
		Color(0.56, 0.9, 1.0),
		Color(0.35, 0.85, 1.0)
	])
	
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = bar_gradient
	grad_tex.width = 4
	grad_tex.height = 12
	grad_tex.fill = GradientTexture2D.FILL_LINEAR
	grad_tex.fill_from = Vector2(0.0, 0.0)
	grad_tex.fill_to = Vector2(0.0, 1.0)
	
	var fill_style := StyleBoxTexture.new()
	fill_style.texture = grad_tex
	fill_style.expand_margin_left = -float(BORDER_PX)
	fill_style.expand_margin_top = -float(BORDER_PX)
	fill_style.expand_margin_right = -float(BORDER_PX)
	fill_style.expand_margin_bottom = -float(BORDER_PX)
	combo_progress.add_theme_stylebox_override("fill", fill_style)

func setup(p: CharacterBody2D) -> void:
	player = p
	if not player:
		return
	if not player.combo_updated.is_connected(_on_combo_updated):
		player.combo_updated.connect(_on_combo_updated)
	if player.has_signal("combo_finished") and not player.combo_finished.is_connected(_on_combo_finished):
		player.combo_finished.connect(_on_combo_finished)
	if "combo_timeout" in player:
		combo_progress.max_value = player.combo_timeout

func _asegurar_posicion_base() -> void:
	if not base_pos_registrada:
		container_base_pos = position
		base_pos_registrada = true

func _on_combo_updated(count: int, time_left: float) -> void:
	if count > 0:
		_asegurar_posicion_base()
		en_finisher = false
		visible = true
		combo_progress.visible = true
		combo_progress.value = time_left
		
		if count != ultimo_combo:
			ultimo_combo = count
			combo_label.text = "[b][font_size=16]COMBO [/font_size][font_size=34]X%d![/font_size][/b]" % count
			_aplicar_degradado_rango(count)
			_animar_golpe_arcade(1.4)
			_sacudir_conjunto(4.5, 0.028)
	else:
		ultimo_combo = 0
		en_finisher = false
		if base_pos_registrada:
			position = container_base_pos
		visible = false

func _on_combo_finished(final_count: int) -> void:
	_asegurar_posicion_base()
	en_finisher = true
	ultimo_combo = final_count
	visible = true
	combo_progress.visible = false
	
	combo_label.text = "[b][font_size=13]COMBO X%d[/font_size]\n[font_size=30]FINISH![/font_size][/b]" % final_count
	
	if grad_material:
		grad_material.set_shader_parameter("top_color", Color(1.0, 0.96, 0.30))
		grad_material.set_shader_parameter("bottom_color", Color(0.96, 0.12, 0.18))
	else:
		combo_label.add_theme_color_override("default_color", Color(1.0, 0.92, 0.25))
	
	_animar_golpe_arcade(1.75)
	_sacudir_conjunto(8.0, 0.035)

func _aplicar_degradado_rango(cantidad: int) -> void:
	var top_col: Color
	var bot_col: Color
	
	if cantidad < 5:
		top_col = Color(1.0, 1.0, 1.0)
		bot_col = Color(0.35, 0.85, 1.0)
	elif cantidad < 10:
		top_col = Color(1.0, 0.95, 0.2)
		bot_col = Color(1.0, 0.45, 0.05)
	elif cantidad < 20:
		top_col = Color(1.0, 0.65, 0.1)
		bot_col = Color(0.95, 0.08, 0.22)
	else:
		top_col = Color(1.0, 0.35, 0.95)
		bot_col = Color(0.55, 0.12, 0.95)
	
	if grad_material:
		grad_material.set_shader_parameter("top_color", top_col)
		grad_material.set_shader_parameter("bottom_color", bot_col)
	else:
		combo_label.add_theme_color_override("default_color", top_col)
	
	if bar_gradient:
		bar_gradient.colors = PackedColorArray([
			top_col,
			top_col.lerp(bot_col, 0.33),
			top_col.lerp(bot_col, 0.66),
			bot_col
		])

func _animar_golpe_arcade(escala_pico: float = 1.4) -> void:
	combo_label.pivot_offset = Vector2(combo_label.size.x * 0.35, combo_label.size.y * 0.5)
	if punch_tween and punch_tween.is_valid():
		punch_tween.kill()
	
	combo_label.scale = Vector2(escala_pico, escala_pico)
	combo_label.rotation_degrees = randf_range(-6.0, 6.0)
	
	punch_tween = create_tween().set_parallel(true)
	punch_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	punch_tween.tween_property(combo_label, "scale", Vector2.ONE, 0.28)
	punch_tween.tween_property(combo_label, "rotation_degrees", 0.0, 0.28)

func _sacudir_conjunto(intensidad: float, paso_tiempo: float) -> void:
	if shake_tween and shake_tween.is_valid():
		shake_tween.kill()
	
	shake_tween = create_tween()
	var desplazamientos: Array[Vector2] = [
		Vector2(intensidad, -intensidad * 0.6),
		Vector2(-intensidad * 0.85, intensidad * 0.5),
		Vector2(intensidad * 0.65, intensidad * 0.4),
		Vector2(-intensidad * 0.45, -intensidad * 0.35),
		Vector2(intensidad * 0.25, intensidad * 0.2),
		Vector2.ZERO
	]
	for offset in desplazamientos:
		shake_tween.tween_property(self, "position", container_base_pos + offset, paso_tiempo)
