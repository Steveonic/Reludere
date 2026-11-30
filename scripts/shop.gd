extends Node2D

@export var shopkeep : Node2D;

@export var obstacles_price1: Node2D;
@export var obstacles_price2: Node2D;
@export var obstacles_price3: Node2D;

@export var ball_price1: Node2D;
@export var ball_price2: Node2D;
@export var ball_price3: Node2D;

@export var artefact_price1: Node2D;
@export var artefact_price2: Node2D;
@export var artefact_price3: Node2D;
@export var artefact_price4: Node2D;


func _ready() -> void:
	#set_obstacles_prices([1, 2, 3])
	#randomize_shopkeeper_emotion();
	pass


func set_obstacles_prices(prices: Array[int]) -> void:
	assert(prices.size() == 3, "Expected array size of 3, got %d" % prices.size())
	obstacles_price1.set_price(prices[0])
	obstacles_price2.set_price(prices[1])
	obstacles_price3.set_price(prices[2])


func set_ball_prices(prices: Array[int]) -> void:
	assert(prices.size() == 3, "Expected array size of 3, got %d" % prices.size())
	ball_price1.set_price(prices[0])
	ball_price2.set_price(prices[1])
	ball_price3.set_price(prices[2])


func set_artefact_prices(prices: Array[int]) -> void:
	assert(prices.size() == 4, "Expected array size of 4, got %d" % prices.size())
	artefact_price1.set_price(prices[0])
	artefact_price2.set_price(prices[1])
	artefact_price3.set_price(prices[2])
	artefact_price4.set_price(prices[3])


func get_shopkeep() -> Node2D:
	return shopkeep;


func randomize_shopkeeper_emotion() -> void:
	get_shopkeep().set_random_expression();
