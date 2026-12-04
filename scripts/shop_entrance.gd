extends Node2D

@onready var curtains = $Curtains;
@onready var timer_speech = $timer_speech;
@onready var textbox = $Textbox;
@onready var panel_container = $PanelContainer;


func _process(delta: float): 
	if (Input.is_action_just_pressed("start_game")):
		var tween = create_tween();
		tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT);
		tween.tween_property(panel_container, "position:y", panel_container.position.y + 100.0, 0.5);
		curtains.play("open");
		timer_speech.start();


func _on_timer_speech_timeout():
	textbox.say("Take the bat. Show me your guts.");
