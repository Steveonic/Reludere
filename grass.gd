@tool
extends Node2D
class_name GrassField2D

const LEVELS := 4
const MAP_CELL := 2.0

@export var field_size := Vector2(512, 256)

@export_group("Пятна")
@export var patch_size := 70.0
@export var squash := 1.6
@export_range(0.0, 1.0) var smooth_mix := 0.45
@export_range(0.0, 1.0) var edge_warp := 0.5

@export_group("Трава")
@export var pixel_size := 1.0
@export_range(0.0, 2.0) var dither_band := 0.8
@export_range(0.0, 1.0) var tip_fade := 0.6
@export var blade_height := 8.0
@export var blade_width := 6.0
@export_range(0.0, 0.5) var tuft_chance := 0.08

var mat: ShaderMaterial
var ground: Polygon2D
var field_seed := 1
var _sig_field := 0
var _sig_pal := 0
var contrast := 0.2

func _ready() -> void:
	field_seed = randi()
	mat = ShaderMaterial.new()
	mat.shader = load("res://grass.gdshader")
	ground = Polygon2D.new()
	ground.material = mat
	add_child(ground)

func _process(_delta: float) -> void:
	var s1 := hash([field_size, patch_size, squash, smooth_mix, edge_warp, field_seed])
	if s1 != _sig_field:
		_sig_field = s1
		_build_field()
	
	var s2 := hash([contrast])
	if s2 != _sig_pal:
		_sig_pal = s2
		_build_palette()

	_apply()


func _apply() -> void:
	var p := {
		"field_size": field_size,
		"field_origin": global_position,
		"pixel_size": pixel_size,
		"dither_band": dither_band,
		"tip_fade": tip_fade,
		"blade_height": blade_height,
		"blade_width": blade_width,
		"tuft_chance": tuft_chance,
	}
	for k in p:
		mat.set_shader_parameter(k, p[k])

func _build_palette() -> void:
	var h0 := 0.32
	var s0 := 0.6
	var v0 := 0.35

	var img := Image.create(LEVELS, 1, false, Image.FORMAT_RGB8)
	for l in LEVELS:
		var t := l / float(LEVELS - 1)
		img.set_pixel(l, 0, Color.from_hsv(h0 - 0.05 * t, s0 - 0.04 * t, v0 + contrast * t))
	mat.set_shader_parameter("palette", ImageTexture.create_from_image(img))

func _build_field() -> void:
	var h := field_size / 2.0
	ground.polygon = PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])

	var cells := FastNoiseLite.new()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	cells.frequency = 1.0 / patch_size
	cells.seed = field_seed

	var soft := FastNoiseLite.new()
	soft.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	soft.frequency = 1.0 / (patch_size * 2.5)
	soft.seed = field_seed + 1

	var warp := FastNoiseLite.new()
	warp.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	warp.frequency = 1.0 / (patch_size * 1.2)
	warp.seed = field_seed + 2

	var size := Vector2i(field_size / MAP_CELL)
	var map := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	var amp := patch_size * edge_warp
	for y in size.y:
		for x in size.x:
			var p := Vector2(x + 0.5, y + 0.5) * MAP_CELL
			p.y *= squash
			p += Vector2(warp.get_noise_2d(p.x, p.y), warp.get_noise_2d(p.x + 733.0, p.y + 291.0)) * amp
			var c := cells.get_noise_2dv(p) * 0.5 + 0.5
			var s := soft.get_noise_2dv(p) * 0.5 + 0.5
			var f := lerpf(c, s, smooth_mix)
			map.set_pixel(x, y, Color(clampf((f - 0.5) * 1.4 + 0.5, 0.0, 1.0), 0, 0))
	mat.set_shader_parameter("field_map", ImageTexture.create_from_image(map))
