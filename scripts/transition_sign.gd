@tool
extends Control

@export var sprite : Sprite2D;

## Used path: "res://scenes/" + transition_scene + ".tscn"
@export var transition_scene: String;

@export var label_text: String:
	set(value):
		label_text = value;
		_update_label();

@export var label: Label:
	set(value):
		label = value
		_update_label();


func _ready() -> void:
	_update_label();


func _update_label() -> void:
	if label:
		label.text = label_text;


func _on_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if Engine.is_editor_hint():
		return;
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Transition.change_scene("res://scenes/" + transition_scene + ".tscn");


func _on_area_mouse_entered() -> void:
	sprite.modulate = Color(1.2, 1.2, 1.2, 1.0);


func _on_area_mouse_exited() -> void:
	sprite.modulate = Color(1.0, 1.0, 1.0, 1.0);
