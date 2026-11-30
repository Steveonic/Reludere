extends Node2D

@export_range(0, 99) var price : int = 70;
@export var price_label : Label;


func _ready() -> void:
	update_label();


func set_price(value : int):
	price = value;
	update_label();


func update_label():
	price_label.text = str(price);
	
