class_name ShopItemCard
extends Node2D

signal hovered(item: ItemData)
signal unhovered(item: ItemData)

@export var item_data: ItemData:
	set(value):
		item_data = value
		if (is_node_ready()):
			_update_card()

@export var canvas_group: CanvasGroup;
@export var sprite: Sprite2D;

@onready var buy_audio := $Buy;

func _ready() -> void:
	if (item_data): _update_card();


func _update_card() -> void:
	if (not item_data):
		return;
		
	sprite.texture = item_data.sprite;
	if (canvas_group.material):
		canvas_group.material.set_shader_parameter("glow_color", item_data.get_glow_color());


func _on_mouse_entered() -> void:
	if (not item_data):
		return;
	hovered.emit(item_data);


func _on_mouse_exited() -> void:
	unhovered.emit(item_data);


func _on_area_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		buy_audio.play();
