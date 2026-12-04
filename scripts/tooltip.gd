class_name Tooltip
extends Node2D

@export var panel : PanelContainer;
@export var name_label : RichTextLabel;
@export var silly_label : RichTextLabel;
@export var desc_label : RichTextLabel;

func _ready() -> void:
	visible = false;


func set_item(item : ItemData):
	if (not item):
		visible = false;
		return;
	
	name_label.text = item.name;
	silly_label.text = item.silly;
	desc_label.text = item.description;
	
	name_label.modulate = item.get_glow_color();
	
	panel.reset_size();
	visible = true;
