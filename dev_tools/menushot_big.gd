extends SceneTree

# 临时验收：全屏 1920x1080 下的主菜单布局。
# 用法：Godot --no-window --fixed-fps 60 --path <project> --script res://dev_tools/menushot_big.gd

var start_ms = 0
var stage = 0
var menu = null


func _init():
	OS.window_size = Vector2(1920, 1080)
	start_ms = OS.get_ticks_msec()
	menu = load("res://MainMenu.tscn").instance()
	get_root().add_child(menu)


func _idle(_delta):
	if OS.get_ticks_msec() - start_ms < 700:
		return
	if stage == 0:
		stage = 1
		_shot("D:/GameTool/Godot/mainmenu_full.png")
		var sv = get_root().get_node("SaveGame")
		sv.enabled = true
		sv.has_save = true
		sv.discovered_ids = ["tomato", "sunflower", "wheat"]
		sv.parcels = [0, 1]
		sv.run = {"year": 2}
		menu._refresh_save_ui()
		start_ms = OS.get_ticks_msec()
		return
	if stage == 1 and OS.get_ticks_msec() - start_ms > 300:
		_shot("D:/GameTool/Godot/mainmenu_full_save.png")
		print("saved mainmenu_full.png + mainmenu_full_save.png")
		quit()


func _shot(path):
	var img = get_root().get_texture().get_data()
	img.flip_y()
	img.save_png(path)
