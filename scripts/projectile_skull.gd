extends Area2D

var speed: float = 500.0
var direction: Vector2 = Vector2.RIGHT
var damage: int = 15

func _ready():
	add_to_group("hitbox")
	add_to_group("proyectil_enemigo")
	monitoring = true
	monitorable = true
	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("default")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	if has_node("VisibleOnScreenNotifier2D"):
		var notifier := $VisibleOnScreenNotifier2D as VisibleOnScreenNotifier2D
		if not notifier.screen_exited.is_connected(_on_visible_on_screen_notifier_2d_screen_exited):
			notifier.screen_exited.connect(_on_visible_on_screen_notifier_2d_screen_exited)
	get_tree().create_timer(5.0).timeout.connect(queue_free)

func _physics_process(delta):
	position += direction * speed * delta

func _on_body_entered(body):
	if body.is_in_group("player"):
		if "last_attacker_position" in body:
			body.last_attacker_position = global_position
		if body.has_method("take_damage"):
			body.take_damage(damage)
		elif body.has_node("HealthManager"):
			var hm = body.get_node("HealthManager")
			if hm.has_method("take_damage"):
				hm.take_damage(damage)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area is Hurtbox or area.name == "PlayerHurtbox":
		call_deferred("queue_free")

func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()
