@tool
class_name CharacterHaloLight
extends PointLight2D

## Halo radial cerrado para mantener legible la silueta del personaje en zonas oscuras.

@export_group("Apariencia del Halo")
@export var color_halo: Color = Color(0.88, 0.93, 1.0, 1.0):
	set(value):
		color_halo = value
		_aplicar_apariencia()

@export_range(0.0, 1.5, 0.05) var intensidad_max: float = 0.45:
	set(value):
		intensidad_max = value
		_aplicar_apariencia()

@export_range(24.0, 200.0, 4.0, "suffix:px") var radio_px: float = 68.0:
	set(value):
		radio_px = value
		_aplicar_apariencia()

@export_range(2, 16, 1) var escalones_luz: int = 8:
	set(value):
		escalones_luz = value
		_reconstruir_textura_radial()

@export_range(8, 96, 2) var resolucion_px: int = 40:
	set(value):
		resolucion_px = value
		_reconstruir_textura_radial()
		_aplicar_apariencia()

@export_group("Comportamiento en Oscuridad")
@export var solo_en_oscuridad: bool = true:
	set(value):
		solo_en_oscuridad = value
		_aplicar_apariencia()

@export_range(0.0, 1.0, 0.05) var intensidad_minima_dia: float = 0.0:
	set(value):
		intensidad_minima_dia = value
		_aplicar_apariencia()

var _nivel_oscuridad: float = 0.0

func _enter_tree() -> void:
	blend_mode = Light2D.BLEND_MODE_ADD
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_reconstruir_textura_radial()

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("halos_personaje")
		_nivel_oscuridad = 0.0
	_aplicar_apariencia()

func actualizar_oscuridad(factor: float) -> void:
	_nivel_oscuridad = clampf(factor, 0.0, 1.0)
	_aplicar_apariencia()

func _aplicar_apariencia() -> void:
	color = color_halo
	texture_scale = (radio_px * 2.0) / float(maxi(resolucion_px, 1))
	if Engine.is_editor_hint() or not solo_en_oscuridad:
		energy = intensidad_max
	else:
		var factor_actual := lerpf(intensidad_minima_dia, 1.0, _nivel_oscuridad)
		energy = intensidad_max * factor_actual

func _reconstruir_textura_radial() -> void:
	var res: int = maxi(resolucion_px, 8)
	var img := Image.create(res, res, false, Image.FORMAT_RGBA8)
	var centro: float = (float(res) - 1.0) * 0.5
	var radio_max: float = float(res) * 0.5
	for y in range(res):
		for x in range(res):
			var d: float = Vector2(float(x) - centro, float(y) - centro).length() / radio_max
			if d >= 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				var banda: float = ceilf((1.0 - d) * float(escalones_luz)) / float(escalones_luz)
				img.set_pixel(x, y, Color(banda, banda, banda, banda))
	if texture is ImageTexture and (texture as ImageTexture).get_width() == res and (texture as ImageTexture).get_height() == res:
		(texture as ImageTexture).update(img)
	else:
		texture = ImageTexture.create_from_image(img)
