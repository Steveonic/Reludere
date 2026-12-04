extends CanvasLayer

@onready var color_rect: ColorRect = $ColorRect

func change_scene(target_path: String):
	var tween := create_tween();
	tween.tween_property(color_rect, "color:a", 1.0, 0.3);
	await tween.finished;
	
	get_tree().change_scene_to_file(target_path);
	
	await get_tree().process_frame;
	
	var tween_in := create_tween();
	tween_in.tween_property(color_rect, "color:a", 0.0, 0.3);


func reload_scene():
	var tween := create_tween();
	tween.tween_property(color_rect, "color:a", 1.0, 0.3);
	await tween.finished;
	
	get_tree().reload_current_scene();
	
	await get_tree().process_frame;
	
	var tween_in := create_tween();
	tween_in.tween_property(color_rect, "color:a", 0.0, 0.3);
