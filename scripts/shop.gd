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

@export var shop_cards: Array[Node2D] = []
@export var ball_cards: Array[Node2D] = [];
@export var object_cards: Array[Node2D] = [];
@export var tooltip : Tooltip;
@export var textbox : Node2D;

var hovered_card: ItemData = null;

func _ready() -> void:
	#set_obstacles_prices([1, 2, 3])
	#randomize_shopkeeper_emotion();
	restock_shop();
	restock_balls();
	restock_objects();
	$Curtains.play("open");
	for card in shop_cards + ball_cards + object_cards:
		card.hovered.connect(_on_card_hovered);
		card.unhovered.connect(_on_card_unhovered);


func _process(delta: float) -> void:
	if (tooltip.visible):
		tooltip.position = get_local_mouse_position();
		var mouse_pos : Vector2 = get_local_mouse_position();
		var screen_size : Vector2 = get_viewport_rect().size;
		var tooltip_size: Vector2 = tooltip.panel.size * tooltip.scale;
		var offset := Vector2(12, 12);
		var target_pos : Vector2 = mouse_pos + offset;
	
		if (target_pos.x + tooltip_size.x > screen_size.x):
			target_pos.x = mouse_pos.x - tooltip_size.x - offset.x;
		if (target_pos.y + tooltip_size.y > screen_size.y):
			target_pos.y = mouse_pos.y - tooltip_size.y - offset.y;
		tooltip.position = target_pos;


func set_obstacles_prices(prices: Array[int]) -> void:
	assert(prices.size() == 3, "Expected array size of 3, got %d" % prices.size());
	obstacles_price1.set_price(prices[0]);
	obstacles_price2.set_price(prices[1]);
	obstacles_price3.set_price(prices[2]);


func set_ball_prices(prices: Array[int]) -> void:
	assert(prices.size() == 3, "Expected array size of 3, got %d" % prices.size());
	ball_price1.set_price(prices[0]);
	ball_price2.set_price(prices[1]);
	ball_price3.set_price(prices[2]);


func set_artefact_prices(prices: Array[int]) -> void:
	assert(prices.size() == 4, "Expected array size of 4, got %d" % prices.size());
	artefact_price1.set_price(prices[0]);
	artefact_price2.set_price(prices[1]);
	artefact_price3.set_price(prices[2]);
	artefact_price4.set_price(prices[3]);


func get_shopkeep() -> Node2D:
	return shopkeep;


func randomize_shopkeeper_emotion():
	get_shopkeep().set_random_expression();


func say_something():
	match randi_range(1, 9):
		1: textbox.say("Thank you for your purchase!");
		2: textbox.say("No refunds.");
		3: textbox.say("Thank you for support!");
		4: textbox.say("Leave a tip?");
		5: textbox.say("Good choice.");
		6: textbox.say("Untill we meet again.");
		7: textbox.say("Good luck on the field.");
		8: textbox.say("Score good!");
		9: textbox.say("Show 'em all!");


func emote_on_buy():
	randomize_shopkeeper_emotion();
	say_something();


func restock_shop():
	var available_items : Array[ItemData] = ItemDatabase.items.duplicate();
	available_items.shuffle();
	var prices : Array[int];
	
	for card in shop_cards:
		if (available_items.is_empty()):
			card.visible = false;
			continue;
			
		card.visible = true;
		var chosen_item: ItemData = available_items.pop_back();
		card.item_data = chosen_item;
		prices.push_back(card.item_data.get_price());
	set_artefact_prices(prices);


func restock_balls() -> void:
	var available_balls: Array[ItemData] = ItemDatabase.balls.duplicate();
	available_balls.shuffle();
	var prices: Array[int] = [];
	
	for card in ball_cards:
		if (available_balls.is_empty()):
			card.visible = false;
			continue;
			
		card.visible = true;
		var chosen_ball: ItemData = available_balls.pop_back();
		card.item_data = chosen_ball;
		prices.push_back(chosen_ball.get_price());
		
	set_ball_prices(prices);


func restock_objects() -> void:
	var available_objects: Array[ItemData] = ItemDatabase.objects;
	var prices: Array[int] = [];
	
	for i in range(object_cards.size()):
		var card := object_cards[i];
		if (i >= available_objects.size()):
			card.visible = false;
			continue;
			
		card.visible = true;
		var chosen_object: ItemData = available_objects[i];
		card.item_data = chosen_object;
		prices.push_back(chosen_object.get_price());
		
	set_obstacles_prices(prices);


func _on_card_hovered(item : ItemData) -> void:
	hovered_card = item;
	tooltip.set_item(item);


func _on_card_unhovered(item : ItemData) -> void:
	if (hovered_card == item):
		hovered_card = null; 	
		tooltip.visible = false;


#func _on_timer_timeout() -> void:
	#emote_on_buy();
	#$Textbox.say("Take the bat. Show me your guts.");
