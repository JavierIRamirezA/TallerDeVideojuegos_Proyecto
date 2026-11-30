class_name HUD
extends CanvasLayer

@export var player: Player

@onready var health_bar: ProgressBar = find_child("HealthBar", true, false) as ProgressBar
@onready var combo_ui: Control = find_child("Control", true, false) as Control

# Cápsula estilo Mega Man X (escala 2x sobre grilla 16x76 -> 32x152 px)
const POS_FRAME := Vector2(14, 14)
const PIXEL_SCALE := 2
const FRAME_W := 16
const FRAME_H := 76

var frame_rect: TextureRect
var frame_image: Image
var frame_texture: ImageTexture
var ultimo_tramo_hp: int = -1
var ultimo_fill_pixels: int = -1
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
	
	_construir_capsula_vida()
	
	if combo_ui and combo_ui.position.y < 176.0:
		combo_ui.position.y = 176.0
	
	if health_bar:
		ultima_vida = health_bar.value
		_actualizar_relleno_en_textura(true)

func _process(_delta: float) -> void:
	if not health_bar or health_bar.max_value <= 0.0:
		return
	
	if health_bar.visible:
		health_bar.visible = false
	
	if ultima_vida >= 0.0 and health_bar.value < ultima_vida:
		_sacudir_barra()
	ultima_vida = health_bar.value
	
	_actualizar_relleno_en_textura(false)

func _construir_capsula_vida() -> void:
	if health_bar:
		health_bar.visible = false
	
	frame_image = Image.create(FRAME_W, FRAME_H, false, Image.FORMAT_RGBA8)
	_dibujar_marco_capsula()
	_redibujar_corazon(Color(0.95, 0.16, 0.28), Color(1.0, 0.72, 0.78), Color(0.55, 0.04, 0.12))
	
	frame_texture = ImageTexture.create_from_image(frame_image)
	
	frame_rect = TextureRect.new()
	frame_rect.name = "MegaManCapsuleFrame"
	frame_rect.texture = frame_texture
	frame_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame_rect.position = POS_FRAME
	frame_rect.size = Vector2(FRAME_W * PIXEL_SCALE, FRAME_H * PIXEL_SCALE)
	frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame_rect)

func _actualizar_relleno_en_textura(forzar: bool) -> void:
	if not frame_image or not health_bar or health_bar.max_value <= 0.0:
		return
	
	var ratio := clampf(health_bar.value / health_bar.max_value, 0.0, 1.0)
	var tramo := 2 if ratio > 0.55 else (1 if ratio > 0.28 else 0)
	
	# Canal de energía extendido (y = 5..59 -> 55 píxeles de alto)
	const HUECO_TOP := 5
	const HUECO_BOT := 59
	const HUECO_H := 55
	var fill_pixels := int(round(ratio * float(HUECO_H)))
	
	if not forzar and tramo == ultimo_tramo_hp and fill_pixels == ultimo_fill_pixels:
		return
	
	ultimo_tramo_hp = tramo
	ultimo_fill_pixels = fill_pixels
	
	var light_col: Color
	var dark_col: Color
	if tramo == 2:
		light_col = Color(1.0, 0.95, 0.35)
		dark_col = Color(0.92, 0.45, 0.05)
		_redibujar_corazon(Color(0.95, 0.16, 0.28), Color(1.0, 0.72, 0.78), Color(0.55, 0.04, 0.12))
	elif tramo == 1:
		light_col = Color(1.0, 0.65, 0.15)
		dark_col = Color(0.85, 0.20, 0.04)
		_redibujar_corazon(Color(0.95, 0.32, 0.12), Color(1.0, 0.80, 0.55), Color(0.55, 0.10, 0.02))
	else:
		light_col = Color(1.0, 0.38, 0.32)
		dark_col = Color(0.72, 0.04, 0.12)
		_redibujar_corazon(Color(1.0, 0.10, 0.18), Color(1.0, 0.88, 0.88), Color(0.48, 0.0, 0.06))
	
	var bandas: Array[Color] = [
		light_col,
		light_col.lerp(dark_col, 0.33),
		light_col.lerp(dark_col, 0.66),
		dark_col
	]
	var c_hole := Color(0.08, 0.08, 0.11, 0.88)
	var y_corte := HUECO_BOT - fill_pixels + 1
	
	for y in range(HUECO_TOP, HUECO_BOT + 1):
		var lleno := y >= y_corte
		for x in range(4, 12):
			if lleno:
				var band_idx := int((x - 4) / 2)
				frame_image.set_pixel(x, y, bandas[band_idx])
			else:
				frame_image.set_pixel(x, y, c_hole)
	
	if frame_texture:
		frame_texture.update(frame_image)

func _dibujar_marco_capsula() -> void:
	var c_trans := Color(0, 0, 0, 0)
	var c_black := Color(0.06, 0.06, 0.09, 1.0)
	var c_white := Color(0.93, 0.95, 0.98, 1.0)
	var c_light := Color(0.72, 0.76, 0.84, 1.0)
	var c_dark  := Color(0.36, 0.39, 0.47, 1.0)
	var c_hole  := Color(0.08, 0.08, 0.11, 0.88)
	
	frame_image.fill(c_trans)
	
	for y in range(FRAME_H):
		for x in range(FRAME_W):
			var dist_top := y
			var dist_bot := FRAME_H - 1 - y
			var dist_left := x
			var dist_right := FRAME_W - 1 - x
			var corner_dist := mini(dist_top, dist_bot) + mini(dist_left, dist_right)
			
			if corner_dist < 2:
				continue
			
			if corner_dist == 2 or dist_top == 0 or dist_bot == 0 or dist_left == 0 or dist_right == 0:
				frame_image.set_pixel(x, y, c_black)
				continue
			
			if y == 1 or y == 2:
				frame_image.set_pixel(x, y, c_white if y == 2 else c_light)
				continue
			if y == FRAME_H - 2 or y == FRAME_H - 3:
				frame_image.set_pixel(x, y, c_dark if y == FRAME_H - 2 else c_light)
				continue
			
			if x == 1:
				frame_image.set_pixel(x, y, c_light)
			elif x == FRAME_W - 2:
				frame_image.set_pixel(x, y, c_dark)
			else:
				frame_image.set_pixel(x, y, c_white)
	
	# Bisel interior alrededor del canal de energía (x: 3..12, y: 4..60)
	for y in range(4, 61):
		for x in range(3, 13):
			if x == 3 or y == 4:
				frame_image.set_pixel(x, y, c_dark)
			elif x == 12 or y == 60:
				frame_image.set_pixel(x, y, c_light)
			else:
				frame_image.set_pixel(x, y, c_hole)
	
	# Caja inferior compacta para el corazón (x: 3..12, y: 63..71; interior libre: x=4..11, y=64..70 -> 8x7 px)
	for y in range(63, 72):
		for x in range(3, 13):
			if x == 3 or y == 63:
				frame_image.set_pixel(x, y, c_dark)
			elif x == 12 or y == 71:
				frame_image.set_pixel(x, y, c_light)
			else:
				frame_image.set_pixel(x, y, c_white)

func _redibujar_corazon(col_fill: Color, col_shine: Color, col_shade: Color) -> void:
	if not frame_image:
		return
	
	# Limpiar interior compacto (x: 4..11, y: 64..70)
	var c_bg := Color(0.93, 0.95, 0.98, 1.0)
	for y in range(64, 71):
		for x in range(4, 12):
			frame_image.set_pixel(x, y, c_bg)
	
	# Corazón de 6x5 px en x=5..10, y=65..69 (1 px de margen exacto arriba, abajo, izquierda y derecha)
	var patron: Array[String] = [
		"010010",
		"131121",
		"122241",
		"012410",
		"001100"
	]
	
	var c_out := Color(0.06, 0.06, 0.09, 1.0)
	
	for py in range(patron.size()):
		var fila := patron[py]
		for px in range(fila.length()):
			var ch := fila[px]
			if ch == "0":
				continue
			var col := c_out
			if ch == "2":
				col = col_fill
			elif ch == "3":
				col = col_shine
			elif ch == "4":
				col = col_shade
			frame_image.set_pixel(5 + px, 65 + py, col)
	
	if frame_texture:
		frame_texture.update(frame_image)

func _sacudir_barra() -> void:
	if shake_tween and shake_tween.is_valid():
		shake_tween.kill()
	
	shake_tween = create_tween()
	shake_tween.tween_property(frame_rect, "position", POS_FRAME + Vector2(3.0, 0.0), 0.04)
	shake_tween.tween_property(frame_rect, "position", POS_FRAME + Vector2(-2.0, 0.0), 0.04)
	shake_tween.tween_property(frame_rect, "position", POS_FRAME, 0.05)
