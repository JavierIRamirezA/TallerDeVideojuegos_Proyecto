extends Area2D

@export var damage: int = 25 # Daño base, modificable desde el Inspector

func _ready():
	# Conecta automáticamente la señal al iniciar
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D):
	# Verifica si el cuerpo que tocó la espada tiene la función de recibir daño
	if body.has_method("take_damage"):
		body.take_damage(damage)
