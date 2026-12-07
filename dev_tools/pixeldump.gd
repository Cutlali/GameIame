extends SceneTree

# 开发工具：把卡牌相关 SVG 烘成 PNG，交给外部脚本做像素化处理。
# 用法：Godot --no-window --path <project> --script res://dev_tools/pixeldump.gd

const OUT = "C:/Users/Citlali/Tianxi/9a56ab8a-6d2c-4cb2-85a6-9b9ae58a8d49/svgdump/"


func _init():
	var dir = Directory.new()
	dir.make_dir_recursive(OUT)
	var paths = []
	var idir = Directory.new()
	if idir.open("res://cards/icons") == OK:
		idir.list_dir_begin(true, true)
		var f = idir.get_next()
		while f != "":
			if f.ends_with(".svg"):
				paths.append("res://cards/icons/" + f)
			f = idir.get_next()
		idir.list_dir_end()
	for card in ["card1_mod", "card_attak", "card_seeds", "card_tank", "card_water"]:
		paths.append("res://cards/" + card + ".svg")
	for p in paths:
		var tex = load(p)
		if tex == null:
			print("MISSING ", p)
			continue
		var img = tex.get_data()
		var name = p.get_file().get_basename()
		img.save_png(OUT + name + ".png")
		print(name, " ", img.get_width(), "x", img.get_height())
	quit()
