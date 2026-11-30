extends Node3D

var _graphics: GraphicsMenu


func _ready() -> void:
	_graphics = GraphicsMenu.new()
	_graphics.grass = _find_grass(self)
	add_child(_graphics)


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("restart") and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1:
				_graphics.toggle()
			KEY_F2:
				_graphics.toggle_fps()
			KEY_F3:
				_graphics.cycle_quality()


func _find_grass(node: Node) -> GrassField3D:
	for child in node.get_children():
		if child is GrassField3D:
			return child
		var found := _find_grass(child)
		if found != null:
			return found
	return null
