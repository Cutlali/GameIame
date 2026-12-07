extends SceneTree

# 临时探针：1920x1080 下的游戏内布局与相机取景。

var frames = 0
var game = null


func _init():
	OS.window_size = Vector2(1920, 1080)


func _idle(_delta):
	frames += 1
	if frames == 3:
		get_root().get_node("Flags").skip_tutorial = true
		game = load("res://Game.tscn").instance()
		get_root().add_child(game)
		return false
	if frames == 90:
		var img = get_root().get_texture().get_data()
		img.flip_y()
		img.save_png("D:/GameTool/Godot/probe_1920.png")
		print("probe saved")
		quit()
	return false