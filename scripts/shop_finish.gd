extends Node2D


func _ready() -> void:
	$Curtains.open();


func _process(delta: float) -> void:
	pass


func _on_timer_start_speak_timeout() -> void:
	$Textbox.say("Great job. Here is your final prize. Thank you for playing my little game. Hope to see you again soon!");
