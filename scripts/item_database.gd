extends Node

var items: Array[ItemData] = []
var items_by_id: Dictionary = {}

func _ready() -> void:
	_load_items_from_json("res://data/items.json");


func _load_items_from_json(path: String) -> void:
	var file = FileAccess.open(path, FileAccess.READ);
	if (not file):
		push_error("Could not open items file: " + path);
		return;
		
	var parsed = JSON.parse_string(file.get_as_text());
	if (typeof(parsed) != TYPE_ARRAY):
		push_error("Invalid JSON format in: " + path);
		return;
		
	for entry in parsed:
		var item = ItemData.new();
		item.name = entry.get("name", "Unknown");
		item.silly = entry.get("silly", "");
		item.description = entry.get("description", "");
		
		var rarity_str: String = entry.get("rarity", "COMMON").to_upper();
		item.rarity = ItemData.Rarity.get(rarity_str, ItemData.Rarity.COMMON);
		
		var sprite_path: String = entry.get("sprite", "");
		if (ResourceLoader.exists(sprite_path)):
			item.sprite = load(sprite_path);
			
		items.append(item);
		items_by_id[entry.get("id", item.name)] = item;
