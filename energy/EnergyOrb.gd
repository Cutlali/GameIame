extends Node2D

# 魔力球：和水晶球同一套黄铜托座，球体是淡紫色玻璃里一团缓慢旋转的魔力。
# 用 2px 细网格绘制，读数用清晰字体，整体更细腻不粗糙。
# 原来的玫瑰状贴图节点全部保留但隐藏，读数仍由 GS.energy 驱动。

const RADIUS = 56.0
const CENTER = Vector2(0, 9)

const PX_CELL = 2
const PX_GRID = 57
const PX_HALF = 28.0

var energy_indicator
var _t = 0.0
var _tex = null
var _num_font: DynamicFont


func _ready():
	energy_indicator = GS.energy
	for child in get_children():
		if child is Sprite:
			child.visible = false
	var num = get_node_or_null("Num")
	if num != null:
		num.visible = false
	_num_font = DynamicFont.new()
	_num_font.font_data = load("res://fonts/SimHei.ttf")
	_num_font.size = 36
	_num_font.outline_size = 4
	_num_font.outline_color = Color(1.0, 0.99, 0.96, 0.95)
	_tex = _build_texture()
	update()


func _physics_process(delta):
	_t += delta
	energy_indicator += (GS.energy - energy_indicator) * 0.2
	update()


func _build_texture():
	var img = Image.new()
	img.create(PX_GRID, PX_GRID, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.lock()

	# 淡紫色玻璃，边缘是柔和灰紫而不是近黑，整体明亮通透。
	var magic = [Color("8f7a9e"), Color("b9a3cb"), Color("d6c3e6"),
		Color("e9dbf4"), Color("f7eefc"), Color("fdf7ee")]
	for j in range(PX_GRID):
		for i in range(PX_GRID):
			var dx = float(i) - PX_HALF
			var dy = float(j) - PX_HALF
			var d = sqrt(dx * dx + dy * dy)
			if d > 28.8:
				continue
			if d > 26.2:
				var oc = magic[0]
				if dx + dy < -30.0:
					oc = magic[3]
				img.set_pixel(i, j, oc)
				continue
			var nx = dx / 28.0
			var ny = dy / 28.0
			var nz = sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
			var lam = nx * -0.42 + ny * -0.56 + nz * 0.71
			var t01 = clamp(0.10 + 0.60 * nz * nz + 0.12 * lam, 0.0, 1.0)
			var gi = int(clamp(floor(t01 * 6.0), 0.0, 5.0))
			# 两条反向的静态旋臂：亮带提亮、暗带压暗，让球体有魔力涡流。
			if d > 5.2:
				var theta = atan2(dy, dx)
				var sw = sin(2.0 * theta - d * 0.41)
				if sw > 0.45:
					gi = min(5, gi + 1)
				elif sw < -0.45:
					gi = max(0, gi - 1)
			if d > 20.0:
				gi = max(0, gi - 1)
			if d > 24.0:
				gi = max(0, gi - 2)
			img.set_pixel(i, j, magic[gi])

	# 左上玻璃高光，右下一点冷反光。
	img.set_pixel(18, 12, Color("fffdf6"))
	img.set_pixel(20, 12, Color("f7e6f2"))
	img.set_pixel(18, 14, Color("f7e6f2"))
	img.set_pixel(16, 10, Color("d9c3e4"))
	img.set_pixel(38, 40, Color("a98fb8"))
	img.set_pixel(40, 38, Color("a98fb8"))

	img.unlock()
	img.resize(PX_GRID * PX_CELL, PX_GRID * PX_CELL, Image.INTERPOLATE_NEAREST)
	var tex = ImageTexture.new()
	tex.create_from_image(img, 0)
	return tex


func _draw():
	var c = CENTER
	var value = int(round(energy_indicator))
	var half = float(PX_GRID) * float(PX_CELL) * 0.5
	draw_texture(_tex, c - Vector2(half, half))

	if value > 0:
		_draw_arms(c)
		_draw_sparks(c)

	var num_col = Color(0.35, 0.22, 0.44) if value > 0 else Color(0.55, 0.50, 0.57)
	_draw_number(String(value), c + Vector2(0, 1), num_col)

	_draw_base(c)


# 两条缓慢反向旋转的魔力螺旋，用 2px 薄光带绘制，叠在静态球体上形成流动感。
func _draw_arms(c):
	# 偏移相对球心，扣半格让方块落格（贴图中心格对齐到 c）。
	var cell = float(PX_CELL)
	var origin = c - Vector2(cell * 0.5, cell * 0.5)
	for arm in range(2):
		var phase = _t * 1.0 + float(arm) * PI
		var col = Color(1.0, 0.99, 0.95, 0.55) if arm == 0 else Color(0.50, 0.32, 0.64, 0.42)
		for s in range(110):
			var f = float(s) / 109.0
			var rad = 3.0 + f * 21.0
			var ang = phase + f * 4.6
			var gx = round(cos(ang) * rad)
			var gy = round(sin(ang) * rad)
			draw_rect(Rect2(origin.x + gx * cell, origin.y + gy * cell, cell, cell), col)


# 两颗绕圈的小星点，闪一下。
func _draw_sparks(c):
	var origin = c - Vector2(float(PX_CELL) * 0.5, float(PX_CELL) * 0.5)
	for i in range(2):
		var ang = -_t * 1.8 + float(i) * PI
		var gx = round(cos(ang) * 12.0)
		var gy = round(sin(ang) * 12.0)
		var tw = 0.5 + 0.5 * sin(_t * 5.0 + float(i) * 2.0)
		draw_rect(Rect2(origin.x + gx * PX_CELL, origin.y + gy * PX_CELL,
			PX_CELL, PX_CELL), Color(1.0, 0.97, 1.0, 0.70 * tw))


# 黄铜托座：地影 + 沿球底伸出的金爪 + 底座与宝石。
func _draw_base(c):
	var cell = float(PX_CELL)
	var dark = Color("5a3a1c")
	var mid = Color("b07f3c")
	var light = Color("e6be6a")
	var hi = Color("fbe7ad")

	var widths = [72.0, 84.0, 94.0, 88.0, 80.0, 74.0]
	for k in range(6):
		var w = widths[k]
		draw_rect(Rect2(round((c.x - w * 0.5) / cell) * cell,
			c.y + 58.0 + float(k) * cell, w, cell),
			Color(0.16, 0.11, 0.06, 0.20 - float(k) * 0.03))

	for k in range(8):
		var y = c.y + 36.0 + float(k) * cell
		var dy = y + cell * 0.5 - c.y
		var hw = sqrt(max(0.0, RADIUS * RADIUS - dy * dy))
		var col = mid
		if k == 0:
			col = light
		elif k >= 5:
			col = dark
		draw_rect(Rect2(round((c.x - hw - cell) / cell) * cell, y, cell * 2.0, cell), col)
		draw_rect(Rect2(round((c.x + hw - cell) / cell) * cell, y, cell * 2.0, cell), col)

	draw_rect(Rect2(round((c.x - 32.0) / cell) * cell, c.y + 52.0, 64.0, cell), light)
	draw_rect(Rect2(round((c.x - 32.0) / cell) * cell, c.y + 54.0, 64.0, cell * 2.5), mid)
	draw_rect(Rect2(round((c.x - 28.0) / cell) * cell, c.y + 59.0, 56.0, cell * 1.5), dark)
	draw_rect(Rect2(round((c.x - 6.0) / cell) * cell, c.y + 55.0, 12.0, cell * 2.5), dark)
	draw_rect(Rect2(round((c.x - 4.0) / cell) * cell, c.y + 57.0, 8.0, cell * 1.5), light)
	draw_rect(Rect2(round((c.x - 2.0) / cell) * cell, c.y + 57.0, 4.0, cell), hi)

	draw_rect(Rect2(round((c.x - 46.0) / cell) * cell, c.y + 40.0, cell * 1.5, cell * 1.5), hi)
	draw_rect(Rect2(round((c.x + 42.0) / cell) * cell, c.y + 40.0, cell * 1.5, cell * 1.5), hi)


# 球心读数用清晰字体绘制。
func _draw_number(text, center, col):
	var sz = _num_font.get_string_size(text)
	var pos = Vector2(center.x - sz.x * 0.5, center.y + _num_font.size * 0.35)
	draw_string(_num_font, pos, text, col)
