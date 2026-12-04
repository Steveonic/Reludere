extends AnimatedSprite2D

@onready var curtains_sound := $Curtains;


func _ready() -> void:
	#open();
	pass;


func open():
	play("open");
	curtains_sound.play();


func close():
	play("close");
	curtains_sound.play();
