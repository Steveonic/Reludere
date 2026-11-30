extends Control

@export var sprite : Sprite2D;


func _on_area_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		get_tree().change_scene_to_file("res://scenes/balls_deck.tscn");


#func _on_area_mouse_entered() -> void:
	#sprite.modulate = Color(1.2, 1.2, 1.2, 1.0);
#
#
#func _on_area_mouse_exited() -> void:
	#sprite.modulate = Color(1.0, 1.0, 1.0, 1.0);
