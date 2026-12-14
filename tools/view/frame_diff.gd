extends SceneTree
## Difference between two frames, ×8, in a picture; and the mean difference inside and outside a box.
## Usage: godot --headless -s tools/view/frame_diff.gd -- a.png b.png out.png [x,y,w,h]
func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var a: Image = Image.load_from_file(args[0])
	var b: Image = Image.load_from_file(args[1])
	var box: Rect2i = Rect2i()
	if args.size() > 3:
		var n: PackedStringArray = args[3].split(",")
		box = Rect2i(int(n[0]), int(n[1]), int(n[2]), int(n[3]))
	var out: Image = Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_RGB8)
	var inside: Vector2 = Vector2.ZERO
	var outside: Vector2 = Vector2.ZERO
	for y: int in range(0, a.get_height()):
		for x: int in range(0, a.get_width()):
			var d: float = (absf(a.get_pixel(x, y).r - b.get_pixel(x, y).r) + absf(a.get_pixel(x, y).g - b.get_pixel(x, y).g) + absf(a.get_pixel(x, y).b - b.get_pixel(x, y).b)) / 3.0
			out.set_pixel(x, y, Color(1, 1, 1) * minf(1.0, d * 8.0))
			if box.has_point(Vector2i(x, y)):
				inside += Vector2(d, 1)
			else:
				outside += Vector2(d, 1)
	out.save_png(args[2])
	print("inside %.4f outside %.4f" % [inside.x / maxf(1.0, inside.y), outside.x / maxf(1.0, outside.y)])
	quit()
