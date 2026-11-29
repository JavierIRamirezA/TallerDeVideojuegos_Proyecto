class_name HUD
extends CanvasLayer

@export var player: Player

@onready var health_bar: ProgressBar = find_child("HealthBar", true, false) as ProgressBar
@onready var combo_ui: Control = find_child("Control", true, false) as Control

const POS_BAR := Vector2(18, 16)
const SIZE_BAR := Vector2(22, 124)
const BORDER_PX := 2

var hp_gradient: Gradient
var hp_label: Label
var ultimo_tramo_hp: int = -1
var ultima_vida: float = -1.0
var shake_tween: Tween

func _ready() -> void:
	if not player:
		player = get_tree().get_first_node_in_group("player") as Player
	if not player and get_parent():
		player = get_parent().find_child("Player", true, false) as Player
	
	if not player:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group("player") as Player
		if not player and get_tree().current_scene:
			player = get_tree().current_scene.find_child("Player", true, false) as Player
	
	if player:
		if health_bar and health_bar.has_method("setup"):
			health_bar.setup(player)
		if combo_ui and combo_ui.has_method("setup"):
			combo_ui.setup(player)
	
	_construir_barra_vida_continua()
	
	if combo_ui and combo_ui.position.y < 168.0:
		combo_ui.position.y = 168.0
	
	if health_bar:
		ultima_vida = health_bar.value
		_actualizar_numero_hp()

func _process(_delta: float) -> void:
	if not health_bar or not hp_gradient or health_bar.max_value <= 0.0:
		return
	
	if health_bar.show_percentage:
		health_bar.show_percentage = false
	
	if ultima_vida >= 0.0 and health_bar.value < ultima_vida:
		_sacudir_barra()
	ultima_vida = health_bar.value
	
	_actualizar_numero_hp()
	
	var ratio := health_bar.value / health_bar.max_value
	var tramo := 2 if ratio > 0.55 else (1 if ratio > 0.28 else 0)
	
	if tramo != ultimo_tramo_hp:
		ultimo_tramo_hp = tramo
		var light_col: Color
		var dark_col: Color
		
		if tramo == 2:
			light_col = Color(1.0, 0.95, 0.35)
			dark_col = Color(0.92, 0.45, 0.05)
		elif tramo == 1:
			light_col = Color(1.0, 0.65, 0.15)
			dark_col = Color(0.85, 0.20, 0.04)
		else:
			light_col = Color(1.0, 0.38, 0.32)
			dark_col = Color(0.72, 0.04, 0.12)
		
		hp_gradient.colors = PackedColorArray([
			light_col,
			light_col.lerp(dark_col, 0.33),
			light_col.lerp(dark_col, 0.66),
			dark_col
		])
		if hp_label:
			hp_label.add_theme_color_override("font_color", light_col)

func _actualizar_numero_hp() -> void:
	if not hp_label or not health_bar:
		return
	var hp_actual := maxi(0, int(ceil(health_bar.value)))
	var txt := "%d" % hp_actual
	if hp_label.text != txt:
		hp_label.text = txt

func _construir_barra_vida_continua() -> void:
	if not health_bar:
		return
	
	var pixel_font: Font = null
	var font_path := "res://Fuentes/PressStart2P - Regular.ttf"
	if ResourceLoader.exists(font_path):
		pixel_font = load(font_path) as Font
	
	health_bar.material = null
	health_bar.position = POS_BAR
	health_bar.size = SIZE_BAR
	health_bar.custom_minimum_size = SIZE_BAR
	health_bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	health_bar.show_percentage = false
	health_bar.clip_contents = false
	
	# Contorno negro puro + sombra desplazada arcade idéntica al texto COMBO
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.05, 0.05, 0.08, 0.55)
	bg_style.border_color = Color(0.0, 0.0, 0.0, 1.0)
	bg_style.set_border_width_all(BORDER_PX)
	bg_style.set_corner_radius_all(0)
	bg_style.shadow_color = Color(0.0, 0.0, 0.0, 0.75)
	bg_style.shadow_size = 1
	bg_style.shadow_offset = Vector2(2, 2)
	health_bar.add_theme_stylebox_override("background", bg_style)
	
	hp_gradient = Gradient.new()
	hp_gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	hp_gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	hp_gradient.colors = PackedColorArray([
		Color(1.0, 0.95, 0.35),
		Color(0.97, 0.78, 0.25),
		Color(0.95, 0.62, 0.15),
		Color(0.92, 0.45, 0.05)
	])
	
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = hp_gradient
	grad_tex.width = 18
	grad_tex.height = 4
	grad_tex.fill = GradientTexture2D.FILL_LINEAR
	grad_tex.fill_from = Vector2(0.0, 0.0)
	grad_tex.fill_to = Vector2(1.0, 0.0)
	
	var fill_style := StyleBoxTexture.new()
	fill_style.texture = grad_tex
	fill_style.expand_margin_left = -float(BORDER_PX)
	fill_style.expand_margin_top = -float(BORDER_PX)
	fill_style.expand_margin_right = -float(BORDER_PX)
	fill_style.expand_margin_bottom = -float(BORDER_PX)
	health_bar.add_theme_stylebox_override("fill", fill_style)
	
	var parent_node := health_bar.get_parent()
	if parent_node:
		hp_label = Label.new()
		hp_label.name = "HPVerticalLabel"
		hp_label.text = "100"
		hp_label.position = Vector2(POS_BAR.x - 14.0, POS_BAR.y + SIZE_BAR.y + 6.0)
		hp_label.size = Vector2(SIZE_BAR.x + 28.0, 14.0)
		hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if pixel_font:
			hp_label.add_theme_font_override("font", pixel_font)
		hp_label.add_theme_font_size_override("font_size", 9)
		hp_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.35, 1.0))
		hp_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
		hp_label.add_theme_constant_override("outline_size", 4)
		hp_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
		hp_label.add_theme_constant_override("shadow_offset_x", 2)
		hp_label.add_theme_constant_override("shadow_offset_y", 2)
		parent_node.add_child(hp_label)

func _sacudir_barra() -> void:
	if shake_tween and shake_tween.is_valid():
		shake_tween.kill()
	
	shake_tween = create_tween()
	shake_tween.tween_property(health_bar, "position", POS_BAR + Vector2(3.0, 0.0), 0.04)
	shake_tween.tween_property(health_bar, "position", POS_BAR + Vector2(-2.0, 0.0), 0.04)
	shake_tween.tween_property(health_bar, "position", POS_BAR, 0.05)
