extends SceneTree

# 临时验收：暂停菜单 + 年终总结的新样式截图。
# 用法：Godot --no-window --fixed-fps 60 --path <project> --script res://dev_tools/uishot2.gd

var start_ms = 0
var game = null
var stage = 0
var yr = null


func _init():
	OS.window_size = Vector2(1080, 800)
	start_ms = OS.get_ticks_msec()


func _idle(_delta):
	var t = OS.get_ticks_msec() - start_ms
	if game == null and t >= 60:
		get_root().get_node("Flags").skip_tutorial = true
		game = load("res://Game.tscn").instance()
		get_root().add_child(game)
		return
	if game == null:
		return

	if stage == 0 and t >= 1600:
		game.get_node("PauseMenu").pause()
		stage = 1
		return
	if stage == 1 and t >= 2200:
		_shot("D:/GameTool/Godot/pause_new.png")
		game.get_node("PauseMenu").unpause()
		stage = 2
		return
	if stage == 2 and t >= 2500:
		yr = get_root().get_node("YearSummary")
		var season = get_root().get_node("Season")
		yr.show_summary(season.year, false)
		stage = 3
		return
	if stage == 3 and t >= 3200:
		_shot("D:/GameTool/Godot/year_new.png")
		print("saved pause_new.png + year_new.png")
		quit()


func _shot(path):
	var img = get_root().get_texture().get_data()
	img.flip_y()
	img.save_png(path)
