extends Control

# 游戏内常驻界面：
# 左上角手记，右上角图鉴 + 魔瓶，左下角水晶球（与魔力球并排）。
# 魔瓶维持着四季，所以瓶内液体与光晕会跟随当前季节变色。
# 瓶身下方那条是“瓶能”：收获植物攒满 15 点后，点魔瓶释放——
# 固定给全场植物各浇 1 滴水，田里有虫时一并砸出伤害。

var _bestiary_button: Button
var _bestiary_label: Label
var _guide_button: Button
var _guide_badge: Label
var _pause_button: Button
var _orb_button: Button
var _orb_holder: Control
var _power_button: Button

# 最近一次解锁的手记页；有值说明玩家还没去看。
var _new_guide_index = -1

const ORB_RADIUS = 56.0

# 左下角水晶球的像素网格：57x57 格、每格 2px，整颗球 114px。
# 用 2px 的细网格取代原来的 4px，观感更细腻、不粗糙。
const PX_ORB_CELL = 2
const PX_ORB_GRID = 57
const PX_ORB_HALF = 28.0

var _orb_px_tex = null
var _orb_px_water = -999
var _orb_num_font: DynamicFont
# 水晶球的动画时钟：用累加的 delta，而不是墙钟时间，
# 这样固定帧率运行时也能正确推进（和魔力球的 _t += delta 一致）。
var _orb_t = 0.0

var _hp = 3
var _hp_max = 3
var _glow = Color(0.45, 0.85, 0.45)
var _damage_flash = 0.0

# 瓶能读数，跟着 BottleManager 走；攒满时整条槽发亮、可以点瓶子释放。
var _power = 0
var _power_max = 15

# 正拖着一张水牌悬在水晶球上时，给球体加一圈高亮。
var _orb_drag_hover = false

var _title_font: DynamicFont
var _small_font: DynamicFont


func _ready():
	GS.hud = self

	var frame = $Frame
	# 治愈系羊皮纸面板：奶杏色底 + 暖棕描边，和按钮、判定面板同一套暖色。
	frame.add_stylebox_override("panel", _flat_box(
		Color(0.965, 0.918, 0.815, 0.96), Color(0.56, 0.38, 0.22, 0.95), 2, 12))

	# 左上角：手记入口，做得比原来更大更显眼；放在季节横幅下方。
	_guide_button = _make_icon_button(Vector2(16, 60), Vector2(64, 64),
		"res://ui/guide_icon.png", "瓶中手记")
	_guide_button.connect("pressed", self, "_on_guide_pressed")
	add_child(_guide_button)

	_guide_badge = Label.new()
	_guide_badge.text = "新"
	_guide_badge.rect_position = Vector2(63, 52)
	_guide_badge.rect_size = Vector2(24, 24)
	_guide_badge.align = Label.ALIGN_CENTER
	_guide_badge.valign = Label.VALIGN_CENTER
	_guide_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_font = DynamicFont.new()
	badge_font.font_data = load("res://fonts/SimHei.ttf")
	badge_font.size = 13
	badge_font.outline_size = 3
	badge_font.outline_color = Color(0.20, 0.10, 0.05, 0.95)
	_guide_badge.add_font_override("font", badge_font)
	_guide_badge.add_color_override("font_color", Color(1.0, 0.82, 0.34))
	_guide_badge.visible = false
	add_child(_guide_badge)

	# 手记下面一行：常驻暂停按钮。网页端键盘焦点不一定在画布上，
	# 给一个随时能点的入口；新手引导阶段也能直接暂停。
	_pause_button = _make_button(Vector2(16, 132), Vector2(64, 38))
	_pause_button.text = "暂停"
	_pause_button.hint_tooltip = "暂停（快捷键 P / ESC）"
	_pause_button.connect("pressed", self, "_on_pause_pressed")
	add_child(_pause_button)

	# 右上角：图鉴图标。
	_bestiary_button = _make_icon_button(Vector2(10, 12), Vector2(52, 52),
		"res://ui/bestiary_icon.svg", "图鉴")
	_bestiary_button.connect("pressed", self, "_on_bestiary_pressed")
	frame.add_child(_bestiary_button)

	_bestiary_label = Label.new()
	_bestiary_label.text = "图鉴"
	_bestiary_label.rect_position = Vector2(10, 66)
	_bestiary_label.rect_size = Vector2(52, 18)
	_bestiary_label.align = Label.ALIGN_CENTER
	_bestiary_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var small = DynamicFont.new()
	small.font_data = load("res://fonts/SimHei.ttf")
	small.size = 12
	_bestiary_label.add_font_override("font", small)
	_bestiary_label.add_color_override("font_color", Color(0.37, 0.25, 0.15))
	frame.add_child(_bestiary_label)

	if not Flags.is_connected("guide_page_unlocked", self, "_on_guide_page_unlocked"):
		Flags.connect("guide_page_unlocked", self, "_on_guide_page_unlocked")

	# 瓶能攒满后，整个瓶身就是释放按钮；没满时不拦截鼠标。
	_power_button = Button.new()
	_power_button.rect_position = Vector2(126, 24)
	_power_button.rect_size = Vector2(64, 114)
	_power_button.flat = true
	_power_button.focus_mode = Control.FOCUS_NONE
	_power_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_power_button.hint_tooltip = "瓶能已满：点魔瓶给全场植物各浇一滴水，有虫时一并砸出伤害"
	for pstate in ["normal", "hover", "pressed", "focus"]:
		_power_button.add_stylebox_override(pstate, StyleBoxEmpty.new())
	_power_button.connect("pressed", self, "_on_power_pressed")
	_power_button.visible = false
	frame.add_child(_power_button)

	_title_font = DynamicFont.new()
	_title_font.font_data = load("res://fonts/SimHei.ttf")
	_title_font.size = 16

	_small_font = DynamicFont.new()
	_small_font.font_data = load("res://fonts/SimHei.ttf")
	_small_font.size = 12

	# 球心读数改用清晰字体，浅色玻璃上比方块点阵更精致。
	_orb_num_font = DynamicFont.new()
	_orb_num_font.font_data = load("res://fonts/SimHei.ttf")
	_orb_num_font.size = 36
	_orb_num_font.outline_size = 4
	_orb_num_font.outline_color = Color(1.0, 1.0, 1.0, 0.95)

	# 左下角：水晶球与魔力球并排，尺寸对齐。
	_orb_holder = Control.new()
	_orb_holder.anchor_top = 1.0
	_orb_holder.anchor_bottom = 1.0
	_orb_holder.margin_left = 134.0
	_orb_holder.margin_right = 294.0
	_orb_holder.margin_top = -150.0
	_orb_holder.margin_bottom = -10.0
	_orb_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_orb_holder)

	_orb_button = Button.new()
	_orb_button.anchor_right = 1.0
	_orb_button.anchor_bottom = 1.0
	_orb_button.flat = true
	_orb_button.focus_mode = Control.FOCUS_NONE
	_orb_button.hint_tooltip = "水晶球：点击取 1 点水；把水牌拖到这里存水"
	_orb_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		_orb_button.add_stylebox_override(state, StyleBoxEmpty.new())
	_orb_button.connect("pressed", self, "_on_orb_pressed")
	_orb_holder.add_child(_orb_button)


func _flat_box(bg, border, width, radius):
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
	return sb


func _make_button(pos, size):
	var b = Button.new()
	b.rect_position = pos
	b.rect_size = size
	var font = DynamicFont.new()
	font.font_data = load("res://fonts/SimHei.ttf")
	font.size = 17
	b.add_font_override("font", font)
	b.add_color_override("font_color", Color(0.30, 0.19, 0.12))
	b.add_color_override("font_color_hover", Color(0.20, 0.11, 0.06))
	b.add_color_override("font_color_pressed", Color(0.26, 0.16, 0.10))
	b.add_stylebox_override("normal", _flat_box(Color(0.87, 0.76, 0.56), Color(0.45, 0.30, 0.18), 1, 7))
	b.add_stylebox_override("hover", _flat_box(Color(0.93, 0.83, 0.63), Color(0.55, 0.36, 0.20), 2, 7))
	b.add_stylebox_override("pressed", _flat_box(Color(0.80, 0.66, 0.46), Color(0.35, 0.21, 0.12), 2, 7))
	b.add_stylebox_override("focus", StyleBoxEmpty.new())
	b.connect("mouse_entered", SFX.button_hover, "play_sfx")
	b.connect("pressed", SFX.button_click, "play_sfx")
	return b


func _make_icon_button(pos, size, icon_path, tooltip):
	var b = _make_button(pos, size)
	b.icon = load(icon_path)
	b.expand_icon = true
	b.hint_tooltip = tooltip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


func contains_mouse(control: Control):
	if control == null or not is_instance_valid(control):
		return false
	var r = Rect2(Vector2.ZERO, control.rect_size)
	return r.has_point(control.get_local_mouse_position())


func _exit_tree():
	if GS.hud == self:
		GS.hud = null


func _orb_center():
	if _orb_holder == null or not is_instance_valid(_orb_holder):
		return Vector2(206, 720)
	return _orb_holder.rect_global_position + Vector2(72, 76)


# 鼠标是否落在水晶球范围内。拖水牌时判定比球体略宽松一点。
func is_mouse_over_orb():
	if not visible:
		return false
	return get_global_mouse_position().distance_to(_orb_center()) <= ORB_RADIUS + 7.0


func _season_color(season):
	match season:
		"spring":
			return Color(0.45, 0.85, 0.45)
		"summer":
			return Color(1.0, 0.80, 0.28)
		"autumn":
			return Color(0.95, 0.55, 0.22)
		"winter":
			return Color(0.55, 0.80, 1.0)
	return Color(0.55, 0.80, 0.60)


func _process(delta):
	# 教程期间收起常驻 HUD；但储水课必须露出左下角水晶球，
	# 否则手里有水牌却没有可拖放的目标，流程会卡死。
	var in_tutorial = GS.tutorial
	var show_orb = in_tutorial and GS.tutorial_show_orb
	visible = not in_tutorial or show_orb
	$Frame.visible = not in_tutorial
	_guide_button.visible = not in_tutorial
	if _guide_badge != null:
		_guide_badge.visible = not in_tutorial and _new_guide_index >= 0

	if has_node("/root/BottleManager"):
		var new_hp = BottleManager.hp
		if new_hp < _hp:
			_damage_flash = 1.0
		_hp = new_hp
		_hp_max = BottleManager.MAX_HP
		_power = BottleManager.power
		_power_max = BottleManager.MAX_POWER
	else:
		_hp = 3
		_hp_max = 3
		_power = 0
		_power_max = 15

	if _power_button != null and is_instance_valid(_power_button):
		_power_button.visible = _power >= _power_max and _hp > 0

	_glow = _glow.linear_interpolate(_season_color(Season.current_season),
		clamp(delta * 3.0, 0.0, 1.0))
	if _damage_flash > 0.0:
		_damage_flash = max(0.0, _damage_flash - delta * 2.2)

	_orb_t += delta
	_orb_drag_hover = false
	var picked = GS.current_picked_up_card
	if picked != null and is_instance_valid(picked) and picked.associated_card != null:
		var ac = picked.associated_card
		if ac.action == GS.Action.WATER and not ac.from_orb and is_mouse_over_orb():
			_orb_drag_hover = true

	update()
	GS.upper_panel_mouse = visible and (
		($Frame.visible and contains_mouse($Frame)) \
		or (_guide_button.visible and contains_mouse(_guide_button)) \
		or is_mouse_over_orb())


func _draw():
	# 教程里只露水晶球；魔瓶、图鉴和手记入口等引导结束再画。
	if not GS.tutorial:
		_draw_bottle($Frame.rect_position)
	_draw_crystal_orb()


# 魔瓶：贴着开场动画的样子画——细长瓶颈、金色颈环、圆鼓的玻璃瓶身，
# 瓶口塞一颗棱面水晶。液体高度就是剩余血量。
func _draw_bottle(f):
	var cx = f.x + 157.0
	var y = f.y
	var body_c = Vector2(cx, y + 104.0)
	var body_r = 27.0

	# 季节光晕与投影。
	var pulse = 0.9 + 0.1 * sin(OS.get_ticks_msec() / 520.0)
	draw_circle(Vector2(body_c.x, body_c.y + 6.0), body_r + 14.0,
		Color(_glow.r, _glow.g, _glow.b, 0.16 * pulse))
	# 瓶能攒满时再套一圈紫光，配合下方提示告诉玩家可以点了。
	if _power >= _power_max and _hp > 0:
		var charge_pulse = 0.6 + 0.4 * sin(OS.get_ticks_msec() / 240.0)
		draw_circle(body_c, body_r + 20.0,
			Color(0.78, 0.58, 0.98, 0.20 * charge_pulse))
	draw_circle(Vector2(body_c.x, y + 135.0), 22.0, Color(0.45, 0.32, 0.20, 0.16))

	# 通透的浅色玻璃瓶身，让里面的彩色液体成为视觉重点。
	var glass = Color(0.90, 0.95, 0.91, 1.0)
	var edge = Color(0.42, 0.60, 0.50, 0.95)
	var gold = Color(0.82, 0.64, 0.32)
	var gold_hi = Color(0.97, 0.84, 0.52)

	# 细长瓶颈，往下展开成圆身。
	draw_rect(Rect2(cx - 6, y + 60, 12, 26), glass)
	draw_colored_polygon(PoolVector2Array([
		Vector2(cx - 6, y + 80), Vector2(cx - 23, y + 92),
		Vector2(cx + 23, y + 92), Vector2(cx + 6, y + 80)]), glass)
	draw_circle(body_c, body_r, glass)

	# 液体：按血量从瓶底往上灌，用圆缺多边形避免溢出瓶身。
	var ratio = clamp(float(_hp) / float(max(1, _hp_max)), 0.0, 1.0)
	var liquid = Color(_glow.r, _glow.g, _glow.b, 0.88)
	if _damage_flash > 0.0:
		liquid = liquid.linear_interpolate(Color(1.0, 0.25, 0.25, 0.95), _damage_flash)
	var liquid_pts = _bottle_liquid_polygon(body_c, body_r - 2.0, ratio)
	if liquid_pts.size() >= 3:
		draw_colored_polygon(liquid_pts, liquid)
		var liquid_r = body_r - 2.0
		var surface_y = body_c.y + liquid_r - 2.0 * liquid_r * ratio
		var sdy = clamp(surface_y - body_c.y, -liquid_r, liquid_r)
		var half = sqrt(max(0.0, liquid_r * liquid_r - sdy * sdy))
		draw_line(Vector2(cx - half, surface_y), Vector2(cx + half, surface_y),
			Color(liquid.r, liquid.g, liquid.b, 0.95).lightened(0.25), 1.5)

	# 玻璃轮廓与反光。
	draw_arc(body_c, body_r, 0.0, PI * 2.0, 40, edge, 2.0)
	draw_line(Vector2(cx - 6, y + 60), Vector2(cx - 6, y + 82), edge, 1.5)
	draw_line(Vector2(cx + 6, y + 60), Vector2(cx + 6, y + 82), edge, 1.5)
	draw_arc(body_c, body_r - 6.0, PI * 1.05, PI * 1.55, 12,
		Color(1.0, 1.0, 1.0, 0.75), 3.0)
	draw_circle(Vector2(cx - 13, y + 94), 3.0, Color(1.0, 1.0, 1.0, 0.80))

	# 金色颈环与瓶口。
	draw_rect(Rect2(cx - 9, y + 82, 18, 5), gold)
	draw_rect(Rect2(cx - 9, y + 82, 18, 2), gold_hi)
	draw_rect(Rect2(cx - 8, y + 55, 16, 5), gold)
	draw_rect(Rect2(cx - 8, y + 55, 16, 2), gold_hi)

	# 水晶瓶塞：一颗竖着的棱面宝石。
	draw_colored_polygon(PoolVector2Array([
		Vector2(cx, y + 33), Vector2(cx + 8, y + 45),
		Vector2(cx, y + 57), Vector2(cx - 8, y + 45)]),
		Color(0.62, 0.86, 0.92, 0.95))
	draw_colored_polygon(PoolVector2Array([
		Vector2(cx, y + 36), Vector2(cx + 4, y + 45),
		Vector2(cx, y + 52), Vector2(cx - 4, y + 45)]),
		Color(0.90, 0.99, 1.0, 0.85))
	draw_polyline(PoolVector2Array([
		Vector2(cx, y + 33), Vector2(cx + 8, y + 45),
		Vector2(cx, y + 57), Vector2(cx - 8, y + 45),
		Vector2(cx, y + 33)]), Color(0.84, 0.97, 1.0, 0.95), 1.5)

	# 标题与血量。
	draw_string(_title_font, Vector2(f.x + 84, y + 30), "魔瓶",
		Color(0.34, 0.22, 0.13))
	for i in range(_hp_max):
		var p = Vector2(f.x + 208 + i * 15, y + 42)
		if i < _hp:
			var c = Color(_glow.r, _glow.g, _glow.b, 0.95)
			if _damage_flash > 0.0:
				c = c.linear_interpolate(Color(1.0, 0.3, 0.3, 1.0), _damage_flash)
			draw_circle(p, 4.5, c)
		else:
			draw_circle(p, 4.5, Color(0.82, 0.74, 0.61, 0.95))
			draw_arc(p, 4.5, 0, PI * 2, 16, Color(0.56, 0.42, 0.27, 0.95), 1.0)
	draw_string(_small_font, Vector2(f.x + 206, y + 62), "%d / %d" % [_hp, _hp_max],
		Color(0.42, 0.31, 0.21))

	_draw_bottle_power(f)


# 圆瓶身里的液体：截取圆的下半部分做一个“圆缺”多边形。
func _bottle_liquid_polygon(center, radius, ratio):
	var pts = PoolVector2Array()
	ratio = clamp(ratio, 0.0, 1.0)
	if ratio <= 0.001:
		return pts
	if ratio >= 0.999:
		for i in range(24):
			var a = 2.0 * PI * float(i) / 24.0
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
		return pts
	var level = center.y + radius - 2.0 * radius * ratio
	var dy = clamp(level - center.y, -radius, radius)
	var a1 = asin(dy / radius)
	var steps = 18
	for i in range(steps + 1):
		var a = lerp(PI - a1, a1, float(i) / float(steps))
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


# 瓶能槽：15 格小方块一行排开，左右读齐；满格时整条发亮，
# 提示文字居中落在槽下方、仍在面板内。
func _draw_bottle_power(f):
	var bar_y = f.y + 140
	var x0 = f.x + 52
	var cell = 9.0
	var gap = 2.0
	var bar_w = float(_power_max) * cell + float(_power_max - 1) * gap
	var full = _power >= _power_max and _hp > 0
	var pulse = 0.75 + 0.25 * sin(OS.get_ticks_msec() / 220.0)

	# draw_string 的 y 是基线：取格子上沿 +9 才能和 10px 高的格子齐平。
	draw_string(_small_font, Vector2(f.x + 10, bar_y + 9), "瓶能",
		Color(0.50, 0.32, 0.60) if full else Color(0.42, 0.31, 0.21))

	for i in range(_power_max):
		var r = Rect2(x0 + i * (cell + gap), bar_y, cell, 10)
		if i < _power:
			var c = Color(0.62, 0.46, 0.80)
			if full:
				c = Color(0.74, 0.52, 0.96, 0.60 + 0.40 * pulse)
			draw_rect(r, c)
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3),
				Color(0.94, 0.88, 1.0, 0.55))
		else:
			draw_rect(r, Color(0.85, 0.78, 0.65, 0.95))
			draw_rect(r, Color(0.56, 0.42, 0.28, 0.85), false, 1.0)

	draw_string(_small_font,
		Vector2(x0 + bar_w + 6, bar_y + 9),
		"%d/%d" % [_power, _power_max],
		Color(0.50, 0.30, 0.58) if full else Color(0.42, 0.31, 0.21))

	if full:
		var hint = "瓶能已满 · 点击魔瓶：全场浇水，有虫加伤"
		var hw = _small_font.get_string_size(hint).x
		draw_string(_small_font,
			Vector2(x0 + bar_w / 2.0 - hw / 2.0, bar_y + 26),
			hint, Color(0.48, 0.26, 0.56, 0.70 + 0.30 * pulse))


# 水晶球：像素风——深色玻璃球里攒一汪清水，下面一圈黄铜托座。
# 存水量没有上限，但球里的水位最多画到 8 点，再多也是满的。
func _draw_crystal_orb():
	var c = _orb_center()
	var t = _orb_t
	var water = GS.orb_water
	if _orb_px_tex == null or _orb_px_water != water:
		_build_orb_px_texture(water)

	var half = float(PX_ORB_GRID) * float(PX_ORB_CELL) * 0.5
	draw_texture(_orb_px_tex, c - Vector2(half, half))

	if water > 0:
		_draw_orb_current(c, water, t)
		_draw_orb_px_bubbles(c, water, t)
	_draw_orb_glass_sheen(c, t)
	_draw_orb_surface_ripple(c, water, t)

	var num_col = Color(0.04, 0.30, 0.36) if water > 0 else Color(0.44, 0.53, 0.54)
	_draw_orb_number(String(water), c + Vector2(0, 1), num_col)

	_draw_orb_px_base(c)

	if _orb_drag_hover:
		var hp = 0.6 + 0.4 * sin(OS.get_ticks_msec() / 180.0)
		for k in range(16):
			var ang = TAU * float(k) / 16.0
			var p = c + Vector2(cos(ang), sin(ang)) * (ORB_RADIUS + 10.0)
			_px_block(p, Color(0.90, 1.0, 1.0, 0.55 + 0.40 * hp))


# 一次性把整颗球画进 29x29 的小图，缓存成最近邻纹理；
# 只有存水量变化时才重建，平时只是一张贴图加几个动态像素块。
func _build_orb_px_texture(water):
	var img = Image.new()
	img.create(PX_ORB_GRID, PX_ORB_GRID, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.lock()

	# 明亮通透的薄荷玻璃：边缘是柔和青绿而不是近黑，整体偏亮偏奶。
	var glass = [Color("5e97a8"), Color("8ec5cd"), Color("bce5e3"),
		Color("e2f6f1"), Color("f8fffd")]
	var wcol = [Color("2aa6c6"), Color("57c8e2"), Color("95e2f0"), Color("d8f8ff")]
	var lv = 0.0
	if water > 0:
		lv = clamp(float(water) / 8.0, 0.24, 0.90)
	var surf = 26.0 - 52.0 * lv

	for j in range(PX_ORB_GRID):
		for i in range(PX_ORB_GRID):
			var dx = float(i) - PX_ORB_HALF
			var dy = float(j) - PX_ORB_HALF
			var d = sqrt(dx * dx + dy * dy)
			if d > 28.8:
				continue
			if d > 26.2:
				var oc = glass[0]
				if dx + dy < -30.0:
					oc = glass[3]
				img.set_pixel(i, j, oc)
				continue
			var nx = dx / 28.0
			var ny = dy / 28.0
			var nz = sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
			var lam = nx * -0.42 + ny * -0.56 + nz * 0.71
			var gi = int(clamp(floor((0.16 + 0.84 * max(0.0, lam)) * 4.3), 0.0, 4.0))
			if d > 22.0:
				gi = max(0, gi - 1)
			var col = glass[gi]
			if water > 0 and dy > surf and d < 25.6:
				var depth = (dy - surf) / max(2.0, 26.0 - surf)
				var wi = 0
				if dy - surf < 2.0:
					wi = 3
				elif depth < 0.25:
					wi = 2
				elif depth < 0.60:
					wi = 1
				col = wcol[wi]
			img.set_pixel(i, j, col)

	# 左上玻璃高光：2x2 加两个点，全部实心亮色，保持清透感。
	img.set_pixel(18, 12, Color("ffffff"))
	img.set_pixel(20, 12, Color("d6f4f7"))
	img.set_pixel(18, 14, Color("d6f4f7"))
	img.set_pixel(16, 10, Color("a9dde4"))
	# 右下一点冷反光。
	img.set_pixel(38, 40, Color("7fb6c0"))
	img.set_pixel(40, 38, Color("7fb6c0"))

	img.unlock()
	# 29x29 是“格”，放大回 116px 后每个像素正好 4px，边缘保持硬朗。
	img.resize(PX_ORB_GRID * PX_ORB_CELL, PX_ORB_GRID * PX_ORB_CELL,
		Image.INTERPOLATE_NEAREST)
	var tex = ImageTexture.new()
	tex.create_from_image(img, 0)
	_orb_px_tex = tex
	_orb_px_water = water


# 水体里两条缓缓反向旋转的水流：一条亮的浪脊、一条略深的青蓝浪谷，
# 像光线在水里被轻轻搅动。只在有水的区域里画，给静止水位一点流动感。
func _draw_orb_current(c, water, t):
	var lv = clamp(float(water) / 8.0, 0.24, 0.90)
	var surf = 26.0 - 52.0 * lv
	var base = t * 0.95
	for arm in range(2):
		var phase = base + float(arm) * PI
		# arm0 亮浪脊，arm1 略深的青蓝浪谷，制造明暗对比让水流看得出来。
		var col_hi = Color(0.90, 1.0, 1.0, 0.55)
		var col_lo = Color(0.24, 0.66, 0.82, 0.42)
		for s in range(60):
			var f = float(s) / 59.0
			var rad = 4.0 + f * 14.0
			var ang = phase + f * 3.4
			var gx = cos(ang) * rad
			var gy = sin(ang) * rad
			var d = sqrt(gx * gx + gy * gy)
			if gy <= surf + 1.0 or d > 24.0:
				continue
			var col = col_hi
			col.a = col_hi.a * (1.0 - 0.6 * f)
			if arm == 1:
				col = col_lo
				col.a = col_lo.a * (1.0 - 0.6 * f)
			_px_cell(c, gx, gy, col)


# 水里两粒往上浮的像素气泡，加上水面上游动的一点亮斑。
func _draw_orb_px_bubbles(c, water, t):
	var lv = clamp(float(water) / 8.0, 0.24, 0.90)
	var surf = 26.0 - 52.0 * lv
	# 气泡走两侧，避开中间的数字，才看得见往上浮。
	var lanes = [-12.0, -7.0, 7.0, 12.0]
	for k in range(4):
		var ph = fmod(t * 0.34 + float(k) * 0.27, 1.0)
		var gy = 24.0 - (24.0 - surf) * ph
		var gx = lanes[k] + sin(t * 1.4 + float(k) * 2.0) * 2.0
		var d = sqrt(gx * gx + gy * gy)
		if d > 24.5:
			continue
		_px_cell(c, gx, gy, Color(1.0, 1.0, 1.0, 0.45 + 0.40 * (1.0 - ph)))
	var sx = -14.0 + fmod(t * 5.5, 28.0)
	_px_cell(c, sx, surf, Color(1.0, 1.0, 1.0, 0.75))
	_px_cell(c, sx + 1.0, surf, Color(1.0, 1.0, 1.0, 0.45))


# 玻璃上方缓缓游走的一串反光，像光在球面上流动。
func _draw_orb_glass_sheen(c, t):
	var a0 = -2.4 + fmod(t * 1.25, 2.6)
	for k in range(4):
		var a = a0 - float(k) * 0.11
		var gx = cos(a) * 7.5
		var gy = sin(a) * 7.5 - 3.0
		_px_cell(c, gx, gy, Color(1.0, 1.0, 1.0, 0.55 - 0.11 * float(k)))


# 水面轻轻起伏的亮点，让静止的水位有一点点呼吸感。
func _draw_orb_surface_ripple(c, water, t):
	if water <= 0:
		return
	var lv = clamp(float(water) / 8.0, 0.24, 0.90)
	var surf = 26.0 - 52.0 * lv
	for k in range(6):
		var gx = -15.0 + float(k) * 6.0
		var gy = surf + sin(t * 2.6 + float(k) * 1.2) * 2.0
		_px_cell(c, gx, gy, Color(1.0, 1.0, 1.0, 0.50))


# 把网格坐标（相对球心，单位=格）画成一块方块，和贴图严格对齐。
# 贴图中心格对应 c，所以相对偏移直接加在 c 上（减半格让方块落格）。
func _px_cell(c, gx, gy, col):
	var cell = float(PX_ORB_CELL)
	var x = c.x + round(gx) * cell - cell * 0.5
	var y = c.y + round(gy) * cell - cell * 0.5
	draw_rect(Rect2(x, y, cell, cell), col)


# 把任意坐标对齐到 4px 网格再画一块，用于悬停圈这类外圈提示。
func _px_block(p, col):
	var cell = float(PX_ORB_CELL)
	draw_rect(Rect2(round(p.x / cell) * cell, round(p.y / cell) * cell, cell, cell), col)


# 球心读数用清晰字体绘制，浅色玻璃上比方块点阵更精致。
func _draw_orb_number(text, center, col):
	var sz = _orb_num_font.get_string_size(text)
	var pos = Vector2(center.x - sz.x * 0.5, center.y + _orb_num_font.size * 0.35)
	draw_string(_orb_num_font, pos, text, col)


# 两个球共用的黄铜托座：地影 + 沿球底伸出的金爪 + 底座与宝石。
func _draw_orb_px_base(c):
	var cell = float(PX_ORB_CELL)
	var dark = Color("5a3a1c")
	var mid = Color("b07f3c")
	var light = Color("e6be6a")
	var hi = Color("fbe7ad")

	# 地面投影：多行像素横条，越往下越宽、越淡，暖褐色不压暗。
	var widths = [72.0, 84.0, 94.0, 88.0, 80.0, 74.0]
	for k in range(6):
		var w = widths[k]
		draw_rect(Rect2(round((c.x - w * 0.5) / cell) * cell,
			c.y + 58.0 + float(k) * cell, w, cell),
			Color(0.16, 0.11, 0.06, 0.20 - float(k) * 0.03))

	# 金爪：贴着球底轮廓向两侧各伸出。
	for k in range(8):
		var y = c.y + 36.0 + float(k) * cell
		var dy = y + cell * 0.5 - c.y
		var hw = sqrt(max(0.0, ORB_RADIUS * ORB_RADIUS - dy * dy))
		var col = mid
		if k == 0:
			col = light
		elif k >= 5:
			col = dark
		draw_rect(Rect2(round((c.x - hw - cell) / cell) * cell, y, cell * 2.0, cell), col)
		draw_rect(Rect2(round((c.x + hw - cell) / cell) * cell, y, cell * 2.0, cell), col)

	# 底座压住球底，中央嵌一颗宝石。
	draw_rect(Rect2(round((c.x - 32.0) / cell) * cell, c.y + 52.0, 64.0, cell), light)
	draw_rect(Rect2(round((c.x - 32.0) / cell) * cell, c.y + 54.0, 64.0, cell * 2.5), mid)
	draw_rect(Rect2(round((c.x - 28.0) / cell) * cell, c.y + 59.0, 56.0, cell * 1.5), dark)
	draw_rect(Rect2(round((c.x - 6.0) / cell) * cell, c.y + 55.0, 12.0, cell * 2.5), dark)
	draw_rect(Rect2(round((c.x - 4.0) / cell) * cell, c.y + 57.0, 8.0, cell * 1.5), light)
	draw_rect(Rect2(round((c.x - 2.0) / cell) * cell, c.y + 57.0, 4.0, cell), hi)

	# 左右两枚铆钉。
	draw_rect(Rect2(round((c.x - 46.0) / cell) * cell, c.y + 40.0, cell * 1.5, cell * 1.5), hi)
	draw_rect(Rect2(round((c.x + 42.0) / cell) * cell, c.y + 40.0, cell * 1.5, cell * 1.5), hi)


func _on_bestiary_pressed():
	EncyclopediaUI.open()


# 点击瓶身释放瓶能。和取水一样，只在自己的回合里可以操作。
func _on_power_pressed():
	if GS.turn_state != GS.TurnState.PLAYING_CARDS:
		Toast.show_message("等回到你的回合再释放瓶能。")
		return
	BottleManager.release_power()


func _on_orb_pressed():
	# 储水课只能往球里存水，不能提前把水取出来。
	if GS.tutorial_orb_storage_only():
		Toast.show_message("这一课只要把水存进水晶球。")
		return
	if GS.turn_state != GS.TurnState.PLAYING_CARDS:
		Toast.show_message("等回到你的回合再取水。")
		return
	if GS.hand == null or not is_instance_valid(GS.hand):
		return
	if GS.orb_water <= 0:
		Toast.show_message("水晶球里还没有水。")
		return
	if GS.orb_water - GS.orb_water_in_hand() <= 0:
		Toast.show_message("取出的水已经在手牌里了。")
		return
	GS.add_card_to_hand(GS.card_orb_water)
	Toast.show_message("从水晶球取出 1 点水。")


func _on_pause_pressed():
	var game = owner
	if game == null or get_tree().paused:
		return
	var menu = game.get_node_or_null("PauseMenu")
	if menu != null:
		menu.pause()


func _on_guide_pressed():
	var game = owner
	if game == null:
		return
	var guide = game.get_node_or_null("GuideBook")
	if guide == null:
		return
	guide.open(true)
	# 有新解锁的页时，直接翻到那一页，并收掉角标。
	if _new_guide_index >= 0:
		guide.select_chapter(_new_guide_index)
		_new_guide_index = -1
		if _guide_badge != null:
			_guide_badge.visible = false


func _on_guide_page_unlocked(index, title):
	_new_guide_index = index
	if _guide_badge != null:
		_guide_badge.visible = true
	Toast.show_message("手记更新：%s" % title)


# 强制阅读过的页不再算“未读”，供瓶碎过场收掉角标。
func mark_guide_read():
	_new_guide_index = -1
	if _guide_badge != null:
		_guide_badge.visible = false
