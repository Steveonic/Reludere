extends Node2D

@export var symbol_delay : float = 0.05;

@export var text : RichTextLabel;
@export var timer_say : Timer;
@export var timer_disappear : Timer;

@onready var symbol_queue : String;
@onready var voice_blip : = $VoiceBlip/RandomPitchPlayer;


func clear():
	text.clear();
	symbol_queue = "";


func say(message : String):
	clear();
	append(message)


func append(message : String):
	show();	
	symbol_queue += message;
	timer_say.start(symbol_delay);
	timer_disappear.stop();
	modulate.a = 1;


func _on_timer_timeout() -> void:
	if (!symbol_queue.is_empty()):
		text.add_text(symbol_queue[0]);
		if (symbol_queue[0] not in [' ', '.', ',', '?', '!']): voice_blip.play();
		symbol_queue = symbol_queue.erase(0);
	else:
		timer_say.stop();
		timer_disappear.start();


func _on_timer_disappear_timeout() -> void:
	var tween = create_tween();
	tween.tween_property(self, "modulate:a", 0.0, 0.5);
	
	await tween.finished;
	
	hide();
