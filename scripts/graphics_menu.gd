extends CanvasLayer
class_name GraphicsMenu

const SAVE_PATH := "user://graphics.cfg"
const FPS_LIMITS := [30, 60, 0]
const RESOLUTION_NAMES := ["Полная", "Половинная (быстрее)"]
const FPS_LIMIT_NAMES := ["30", "60", "Без лимита"]
const SHOW_CORNER_BUTTON := true
const UPDATE_INTERVAL := 0.5

var grass: GrassField3D

var quality := -1
var resolution_mode := -1
var wind_enabled := true
var show_fps := false
var fps_limit := 0

var _tick := 0.0
var _previous_mouse_mode := Input.MOUSE_MODE_VISIBLE

var _ui: Control
var _panel: PanelContainer
var _fps_label: Label
var _toast_label: Label
var _toast_timer: Timer
var _quality_option: OptionButton
var _resolution_option: OptionButton
var _wind_check: CheckBox
var _fps_check: CheckBox
var _limit_option: OptionButton


func _ready() -> void:
	layer = 100
	_load_settings()
	if quality < 0:
		quality = _detect_start_quality()
	if resolution_mode < 0:
		resolution_mode = 1 if _is_software_renderer() else 0
	_build_ui()
	_apply()
	get_viewport().size_changed.connect(_update_ui_scale)


func _process(delta: float) -> void:
	_tick += delta
	if _tick < UPDATE_INTERVAL:
		return
	_tick = 0.0
	_update_fps_text()


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _panel.visible:
		close()
	else:
		open()


func open() -> void:
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_panel.visible = true
	_quality_option.grab_focus()


func close() -> void:
	_panel.visible = false
	Input.mouse_mode = _previous_mouse_mode


func toggle_fps() -> void:
	show_fps = not show_fps
	_save_and_apply()


func cycle_quality() -> void:
	quality = (quality + 1) % GrassField3D.QUALITY_NAMES.size()
	_save_and_apply()
	_show_toast("Качество травы: %s" % GrassField3D.quality_name(quality))


func _apply() -> void:
	if grass != null and is_instance_valid(grass):
		grass.quality = quality
		grass.wind_enabled = wind_enabled
	var scale_mode := Window.CONTENT_SCALE_MODE_VIEWPORT if resolution_mode == 1 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if get_window().content_scale_mode != scale_mode:
		get_window().content_scale_mode = scale_mode
	Engine.max_fps = fps_limit
	_fps_label.visible = show_fps
	set_process(show_fps)
	if show_fps:
		_update_fps_text()
	_refresh_widgets()


func _save_and_apply() -> void:
	_save_settings()
	_apply()


func _is_software_renderer() -> bool:
	var adapter := RenderingServer.get_video_adapter_name().to_lower()
	for marker in ["swiftshader", "llvmpipe", "softpipe", "software", "basic render"]:
		if adapter.contains(marker):
			return true
	return false


func _detect_start_quality() -> int:
	if _is_software_renderer():
		return GrassField3D.QUALITY_NAMES.size() - 1
	return 1 if OS.has_feature("web") else 0


func _update_fps_text() -> void:
	var lines := PackedStringArray()
	lines.append("%d FPS" % int(Engine.get_frames_per_second()))
	lines.append("Трава: %s" % GrassField3D.quality_name(quality))
	lines.append("Draw calls: %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	lines.append("Объектов: %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	if grass != null and is_instance_valid(grass):
		lines.append("Карта тонов: %s" % ("запечена" if grass.is_tone_baked() else "считается на лету"))
	_fps_label.text = "\n".join(lines)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	quality = clampi(int(config.get_value("graphics", "quality", -1)), -1, GrassField3D.QUALITY_NAMES.size() - 1)
	resolution_mode = clampi(int(config.get_value("graphics", "resolution_mode", -1)), -1, 1)
	wind_enabled = bool(config.get_value("graphics", "wind_enabled", wind_enabled))
	show_fps = bool(config.get_value("graphics", "show_fps", show_fps))
	fps_limit = int(config.get_value("graphics", "fps_limit", fps_limit))


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "quality", quality)
	config.set_value("graphics", "resolution_mode", resolution_mode)
	config.set_value("graphics", "wind_enabled", wind_enabled)
	config.set_value("graphics", "show_fps", show_fps)
	config.set_value("graphics", "fps_limit", fps_limit)
	config.save(SAVE_PATH)


func _build_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)

	_build_hud()
	_build_panel()
	_update_ui_scale()


func _build_hud() -> void:
	_fps_label = Label.new()
	_fps_label.position = Vector2(6, 4)
	_fps_label.visible = false
	_add_outline(_fps_label)
	_ui.add_child(_fps_label)

	_toast_label = Label.new()
	_toast_label.visible = false
	_toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	_toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_add_outline(_toast_label)
	_ui.add_child(_toast_label)

	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.wait_time = 2.0
	_toast_timer.timeout.connect(func() -> void: _toast_label.visible = false)
	add_child(_toast_timer)

	if SHOW_CORNER_BUTTON:
		var button := Button.new()
		button.text = "Графика [F1]"
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.modulate = Color(1, 1, 1, 0.65)
		button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		button.pressed.connect(toggle)
		_ui.add_child(button)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ui.add_child(_panel)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Графика"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_quality_option = _add_option_row(box, "Качество травы", GrassField3D.QUALITY_NAMES, _on_quality_selected)
	_resolution_option = _add_option_row(box, "Чёткость 3D", RESOLUTION_NAMES, _on_resolution_selected)
	_wind_check = _add_check(box, "Ветер", _on_wind_toggled)
	_fps_check = _add_check(box, "Показывать FPS", _on_fps_toggled)

	if not OS.has_feature("web"):
		_limit_option = _add_option_row(box, "Лимит FPS", FPS_LIMIT_NAMES, _on_limit_selected)

	var hint := Label.new()
	hint.text = "F1 — меню   F2 — FPS   F3 — качество травы"
	hint.modulate = Color(1, 1, 1, 0.6)
	box.add_child(hint)

	var close_button := Button.new()
	close_button.text = "Закрыть"
	close_button.pressed.connect(close)
	box.add_child(close_button)


func _add_option_row(parent: Control, title: String, items: Array, on_selected: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)

	var option := OptionButton.new()
	for item in items:
		option.add_item(item)
	option.item_selected.connect(on_selected)
	row.add_child(option)

	parent.add_child(row)
	return option


func _add_check(parent: Control, title: String, on_toggled: Callable) -> CheckBox:
	var check := CheckBox.new()
	check.text = title
	check.toggled.connect(on_toggled)
	parent.add_child(check)
	return check


func _add_outline(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)


func _update_ui_scale() -> void:
	var height := get_viewport().get_visible_rect().size.y
	var ui_theme := Theme.new()
	ui_theme.default_font_size = clampi(roundi(height / 40.0), 10, 22)
	_ui.theme = ui_theme


func _refresh_widgets() -> void:
	if _quality_option == null:
		return
	_quality_option.select(quality)
	_resolution_option.select(resolution_mode)
	_wind_check.set_pressed_no_signal(wind_enabled)
	_wind_check.disabled = quality == GrassField3D.QUALITY_NAMES.size() - 1
	_fps_check.set_pressed_no_signal(show_fps)
	if _limit_option != null:
		_limit_option.select(maxi(FPS_LIMITS.find(fps_limit), 0))


func _show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_timer.start()


func _on_quality_selected(index: int) -> void:
	quality = index
	_save_and_apply()


func _on_resolution_selected(index: int) -> void:
	resolution_mode = index
	_save_and_apply()


func _on_wind_toggled(pressed: bool) -> void:
	wind_enabled = pressed
	_save_and_apply()


func _on_fps_toggled(pressed: bool) -> void:
	show_fps = pressed
	_save_and_apply()


func _on_limit_selected(index: int) -> void:
	fps_limit = FPS_LIMITS[index]
	_save_and_apply()
