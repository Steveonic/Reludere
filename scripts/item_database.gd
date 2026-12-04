extends Node

var items: Array[ItemData] = [];
var items_by_id: Dictionary = {};

var balls: Array[ItemData] = [];
var balls_by_id: Dictionary = {};

var objects: Array[ItemData] = [];
var objects_by_id: Dictionary = {};

func _ready() -> void:
	items = _load_from_json("res://data/items.json", items_by_id);
	balls = _load_from_json("res://data/balls.json", balls_by_id);
	objects = _load_from_json("res://data/objects.json", objects_by_id);


func _load_from_json(path: String, id_dict: Dictionary) -> Array[ItemData]:
	var result: Array[ItemData] = [];
	var file = FileAccess.open(path, FileAccess.READ);
	if (not file):
		push_error("Could not open file: " + path);
		return result;
		
	var parsed = JSON.parse_string(file.get_as_text());
	if (typeof(parsed) != TYPE_ARRAY):
		push_error("Invalid JSON format in: " + path);
		return result;
		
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
			
		result.append(item);
		id_dict[entry.get("id", item.name)] = item;
		
	return result;
