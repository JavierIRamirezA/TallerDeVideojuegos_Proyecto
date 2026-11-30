class_name ArenaCleaner
extends Node

static func limpiar_enemigos_y_proyectiles(tree: SceneTree, boss_node: Node2D = null) -> void:
	if not tree or not tree.current_scene:
		return
	var escena := tree.current_scene
	
	if not boss_node:
		boss_node = tree.get_first_node_in_group("boss") as Node2D
	
	for proj in tree.get_nodes_in_group("proyectil_enemigo"):
		if is_instance_valid(proj):
			proj.queue_free()
	
	for child in escena.get_children():
		if is_instance_valid(child) and child.get_script() and child.get_script().resource_path.ends_with("projectile_skull.gd"):
			child.queue_free()
	
	var contenedor_enemigos = escena.get_node_or_null("Enemigos")
	if contenedor_enemigos:
		for enemigo in contenedor_enemigos.get_children():
			if is_instance_valid(enemigo) and enemigo != boss_node and not enemigo.is_in_group("boss"):
				enemigo.queue_free()
	
	for nodo in tree.get_nodes_in_group("enemigos"):
		if not is_instance_valid(nodo):
			continue
		var cuerpo = nodo.get_parent() if nodo is Area2D else nodo
		if is_instance_valid(cuerpo) and cuerpo != boss_node and not cuerpo.is_in_group("boss"):
			cuerpo.queue_free()
