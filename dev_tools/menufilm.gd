extends SceneTree

# 临时验收：连续截两张主菜单，确认氛围层确实在动。
# 用法：Godot --no-window --fixed-fps 60 --path <project> --script res://dev_tools/menufilm.gd

var frames = 0
var shot_a = false
var shot_b = false
var menu = null


func _init():
	OS.window_size = Vector2(1080, 800)
	menu = load("res://MainMenu.tscn").instance()
	get_root().add_child(menu)


func _idle(_delta):
	frames += 1
	if frames == 80:
		_shot("D:/GameTool/Godot/menu_anim_a.png")
		shot_a = true
	if frames == 140:
		_shot("D:/GameTool/Godot/menu_anim_b.png")
		shot_b = true
		print("saved menu_anim_a.png + menu_anim_b.png")
		quit()


func _shot(path):
	var img = get_root().get_texture().get_data()
	img.flip_y()
	img.save_png(path)
