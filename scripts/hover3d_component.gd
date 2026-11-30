class_name Hover3DComponent
extends Node

@export var sprite: Sprite2D
@export var area: Area2D

@export_group("Balatro 3D Hover")
@export var max_tilt: float = 20.0
@export var hover_scale: float = 1.12
@export var lerp_speed: float = 14.0
@export var idle_sway: bool = true

var is_hovered: bool = false
var target_rot: Vector2 = Vector2.ZERO
var time: float = 0.0
var base_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	if not sprite or not area:
		push_warning("Hover3DComponent: не назначены sprite или area!")
		return
		
	base_scale = sprite.scale
	area.mouse_entered.connect(_on_mouse_entered)
	area.mouse_exited.connect(_on_mouse_exited)
	time = randf() * 10.0

func _process(delta: float) -> void:
	if not sprite:
		return
		
	time += delta
	
	if is_hovered:
		var mouse_pos = sprite.get_local_mouse_position()
		var half_size = (sprite.texture.get_size() * sprite.scale) / 2.0
		var offset = Vector2(
			clamp(mouse_pos.x / half_size.x, -1.0, 1.0),
			clamp(mouse_pos.y / half_size.y, -1.0, 1.0)
		)
		target_rot.x = -offset.y * max_tilt
		target_rot.y = offset.x * max_tilt
	else:
		if idle_sway:
			target_rot.x = sin(time * 2.0) * 3.0
			target_rot.y = cos(time * 1.5) * 3.0
		else:
			target_rot = Vector2.ZERO
	
	var mat = sprite.material as ShaderMaterial
	if mat:
		var cur_x = mat.get_shader_parameter("x_rot")
		var cur_y = mat.get_shader_parameter("y_rot")
		mat.set_shader_parameter("x_rot", lerp(cur_x, target_rot.x, delta * lerp_speed))
		mat.set_shader_parameter("y_rot", lerp(cur_y, target_rot.y, delta * lerp_speed))
	
	var target_s = base_scale * (hover_scale if is_hovered else 1.0)
	sprite.scale = sprite.scale.lerp(target_s, delta * lerp_speed)

func _on_mouse_entered() -> void:
	is_hovered = true
	if get_parent() is CanvasItem:
		get_parent().z_index = 10
	if sprite and sprite.material is ShaderMaterial:
		sprite.material.set_shader_parameter("outline_enabled", true)

func _on_mouse_exited() -> void:
	is_hovered = false
	if get_parent() is CanvasItem:
		get_parent().z_index = 0
	if sprite and sprite.material is ShaderMaterial:
		sprite.material.set_shader_parameter("outline_enabled", false)
