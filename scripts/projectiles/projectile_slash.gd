extends Area2D

@export var speed: float = 375.0
@export var damage: int = 18
@export var lifetime: float = 1.6
@export var altura_proyectil: float = 104.0
@export var desplazamiento_vertical: float = -38.0

var direction: int = 1
var hit_targets: Array = []

func _ready() -> void:
	add_to_group("proyectil_enemigo")
	collision_layer = 32
	collision_mask = 17 # Detecta suelo/muros (1) y Hurtbox/Player (16)
	
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	scale.x = direction
	queue_redraw()
	
	await get_tree().create_timer(lifetime).timeout
	if is_instance_valid(self):
		queue_free()

func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta

func _draw() -> void:
	# Dibuja una media luna cortante morada si no hay un Sprite2D hijo
	if get_node_or_null("Sprite2D") == null and get_node_or_null("AnimatedSprite2D") == null:
		var h: float = altura_proyectil * 0.5
		var y_c: float = desplazamiento_vertical
		var outer_pts := PackedVector2Array([
			Vector2(-8, y_c - h), Vector2(12, y_c - h * 0.58), Vector2(20, y_c),
			Vector2(12, y_c + h * 0.58), Vector2(-8, y_c + h), Vector2(4, y_c + h * 0.42),
			Vector2(8, y_c), Vector2(4, y_c - h * 0.42)
		])
		draw_colored_polygon(outer_pts, Color(0.68, 0.2, 0.95, 0.9))
		draw_polyline(outer_pts + PackedVector2Array([outer_pts[0]]), Color(0.92, 0.7, 1.0, 1.0), 2.0)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_aplicar_dano(body)
	elif body is TileMapLayer or body is StaticBody2D:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	var target = area.get_parent()
	if target and target.is_in_group("player"):
		_aplicar_dano(target)

func _aplicar_dano(target: Node) -> void:
	if target in hit_targets:
		return
	hit_targets.append(target)
	if target.has_method("take_damage"):
		target.take_damage(damage)
	queue_free()
