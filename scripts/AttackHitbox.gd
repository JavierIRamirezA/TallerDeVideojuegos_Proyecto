class_name AttackHitbox
extends Area2D

@export var current_attack: AttackData
var _golpes_en_swing: Array[Node] = []

func _ready() -> void:
	add_to_group("player_hitbox")
	if not is_connected("area_entered", _on_area_entered):
		connect("area_entered", _on_area_entered)
	monitoring = false

func enable_hitbox() -> void:
	_golpes_en_swing.clear()
	monitoring = true

func disable_hitbox() -> void:
	monitoring = false
	_golpes_en_swing.clear()

func _on_area_entered(area: Area2D) -> void:
	if not monitoring:
		return
		
	if area.is_in_group("enemy_hurtbox") or area.name.to_lower().contains("hurtbox"):
		if area in _golpes_en_swing:
			return
		_golpes_en_swing.append(area)
		
		if area.has_method("receive_attack") and current_attack:
			var p := get_parent()
			var estaba_en_finisher: bool = bool(p.get("is_finisher_state")) if (p and "is_finisher_state" in p) else false
			var prev_count: int = 0 if estaba_en_finisher else (int(p.get("combo_count")) if (p and "combo_count" in p) else 0)
			var es_finisher := _es_golpe_finisher(p, prev_count)
			
			area.receive_attack(current_attack, self)
			
			if not p:
				return
			
			# Si venía de un FINISH! anterior, resetear estado antes de registrar el nuevo golpe
			if estaba_en_finisher:
				p.set("is_finisher_state", false)
				p.set("combo_count", 0)
			
			if es_finisher:
				if int(p.get("combo_count")) > prev_count:
					p.set("combo_count", prev_count)
				if p.has_method("trigger_finisher_combo"):
					p.trigger_finisher_combo()
			elif int(p.get("combo_count")) == prev_count and p.has_method("add_combo"):
				p.add_combo()

func _es_golpe_finisher(p: Node, prev_count: int) -> bool:
	# Solo se activa si hubo al menos 1 golpe previo y se presionó la tecla I (heavy_attack)
	if p and "ultimo_input_heavy" in p and bool(p.get("ultimo_input_heavy")) and prev_count >= 1:
		return true
	
	# O si el recurso AttackData tiene explícitamente marcada una propiedad de finisher
	if current_attack and prev_count >= 1:
		for prop in ["is_finisher", "finisher", "ends_combo", "is_last_hit", "combo_finisher"]:
			if prop in current_attack and bool(current_attack.get(prop)):
				return true
	
	return false
