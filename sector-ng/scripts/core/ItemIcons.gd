class_name ItemIcons
extends RefCounted

static var _cache := {}

static func get_icon(id: String) -> ImageTexture:
	if _cache.has(id):
		return _cache[id]
	var s := 48
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	match id:
		"sticks":
			_line(img, 9, 36, 37, 12, Color(0.55, 0.37, 0.21), 4)
			_line(img, 14, 40, 41, 20, Color(0.46, 0.30, 0.17), 3)
			_line(img, 24, 24, 30, 14, Color(0.58, 0.40, 0.23), 2)
		"cloth":
			_rect(img, 11, 14, 26, 20, Color(0.76, 0.74, 0.68))
			_rect(img, 14, 17, 20, 14, Color(0.66, 0.64, 0.58))
			_line(img, 11, 24, 37, 24, Color(0.50, 0.48, 0.44), 2)
			_line(img, 16, 14, 18, 34, Color(0.56, 0.54, 0.48), 1)
		"wood":
			_rect(img, 8, 16, 32, 16, Color(0.54, 0.36, 0.20))
			_rect(img, 8, 16, 32, 4, Color(0.66, 0.46, 0.28))
			_circle(img, 10, 24, 7, Color(0.74, 0.58, 0.38))
			_circle(img, 10, 24, 3, Color(0.52, 0.35, 0.20))
		"stone":
			_circle(img, 21, 28, 11, Color(0.56, 0.58, 0.60))
			_circle(img, 30, 24, 9, Color(0.68, 0.70, 0.72))
			_circle(img, 18, 23, 6, Color(0.74, 0.76, 0.78))
			_rect(img, 11, 33, 27, 4, Color(0.36, 0.38, 0.40))
		"adobe":
			_rect(img, 8, 22, 20, 12, Color(0.62, 0.32, 0.24))
			_rect(img, 20, 22, 20, 12, Color(0.54, 0.28, 0.21))
			_rect(img, 14, 12, 20, 12, Color(0.70, 0.38, 0.28))
			_rect(img, 14, 22, 20, 2, Color(0.34, 0.20, 0.16))
		"scrap":
			_circle(img, 24, 24, 12, Color(0.46, 0.50, 0.54))
			_circle(img, 24, 24, 5, Color(0.10, 0.12, 0.14, 0.9))
			for a in 6:
				var ang := float(a) * TAU / 6.0
				_circle(img, int(24 + cos(ang) * 13), int(24 + sin(ang) * 13), 3, Color(0.56, 0.60, 0.64))
		"axe":
			_line(img, 12, 39, 32, 13, Color(0.58, 0.38, 0.20), 4)
			_rect(img, 22, 8, 16, 12, Color(0.70, 0.74, 0.78))
			_rect(img, 34, 9, 5, 13, Color(0.88, 0.92, 0.96))
		"hammer":
			_rect(img, 21, 18, 6, 22, Color(0.58, 0.38, 0.20))
			_rect(img, 10, 9, 28, 11, Color(0.46, 0.50, 0.55))
			_rect(img, 10, 9, 28, 3, Color(0.74, 0.78, 0.82))
			_rect(img, 9, 10, 4, 9, Color(0.84, 0.87, 0.90))
			_rect(img, 35, 10, 4, 9, Color(0.32, 0.35, 0.39))
		"flag":
			_line(img, 13, 41, 13, 8, Color(0.62, 0.44, 0.26), 3)
			_rect(img, 15, 9, 22, 14, Color(0.88, 0.58, 0.20))
			_rect(img, 15, 9, 22, 4, Color(0.96, 0.72, 0.32))
		"bandage":
			_rect(img, 9, 14, 30, 20, Color(0.88, 0.90, 0.88))
			_rect(img, 21, 17, 6, 14, Color(0.82, 0.22, 0.20))
			_rect(img, 17, 21, 14, 6, Color(0.82, 0.22, 0.20))
		"barricade":
			_rect(img, 11, 10, 4, 30, Color(0.32, 0.34, 0.36))
			_rect(img, 33, 10, 4, 30, Color(0.32, 0.34, 0.36))
			_rect(img, 7, 14, 34, 6, Color(0.62, 0.42, 0.24))
			_rect(img, 7, 24, 34, 6, Color(0.54, 0.36, 0.20))
			_line(img, 10, 34, 38, 14, Color(0.72, 0.50, 0.30), 3)
		"adobe_wall":
			for row in 3:
				var y := 10 + row * 10
				var ox := 0 if (row % 2 == 0) else 5
				_rect(img, 6 + ox, y, 16, 8, Color(0.64, 0.34, 0.25))
				_rect(img, 24 + ox, y, 15 - ox, 8, Color(0.54, 0.28, 0.20))

	var tex := ImageTexture.create_from_image(img)
	_cache[id] = tex
	return tex

static func _rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y in range(maxi(0, y0), mini(img.get_height(), y0 + h)):
		for x in range(maxi(0, x0), mini(img.get_width(), x0 + w)):
			img.set_pixel(x, y, col)

static func _circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for y in range(maxi(0, cy - r), mini(img.get_height(), cy + r + 1)):
		for x in range(maxi(0, cx - r), mini(img.get_width(), cx + r + 1)):
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, col)

static func _line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: int) -> void:
	var steps := maxi(abs(x1 - x0), abs(y1 - y0))
	if steps == 0: return
	for i in steps + 1:
		var t := float(i) / float(steps)
		var x := int(lerpf(float(x0), float(x1), t))
		var y := int(lerpf(float(y0), float(y1), t))
		_circle(img, x, y, maxi(1, thick / 2), col)
