extends Node

static var buffered_actions: Dictionary = {}
static var buffer_window: float = 0.15

func _process(delta: float) -> void:
	var keys = buffered_actions.keys()
	for action in keys:
		buffered_actions[action] -= delta
		if buffered_actions[action] <= 0:
			buffered_actions.erase(action)

static func buffer_action(action_name: String) -> void:
	buffered_actions[action_name] = buffer_window

static func has_action(action_name: String) -> bool:
	if buffered_actions.has(action_name) and buffered_actions[action_name] > 0:
		buffered_actions.erase(action_name)
		return true
	return false
