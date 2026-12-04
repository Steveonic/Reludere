extends AnimatedSprite2D


func _ready() -> void:
	#open();
	pass;


func open():
	play("open");


func close():
	play("close");
