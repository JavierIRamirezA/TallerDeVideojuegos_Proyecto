class_name AttackHitbox
extends Area2D

@export var current_attack: AttackData

@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")

var swing_id: int = 0
var hit_registered: bool = false
var _golpes_en_swing: Array[Node] = []
var _whiff_pending: bool = false
var _whiff_ruta: String = ""
var _whiff_pitch: float = 1.0
var _whiff_vol_db: float = -3.5
var _whiff_token: int = 0
var _was_shape_active: bool = false

func _ready() -> void:
	add_to_group("player_hitbox")
	if not is_connected("area_entered", _on_area_entered):
		connect("area_entered", _on_area_entered)
	monitoring = false

func preparar_whiff(ruta: String, pitch: float = 1.0, vol_db: float = -3.5) -> void:
	_whiff_token += 1
	hit_registered = false
	_golpes_en_swing.clear()
	_whiff_pending = true
	_whiff_ruta = ruta
	_whiff_pitch = pitch
	_whiff_vol_db = vol_db
	_was_shape_active = collision_shape != null and not collision_shape.disabled

func limpiar_whiff() -> void:
	_whiff_token += 1
	_whiff_pending = false

func _physics_process(_delta: float) -> void:
	var shape_active: bool = collision_shape != null and not collision_shape.disabled
	if shape_active and not _was_shape_active and _whiff_pending:
		_whiff_pending = false
		_disparar_whiff_si_falla(_whiff_token, _whiff_ruta, _whiff_pitch, _whiff_vol_db)
	_was_shape_active = shape_active

func _disparar_whiff_si_falla(token: int, ruta: String, pitch: float, vol_db: float) -> void:
	await get_tree().physics_frame
	if not is_inside_tree() or token != _whiff_token or hit_registered:
		return
	for area in get_overlapping_areas():
		if area.is_in_group("enemy_hurtbox") or area.name.to_lower().contains("hurtbox"):
			if area.has_method("esta_objetivo_activo") and not area.esta_objetivo_activo():
				continue
			return
	if owner and owner.has_method("play_swing_sfx"):
		owner.play_swing_sfx(ruta, pitch, vol_db)

func enable_hitbox(attack: AttackData = null) -> void:
	swing_id += 1
	if attack != null:
		current_attack = attack
	hit_registered = false
	_golpes_en_swing.clear()
	if collision_shape:
		collision_shape.disabled = true
	_was_shape_active = false
	monitoring = true

func disable_hitbox() -> void:
	monitoring = false
	if collision_shape:
		collision_shape.disabled = true
	_was_shape_active = false
	_golpes_en_swing.clear()
	current_attack = null
	limpiar_whiff()

func registrar_impacto(hurtbox: Area2D) -> void:
	if not (hurtbox in _golpes_en_swing):
		_golpes_en_swing.append(hurtbox)
	hit_registered = true
	_whiff_pending = false
	if owner and owner.has_method("cancel_swing_sfx"):
		owner.cancel_swing_sfx()

func _on_area_entered(area: Area2D) -> void:
	if not monitoring:
		return

	if area.is_in_group("enemy_hurtbox") or area.name.to_lower().contains("hurtbox"):
		if area in _golpes_en_swing:
			return
		if area.has_method("esta_objetivo_activo") and not area.esta_objetivo_activo():
			return
		if area.has_method("receive_attack") and current_attack:
			registrar_impacto(area)
			area.receive_attack(current_attack, self)
