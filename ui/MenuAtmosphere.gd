extends Control

# 主菜单氛围层：铺在背景图之上、暗角之下。
# 背景本身固定不动，只在瓶口做动态：
#   - 从瓶口喷出的金绿星尘（主体）
#   - 上半天空的星光呼吸
#   - 偶尔划过的流星
# 背景图用"保持比例铺满"绘制，所以瓶口位置要按同样的裁切公式换算，
# 换分辨率时喷泉才会始终对在瓶口上。

const IMG_SIZE = Vector2(2816.0, 1584.0)
const MOUTH_IMG = Vector2(1062.0, 796.0)

var _t = 0.0
var _stars = []
var _sparks = []
var _spawn_acc = 0.0
var _shoot = null
var _shoot_wait = 6.0


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	randomize()

	for i in range(46):
		_stars.append({
			"x": randf(),
			"y": randf() * 0.52,
			"ph": randf() * TAU,
			"sp": 0.5 + randf() * 1.3,
			"sz": 2.0 if randf() < 0.72 else 3.0,
		})

	set_process(true)


func _mouth_pos():
	var s = rect_size
	var k = max(s.x / IMG_SIZE.x, s.y / IMG_SIZE.y)
	var off = (s - IMG_SIZE * k) * 0.5
	return off + MOUTH_IMG * k


func _new_spark():
	return {
		"x": rand_range(-2.5, 2.5),
		"y": rand_range(-3.0, 1.0),
		"vx": rand_range(-28.0, 28.0),
		"vy": -rand_range(45.0, 110.0),
		"life": 0.0,
		"max_life": rand_range(1.2, 2.2),
		"ph": randf() * TAU,
		"green": randf() < 0.30,
		"sz": 2.0 if randf() < 0.76 else 3.0,
	}


func _process(delta):
	_t += delta

	_spawn_acc += delta * 30.0
	while _spawn_acc >= 1.0:
		_spawn_acc -= 1.0
		if _sparks.size() < 120:
			_sparks.append(_new_spark())

	var alive = []
	for sp in _sparks:
		sp.life += delta
		sp.x += sp.vx * delta
		sp.y += sp.vy * delta
		sp.vx += sin(_t * 4.5 + sp.ph) * 16.0 * delta
		sp.vy -= 10.0 * delta
		if sp.life < sp.max_life:
			alive.append(sp)
	_sparks = alive

	if _shoot == null:
		_shoot_wait -= delta
		if _shoot_wait <= 0.0:
			_shoot = {
				"x": 0.18 + randf() * 0.52,
				"y": 0.04 + randf() * 0.16,
				"life": 0.0,
				"dur": 0.75 + randf() * 0.25,
			}
	else:
		_shoot.life += delta
		if _shoot.life > _shoot.dur:
			_shoot = null
			_shoot_wait = 8.0 + randf() * 10.0

	update()


func _draw():
	var s = rect_size
	if s.x <= 0.0 or s.y <= 0.0:
		return

	# 星光
	for st in _stars:
		var a = 0.22 + 0.42 * (0.5 + 0.5 * sin(_t * st.sp + st.ph))
		var sz = st.sz
		draw_rect(Rect2(round(st.x * s.x), round(st.y * s.y), sz, sz),
				Color(1.0, 0.97, 0.86, a))

	# 流星
	if _shoot != null:
		var f = _shoot.life / _shoot.dur
		var hx = (_shoot.x + 0.30 * f) * s.x
		var hy = (_shoot.y + 0.075 * f) * s.y
		var fade = sin(f * PI)
		for k in range(10):
			var t = float(k) / 9.0
			var px = hx - 0.085 * s.x * t
			var py = hy - 0.021 * s.y * t
			var a = fade * (1.0 - t) * 0.55
			draw_rect(Rect2(round(px), round(py), 2, 2),
					Color(1.0, 0.97, 0.85, a))
		draw_rect(Rect2(round(hx), round(hy), 3, 3), Color(1.0, 1.0, 0.94, fade))

	# 瓶口
	var mouth = _mouth_pos()
	var pulse = 0.6 + 0.4 * sin(_t * 3.1)
	draw_rect(Rect2(round(mouth.x) - 5, round(mouth.y) - 5, 10, 10),
			Color(1.0, 0.94, 0.66, 0.05 * pulse))
	draw_rect(Rect2(round(mouth.x) - 3, round(mouth.y) - 4, 6, 6),
			Color(1.0, 0.96, 0.74, 0.10 * pulse))
	draw_rect(Rect2(round(mouth.x) - 1, round(mouth.y) - 2, 2, 2),
			Color(1.0, 1.0, 0.90, 0.35 * pulse))

	# 瓶口喷出的星尘
	for sp in _sparks:
		var f = sp.life / sp.max_life
		var a = sin(f * PI)
		if a <= 0.01:
			continue
		var tw = 0.55 + 0.45 * sin(_t * 9.0 + sp.ph)
		var col = Color(0.72, 1.0, 0.68) if sp.green else Color(1.0, 0.90, 0.58)
		var px = mouth.x + sp.x
		var py = mouth.y + sp.y
		draw_rect(Rect2(round(px) - 1, round(py) - 1, 4, 4),
				Color(col.r, col.g, col.b, 0.10 * a * tw))
		draw_rect(Rect2(round(px), round(py), sp.sz, sp.sz),
				Color(col.r, col.g, col.b, 0.75 * a * tw))
