extends SceneTree

# 临时工具：连续截 6 帧（每 12 帧一张），拼成胶片看水晶球/魔力球的实际运动。

const OUT = "C:/Users/Citlali/Tianxi/9a56ab8a-6d2c-4cb2-85a6-9b9ae58a8d49/"

var frames = 0
var started = false
var game = null
var gs = null
var shots = 0
var next_at = 0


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
		gs.orb_water = 5
		gs.energy = 5
		next_at = frames + 60
		return

	if frames < next_at:
		return

	_shot("film_" + str(shots))
	shots += 1
	if shots >= 6:
		quit()
		return
	next_at = frames + 12


func _shot(name):
	var img = get_root().get_texture().get_data()
	img.flip_y()
	img.save_png(OUT + name + ".png")
	print("saved " + name + ".png")
