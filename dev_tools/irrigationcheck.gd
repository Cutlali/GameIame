extends SceneTree

# 开发工具：灌溉卡 + 超长手牌滚动面板回归。
# 覆盖：
#   1. 灌溉在高级池、一次性，费用 5、每株 +2 水且不超上限；
#   2. 手牌 12 张时整理面板出现滚动，确认按钮仍在面板内且可点。
# 用法：
#   Godot --path <project> --user-dir rt_irrigation --script res://dev_tools/irrigationcheck.gd

var frames = 0
var started = false
var game = null
var gs = null
var gamedata = null
var run_stats = null
var hk = null
var problems = []

var stage = 0
var wait_at = 0
var plant_a = null
var plant_b = null
var spent_before = 0


func _init():
	OS.window_size = Vector2(1280, 720)
	get_root().get_node("Flags").skip_tutorial = true
	get_root().get_node("SaveGame").enabled = false
	gs = get_root().get_node("GS")
	gamedata = get_root().get_node("GameData")
	run_stats = get_root().get_node("RunStats")
	hk = get_root().get_node("HandKeepUI")


func _check(ok, msg):
	if not ok:
		problems.append(msg)


func _idle(_delta):
	frames += 1
	if not started:
		if frames < 3:
			return
		started = true
		game = load("res://Game.tscn").instance()
		get_root().add_child(game)
		stage = 1
		wait_at = frames + 12
		return

	if frames < wait_at:
		return

	match stage:
		1:
			_check_card()
			_water_all()
			stage = 2
			wait_at = frames + 8
		2:
			_panel_setup()
			stage = 3
			wait_at = frames + 30
		3:
			_panel_assert()
			_report()
			quit()


func _check_card():
	var irr = gs.card_by_id("irrigation")
	_check(irr != null, "irrigation card missing from registry")
	if irr != null:
		_check(irr.cost == 5, "irrigation cost %d != 5" % irr.cost)
		_check(irr.quantity == 2, "irrigation water %d != 2" % irr.quantity)
		_check(irr.action == gs.Action.WATER_ALL, "irrigation action mismatch")
		_check(irr.transient, "irrigation should be one-shot")
	var in_high = false
	for e in gamedata.BOTTLE_POOLS["high"]:
		if String(e["id"]) == "irrigation":
			in_high = true
	_check(in_high, "irrigation missing from high pool")


func _make_plant(sid, water):
	var p = load("res://plants/plant1/Plant1.tscn").instance()
	p.species_id = sid
	p.mutation_rolled = true
	p.mutated = false
	game.get_node("TileMap").add_child(p)
	p.set_water(water)
	return p


func _water_all():
	plant_a = _make_plant("tomato", 1)
	plant_a.position = Vector2(-256, 0)
	plant_b = _make_plant("tomato", 6)
	plant_b.position = Vector2(0, 0)
	spent_before = run_stats.water_spent

	gs.cursor.water_all(gs.card_irrigation)

	_check(plant_a.water == 3, "plant A water %d != 3" % plant_a.water)
	_check(plant_b.water == 7, "plant B water %d != 7 (should clamp)" % plant_b.water)
	_check(run_stats.water_spent - spent_before == 3,
		"water spent %d != 3" % (run_stats.water_spent - spent_before))


func _panel_setup():
	var before = 0
	for c in gs.hand.get_children():
		if c.get("associated_card") != null:
			before += 1
	# 补到 16 张，覆盖 6 列 × 2 行之外、必须滚动的情况。
	for i in range(16 - before):
		gs.add_card_to_hand(gs.card_by_id("whack"))
	hk.open_panel()
	_check(hk._root.visible, "hand keep panel should open")
	_check(hk._cards.size() == 16, "panel should snapshot 16 cards, got %d" % hk._cards.size())


func _panel_assert():
	_check(hk._slot_buttons.size() == 16, "16 slots expected, got %d" % hk._slot_buttons.size())
	var bar = hk._scroll.get_v_scrollbar()
	_check(bar != null, "scroll container missing v scrollbar")
	if bar != null:
		_check(bar.max_value > bar.page, "16 cards should overflow the scroll area")
	var content_h = hk._grid.rect_size.y
	var view_h = hk._scroll.rect_size.y
	_check(content_h > view_h + 1, "grid %.0f should be taller than view %.0f" % [content_h, view_h])
	var srect = hk._scroll.get_global_rect()
	var crect = hk._confirm_button.get_global_rect()
	_check(crect.position.y >= srect.position.y + srect.size.y - 2,
		"confirm button overlaps the scroll area")
	_check(crect.end.y <= hk._panel.get_global_rect().end.y + 1,
		"confirm button sticks out of the panel")
	_check(hk._confirm_button.is_visible_in_tree(), "confirm button not visible")

	# 滚动到中段，确认内容真的动了。
	hk._scroll.scroll_vertical = 60
	_check(hk._scroll.scroll_vertical > 0, "scroll offset did not apply: %d" % hk._scroll.scroll_vertical)


func _report():
	if problems.empty():
		print("IRRIGATION CHECK OK")
	else:
		for p in problems:
			print("FAIL: " + p)
		print("IRRIGATION CHECK FAILED %d" % problems.size())
