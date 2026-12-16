## A contact sheet of the frames of a movie (tools/movie.sh), to see a motion in one picture.
## "$GODOT" --headless --path game -s "$PWD/tools/view/sheet.gd" -- <movie dir> <out.png> <first> <last> [step=2] [columns=4] [width=480] [x,y,w,h crop]
## Each frame keeps its number in the top left corner (white square = 1 frame of 20 fps: count them).
extends SceneTree


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var dir: String = args[0]
	var first: int = int(args[2])
	var last: int = int(args[3])
	var step: int = int(args[4]) if args.size() > 4 else 2
	var columns: int = int(args[5]) if args.size() > 5 else 4
	var width: int = int(args[6]) if args.size() > 6 else 480
	var crop: Rect2i = Rect2i()
	if args.size() > 7:
		var p: PackedStringArray = args[7].split(",")
		crop = Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3]))
	var frames: Array[Image] = []
	var numbers: Array[int] = []
	for n: int in range(first, last + 1, step):
		var image: Image = Image.load_from_file("%s/f%08d.png" % [dir, n])
		if image == null:
			continue
		if crop.size != Vector2i.ZERO:
			image = image.get_region(crop)
		image.resize(width, roundi(width * float(image.get_height()) / image.get_width()))
		frames.append(image)
		numbers.append(n)
	if frames.is_empty():
		printerr("no frames")
		quit(1)
		return
	var cell: Vector2i = frames[0].get_size()
	var rows: int = ceili(frames.size() / float(columns))
	var sheet: Image = Image.create(cell.x * columns, cell.y * rows, false, Image.FORMAT_RGB8)
	for i: int in frames.size():
		var at: Vector2i = Vector2i(i % columns * cell.x, i / columns * cell.y)
		frames[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, cell), at)
		# The frame number in binary, 8 squares: white is 1.
		for bit: int in 8:
			var on: bool = numbers[i] & (1 << (7 - bit)) != 0
			sheet.fill_rect(Rect2i(at + Vector2i(4 + bit * 9, 4), Vector2i(7, 7)), Color.WHITE if on else Color(0.15, 0.15, 0.15))
	sheet.save_png(args[1])
	print("%s: %d frames (%d to %d)" % [args[1], frames.size(), numbers[0], numbers[-1]])
	quit()
