extends SceneTree

# 开发工具：结局播完后"继续农场"必须还能正常游玩。
# 走一遍 结局触发 → 落盘 → 模拟重启 → 继续农场：
#   · 存档里不再保留奇迹之种植物，ending_seen 记下来了
#   · 继续进来后 ending_started 已复位，回合状态回到 PLAYING_CARDS
#   · 不会再被塞一颗奇迹之种，结束回合有反应
# 用独立 user 目录跑，不碰真实存档：
#   Godot --path <project> --user-dir rt_endingcontinue --script res://dev_tools/endingcontinuecheck.gd

var frames = 0
var started = false
var stage = 0
var wait_until = 0
var failures = []

var gs = null
var game = null
var sv = null
var enc = null
var scene_trans = null
var bottle = null


func _init():
	OS.window_size = Vector2(960, 700)


func _idle(_delta):
	frames += 1
	if not started:
		if frames < 3:
			return
		started = true
		gs = get_root().get_node("GS")
		sv = get_root().get_node("SaveGame")
		enc = get_root().get_node("Encyclopedia")
		scene_trans = get_root().get_node("SceneTransitions")
		bottle = get_root().get_node("BottleManager")
		sv.enabled = true
		sv.start_new()
		get_root().get_node("Flags").skip_tutorial = true
		stage = 0
		wait_until = OS.get_ticks_msec() + 200
		return

	if frames < 30:
		return
	if OS.get_ticks_msec() < wait_until:
		return
	if OS.get_ticks_msec() > 30000:
		print("ENDING CONTINUE TIMEOUT stage=", stage)
		quit()
		return

	match stage:
		0:
			game = load("res://Game.tscn").instance()
			get_root().add_child(game)
			stage = 1
			wait_until = OS.get_ticks_msec() + 600
		1:
			_start_ending_and_save()
			stage = 2
			wait_until = OS.get_ticks_msec() + 300
		2:
			_check_saved_state()
			# 模拟关掉程序：清场景 + 单例回到初始态
			if game != null and is_instance_valid(game):
				game.queue_free()
			gs.reset_all_state()
			stage = 3
			wait_until = OS.get_ticks_msec() + 300
		3:
			# 模拟重新打开：读档 + 继续农场
			sv.load_save()
			if not sv.has_save:
				_fail("continue: no save found")
			sv.apply_meta()
			game = load("res://Game.tscn").instance()
			get_root().add_child(game)
			stage = 4
			wait_until = OS.get_ticks_msec() + 900
		4:
			_check_continue_playable()
			_report()
			quit()


func _start_ending_and_save():
	# 图鉴集齐，种下终局植物并让它直接进结局（和真实流程一样走 popup_menu）。
	for id in get_root().get_node("GameData").all_entry_ids():
		enc.discovered[id] = true
	var plant = load("res://plants/finalseed/FinalSeed.tscn").instance()
	plant.is_final_plant = true
	plant.species_id = "final_seed"
	game.get_node("TileMap").add_child(plant)
	plant.position = Vector2(0, 0)
	gs.ending_started = false
	plant.popup_menu()
	# 测试里不让画面真的切到结局，只要 start_ending 的存档动作。
	scene_trans.get_node("AnimationPlayer").stop(true)
	scene_trans.next = null
	if not gs.ending_started:
		_fail("ending did not start from final plant")
	if not gs.ending_seen:
		_fail("ending_seen should be set when the ending starts")


func _check_saved_state():
	var f = File.new()
	if f.open(sv.SAVE_PATH, File.READ) != OK:
		_fail("save file missing after ending")
		return
	var parsed = JSON.parse(f.get_as_text())
	f.close()
	if parsed.error != OK or typeof(parsed.result) != TYPE_DICTIONARY:
		_fail("save file is not valid JSON")
		return
	var data = parsed.result
	if not bool(data.get("ending_seen", false)):
		_fail("save should record ending_seen")
	var plants = data.get("run", {}).get("plants", [])
	for p in plants:
		if int(p.get("final", 0)) == 1:
			_fail("final plant should not be saved after the ending")


func _check_continue_playable():
	if gs.ending_started:
		_fail("ending_started should be cleared on continue")
	if not gs.ending_seen:
		_fail("ending_seen should survive the save round trip")
	if gs.turn_state != gs.TurnState.PLAYING_CARDS:
		_fail("turn_state should be PLAYING_CARDS on continue, got %d" % gs.turn_state)
	for p in get_nodes_in_group("Plant"):
		if is_instance_valid(p) and p.get("is_final_plant"):
			_fail("final plant should not reappear after the ending")
	if gs.maybe_grant_final_seed(false):
		_fail("final seed should not be granted again after the ending")
	# 结束回合要有反应：进入结算，或田地空空时当场结算并发下一轮。
	var season = get_root().get_node("Season")
	var before = int(season.year) * 100 + int(season.round_in_year)
	gs.end_turn()
	if gs.turn_state == gs.TurnState.UPDATING:
		pass
	elif gs.turn_state == gs.TurnState.PLAYING_CARDS \
			and int(season.year) * 100 + int(season.round_in_year) != before:
		pass
	else:
		_fail("end turn should start processing after the ending, got %d" % gs.turn_state)


func _fail(message):
	failures.append(message)


func _report():
	if failures.empty():
		print("ENDING CONTINUE CHECK OK")
	else:
		for f in failures:
			print("FAIL: " + f)
		print("ENDING CONTINUE CHECK FAILED")