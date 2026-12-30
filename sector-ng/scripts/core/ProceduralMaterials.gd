class_name ProceduralMaterials
extends RefCounted

var asphalt: StandardMaterial3D
var concrete_floor: StandardMaterial3D
var tile_floor: StandardMaterial3D
var wood_floor: StandardMaterial3D
var brick_wall: StandardMaterial3D
var concrete_wall: StandardMaterial3D
var plaster_wall: StandardMaterial3D
var metal_wall: StandardMaterial3D
var fence_wall: StandardMaterial3D
var roof_tar: StandardMaterial3D
var crate_wood: StandardMaterial3D
var heavy_crate: StandardMaterial3D
var barrel_rust: StandardMaterial3D
var metal_dark: StandardMaterial3D
var metal_trim: StandardMaterial3D
var door_wood: StandardMaterial3D
var door_metal: StandardMaterial3D
var glass_window: StandardMaterial3D
var glass_cracked: StandardMaterial3D
var glass_shard: StandardMaterial3D
var dumpster_green: StandardMaterial3D
var grass_dark: StandardMaterial3D
var foliage_dark: StandardMaterial3D
var bark_dark: StandardMaterial3D
var awning_rust: StandardMaterial3D
var awning_green: StandardMaterial3D
var awning_slate: StandardMaterial3D
var car_rust: StandardMaterial3D
var car_blue: StandardMaterial3D
var van_body: StandardMaterial3D
var cardboard: StandardMaterial3D
var rug_worn: StandardMaterial3D
var bed_fabric: StandardMaterial3D
var rubber_dark: StandardMaterial3D

func _init() -> void:
	# Clean, restrained Project Zomboid inspired palette:
	# low-frequency tonal variation, minimal noise, crisp architectural readability.
	asphalt = _make_clean_asphalt()
	concrete_floor = _make_clean_concrete(Color(0.36, 0.37, 0.38), Vector3(5, 2.5, 1), 0.90)
	tile_floor = _make_clean_tile()
	wood_floor = _make_clean_wood(Color(0.38, 0.28, 0.20), Vector3(3.0, 2.6, 1), 0.88)
	brick_wall = _make_clean_brick()
	concrete_wall = _make_soft_mat(Color(0.42, 0.43, 0.44), 0.045, 44, Vector3(2, 1, 1), 0.92, 0.0)
	plaster_wall = _make_soft_mat(Color(0.48, 0.45, 0.40), 0.035, 55, Vector3(2, 1, 1), 0.95, 0.0)
	metal_wall = _make_clean_corrugated(Color(0.30, 0.34, 0.38))
	fence_wall = _make_chain_fence()
	roof_tar = _make_soft_mat(Color(0.20, 0.22, 0.24), 0.04, 77, Vector3(4, 3, 1), 0.95, 0.0)
	crate_wood = _make_clean_wood(Color(0.46, 0.35, 0.22), Vector3(1, 1, 1), 0.88)
	heavy_crate = _make_soft_mat(Color(0.30, 0.35, 0.27), 0.04, 88, Vector3(1, 1, 1), 0.88, 0.08)
	barrel_rust = _make_soft_mat(Color(0.44, 0.21, 0.17), 0.06, 808, Vector3(1, 1, 1), 0.78, 0.25)
	metal_dark = _make_flat(Color(0.19, 0.21, 0.23), 0.68, 0.35)
	metal_trim = _make_flat(Color(0.28, 0.30, 0.33), 0.72, 0.30)
	door_wood = _make_clean_wood(Color(0.39, 0.25, 0.15), Vector3(1, 1, 1), 0.86)
	door_metal = _make_soft_mat(Color(0.27, 0.31, 0.35), 0.04, 91, Vector3(1, 1, 1), 0.66, 0.40)
	dumpster_green = _make_soft_mat(Color(0.20, 0.31, 0.23), 0.04, 95, Vector3(2, 1, 1), 0.78, 0.18)
	grass_dark = _make_soft_mat(Color(0.20, 0.26, 0.17), 0.05, 111, Vector3(5, 5, 1), 0.96, 0.0)
	foliage_dark = _make_soft_mat(Color(0.16, 0.23, 0.14), 0.045, 112, Vector3(2, 2, 1), 0.96, 0.0)
	bark_dark = _make_soft_mat(Color(0.24, 0.18, 0.13), 0.04, 113, Vector3(1, 2, 1), 0.95, 0.0)
	awning_rust = _make_clean_corrugated(Color(0.40, 0.21, 0.17))
	awning_green = _make_clean_corrugated(Color(0.19, 0.34, 0.26))
	awning_slate = _make_clean_corrugated(Color(0.24, 0.29, 0.34))
	car_rust = _make_flat(Color(0.38, 0.22, 0.18), 0.68, 0.25)
	car_blue = _make_flat(Color(0.24, 0.30, 0.38), 0.56, 0.35)
	van_body = _make_flat(Color(0.27, 0.33, 0.37), 0.54, 0.32)
	cardboard = _make_soft_mat(Color(0.48, 0.39, 0.27), 0.035, 116, Vector3(1, 1, 1), 0.95, 0.0)
	rug_worn = _make_soft_mat(Color(0.39, 0.19, 0.17), 0.04, 117, Vector3(2, 2, 1), 0.96, 0.0)
	bed_fabric = _make_soft_mat(Color(0.36, 0.40, 0.36), 0.03, 118, Vector3(1, 1, 1), 0.96, 0.0)
	rubber_dark = _make_flat(Color(0.10, 0.10, 0.11), 0.92, 0.0)

	glass_window = StandardMaterial3D.new()
	glass_window.albedo_color = Color(0.58, 0.74, 0.86, 0.28)
	glass_window.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_window.roughness = 0.18
	glass_window.metallic = 0.12

	glass_cracked = _make_cracked_glass()

	glass_shard = StandardMaterial3D.new()
	glass_shard.albedo_color = Color(0.76, 0.88, 0.96, 0.68)
	glass_shard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_shard.roughness = 0.16
	glass_shard.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

static func create_world_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.022, 0.028, 0.040)

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.31, 0.42)
	env.ambient_light_energy = 0.30

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06

	env.glow_enabled = false

	env.fog_enabled = true
	env.fog_light_color = Color(0.035, 0.046, 0.064)
	env.fog_light_energy = 0.75
	env.fog_density = 0.013

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.86
	env.adjustment_brightness = 1.0
	return env

const VISUAL_STYLES := [
	{
		"name": "LLUVIA NOCTURNA",
		"bg": Color(0.022, 0.028, 0.040),
		"ambient": Color(0.24, 0.31, 0.42), "ambient_e": 0.30,
		"moon": Color(0.60, 0.72, 0.90), "moon_e": 0.42,
		"fog": Color(0.035, 0.046, 0.064), "fog_d": 0.013,
		"contrast": 1.06, "sat": 0.86, "rain": true
	},
	{
		"name": "NEBLINA TOXICA",
		"bg": Color(0.05, 0.065, 0.042),
		"ambient": Color(0.36, 0.45, 0.28), "ambient_e": 0.38,
		"moon": Color(0.76, 0.84, 0.54), "moon_e": 0.46,
		"fog": Color(0.08, 0.105, 0.062), "fog_d": 0.028,
		"contrast": 1.05, "sat": 0.80, "rain": false
	},
	{
		"name": "ROJO ALARMA",
		"bg": Color(0.045, 0.014, 0.016),
		"ambient": Color(0.42, 0.16, 0.18), "ambient_e": 0.32,
		"moon": Color(0.88, 0.36, 0.32), "moon_e": 0.48,
		"fog": Color(0.07, 0.02, 0.022), "fog_d": 0.018,
		"contrast": 1.15, "sat": 0.90, "rain": true
	},
	{
		"name": "AMANECER FRIO",
		"bg": Color(0.20, 0.22, 0.26),
		"ambient": Color(0.60, 0.62, 0.66), "ambient_e": 0.62,
		"moon": Color(0.95, 0.78, 0.62), "moon_e": 0.78,
		"fog": Color(0.26, 0.28, 0.32), "fog_d": 0.012,
		"contrast": 1.04, "sat": 0.80, "rain": false
	},
	{
		"name": "NOIR VINTAGE",
		"bg": Color(0.03, 0.03, 0.03),
		"ambient": Color(0.36, 0.34, 0.31), "ambient_e": 0.34,
		"moon": Color(0.86, 0.82, 0.76), "moon_e": 0.56,
		"fog": Color(0.05, 0.048, 0.044), "fog_d": 0.016,
		"contrast": 1.18, "sat": 0.18, "rain": true
	}
]

static func apply_style(env: Environment, moon: DirectionalLight3D, style_idx: int) -> Dictionary:
	var s: Dictionary = VISUAL_STYLES[style_idx % VISUAL_STYLES.size()]
	env.background_color = s["bg"]
	env.ambient_light_color = s["ambient"]
	env.ambient_light_energy = s["ambient_e"]
	env.fog_light_color = s["fog"]
	env.fog_density = s["fog_d"]
	env.adjustment_contrast = s["contrast"]
	env.adjustment_saturation = s["sat"]
	if moon:
		moon.light_color = s["moon"]
		moon.light_energy = s["moon_e"]
	return s

func _make_flat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.18
	return m

func _make_clean_asphalt() -> StandardMaterial3D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var n_soft := FastNoiseLite.new()
	n_soft.seed = 101; n_soft.frequency = 0.025; n_soft.fractal_octaves = 2
	var n_fine := FastNoiseLite.new()
	n_fine.seed = 105; n_fine.frequency = 0.14; n_fine.fractal_octaves = 1

	for y in size:
		for x in size:
			var m := n_soft.get_noise_2d(x, y) * 0.5 + 0.5
			var f := (n_fine.get_noise_2d(x, y) * 0.5) * 0.035
			var wet := smoothstep(0.62, 0.85, m)
			var base := lerpf(0.19 + m * 0.04 + f, 0.15 + f * 0.4, wet)
			img.set_pixel(x, y, Color(base * 0.96, base * 1.0, base * 1.04))
			var rv := lerpf(0.90, 0.56, wet)
			rough.set_pixel(x, y, Color(rv, rv, rv))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness_texture = ImageTexture.create_from_image(rough)
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.metallic_specular = 0.14
	mat.uv1_scale = Vector3(12, 10, 1)
	return mat

func _make_clean_brick() -> StandardMaterial3D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var bump := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 303; n.frequency = 0.08
	var rows := 8
	var cols := 4
	var bw: int = size / cols
	var bh: int = size / rows

	for y in size:
		var r: int = y / bh
		var ly: int = y % bh
		var ox: int = 0 if (r % 2 == 0) else bw / 2
		for x in size:
			var lx: int = (x + ox) % bw
			var subtle := n.get_noise_2d(x, y) * 0.025
			var mortar: bool = ly < 3 or lx < 3
			if mortar:
				img.set_pixel(x, y, Color(0.28, 0.27, 0.25))
				bump.set_pixel(x, y, Color(0.32, 0.32, 0.32))
			else:
				var h := absf(fmod(sin(float(r * 19 + ((x + ox) / bw) * 31)) * 43758.5453, 1.0))
				var red := clampf(0.42 + h * 0.07 + subtle, 0.0, 1.0)
				var grn := clampf(0.24 + h * 0.04 + subtle, 0.0, 1.0)
				var blu := clampf(0.20 + h * 0.03 + subtle, 0.0, 1.0)
				img.set_pixel(x, y, Color(red, grn, blu))
				bump.set_pixel(x, y, Color(0.75, 0.75, 0.75))

	bump.bump_map_to_normal_map(1.1)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = ImageTexture.create_from_image(bump)
	mat.normal_scale = 0.28
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.metallic_specular = 0.10
	mat.uv1_scale = Vector3(2.0, 1.2, 1.0)
	return mat

func _make_clean_wood(base: Color, uv_scale: Vector3, rough: float) -> StandardMaterial3D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 404; n.frequency = 0.04
	var plank_h: int = size / 6

	for y in size:
		var p: int = y / plank_h
		var ly: int = y % plank_h
		var seam: bool = ly < 2
		for x in size:
			if seam:
				img.set_pixel(x, y, base * 0.56)
			else:
				var tone := (fmod(sin(float(p * 17)) * 213.7, 1.0) - 0.5) * 0.045
				var grain := n.get_noise_2d(x * 0.25, y * 1.1) * 0.028
				var dv := tone + grain
				img.set_pixel(x, y, Color(clampf(base.r + dv, 0, 1), clampf(base.g + dv * 0.9, 0, 1), clampf(base.b + dv * 0.75, 0, 1)))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = rough
	mat.metallic = 0.0
	mat.metallic_specular = 0.10
	mat.uv1_scale = uv_scale
	return mat

func _make_clean_concrete(base: Color, uv_scale: Vector3, rough: float) -> StandardMaterial3D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 505; n.frequency = 0.035; n.fractal_octaves = 2
	for y in size:
		for x in size:
			var dv := n.get_noise_2d(x, y) * 0.035
			var seam: bool = x < 2 or y < 2 or abs(x - 128) < 1 or abs(y - 128) < 1
			if seam:
				img.set_pixel(x, y, base * 0.68)
			else:
				img.set_pixel(x, y, Color(clampf(base.r + dv, 0, 1), clampf(base.g + dv, 0, 1), clampf(base.b + dv, 0, 1)))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = rough
	mat.metallic = 0.0
	mat.metallic_specular = 0.10
	mat.uv1_scale = uv_scale
	return mat

func _make_clean_tile() -> StandardMaterial3D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var tile: int = size / 4
	for y in size:
		for x in size:
			var grout: bool = (x % tile) < 2 or (y % tile) < 2
			var alt: bool = ((x / tile) + (y / tile)) % 2 == 0
			if grout:
				img.set_pixel(x, y, Color(0.22, 0.23, 0.23))
			else:
				img.set_pixel(x, y, Color(0.42, 0.43, 0.42) if alt else Color(0.36, 0.37, 0.37))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.68
	mat.metallic = 0.0
	mat.metallic_specular = 0.16
	mat.uv1_scale = Vector3(3.0, 2.2, 1.0)
	return mat

func _make_clean_corrugated(base: Color) -> StandardMaterial3D:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var rib := sin(float(x) * 0.45) * 0.5 + 0.5
			img.set_pixel(x, y, base * (0.86 + rib * 0.18))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.72
	mat.metallic = 0.30
	mat.metallic_specular = 0.20
	mat.uv1_scale = Vector3(2.2, 1.0, 1.0)
	return mat

func _make_cracked_glass() -> StandardMaterial3D:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var dx := float(x - 64) / 64.0
			var dy := float(y - 64) / 64.0
			var r := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			var ray := absf(sin(ang * 5.0 + 0.4)) < 0.08 and r < 0.85
			var ring := absf(r - 0.28) < 0.03 or absf(r - 0.55) < 0.025
			if ray or ring:
				img.set_pixel(x, y, Color(0.88, 0.94, 0.98, 0.78))
			else:
				img.set_pixel(x, y, Color(0.58, 0.74, 0.86, 0.36))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.24
	return mat

func _make_chain_fence() -> StandardMaterial3D:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d1 := (x + y) % 12
			var d2 := (x - y + size * 2) % 12
			var wire: bool = d1 < 1 or d2 < 1
			img.set_pixel(x, y, Color(0.28, 0.32, 0.35, 1.0) if wire else Color(0, 0, 0, 0.04))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic = 0.40
	mat.roughness = 0.72
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(16, 1.5, 1)
	return mat

func _make_soft_mat(base: Color, variance: float, seed_val: int, uv_scale: Vector3, rough: float, metal: float) -> StandardMaterial3D:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = seed_val; n.frequency = 0.045; n.fractal_octaves = 2
	for y in size:
		for x in size:
			var dv := n.get_noise_2d(x, y) * variance
			img.set_pixel(x, y, Color(clampf(base.r + dv, 0, 1), clampf(base.g + dv, 0, 1), clampf(base.b + dv, 0, 1)))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = rough
	mat.metallic = metal
	mat.metallic_specular = 0.12
	mat.uv1_scale = uv_scale
	return mat
