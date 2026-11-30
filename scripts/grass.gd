@tool
extends Node3D
class_name GrassField3D

const LEVELS := 4
const SPRITE_SIZE := 16
const SPRITE_COUNT := 12
const SPRITE_PATH := "res://assets/sprites/grass/grass%d.png"
const GROUND_SHADER := "res://shaders/grass_ground.gdshader"
const BLADES_SHADER := "res://shaders/grass_blades.gdshader"
const BAKE_SHADER := "res://shaders/grass_bake.gdshader"

const VIEW_MARGIN_PX := 24.0
const MAX_AREA_PX := 3000.0
const EDITOR_MAX_AREA_PX := 1600.0
const DEFAULT_ASPECT := 0.7071068
const TONE_PERIOD_PATCHES := 60
const TONE_TEXTURE_MAX_SIZE := 2048
const TONE_TEXEL_PX := 4.0
const CHILD_PREFIX := "_Grass"

const QUALITY_NAMES := ["Высокое", "Среднее", "Низкое", "Отключена"]
const QUALITY_PRESETS := [
	{ "grass": true,  "cell": 1.0,  "fill": 1.0, "wind": true },
	{ "grass": true,  "cell": 1.25, "fill": 0.8, "wind": true },
	{ "grass": true,  "cell": 2.0,  "fill": 0.6, "wind": false },
	{ "grass": false, "cell": 1.0,  "fill": 1.0, "wind": false },
]


@export_group("Масштаб")
@export_range(0.001, 10.0, 0.001, "or_greater") var pixel_size := 1.0
@export_range(0.25, 4.0, 0.05) var blade_scale := 1.0
@export_range(1.0, 8.0, 0.5) var dither_pixel := 1.0
@export var dither_in_editor := false

@export_group("Пятна")
@export var seed_value := 0
@export var patch_size := 80.0
@export_range(0.0, 1.0) var smooth_mix := 0.5
@export_range(0.0, 1.0) var edge_warp := 0.8
@export var cell_sharp := 2.5
@export var tone_gain := 1.8
@export var soft_zone := 40.0
@export_range(1.0, 3.5) var soft_max := 2.6

@export_group("Палитра")
@export var palette: Array[Color] = [
	Color8(42, 87, 31),
	Color8(58, 105, 41),
	Color8(76, 124, 53),
	Color8(95, 143, 66),
]:
	set = set_palette

@export_group("Дизеринг")
@export_range(0.0, 2.0) var dither_band := 1.0
@export_range(0.0, 1.0) var plant_dither := 1.0

@export_group("Трава")
@export_range(0.0, 1.0) var fill_chance := 0.7
@export var cell_size := 8.0

@export_group("Ветер")
@export var wind_strength := 5.0
@export var wind_speed := 100.0
@export var wind_scale := 120.0
@export var wind_fps := 10.0
@export var wind_direction := Vector2(1.0, 0.0)

@export_group("Производительность")
@export_enum("Высокое", "Среднее", "Низкое", "Отключена") var quality := 0:
	set = set_quality
@export var wind_enabled := true:
	set = set_wind_enabled


var _ground: MeshInstance3D
var _blades: MultiMeshInstance3D
var _mat_ground: ShaderMaterial
var _mat_blades: ShaderMaterial

var _seed_salt := 0
var _cell := 8.0
var _built_palette := PackedColorArray([Color(), Color(), Color(), Color()])

var _settings_dirty := true
var _layout_dirty := true
var _tone_dirty := true

var _tone_texture: ImageTexture
var _baked_key := []
var _is_baking := false
var _revealed := false

var _last_camera_transform := Transform3D()
var _last_camera_zoom := -1.0
var _last_viewport_size := Vector2.ZERO


func _ready() -> void:
	process_priority = 100
	_build()


func _process(_delta: float) -> void:
	if _ground == null or not is_instance_valid(_ground):
		_build()
		return

	var in_editor := Engine.is_editor_hint()
	if _settings_dirty or in_editor:
		_push_settings()
	if _tone_dirty and not _is_baking and not in_editor:
		_bake_tone_texture()

	var camera := _get_view_camera()
	if camera == null:
		return
	if _layout_dirty or _camera_changed(camera):
		_update_view(camera)


func set_quality(value: int) -> void:
	quality = clampi(value, 0, QUALITY_PRESETS.size() - 1)
	_settings_dirty = true


func set_wind_enabled(value: bool) -> void:
	wind_enabled = value
	_settings_dirty = true


func set_palette(colors: Array) -> void:
	if colors.size() != LEVELS:
		push_warning("GrassField3D: в палитре должно быть %d цвета" % LEVELS)
		return
	palette.assign(colors)
	_settings_dirty = true


func set_palette_color(level: int, color: Color) -> void:
	if level < 0 or level >= LEVELS:
		return
	palette[level] = color
	_settings_dirty = true


func refresh() -> void:
	_settings_dirty = true


func is_grass_on() -> bool:
	return QUALITY_PRESETS[quality]["grass"]


func is_tone_baked() -> bool:
	return _tone_texture != null and _baked_key == _tone_shape_key()


static func quality_name(level: int) -> String:
	return QUALITY_NAMES[clampi(level, 0, QUALITY_NAMES.size() - 1)]


func _px() -> float:
	return maxf(pixel_size, 0.0001)


func _build() -> void:
	_clear_built()
	_setup_environment()
	_setup_meshes()
	_build_atlas()

	if seed_value != 0:
		_seed_salt = seed_value & 0x7FFFFFFF
	elif Engine.is_editor_hint():
		_seed_salt = 12345
	else:
		_seed_salt = randi() & 0x7FFFFFFF

	_settings_dirty = true
	_layout_dirty = true
	_tone_dirty = true
	_baked_key = []
	_tone_texture = null
	_is_baking = false
	_revealed = Engine.is_editor_hint()
	_last_camera_zoom = -1.0
	_built_palette = PackedColorArray([Color(), Color(), Color(), Color()])
	_update_visibility()


func _clear_built() -> void:
	for child in get_children():
		if child.name.begins_with(CHILD_PREFIX):
			remove_child(child)
			child.queue_free()
	_ground = null
	_blades = null


func _setup_environment() -> void:
	var env := Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_env := WorldEnvironment.new()
	world_env.name = CHILD_PREFIX + "Environment"
	world_env.environment = env
	add_child(world_env)


func _setup_meshes() -> void:
	_mat_ground = ShaderMaterial.new()
	_mat_ground.shader = load(GROUND_SHADER)
	_mat_blades = ShaderMaterial.new()
	_mat_blades.shader = load(BLADES_SHADER)

	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE

	_ground = MeshInstance3D.new()
	_ground.name = CHILD_PREFIX + "Ground"
	_ground.mesh = plane
	_ground.material_override = _mat_ground
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground.top_level = true
	add_child(_ground)

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0.0, 0.5, 0.0)

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad

	_blades = MultiMeshInstance3D.new()
	_blades.name = CHILD_PREFIX + "Blades"
	_blades.multimesh = multimesh
	_blades.material_override = _mat_blades
	_blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blades.custom_aabb = AABB(Vector3(-100000, -10000, -100000), Vector3(200000, 20000, 200000))
	_blades.top_level = true
	add_child(_blades)


func _build_atlas() -> void:
	var atlas := Image.create_empty(SPRITE_SIZE * SPRITE_COUNT, SPRITE_SIZE, false, Image.FORMAT_RGBA8)
	for i in SPRITE_COUNT:
		var sprite: Image = load(SPRITE_PATH % (i + 1)).get_image()
		sprite.convert(Image.FORMAT_RGBA8)
		atlas.blit_rect(sprite, Rect2i(0, 0, SPRITE_SIZE, SPRITE_SIZE), Vector2i(i * SPRITE_SIZE, 0))
	_mat_blades.set_shader_parameter("tuft_atlas", ImageTexture.create_from_image(atlas))
	_mat_blades.set_shader_parameter("sprite_count", float(SPRITE_COUNT))


func _push_settings() -> void:
	_settings_dirty = false
	_layout_dirty = true

	var preset: Dictionary = QUALITY_PRESETS[quality]
	var cell_scale: float = preset["cell"]
	var fill_scale: float = preset["fill"]
	_cell = maxf(cell_size * cell_scale, 1.0)
	var wind := wind_strength if (wind_enabled and preset["wind"]) else 0.0

	if _tone_shape_key() != _baked_key:
		_tone_dirty = true
		_set_shared("tone_tex_ready", false)

	_update_palette()

	_set_shared("seed_salt", _seed_salt)
	_set_shared("patch_size", patch_size)
	_set_shared("smooth_mix", smooth_mix)
	_set_shared("edge_warp", edge_warp)
	_set_shared("cell_sharp", cell_sharp)
	_set_shared("tone_gain", tone_gain)
	_set_shared("dither_band", dither_band)
	_set_shared("pixel_size", _px())
	_set_shared("dither_pixel", dither_pixel)
	_set_shared("smooth_shading", Engine.is_editor_hint() and not dither_in_editor)

	var blades := _mat_blades
	blades.set_shader_parameter("plant_dither", plant_dither)
	blades.set_shader_parameter("blade_scale", blade_scale)
	blades.set_shader_parameter("fill_chance", fill_chance * fill_scale)
	blades.set_shader_parameter("cell_px", _cell)
	blades.set_shader_parameter("wind_strength", wind)
	blades.set_shader_parameter("wind_speed", wind_speed)
	blades.set_shader_parameter("wind_scale", maxf(wind_scale, 1.0))
	blades.set_shader_parameter("wind_fps", maxf(wind_fps, 1.0))
	blades.set_shader_parameter("wind_dir", wind_direction.normalized())
	blades.set_shader_parameter("margin_px", float(ceili(wind)))

	_update_visibility()


func _set_shared(param: StringName, value: Variant) -> void:
	_mat_ground.set_shader_parameter(param, value)
	_mat_blades.set_shader_parameter(param, value)


func _update_palette() -> void:
	if palette.size() < LEVELS:
		return
	var changed := false
	for level in LEVELS:
		if _built_palette[level] != palette[level]:
			changed = true
	if not changed:
		return

	var image := Image.create_empty(LEVELS, 1, false, Image.FORMAT_RGB8)
	for level in LEVELS:
		image.set_pixel(level, 0, palette[level])
		_built_palette[level] = palette[level]
	_set_shared("palette", ImageTexture.create_from_image(image))


func _update_visibility() -> void:
	if _ground:
		_ground.visible = _revealed
	if _blades:
		_blades.visible = _revealed and is_grass_on()


func _tone_shape_key() -> Array:
	return [patch_size, smooth_mix, edge_warp, cell_sharp, tone_gain, soft_zone, soft_max, _seed_salt]


func _bake_tone_texture() -> void:
	_tone_dirty = false
	_is_baking = true
	var shape_key := _tone_shape_key()

	var period_px := TONE_PERIOD_PATCHES * patch_size
	var size := clampi(ceili(period_px / TONE_TEXEL_PX), 64, TONE_TEXTURE_MAX_SIZE)

	var bake_material := ShaderMaterial.new()
	bake_material.shader = load(BAKE_SHADER)
	bake_material.set_shader_parameter("seed_salt", _seed_salt)
	bake_material.set_shader_parameter("patch_size", patch_size)
	bake_material.set_shader_parameter("smooth_mix", smooth_mix)
	bake_material.set_shader_parameter("edge_warp", edge_warp)
	bake_material.set_shader_parameter("cell_sharp", cell_sharp)
	bake_material.set_shader_parameter("tone_gain", tone_gain)
	bake_material.set_shader_parameter("soft_zone", soft_zone)
	bake_material.set_shader_parameter("soft_max", soft_max)

	var viewport := SubViewport.new()
	viewport.name = CHILD_PREFIX + "Bake"
	viewport.size = Vector2i(size, size)
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

	var canvas := ColorRect.new()
	canvas.size = Vector2(size, size)
	canvas.material = bake_material
	viewport.add_child(canvas)
	add_child(viewport)

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	if not is_instance_valid(viewport) or not is_inside_tree():
		_is_baking = false
		return

	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	_is_baking = false

	if image == null or image.is_empty() or _looks_blank(image):
		push_warning("GrassField3D: не удалось запечь карту тонов, шум считается на лету (медленнее).")
	elif shape_key != _tone_shape_key():
		return
	else:
		image.convert(Image.FORMAT_RG8)
		_tone_texture = ImageTexture.create_from_image(image)
		_baked_key = shape_key
		_set_shared("tone_tex", _tone_texture)
		_set_shared("tone_tex_ready", true)

	_revealed = true
	_update_visibility()


func _looks_blank(image: Image) -> bool:
	var first := image.get_pixel(0, 0).r
	for i in 24:
		var x := (i * 37 + 11) % image.get_width()
		var y := (i * 91 + 5) % image.get_height()
		if not is_equal_approx(image.get_pixel(x, y).r, first):
			return false
	return true


func _get_view_camera() -> Camera3D:
	if Engine.is_editor_hint():
		if not Engine.has_singleton("EditorInterface"):
			return null
		var editor_interface = Engine.get_singleton("EditorInterface")
		var editor_viewport = editor_interface.get_editor_viewport_3d(0)
		if editor_viewport == null:
			return null
		return editor_viewport.get_camera_3d()
	return get_viewport().get_camera_3d()


func _find_scene_camera() -> Camera3D:
	var root := get_tree().edited_scene_root
	if root == null:
		return null
	return _find_camera_in(root)


func _find_camera_in(node: Node) -> Camera3D:
	for child in node.get_children():
		if child is Camera3D:
			return child
		var found := _find_camera_in(child)
		if found != null:
			return found
	return null


func _look_aspect(view_camera: Camera3D) -> float:
	var look := _find_scene_camera() if Engine.is_editor_hint() else view_camera
	if look == null:
		return DEFAULT_ASPECT
	var forward := -look.global_transform.basis.z
	return clampf(-forward.y, 0.2, 0.98)


func _camera_changed(camera: Camera3D) -> bool:
	var zoom := camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else camera.fov
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var changed := (camera.global_transform != _last_camera_transform
		or not is_equal_approx(zoom, _last_camera_zoom)
		or viewport_size != _last_viewport_size)
	if changed:
		_last_camera_transform = camera.global_transform
		_last_camera_zoom = zoom
		_last_viewport_size = viewport_size
	return changed


func _update_view(camera: Camera3D) -> void:
	_layout_dirty = false

	var aspect := _look_aspect(camera)
	var stretch := 1.0 / sqrt(1.0 - aspect * aspect)
	var base_height := camera.get_viewport().get_visible_rect().size.y

	var margin := maxf(VIEW_MARGIN_PX, (SPRITE_SIZE + 8.0) * blade_scale) * _px()
	var area := _visible_ground_rect(camera).grow_individual(
		margin, margin / aspect, margin, margin / aspect)

	var center := area.get_center()
	_ground.global_transform = Transform3D(
		Basis.from_scale(Vector3(area.size.x, 1.0, area.size.y)),
		Vector3(center.x, global_position.y, center.y))

	_set_shared("aspect", aspect)
	_set_shared("base_height", base_height)
	_mat_blades.set_shader_parameter("stretch", stretch)
	_mat_blades.set_shader_parameter("ground_y", global_position.y)

	if is_grass_on():
		_update_blade_grid(area, aspect)


func _update_blade_grid(area: Rect2, aspect: float) -> void:
	var game_pos := Vector2(area.position.x, area.position.y * aspect) / _px()
	var game_size := Vector2(area.size.x, area.size.y * aspect) / _px()

	var cols := ceili(game_size.x / _cell) + 2
	var rows := ceili(game_size.y / _cell) + 2
	var origin := ((game_pos + game_size * 0.5) / _cell - Vector2(cols, rows) * 0.5).floor()

	var multimesh := _blades.multimesh
	var count := cols * rows
	if count > multimesh.instance_count:
		multimesh.instance_count = ceili(count * 1.25)
	if multimesh.visible_instance_count != count:
		multimesh.visible_instance_count = count

	_mat_blades.set_shader_parameter("grid_n", Vector2(cols, rows))
	_mat_blades.set_shader_parameter("grid_origin", origin)


func _visible_ground_rect(camera: Camera3D) -> Rect2:
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)

	for corner in [Vector2(0, 0), Vector2(viewport_size.x, 0), viewport_size, Vector2(0, viewport_size.y)]:
		var hit := _ground_hit(camera, corner)
		low = low.min(hit)
		high = high.max(hit)

	var rect := Rect2(low, high - low)

	var limit := (EDITOR_MAX_AREA_PX if Engine.is_editor_hint() else MAX_AREA_PX) * _px()
	if rect.size.x > limit or rect.size.y > limit:
		var center := _ground_hit(camera, viewport_size * 0.5)
		var clamped_size := Vector2(minf(rect.size.x, limit), minf(rect.size.y, limit))
		rect = Rect2(center - clamped_size * 0.5, clamped_size)
	return rect


func _ground_hit(camera: Camera3D, screen_point: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(screen_point)
	var dir := camera.project_ray_normal(screen_point)
	if dir.y < -0.001 and origin.y > global_position.y:
		var t := (global_position.y - origin.y) / dir.y
		return Vector2(origin.x + dir.x * t, origin.z + dir.z * t)

	var flat := Vector2(dir.x, dir.z)
	if flat.length() < 0.0001:
		flat = Vector2.RIGHT
	return Vector2(origin.x, origin.z) + flat.normalized() * MAX_AREA_PX * _px()
