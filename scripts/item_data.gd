class_name ItemData
extends Resource

enum Rarity { COMMON, RARE, LEGENDARY }

@export var name: String = "Item Name";
@export var rarity: Rarity = Rarity.COMMON;
@export var sprite: Texture2D;
@export_multiline var silly: String = "";
@export_multiline var description: String = "";

func get_price() -> int:
	match rarity:
		Rarity.COMMON: return 10;
		Rarity.RARE: return 20;
		Rarity.LEGENDARY: return 30;
	return 99;

func get_glow_color() -> Color:
	match rarity:
		Rarity.COMMON: return Color(0.8, 0.8, 0.8, 1.0);
		Rarity.RARE: return Color(0.4, 0.8, 0.0, 1.0);
		Rarity.LEGENDARY: return Color(1.0, 0.2, 0.2, 1.0);
	return Color.WHITE
