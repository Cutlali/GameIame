extends SceneTree

# 发牌规则回归：每轮 1 水 + 1 攻击（有虫时）+ 1 种子。
# 用法：Godot --headless --path <project> --user-dir rt_draw --script res://dev_tools/drawcheck.gd

var gs = null
var game = null
var dummy_enemy = null
var frames = 0
var problems = []
var stage = 0
var stage_ms = 0


func _init():
	OS.window_size = Vector2(1080, 800)
	var flags = get_root().get_node("Flags")
	flags.skip_tutorial = true
	var sv = get_root().get_node("SaveGame")
	sv.enabled = false
	gs = get_root().get_node("GS")
	game = load("res://Game.tscn").instance()
	get_root().add_child(game)
	stage_ms = OS.get_ticks_msec()


func _check(ok, msg):
	if not ok:
		problems.append(msg)


func _next(new_stage, wait_ms = 200):
	stage = new_stage
	stage_ms = OS.get_ticks_msec()


func _clear_hand():
	for c in gs.hand.get_children():
		gs.hand.remove_child(c)
		c.free()


func _cats():
	var out = []
	for c in gs.hand.get_children():
		var card = c.get("associated_card")
		if card != null:
			out.append(int(card.cat))
	return out


func _count_cat(cat):
	var n = 0
	for x in _cats():
		if x == cat:
			n += 1
	return n


func _idle(_delta):
	frames += 1
	if gs.hand == null or not is_instance_valid(gs.hand):
		return
	if OS.get_ticks_msec() - stage_ms < 200 and stage < 0:
		return

	if stage == 0:
		_check(gs.make_attack_card().cat == gs.CAT_ATK, "make_attack_card returned non-attack")
		# 200 次抽样：只出攻击牌，且绝不发献祭（那张要扣瓶血）。
		for i in range(200):
			var c = gs.make_attack_card()
			_check(c.cat == gs.CAT_ATK, "attack slot leaked cat %d" % c.cat)
			_check(c.id != "sacrifice", "attack slot must never deal sacrifice")
		# 第一年池子里只有 whack / kapow。
		var seen = {}
		for i in range(100):
			seen[gs.make_attack_card().id] = true
		_check(seen.size() >= 1, "year1 attack pool empty")
		print("attack pool year1: %s" % [seen.keys()])
		_next(1)

	elif stage == 1:
		# 场上有虫：每轮三张里必须同时有水、种子、攻击。
		_clear_hand()
		dummy_enemy = Node2D.new()
		dummy_enemy.add_to_group("Enemy")
		get_root().add_child(dummy_enemy)

		for i in range(60):
			_clear_hand()
			gs._deal_cards()
			_check(gs.hand.get_child_count() == 3, "with enemy: hand %d != 3" % gs.hand.get_child_count())
			_check(_count_cat(gs.CAT_WATER) >= 1, "with enemy: no water")
			_check(_count_cat(gs.CAT_SEED) >= 1, "with enemy: no seed")
			_check(_count_cat(gs.CAT_ATK) >= 1, "with enemy: no attack")
		_next(2)

	elif stage == 2:
		# 场上没有虫：中间那格回到随机，牌数仍是 3，水和种子照样保底。
		dummy_enemy.queue_free()
		dummy_enemy = null
		for i in range(60):
			_clear_hand()
			gs._deal_cards()
			_check(gs.hand.get_child_count() == 3, "no enemy: hand %d != 3" % gs.hand.get_child_count())
			_check(_count_cat(gs.CAT_WATER) >= 1, "no enemy: no water")
			_check(_count_cat(gs.CAT_SEED) >= 1, "no enemy: no seed")
		_next(3)

	elif stage == 3:
		_report()
		quit()
		return true

	return false


func _report():
	if problems.empty():
		print("DRAW CHECK OK")
	else:
		for p in problems:
			print("FAIL: " + p)
		print("DRAW CHECK FAILED %d" % problems.size())
