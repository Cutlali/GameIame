extends SceneTree

# 开发工具：截取"开垦农田"UI 的三个状态。
# 1) 右下角开垦按钮  2) 放置模式可垦绿框  3) 压在已有农田上的红框
# 用法：Godot --no-window --fixed-fps 60 --path <project> --script res://dev_tools/farmshot_ui.gd

const OUT_DIR = "D:/GameTool/Godot/"
const GREEN_CELL = Vector2(0, -3)
const BLOCKED_CELL = Vector2(-2, -3)

var game = null
var frames = 0
var stage = 0
var wait_until = 0
var gs = null
var ui = null
var tm = null


func _init():
	var flags = get_root().get_node_or_null("Flags")
	if flags != null:
		flags.skip_tutorial = true
	game = load("res://Game.tscn").instance()
	get_root().add_child(game)


func _shot(name):
	var img = get_root().get_texture().get_data()
	img.flip_y()
	img.save_png(OUT_DIR + name + ".png")
	print("saved " + name + ".png")


func _idle(_delta):
	frames += 1
	if frames < 20:
		return false
	if OS.get_ticks_msec() < wait_until:
		return false

	match stage:
		0:
			gs = get_root().get_node("GS")
			ui = get_root().get_node("FarmChoiceUI")
			tm = gs.tilemap
			gs.queue_farm_choice()
			stage = 1
			wait_until = OS.get_ticks_msec() + 250
		1:
			_shot("farm_ui_button")
			ui.start_placement()
			stage = 2
			wait_until = OS.get_ticks_msec() + 250
		2:
			tm.plot_ghost.set_process(false)
			tm._ghost_origin = GREEN_CELL
			tm.plot_ghost.update()
			stage = 3
			wait_until = OS.get_ticks_msec() + 150
		3:
			_shot("farm_ui_placement")
			tm._ghost_origin = BLOCKED_CELL
			tm.plot_ghost.update()
			stage = 4
			wait_until = OS.get_ticks_msec() + 150
		4:
			_shot("farm_ui_blocked")
			print("saved farm_ui_button / farm_ui_placement / farm_ui_blocked")
			quit()

	return false
