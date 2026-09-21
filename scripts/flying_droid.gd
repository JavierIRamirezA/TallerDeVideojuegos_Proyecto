extends Node2D

var bullet_scene = preload("res://scenes/bullet.tscn")
var player_in_screen = false

@onready var shoot_point = $ShootPoint
@onready var timer = $Timer

func _on_timer_timeout():
	shoot()

func shoot():
	var bullet = bullet_scene.instantiate()
	get_parent().add_child(bullet)

	bullet.global_position = shoot_point.global_position

	# dirección simple (izquierda)
	bullet.direction = Vector2.LEFT


func _on_visible_on_screen_notifier_2d_screen_entered() -> void:
	player_in_screen = true
	timer.start()


func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	player_in_screen = false
	timer.stop()
