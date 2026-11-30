extends Area2D

@export var warning_duration: float = 0.65
@export var active_duration: float = 0.30
@export var damage: int = 30
@export var cut_length: float = 115.0
@export var sprite_scale: Vector2 = Vector2(2.4, 2.4)

var phase: int = 0 # 0 = aviso, 1 = corte activo, 2 = desvaneciendo
var hit_targets: Array = []

@onready var col_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")
@onready var anim_sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

func _ready() -> void:
	add_to_group("boss_screen_cuts")
	add_to_group("proyectil_enemigo")
	
	collision_layer = 32
	collision_mask = 18
	
	# Ángulo diagonal o horizontal para que siempre cruce el cuerpo del jugador
	rotation = randf_range(-0.45, 0.45)
	
	if col_shape:
		col_shape.disabled = true
		col_shape.position = Vector2.ZERO
	
	if anim_sprite:
		anim_sprite.visible = false
		anim_sprite.centered = true
		anim_sprite.offset = Vector2.ZERO
		anim_sprite.position = Vector2.ZERO
		anim_sprite.scale = sprite_scale
		anim_sprite.stop()
	
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	_ejecutar_secuencia()

func _process(_delta: float) -> void:
	if phase == 0:
		queue_redraw()

func _ejecutar_secuencia() -> void:
	phase = 0
	await get_tree().create_timer(warning_duration).timeout
	if not is_instance_valid(self):
		return
	
	phase = 1
	queue_redraw()
	if anim_sprite:
		anim_sprite.visible = true
		anim_sprite.frame = 0
		anim_sprite.speed_scale = 2.2
		anim_sprite.play("default")
	
	if col_shape:
		col_shape.disabled = false
	_revisar_solapamientos_iniciales()
	
	await get_tree().create_timer(active_duration).timeout
	if not is_instance_valid(self):
		return
	
	phase = 2
	if col_shape:
		col_shape.disabled = true
	
	await get_tree().create_timer(0.18).timeout
	if is_instance_valid(self):
		queue_free()

func _draw() -> void:
	if phase != 0:
		return
	var half := cut_length * 0.5
	var p1 := Vector2(-half, 0)
	var p2 := Vector2(half, 0)
	var alpha := 0.5 + 0.45 * sin(Time.get_ticks_msec() * 0.03)
	draw_line(p1, p2, Color(1.0, 0.15, 0.4, alpha), 3.5)
	draw_circle(p1, 4.5, Color(1.0, 0.25, 0.5, alpha))
	draw_circle(p2, 4.5, Color(1.0, 0.25, 0.5, alpha))

func _revisar_solapamientos_iniciales() -> void:
	for body in get_overlapping_bodies():
		_on_body_entered(body)
	for area in get_overlapping_areas():
		_on_area_entered(area)

func _on_body_entered(body: Node2D) -> void:
	if phase == 1 and body.is_in_group("player"):
		_aplicar_dano(body)

func _on_area_entered(area: Area2D) -> void:
	if phase == 1:
		var target = area.get_parent()
		if target and target.is_in_group("player"):
			_aplicar_dano(target)

func _aplicar_dano(target: Node) -> void:
	if target in hit_targets:
		return
	hit_targets.append(target)
	if target.has_method("take_damage"):
		target.take_damage(damage)
