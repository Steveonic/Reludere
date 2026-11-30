@tool
extends Node2D

enum EyeState {
	NORMAL,
	CONFUSED,
	CONTEMPT,
	MOCKING,
	SURPRISED
}

enum MouthState {
	NORMAL,
	SAD,
	SMALL,
	SMILEY,
	NEUTRAL
}

enum HandState {
	NONE,
	PALM,
	POINT,
	PRAY
}

@export var current_eyes: EyeState = EyeState.NORMAL:
	set(value):
		current_eyes = value;
		_update_eyes();

@export var current_mouth: MouthState = MouthState.NORMAL:
	set(value):
		current_mouth = value;
		_update_mouth();

@export var current_hands: HandState = HandState.NONE:
	set(value):
		current_hands = value;
		_update_hands();


func _ready():
	_update_eyes();
	_update_mouth();
	_update_hands();


func set_expression(eyes: EyeState, mouth: MouthState, hands: HandState = current_hands):
	set_eyes(eyes);
	set_mouth(mouth);
	set_hands(hands);

func set_eyes(eyes: EyeState):
	current_eyes = eyes;

func set_mouth(mouth: MouthState):
	current_mouth = mouth;

func set_hands(hands: HandState):
	current_hands = hands


func set_random_eyes():
	var values = EyeState.values();
	current_eyes = values.pick_random();

func set_random_mouth():
	var values = MouthState.values();
	current_mouth = values.pick_random();

func set_random_hands():
	var values = HandState.values()
	current_hands = values.pick_random()


func set_random_expression():
	set_random_eyes();
	set_random_mouth();
	set_random_hands();

func reset_expression():
	set_expression(EyeState.NORMAL, MouthState.NORMAL)


func _update_eyes():
	var container = get_node_or_null("face/eyes")
	if not container:
		return
		
	var target_name = {
		EyeState.NORMAL: "EyesNormal",
		EyeState.CONFUSED: "EyesConfused",
		EyeState.CONTEMPT: "EyesContempt",
		EyeState.MOCKING: "EyesMocking",
		EyeState.SURPRISED: "EyesSurprised"
	}[current_eyes]
	
	for child in container.get_children():
		child.visible = (child.name == target_name)

func _update_mouth():
	var container = get_node_or_null("face/mouths")
	if not container:
		return
		
	var target_name = {
		MouthState.NORMAL: "MouthNormal",
		MouthState.SAD: "MouthSad",
		MouthState.SMALL: "MouthSmall",
		MouthState.SMILEY: "MouthSmiley",
		MouthState.NEUTRAL: "MouthNeutral"
	}[current_mouth]
	
	for child in container.get_children():
		child.visible = (child.name == target_name)

func _update_hands():
	var arms_container = get_node_or_null("arms")
	var gloves_container = get_node_or_null("gloves")
	if not arms_container or not gloves_container:
		return
	
	var target_arm = ""
	var target_glove = ""
	
	match current_hands:
		HandState.NONE:
			target_arm = ""
			target_glove = ""
		HandState.PALM:
			target_arm = "ArmRight"
			target_glove = "GlovePalm"
		HandState.POINT:
			target_arm = "ArmRight"
			target_glove = "GlovePoint"
		HandState.PRAY:
			target_arm = "ArmPray"
			target_glove = "GlovePray"
			
	for child in arms_container.get_children():
		child.visible = (child.name == target_arm)
		
	for child in gloves_container.get_children():
		child.visible = (child.name == target_glove)
