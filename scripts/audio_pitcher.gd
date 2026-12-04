class_name RandomPitchPlayer
extends Node

@export var audio_player : AudioStreamPlayer2D;
@export var min_pitch : float = 0.9;
@export var max_pitch : float = 1.1;

func _ready():
	if (not audio_player): audio_player = get_parent() as AudioStreamPlayer2D;

func play() -> void:
	if (not audio_player): return;
	audio_player.pitch_scale = randf_range(min_pitch, max_pitch);
	audio_player.play();
