extends ButtonSFX

# 结束回合按钮：羊皮纸底 + 深棕描边，和手记、图鉴面板同一套配色。
# 样式放在脚本里，避免和 MainUITheme 的通用灰色按钮混在一起。

func _ready():
	connect("pressed", self, "_on_pressed")
	_apply_style()

func _apply_style():
	var font = DynamicFont.new()
	font.font_data = load("res://fonts/SimHei.ttf")
	font.size = 22
	add_font_override("font", font)
	add_color_override("font_color", Color(0.28, 0.17, 0.10))
	add_color_override("font_color_hover", Color(0.20, 0.12, 0.06))
	add_color_override("font_color_pressed", Color(0.24, 0.14, 0.08))
	add_color_override("font_color_disabled", Color(0.50, 0.44, 0.36))

	add_stylebox_override("normal", _btn_box(
		Color(0.93, 0.85, 0.69), Color(0.42, 0.28, 0.18), 2, 12, 6, Vector2(2, 3)))
	add_stylebox_override("hover", _btn_box(
		Color(0.97, 0.90, 0.76), Color(0.52, 0.34, 0.21), 2, 12, 9, Vector2(2, 4)))
	add_stylebox_override("pressed", _btn_box(
		Color(0.85, 0.74, 0.55), Color(0.40, 0.26, 0.16), 3, 12, 2, Vector2(1, 1)))
	add_stylebox_override("disabled", _btn_box(
		Color(0.80, 0.75, 0.66, 0.85), Color(0.50, 0.44, 0.36, 0.6), 1, 12, 0, Vector2.ZERO))
	add_stylebox_override("focus", StyleBoxEmpty.new())
	_add_inner_frame()

# 内圈细线：让按钮看起来像一页装订好的小羊皮纸，而不是一块色块。
func _add_inner_frame():
	var inner = Panel.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	inner.margin_left = 5.0
	inner.margin_top = 5.0
	inner.margin_right = -5.0
	inner.margin_bottom = -5.0
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(0.42, 0.28, 0.18, 0.35)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	inner.add_stylebox_override("panel", sb)
	add_child(inner)


func _btn_box(bg, border, width, radius, shadow, offset):
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = width
	sb.border_width_right = width
	sb.border_width_top = width
	sb.border_width_bottom = width
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.shadow_color = Color(0.08, 0.05, 0.02, 0.35)
	sb.shadow_size = shadow
	sb.shadow_offset = offset
	return sb


func _on_pressed():
	GS.end_turn()

func contains_mouse(control: Control):
	var r = Rect2(Vector2.ZERO, control.rect_size)
	return r.has_point(control.get_local_mouse_position())

func _process(delta):
	if GS.tutorial:
		if TutorialSteps.should_display_end_turn():
			visible = true
		else:
			visible = false
	else:
		visible = not GS.farm_choice_open

	GS.end_turn_mouse = (visible and contains_mouse(self))
