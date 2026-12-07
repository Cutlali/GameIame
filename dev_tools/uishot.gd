extends SceneTree

# 开发工具：结束回合按钮与整理手牌面板的验收截图。
# 用法：
#   Godot --no-window --path <project> --user-dir rt_uishot --script res://dev_tools/uishot.gd

const OUT = "C:/Users/Citlali/Tianxi/9a56ab8a-6d2c-4cb2-85a6-9b9ae58a8d49/"

var frames = 0
var started = false
var game = null
var gs = null
var hk = null
var stage = 0
var wait_at = 0


func _init():
	OS.window_size = Vector2(1280, 720)
	get_root().get_node("Flags").skip_tutorial = true
	get_root().get_node("SaveGame").enabled = false
	gs = get_root().get_node("GS")
	hk = get_root().get_node("HandKeepUI")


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
			_shot("ui_endturn")
			var before = 0
			for c in gs.hand.get_children():
				if c.get("associated_card") != null:
					before += 1
			for i in range(16 - before):
				gs.add_card_to_hand(gs.card_by_id("whack"))
			hk.open_panel()
			stage = 2
			wait_at = frames + 30
		2:
			_shot("ui_handkeep")
			quit()


func _shot(name):
	var img = get_root().get_texture().get_data()
	img.flip_y()
	img.save_png(OUT + name + ".png")
	print("saved " + name + ".png")
