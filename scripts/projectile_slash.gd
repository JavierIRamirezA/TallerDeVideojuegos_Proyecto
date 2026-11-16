extends Area2D

@export var speed: float = 420.0
@export var damage: int = 18
@export var lifetime: float = 1.6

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
		var outer_pts := PackedVector2Array([
			Vector2(-6, -24), Vector2(10, -14), Vector2(16, 0),
			Vector2(10, 14), Vector2(-6, 24), Vector2(4, 10),
			Vector2(7, 0), Vector2(4, -10)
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
