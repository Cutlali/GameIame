extends SceneTree

# 开发工具：60 秒演示视频的"导演"脚本。
# 主菜单 → 淡入游戏 → 种植/浇水/打虫 → 结束回合收获 → 开垦新田 → 年终 → 片尾字卡。
# 逐帧抓 1920x1080 PNG 到 demo_frames/，再用 ffmpeg 配乐合成。
# 用法：Godot --no-window --fixed-fps 30 --path <project> --script res://dev_tools/demo_director.gd

const FPS = 30
const OUT_DIR = "D:/GameTool/Godot/demo_frames/"
const CAPTURE = true

var f = 0
var cap_idx = 0
var menu = null
var game = null
var gs = null
var season = null
var tm = null
var farm_ui = null
var harvest = null
var ency = null
var ency_data = null
var ys = null
var save = null
var cam = null
var plant = null
var seed_a = null
var seed_b = null
var hover_card = null
var cam_pos = Vector2.ZERO
var cam_zoom = 1.3

var fade_rect = null
var outro = null
var outro_box = null

func _init():
	OS.window_size = Vector2(1920, 1080)
	var d = Directory.new()
	d.make_dir_recursive(OUT_DIR.rstrip("/"))

func _setup():
	var root = get_root()
	save = root.get_node_or_null("SaveGame")
	if save != null:
		save.enabled = false
	gs = root.get_node("GS")
	season = root.get_node("Season")
	tm = root.get_node("GS").tilemap
	farm_ui = root.get_node("FarmChoiceUI")
	harvest = root.get_node("HarvestManager")
	ency = root.get_node("EncyclopediaUI")
	ency_data = root.get_node("Encyclopedia")
	ys = root.get_node("YearSummary")
	var flags = root.get_node("Flags")
	flags.skip_tutorial = true
	_build_overlays(root)
	menu = load("res://MainMenu.tscn").instance()
	root.add_child(menu)

func _build_overlays(root):
	var layer = CanvasLayer.new()
	layer.layer = 300
	root.add_child(layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 1)
	fade_rect.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	fade_rect.rect_size = Vector2(1920, 1080)
	layer.add_child(fade_rect)

	outro = CanvasLayer.new()
	outro.layer = 301
	root.add_child(outro)
	outro_box = Control.new()
	outro_box.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	outro_box.modulate = Color(1, 1, 1, 0)
	outro.add_child(outro_box)
	var bg = TextureRect.new()
	bg.texture = load("res://ui/menu/menu_bg_v2.jpg")
	bg.expand = true
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	outro_box.add_child(bg)
	var dim = ColorRect.new()
	dim.color = Color(0.04, 0.032, 0.024, 0.74)
	dim.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	outro_box.add_child(dim)
	var tf = DynamicFont.new()
	tf.font_data = load("res://fonts/SimHei.ttf")
	tf.size = 96
	tf.outline_size = 6
	tf.outline_color = Color(0.06, 0.04, 0.02, 0.9)
	_add_label("奇迹之种", tf, Color(0.96, 0.91, 0.81), 250, 200)
	var sf = DynamicFont.new()
	sf.font_data = load("res://fonts/SimHei.ttf")
	sf.size = 28
	_add_label("四季轮转 · 瓶中有光", sf, Color(0.86, 0.78, 0.64), 455, 60)
	var uf = DynamicFont.new()
	uf.font_data = load("res://fonts/SimHei.ttf")
	uf.size = 24
	_add_label("在线试玩    citlaliloveer-seed-of-wonders.ms.show", uf, Color(0.93, 0.87, 0.75), 610, 50)
	var hf = DynamicFont.new()
	hf.font_data = load("res://fonts/SimHei.ttf")
	hf.size = 18
	_add_label("浏览器直接游玩 · P / ESC 暂停 · 种下四季的第一颗种子", hf, Color(0.72, 0.64, 0.52), 690, 40)
	outro.visible = false

func _add_label(text, font, color, y, h):
	var l = Label.new()
	l.text = text
	l.align = Label.ALIGN_CENTER
	l.valign = Label.VALIGN_CENTER
	l.rect_position = Vector2(0, y)
	l.rect_size = Vector2(1920, h)
	l.add_font_override("font", font)
	l.add_color_override("font_color", color)
	outro_box.add_child(l)

func _swap_to_game():
	if menu != null:
		menu.queue_free()
		menu = null
	game = load("res://Game.tscn").instance()
	get_root().add_child(game)
	tm = gs.tilemap
	cam = gs.camera
	if cam != null:
		cam_pos = cam.global_position
		cam_zoom = cam.zoom.x
	if gs.cursor != null:
		gs.cursor.visible = false

func _find_card(action):
	if gs == null or gs.hand == null:
		return null
	for c in gs.hand.get_children():
		if is_instance_valid(c) and c.associated_card != null \
				and c.associated_card.action == action and c.state == 0:
			return c
	return null

func _hover_card(action):
	hover_card = _find_card(action)
	if hover_card != null:
		hover_card.hover()

func _release_hover():
	if hover_card != null and is_instance_valid(hover_card):
		hover_card.release()
	hover_card = null

func _curate_hand():
	gs.hand.clear_hand()
	seed_a = gs.make_seed_card()
	gs.add_card_to_hand(seed_a)
	gs.add_card_to_hand(gs.card_free_1x1_water)
	gs.add_card_to_hand(gs.card_buy_1x1_water)
	gs.add_card_to_hand(gs.card_small_attack)
	seed_b = gs.make_seed_card()
	gs.add_card_to_hand(seed_b)
	ency_data.reset_all()
	print("curated hand: ", seed_a.species_id, " / ", seed_b.species_id)

func _plant_seed():
	var c = _find_card(gs.Action.PLANT)
	if c == null:
		print("no seed card")
		return
	gs.cursor.set_physics_process(false)
	gs.cursor.position = Vector2(-2, -3) * 128
	c.play_self()
	plant = gs.get_plant_at_map_lcoord(gs.cursor.position)
	if plant != null:
		print("planted ", plant.species_id)
	cam_pos = Vector2(-192, -384)
	cam_zoom = 1.0

func _play_water():
	var c = _find_card(gs.Action.WATER)
	if c == null or plant == null or not is_instance_valid(plant):
		return
	gs.cursor.position = plant.position
	c.play_self()
	print("water ", plant.water, " frame ", plant.get_node("Plant").frame)

func _ensure_growth():
	if plant != null and is_instance_valid(plant) and not plant.is_mature():
		plant.advance_growth(99)

func _spawn_bug():
	var bug = gs.spawn_bug_lcoord(Vector2(-3, -3) * 128)
	if bug != null:
		bug.spawn_now()

func _play_attack():
	var c = _find_card(gs.Action.ATTACK)
	if c == null:
		print("no attack card")
		return
	gs.cursor.position = Vector2(-3, -3) * 128
	c.play_self()
	print("attack played")

func _end_turn():
	if gs.turn_state == gs.TurnState.PLAYING_CARDS:
		gs.end_turn()
		print("end turn")

func _sample_harvest():
	if harvest._root != null and harvest._root.visible:
		harvest._on_sample_pressed()
		print("harvest sampled")

func _open_bestiary():
	ency.open()

func _close_bestiary():
	ency.close()

func _queue_farm():
	cam_pos = Vector2.ZERO
	cam_zoom = 1.3
	gs.queue_farm_choice()
	print("farm quota ", gs.farm_quota)

func _start_placement():
	farm_ui.start_placement()
	if tm.plot_ghost != null:
		tm.plot_ghost.set_process(false)
		tm._ghost_origin = Vector2(0, -3)
		tm.plot_ghost.update()

func _claim_plot():
	tm.claim_plot(Vector2(0, -3))
	print("plantable now ", tm.count_plantable())

func _year_summary():
	season.round_in_year = 24
	season.advance_round()

func _close_year():
	if ys._root != null and ys._root.visible:
		ys._on_button_pressed()

func _hero_plants():
	gs.cursor.position = Vector2(0, -3) * 128
	gs.cursor.new_plant(seed_a)
	var p1 = gs.get_plant_at_map_lcoord(Vector2(0, -3) * 128)
	if p1 != null:
		p1.set_water(4)
		p1.advance_growth(2)
	gs.cursor.position = Vector2(0, -2) * 128
	gs.cursor.new_plant(seed_b)
	var p2 = gs.get_plant_at_map_lcoord(Vector2(0, -2) * 128)
	if p2 != null:
		p2.set_water(6)
		p2.advance_growth(3)
	var b1 = gs.spawn_bug_lcoord(Vector2(1, -2) * 128)
	if b1 != null:
		b1.spawn_now()
	var b2 = gs.spawn_bug_lcoord(Vector2(1, -4) * 128)
	if b2 != null:
		b2.spawn_now()
	cam_pos = Vector2(40, -320)
	cam_zoom = 1.22

func _update_overlay():
	var a = 0.0
	if f <= 34:
		a = 1.0 - clamp(float(f - 4) / 30.0, 0.0, 1.0)
	elif f < 135:
		a = 0.0
	elif f < 155:
		a = float(f - 135) / 20.0
	elif f < 185:
		a = 1.0
	elif f < 205:
		a = 1.0 - float(f - 185) / 20.0
	elif f < 1425:
		a = 0.0
	elif f < 1455:
		a = float(f - 1425) / 30.0
	else:
		a = 1.0
	if fade_rect != null:
		fade_rect.color = Color(0, 0, 0, a)
	if outro != null and f >= 1455:
		outro.visible = true
		var ta = 0.0
		if f < 1490:
			ta = float(f - 1455) / 35.0
		elif f < 1645:
			ta = 1.0
		else:
			ta = 1.0 - clamp(float(f - 1645) / 35.0, 0.0, 1.0)
		outro_box.modulate = Color(1, 1, 1, ta)

func _capture():
	if not CAPTURE:
		return
	var img = get_root().get_texture().get_data()
	img.flip_y()
	img.save_png(OUT_DIR + "f_%05d.png" % cap_idx)

func _idle(_delta):
	f += 1

	if f == 4:
		_setup()
	elif f == 156:
		_swap_to_game()
	elif f == 200:
		_curate_hand()
	elif f == 215:
		_hover_card(gs.Action.PLANT)
	elif f == 250:
		_release_hover()
	elif f == 255:
		_hover_card(gs.Action.WATER)
	elif f == 290:
		_release_hover()
	elif f == 310:
		_plant_seed()
	elif f == 360:
		_play_water()
	elif f == 392:
		_play_water()
	elif f == 375 and plant != null and is_instance_valid(plant):
		plant.advance_growth(1)
	elif f == 405 and plant != null and is_instance_valid(plant):
		plant.advance_growth(1)
	elif f == 420:
		_ensure_growth()
	elif f == 445:
		_spawn_bug()
	elif f == 485:
		_play_attack()
	elif f == 540:
		_end_turn()
	elif f == 740:
		_sample_harvest()
	elif f == 780:
		_open_bestiary()
	elif f == 850:
		_close_bestiary()
	elif f == 875:
		_queue_farm()
	elif f == 960:
		_start_placement()
	elif f == 1040:
		_claim_plot()
	elif f == 1080:
		_year_summary()
	elif f == 1235:
		_close_year()
	elif f == 1255:
		_hero_plants()
	elif f == 1690:
		quit()
		return true

	if cam != null and is_instance_valid(cam):
		cam.global_position = cam.global_position.linear_interpolate(cam_pos, 0.06)
		cam.zoom = cam.zoom.linear_interpolate(Vector2(cam_zoom, cam_zoom), 0.06)

	_update_overlay()

	if f >= 5 and f < 1690:
		_capture()
		cap_idx += 1
		if cap_idx % 300 == 0:
			print("captured ", cap_idx, " frames")

	return false