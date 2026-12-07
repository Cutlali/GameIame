extends SceneTree

# 开发工具：左下角水晶球 / 魔力球的验收截图。
# 用法：
#   Godot --no-window --path <project> --user-dir rt_orbshot --script res://dev_tools/orbshot.gd

const OUT = "C:/Users/Citlali/Tianxi/9a56ab8a-6d2c-4cb2-85a6-9b9ae58a8d49/"

var frames = 0
var started = false
var game = null
var gs = null
var stage = 0
var wait_at = 0


func _init():
	OS.window_size = Vector2(1080, 800)
	get_root().get_node("Flags").skip_tutorial = true
	get_root().get_node("SaveGame").enabled = false
	gs = get_root().get_node("GS")


func _idle(_delta):
	frames += 1
	if not started:
		if frames < 3:
			return
		started = true
		game = load("res://Game.tscn").instance()
		get_root().add_child(game)
		stage = 1
		wait_at = frames + 70
		return

	if frames < wait_at:
		return

	match stage:
		1:
			_shot("orb_empty")
			gs.orb_water = 5
			gs.energy = 5
			stage = 2
			wait_at = frames + 40
		2:
			_shot("orb_full")
			quit()


func _shot(name):
	var img = get_root().get_texture().get_data()
	img.flip_y()
	img.save_png(OUT + name + ".png")
	print("saved " + name + ".png")
