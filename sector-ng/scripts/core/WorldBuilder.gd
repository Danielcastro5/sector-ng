class_name WorldBuilder
extends RefCounted

# Collision layers
const LAYER_FLOOR := 1
const LAYER_WALL := 2
const LAYER_SILL := 4
const LAYER_DOOR := 8
const LAYER_PROP := 16
const LAYER_PLAYER := 32
const LAYER_ENEMY := 64
const LAYER_GLASS := 128

static func build_world(parent: Node3D, mats: ProceduralMaterials) -> Dictionary:
	var rooms := {}
	var walls := []
	var doors := {}
	var windows := {}
	var trees := []
	var rocks := []
	var props := []
	var static_room_props := []
	var loot := []
	var flicker_lights := []

	# 1. Open district wet asphalt ground plane (120 x 100 m)
	var ground_body := StaticBody3D.new()
	ground_body.collision_layer = LAYER_FLOOR
	ground_body.collision_mask = 0
	var ground_col := CollisionShape3D.new()
	var g_shape := BoxShape3D.new()
	g_shape.size = Vector3(120.0, 0.5, 100.0)
	ground_col.shape = g_shape
	ground_col.position = Vector3(0, -0.25, 0)
	ground_body.add_child(ground_col)
	var g_mesh := MeshInstance3D.new()
	var g_plane := PlaneMesh.new()
	g_plane.size = Vector2(120.0, 100.0)
	g_mesh.mesh = g_plane
	g_mesh.material_override = mats.asphalt
	ground_body.add_child(g_mesh)
	parent.add_child(ground_body)

	# Sidewalk pads & concrete aprons for all 5 explorable buildings
	var pads := [
		[Vector3(25.2, 0.05, 4.7), Vector3(-1.0, 0.025, 6.2)],
		[Vector3(15.2, 0.05, 12.2), Vector3(-21.0, 0.025, 20.5)],
		[Vector3(15.4, 0.05, 14.4), Vector3(26.0, 0.025, -0.5)],
		[Vector3(15.4, 0.05, 14.4), Vector3(26.0, 0.025, -20.5)],
		[Vector3(15.4, 0.05, 14.4), Vector3(-22.0, 0.025, -18.5)],
	]
	for pad in pads:
		parent.add_child(_make_mesh_box(pad[0], mats.concrete_floor, pad[1]))

	# Curb edge on main depot street
	parent.add_child(_make_mesh_box(Vector3(25.2, 0.12, 0.24), mats.concrete_wall, Vector3(-1.0, 0.06, 8.6)))

	# Road lane dashes along E-W main road & N-S avenues
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.68, 0.54, 0.22, 0.45)
	stripe_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stripe_mat.roughness = 0.85
	for i in 18:
		var sx := -38.0 + i * 4.5
		var s := _make_mesh_box(Vector3(2.1, 0.015, 0.16), stripe_mat, Vector3(sx, 0.012, 11.4))
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(s)
	for j in 14:
		var sz := -30.0 + j * 4.5
		var s2 := _make_mesh_box(Vector3(0.16, 0.015, 2.1), stripe_mat, Vector3(15.0, 0.012, sz))
		s2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(s2)

	# Crosswalk zebra stripes at the main East-West / North-South intersection
	var zebra_mat := StandardMaterial3D.new()
	zebra_mat.albedo_color = Color(0.68, 0.70, 0.70, 0.36)
	zebra_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for k in 6:
		var zc := 9.2 + float(k) * 0.85
		var zm := _make_mesh_box(Vector3(2.4, 0.014, 0.42), zebra_mat, Vector3(12.2, 0.014, zc))
		zm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(zm)
		var zm2 := _make_mesh_box(Vector3(2.4, 0.014, 0.42), zebra_mat, Vector3(17.8, 0.014, zc))
		zm2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(zm2)

	# Dark overgrown grass yards & sidewalk verges (breaks up the flat asphalt!)
	var grass_patches := [
		[Vector3(14.0, 0.02, 11.0), Vector3(-21.0, 0.01, 29.0)],
		[Vector3(10.0, 0.02, 15.0), Vector3(-33.5, 0.01, 20.5)],
		[Vector3(14.0, 0.02, 13.0), Vector3(-33.0, 0.01, -18.0)],
		[Vector3(11.0, 0.02, 16.0), Vector3(38.0, 0.01, -1.0)],
		[Vector3(11.0, 0.02, 14.0), Vector3(38.0, 0.01, -21.0)],
		[Vector3(24.0, 0.02, 9.0), Vector3(-1.0, 0.01, -18.5)],
		[Vector3(16.0, 0.02, 8.0), Vector3(2.5, 0.01, 22.0)],
	]
	for gp in grass_patches:
		var gm := _make_mesh_box(gp[0], mats.grass_dark, gp[1])
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(gm)

	# Real 3D trees (harvestable with Axe for Wood + Sticks!)
	var tree_spots := [
		Vector3(-12.0, 0, 19.6), Vector3(-29.2, 0, 16.5), Vector3(-28.5, 0, 26.8),
		Vector3(34.5, 0, 6.2), Vector3(35.0, 0, -9.5), Vector3(34.2, 0, -27.5),
		Vector3(-12.5, 0, -14.8), Vector3(-30.5, 0, -12.0), Vector3(-29.5, 0, -25.8),
		Vector3(8.5, 0, -16.8), Vector3(-3.0, 0, -17.5), Vector3(9.0, 0, 20.5),
		Vector3(-7.0, 0, 21.8), Vector3(22.0, 0, 19.5)
	]
	for i in tree_spots.size():
		trees.append(_add_tree(parent, mats, tree_spots[i], 0.9 + float(i % 4) * 0.14, i))

	# Harvestable rock nodes (mineable with Hammer for Stone!)
	var rock_spots := [
		Vector3(-13.8, 0, 16.5), Vector3(-9.2, 0, 18.8), Vector3(11.8, 0, -13.2),
		Vector3(33.6, 0, -1.5), Vector3(-28.6, 0, -10.5), Vector3(3.2, 0, 20.2)
	]
	for i in rock_spots.size():
		rocks.append(_add_rock_node(parent, rock_spots[i], i))

	# Extra real bushes, stop signs & Safehouse campfire
	for bp in [Vector3(-10.5, 0, 15.2), Vector3(11.8, 0, 18.0), Vector3(33.2, 0, -3.5), Vector3(-28.2, 0, -19.5), Vector3(2.0, 0, -16.2)]:
		parent.add_child(ModelLoader.spawn("bush.glb", 0.9, randf() * 360.0, bp, false))
	parent.add_child(ModelLoader.spawn("sign_stop.glb", 4.6, 180.0, Vector3(11.4, 0, 13.8), false))
	parent.add_child(ModelLoader.spawn("sign_stop.glb", 4.6, 0.0, Vector3(18.6, 0, 8.8), false))
	parent.add_child(ModelLoader.spawn("bonfire.glb", 0.65, 18.0, Vector3(-17.0, 0, 13.8), false))

	# Abandoned wrecked sedans on the avenues (sloped chassis, solid colliders!)
	_add_wrecked_car(parent, mats, Vector3(-12.8, 0.0, 13.0), 0.12, mats.car_rust)
	_add_wrecked_car(parent, mats, Vector3(17.4, 0.0, -5.2), 1.52, mats.car_blue)
	_add_wrecked_car(parent, mats, Vector3(-7.5, 0.0, -12.8), -0.06, mats.car_blue)

	# Building corrugated overhangs/awnings & weathered facade signs
	_add_awning(parent, mats, Vector3(0.0, 2.86, 4.72), Vector3(3.8, 0.10, 1.35), 14.0, mats.awning_rust, 0.0)
	_add_awning(parent, mats, Vector3(-19.0, 2.86, 15.28), Vector3(3.2, 0.10, 1.25), -14.0, mats.awning_slate, 0.0)
	_add_awning(parent, mats, Vector3(19.28, 2.86, 1.0), Vector3(1.30, 0.10, 3.6), -14.0, mats.awning_green, 90.0)
	_add_awning(parent, mats, Vector3(26.0, 2.86, -14.28), Vector3(5.6, 0.10, 1.35), 14.0, mats.awning_slate, 0.0)
	_add_awning(parent, mats, Vector3(-22.0, 2.86, -12.28), Vector3(3.8, 0.10, 1.30), 14.0, mats.awning_rust, 0.0)

	_add_sign_3d(parent, "DEPOSITO 04", Vector3(0.0, 3.86, 4.46), 0.0, Color(0.96, 0.68, 0.34))
	_add_sign_3d(parent, "REFUGIO", Vector3(-19.0, 3.86, 15.54), 0.0, Color(0.96, 0.78, 0.42))
	_add_sign_3d(parent, "FARMACIA", Vector3(19.54, 3.86, 1.0), -90.0, Color(0.36, 0.94, 0.64))
	_add_sign_3d(parent, "MINIMARKET", Vector3(26.0, 3.86, -14.54), 0.0, Color(0.76, 0.88, 1.0))
	_add_sign_3d(parent, "GARAJE NORTE", Vector3(-22.0, 3.86, -12.54), 0.0, Color(0.96, 0.62, 0.30))

	# Overhead drooping cables between streetlamps for realistic urban depth
	_add_wire(parent, mats.rubber_dark, Vector3(-10.6, 5.25, 8.2), Vector3(9.7, 5.25, 8.2))
	_add_wire(parent, mats.rubber_dark, Vector3(9.7, 5.25, 8.2), Vector3(16.1, 5.25, -10.5))
	_add_wire(parent, mats.rubber_dark, Vector3(-10.6, 5.25, 8.2), Vector3(-13.9, 5.25, -10.2))

	# Lived-in interior scatter (rug & bed in Safehouse, stacked tires in Garage, boxes in Market)
	_add_interior_details(parent, mats, static_room_props)

	# Safehouse subtle amber ground marker
	var ex_mesh := MeshInstance3D.new()
	var ex_torus := TorusMesh.new()
	ex_torus.inner_radius = 1.65
	ex_torus.outer_radius = 1.78
	ex_mesh.mesh = ex_torus
	ex_mesh.scale = Vector3(1.0, 0.12, 1.0)
	ex_mesh.position = Vector3(-19.0, 0.04, 14.3)
	var ex_mat := StandardMaterial3D.new()
	ex_mat.albedo_color = Color(0.86, 0.62, 0.24, 0.42)
	ex_mat.emission_enabled = true
	ex_mat.emission = Color(0.86, 0.62, 0.24)
	ex_mat.emission_energy_multiplier = 0.9
	ex_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ex_mesh.material_override = ex_mat
	parent.add_child(ex_mesh)

	# Concrete bollards by front entrance (with solid colliders!)
	for bx in [-4.5, 4.4]:
		var b_body := StaticBody3D.new()
		b_body.collision_layer = WorldBuilder.LAYER_SILL
		b_body.collision_mask = 0
		b_body.position = Vector3(bx, 0.46, 5.2)
		var b_col := CollisionShape3D.new()
		var b_sh := CylinderShape3D.new()
		b_sh.radius = 0.16
		b_sh.height = 0.92
		b_col.shape = b_sh
		b_body.add_child(b_col)
		var bol := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.12
		bc.bottom_radius = 0.14
		bc.height = 0.92
		bol.mesh = bc
		bol.material_override = mats.concrete_wall
		b_body.add_child(bol)
		var band := MeshInstance3D.new()
		var bb := CylinderMesh.new()
		bb.top_radius = 0.126
		bb.bottom_radius = 0.128
		bb.height = 0.12
		band.mesh = bb
		band.material_override = stripe_mat
		band.position = Vector3(0, 0.26, 0)
		b_body.add_child(band)
		parent.add_child(b_body)

	# Streetlamps at intersections & exterior alleys
	_add_streetlamp(parent, mats, flicker_lights, Vector3(-11.5, 0, 8.2), Color(0.76, 0.86, 0.98), 8.2, false, 1.0)
	_add_streetlamp(parent, mats, flicker_lights, Vector3(10.6, 0, 8.2), Color(0.98, 0.66, 0.34), 8.8, true, -1.0)
	_add_streetlamp(parent, mats, flicker_lights, Vector3(15.2, 0, -10.5), Color(0.70, 0.84, 0.96), 7.6, false, 1.0)
	_add_streetlamp(parent, mats, flicker_lights, Vector3(-14.8, 0, -10.2), Color(0.96, 0.62, 0.30), 7.4, false, 1.0)

	# Landmark porch / sign lights for each explorable building
	_add_landmark_lamp(parent, mats, flicker_lights, Vector3(0.0, 2.66, 4.26), Color(1.0, 0.66, 0.32), 2.8, 1.7)
	_add_landmark_lamp(parent, mats, flicker_lights, Vector3(-19.0, 2.66, 15.72), Color(1.0, 0.78, 0.42), 3.4, 0.5)
	_add_landmark_lamp(parent, mats, flicker_lights, Vector3(19.72, 2.66, 1.0), Color(0.32, 0.95, 0.62), 3.2, 2.3)
	_add_landmark_lamp(parent, mats, flicker_lights, Vector3(26.0, 2.66, -14.72), Color(0.72, 0.86, 1.0), 3.0, 4.1)
	_add_landmark_lamp(parent, mats, flicker_lights, Vector3(-22.0, 2.66, -12.72), Color(1.0, 0.58, 0.28), 3.0, 5.2)

	# Glowing green pharmacy cross sign
	var cross_mat := StandardMaterial3D.new()
	cross_mat.albedo_color = Color(0.28, 0.92, 0.58)
	cross_mat.emission_enabled = true
	cross_mat.emission = Color(0.28, 0.92, 0.58)
	cross_mat.emission_energy_multiplier = 2.0
	parent.add_child(_make_mesh_box(Vector3(0.10, 0.86, 0.26), cross_mat, Vector3(19.86, 2.85, -1.2)))
	parent.add_child(_make_mesh_box(Vector3(0.10, 0.26, 0.86), cross_mat, Vector3(19.86, 2.85, -1.2)))

	# Extraction Van (solid collider so player/enemies cannot walk through it!)
	var van := _build_van(mats)
	van.position = Vector3(SectorMap.VAN_TRANSFORM["x"], 0.0, SectorMap.VAN_TRANSFORM["z"])
	van.rotation.y = SectorMap.VAN_TRANSFORM["rot_y"]
	parent.add_child(van)

	# 2. Rooms (floors, concealment shrouds, detailed industrial roofs with overhangs/HVAC/pipes)
	for r_def in SectorMap.ROOMS:
		var w: float = r_def["max_x"] - r_def["min_x"]
		var d: float = r_def["max_z"] - r_def["min_z"]
		var cx: float = (r_def["min_x"] + r_def["max_x"]) * 0.5
		var cz: float = (r_def["min_z"] + r_def["max_z"]) * 0.5

		var f_mat: StandardMaterial3D = mats.concrete_floor
		if r_def["floor"] == "tile":
			f_mat = mats.tile_floor
		elif r_def["floor"] == "wood":
			f_mat = mats.wood_floor
		var floor_mesh := _make_mesh_box(Vector3(w, 0.05, d), f_mat, Vector3(cx, 0.042, cz))
		floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(floor_mesh)

		# Darkness concealment plane above props when room is unseen
		var dark_mat := StandardMaterial3D.new()
		dark_mat.albedo_color = Color(0.018, 0.024, 0.032, 0.96)
		dark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var dark_mesh := MeshInstance3D.new()
		var dp := PlaneMesh.new()
		dp.size = Vector2(w - 0.08, d - 0.08)
		dark_mesh.mesh = dp
		dark_mesh.material_override = dark_mat
		dark_mesh.position = Vector3(cx, Tuning.WALL_HEIGHT - 0.06, cz)
		parent.add_child(dark_mesh)

		# Detailed pitched-trim industrial roof (overhang, fascia, skylight frame, HVAC, water/vent stacks)
		var roof_root := Node3D.new()
		var roof_mats: Array[StandardMaterial3D] = []

		var tar_m := mats.roof_tar.duplicate() as StandardMaterial3D
		tar_m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		roof_mats.append(tar_m)
		var slab := _make_mesh_box(Vector3(w + 0.64, 0.22, d + 0.64), tar_m, Vector3(cx, Tuning.WALL_HEIGHT + 0.11, cz))
		roof_root.add_child(slab)

		# Subtle raised stepped roof cap so buildings don't read as flat pizza boxes
		var cap := _make_mesh_box(Vector3(w * 0.84, 0.26, d * 0.84), tar_m, Vector3(cx, Tuning.WALL_HEIGHT + 0.32, cz))
		roof_root.add_child(cap)

		var trim_m := mats.metal_trim.duplicate() as StandardMaterial3D
		trim_m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		roof_mats.append(trim_m)
		var th := 0.30
		roof_root.add_child(_make_mesh_box(Vector3(w + 0.72, th, 0.20), trim_m, Vector3(cx, Tuning.WALL_HEIGHT + 0.26, r_def["min_z"] - 0.26)))
		roof_root.add_child(_make_mesh_box(Vector3(w + 0.72, th, 0.20), trim_m, Vector3(cx, Tuning.WALL_HEIGHT + 0.26, r_def["max_z"] + 0.26)))
		roof_root.add_child(_make_mesh_box(Vector3(0.20, th, d + 0.72), trim_m, Vector3(r_def["min_x"] - 0.26, Tuning.WALL_HEIGHT + 0.26, cz)))
		roof_root.add_child(_make_mesh_box(Vector3(0.20, th, d + 0.72), trim_m, Vector3(r_def["max_x"] + 0.26, Tuning.WALL_HEIGHT + 0.26, cz)))

		# Rooftop skylight frame (adds real architectural depth)
		var sky := _make_mesh_box(Vector3(minf(2.4, w * 0.34), 0.16, minf(1.6, d * 0.28)), mats.glass_window, Vector3(cx + w * 0.12, Tuning.WALL_HEIGHT + 0.50, cz))
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		roof_root.add_child(sky)

		# Real detailed 3D rooftop AC unit (GLB!)
		var hvac_pos := Vector3(cx - w * 0.20, Tuning.WALL_HEIGHT + 0.56, cz - d * 0.14)
		roof_root.add_child(ModelLoader.spawn("ac_unit.glb", 1.25, 0.0, hvac_pos, false))

		# Exhaust pipe stack
		var pipe := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.22
		pc.bottom_radius = 0.24
		pc.height = 1.05
		pipe.mesh = pc
		pipe.material_override = trim_m
		pipe.position = Vector3(cx + w * 0.25, Tuning.WALL_HEIGHT + 0.72, cz + d * 0.18)
		roof_root.add_child(pipe)

		# Conduits across roof
		var duct := _make_mesh_box(Vector3(w * 0.46, 0.26, 0.36), trim_m, Vector3(cx + 0.35, Tuning.WALL_HEIGHT + 0.37, cz - d * 0.14))
		roof_root.add_child(duct)

		parent.add_child(roof_root)

		# Emergency hanging light (visible only when room revealed)
		var em_light := OmniLight3D.new()
		em_light.light_color = r_def["light_color"]
		em_light.light_energy = r_def["light_energy"]
		em_light.light_volumetric_fog_energy = 1.15
		em_light.omni_range = 12.5
		em_light.omni_attenuation = 1.45
		em_light.position = r_def["light_pos"]
		em_light.visible = false
		parent.add_child(em_light)
		flicker_lights.append({"light": em_light, "base": r_def["light_energy"], "phase": randf() * 10.0})

		rooms[r_def["id"]] = {
			"def": r_def,
			"roof_root": roof_root,
			"roof_mats": roof_mats,
			"dark_mesh": dark_mesh,
			"dark_mat": dark_mat,
			"em_light": em_light,
			"reveal": 0.0,
			"target_reveal": 0.0,
			"explored": false
		}

	# 3. Walls (with physics colliders + cutaway scaling)
	for w_def in SectorMap.build_walls():
		var sx: float = w_def["len"] if w_def["ori"] == "h" else w_def["t"]
		var sz: float = w_def["t"] if w_def["ori"] == "h" else w_def["len"]
		var h: float = w_def["h"]
		var w_mat := mats.concrete_wall
		if w_def["mat"] == "brick":
			w_mat = mats.brick_wall
		elif w_def["mat"] == "plaster":
			w_mat = mats.plaster_wall
		elif w_def["mat"] == "metal":
			w_mat = mats.metal_wall
		elif w_def["mat"] == "fence":
			w_mat = mats.fence_wall

		var mesh := _make_mesh_box(Vector3(sx, h, sz), w_mat, Vector3(w_def["x"], h * 0.5, w_def["z"]))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if w_def["mat"] == "fence" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mesh)

		var body := StaticBody3D.new()
		var is_sill: bool = h <= Tuning.WINDOW_SILL_HEIGHT + 0.06
		body.collision_layer = LAYER_SILL if is_sill else LAYER_WALL
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(sx, h, sz)
		col.shape = shape
		col.position = Vector3(w_def["x"], h * 0.5, w_def["z"])
		body.add_child(col)
		parent.add_child(body)

		walls.append({
			"def": w_def,
			"mesh": mesh,
			"body": body,
			"cut": 1.0,
			"hp": 120.0,
			"broken": false
		})

	# 4. Breakable framed glass windows (solid glass collider, durability, cracks & jagged shards!)
	for win in SectorMap.WINDOWS:
		var is_h: bool = win["ori"] == "h"
		var w_w: float = win["width"]
		var sill_y := Tuning.WINDOW_SILL_HEIGHT
		var win_h := Tuning.WINDOW_HEIGHT
		var cy := sill_y + win_h * 0.5
		var thick := Tuning.WALL_THICKNESS * 0.96

		var g_size := Vector3(w_w, win_h, 0.06) if is_h else Vector3(0.06, win_h, w_w)
		var glass := _make_mesh_box(g_size, mats.glass_window, Vector3(win["x"], cy, win["z"]))
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(glass)

		# Solid glass collider (blocks bullets & melee swings until shattered, ignores LOS rays!)
		var g_body := StaticBody3D.new()
		g_body.collision_layer = LAYER_GLASS
		g_body.collision_mask = 0
		g_body.set_meta("window_id", win["id"])
		var g_col := CollisionShape3D.new()
		var g_sh := BoxShape3D.new()
		g_sh.size = Vector3(w_w, win_h, 0.14) if is_h else Vector3(0.14, win_h, w_w)
		g_col.shape = g_sh
		g_col.position = Vector3(win["x"], cy, win["z"])
		g_body.add_child(g_col)
		parent.add_child(g_body)

		# Jagged broken glass shards hidden until window shatters
		var shards := Node3D.new()
		shards.visible = false
		var corner_offsets := [Vector2(-w_w * 0.40, win_h * 0.36), Vector2(w_w * 0.40, -win_h * 0.38), Vector2(-w_w * 0.38, -win_h * 0.40)]
		for co in corner_offsets:
			var sp := Vector3(win["x"] + co.x, cy + co.y, win["z"]) if is_h else Vector3(win["x"], cy + co.y, win["z"] + co.x)
			var sh_sz := Vector3(0.26, 0.22, 0.04) if is_h else Vector3(0.04, 0.22, 0.26)
			var sm := _make_mesh_box(sh_sz, mats.glass_shard, sp)
			sm.rotation_degrees.z = 26.0 if co.x < 0 else -22.0
			sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shards.add_child(sm)
		parent.add_child(shards)

		var bar_size := Vector3(w_w + 0.14, 0.09, thick + 0.06) if is_h else Vector3(thick + 0.06, 0.09, w_w + 0.14)
		parent.add_child(_make_mesh_box(bar_size, mats.metal_dark, Vector3(win["x"], sill_y + 0.04, win["z"])))
		parent.add_child(_make_mesh_box(bar_size, mats.metal_dark, Vector3(win["x"], sill_y + win_h - 0.04, win["z"])))

		var mul_size := Vector3(0.06, win_h, thick * 0.65) if is_h else Vector3(thick * 0.65, win_h, 0.06)
		parent.add_child(_make_mesh_box(mul_size, mats.metal_dark, Vector3(win["x"], cy, win["z"])))

		var lintel_h := Tuning.WALL_HEIGHT - (sill_y + win_h)
		var lintel_size := Vector3(w_w, lintel_h, Tuning.WALL_THICKNESS) if is_h else Vector3(Tuning.WALL_THICKNESS, lintel_h, w_w)
		var rb: String = win["room_b"]
		var lintel_mat := mats.concrete_wall
		if rb in ["lobby", "storage", "safehouse", "market"]:
			lintel_mat = mats.brick_wall
		elif rb == "north_garage":
			lintel_mat = mats.metal_wall
		parent.add_child(_make_mesh_box(lintel_size, lintel_mat, Vector3(win["x"], sill_y + win_h + lintel_h * 0.5, win["z"])))

		windows[win["id"]] = {
			"def": win,
			"mesh": glass,
			"body": g_body,
			"shards": shards,
			"hp": 100.0,
			"max_hp": 100.0,
			"broken": false
		}

	# 5. Hinged doors with frames, handles, and AnimatableBody3D collision
	for d_def in SectorMap.DOORS:
		var is_h: bool = d_def["ori"] == "h"
		var dw: float = d_def["width"]
		var dh := 2.30
		var dt := 0.10
		var h_side: float = d_def["hinge"]
		var hx: float = (d_def["x"] + h_side * dw * 0.5) if is_h else d_def["x"]
		var hz: float = d_def["z"] if is_h else (d_def["z"] + h_side * dw * 0.5)
		var base_rot: float = 0.0 if is_h else PI * 0.5

		# Door frame header & vertical jambs
		var hh := Tuning.WALL_HEIGHT - dh
		var hdr_s := Vector3(dw + 0.18, hh, Tuning.WALL_THICKNESS + 0.04) if is_h else Vector3(Tuning.WALL_THICKNESS + 0.04, hh, dw + 0.18)
		parent.add_child(_make_mesh_box(hdr_s, mats.metal_dark, Vector3(d_def["x"], dh + hh * 0.5, d_def["z"])))

		var pivot := Node3D.new()
		pivot.position = Vector3(hx, 0, hz)
		pivot.rotation.y = base_rot
		parent.add_child(pivot)

		var off_sign := -h_side
		var leaf_mat := mats.door_metal if d_def["mat"] == "metal" else mats.door_wood
		var body := AnimatableBody3D.new()
		body.collision_layer = LAYER_DOOR
		body.collision_mask = 0
		body.sync_to_physics = false
		body.position = Vector3(off_sign * dw * 0.5, dh * 0.5, 0)
		pivot.add_child(body)

		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(dw - 0.04, dh, dt + 0.04)
		col.shape = bs
		body.add_child(col)

		var leaf := _make_mesh_box(Vector3(dw - 0.04, dh, dt), leaf_mat, Vector3.ZERO)
		body.add_child(leaf)

		# Recessed iron push-bar / lever handle on both sides
		var handle := _make_mesh_box(Vector3(0.28, 0.05, 0.22), mats.metal_dark, Vector3(off_sign * (dw * 0.34), -0.1, 0))
		body.add_child(handle)

		doors[d_def["id"]] = {
			"def": d_def,
			"pivot": pivot,
			"body": body,
			"base_rot": base_rot,
			"angle": 0.0,
			"target_angle": 0.0,
			"is_open": false
		}

	# 6. Rich non-blocky props (pallets, ribbed barrels, braced crates, tables, cluttered shelves, dumpster, jersey barriers)
	var prop_initials := []
	for p_def in SectorMap.PROPS:
		var visual := _build_prop_mesh(p_def, mats)
		var pos := Vector3(p_def["x"], p_def["h"] * 0.5 + 0.03, p_def["z"])
		if p_def["dyn"]:
			var rb := RigidBody3D.new()
			rb.collision_layer = LAYER_PROP
			rb.collision_mask = LAYER_FLOOR | LAYER_WALL | LAYER_SILL | LAYER_DOOR | LAYER_PROP | LAYER_PLAYER | LAYER_ENEMY
			rb.mass = p_def["mass"]
			rb.linear_damp = 4.2
			rb.angular_damp = 5.5
			rb.axis_lock_angular_x = true
			rb.axis_lock_angular_z = true
			rb.position = pos

			var col := CollisionShape3D.new()
			if p_def["kind"] == "barrel":
				var cs := CylinderShape3D.new()
				cs.radius = p_def["w"] * 0.5
				cs.height = p_def["h"]
				col.shape = cs
			else:
				var bs := BoxShape3D.new()
				bs.size = Vector3(p_def["w"], p_def["h"], p_def["d"])
				col.shape = bs
			rb.add_child(col)
			rb.add_child(visual)
			parent.add_child(rb)

			var entry := {"id": p_def["id"], "kind": p_def["kind"], "room": p_def["room"], "body": rb, "alarm": 0.0}
			props.append(entry)
			prop_initials.append({"body": rb, "pos": pos})
		else:
			var sb := StaticBody3D.new()
			sb.collision_layer = LAYER_WALL if p_def["h"] > 1.3 else LAYER_SILL
			sb.collision_mask = 0
			sb.position = pos
			var col := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(p_def["w"], p_def["h"], p_def["d"])
			col.shape = bs
			sb.add_child(col)
			sb.add_child(visual)
			parent.add_child(sb)
			if p_def["room"] != "":
				static_room_props.append({"room": p_def["room"], "node": sb})

	# 7. Loot pickups
	for l_def in SectorMap.LOOT:
		var l_node := _build_loot_mesh(l_def, mats)
		l_node["root"].position = Vector3(l_def["x"], 0.03, l_def["z"])
		parent.add_child(l_node["root"])
		loot.append({
			"def": l_def,
			"node": l_node["root"],
			"led_mat": l_node["led_mat"],
			"collected": false
		})

	return {
		"rooms": rooms,
		"walls": walls,
		"doors": doors,
		"windows": windows,
		"trees": trees,
		"rocks": rocks,
		"props": props,
		"prop_initials": prop_initials,
		"static_room_props": static_room_props,
		"loot": loot,
		"extraction_mat": ex_mat,
		"flicker_lights": flicker_lights
	}

static func _build_prop_mesh(p: Dictionary, mats: ProceduralMaterials) -> Node3D:
	var root := Node3D.new()
	var w: float = p["w"]
	var h: float = p["h"]
	var d: float = p["d"]
	var k: String = p["kind"]

	if k == "barrel":
		var drum := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = w * 0.48
		cyl.bottom_radius = w * 0.48
		cyl.height = h
		drum.mesh = cyl
		drum.material_override = mats.barrel_rust
		root.add_child(drum)
		for ry in [-h * 0.24, h * 0.24, h * 0.47, -h * 0.47]:
			var rib := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = w * 0.46
			tor.outer_radius = w * 0.52
			rib.mesh = tor
			rib.material_override = mats.metal_dark
			rib.position.y = ry
			rib.scale = Vector3(1, 0.45, 1)
			root.add_child(rib)
	elif k == "table":
		root.add_child(_make_mesh_box(Vector3(w, 0.08, d), mats.crate_wood, Vector3(0, h * 0.5 - 0.04, 0)))
		root.add_child(_make_mesh_box(Vector3(w - 0.14, 0.08, d - 0.14), mats.metal_dark, Vector3(0, h * 0.5 - 0.10, 0)))
		for lx in [-1, 1]:
			for lz in [-1, 1]:
				var leg := MeshInstance3D.new()
				var lc := CylinderMesh.new()
				lc.top_radius = 0.036
				lc.bottom_radius = 0.036
				lc.height = h - 0.08
				leg.mesh = lc
				leg.material_override = mats.metal_dark
				leg.position = Vector3(lx * (w * 0.5 - 0.11), -0.04, lz * (d * 0.5 - 0.11))
				root.add_child(leg)
	elif k == "pallet":
		for sx in [-0.42, 0.0, 0.42]:
			root.add_child(_make_mesh_box(Vector3(0.11, h * 0.55, d), mats.crate_wood, Vector3(sx, -h * 0.22, 0)))
		for i in 5:
			var rz := -d * 0.42 + float(i) * (d * 0.84 / 4.0)
			root.add_child(_make_mesh_box(Vector3(w, h * 0.25, 0.14), mats.crate_wood, Vector3(0, h * 0.35, rz)))
	elif k == "dumpster":
		root.add_child(ModelLoader.spawn("dumpster.glb", 0.54, 0.0, Vector3(0, -h * 0.5, 0), false))
	elif k == "jersey":
		root.add_child(_make_mesh_box(Vector3(w, h * 0.42, d), mats.concrete_wall, Vector3(0, -h * 0.29, 0)))
		root.add_child(_make_mesh_box(Vector3(w, h * 0.58, d * 0.58), mats.concrete_wall, Vector3(0, h * 0.21, 0)))
	elif k == "shelf":
		root.add_child(ModelLoader.spawn("shelf_large.glb", 0.46, 0.0 if w > d else 90.0, Vector3(0, -h * 0.48, 0), false))
	else:
		var base_mat := mats.heavy_crate if k == "heavy_crate" else mats.crate_wood
		root.add_child(_make_mesh_box(Vector3(w * 0.94, h * 0.94, d * 0.94), base_mat, Vector3.ZERO))
		# Outer wooden/metal framing rails & corner straps (never a bare flat box!)
		for ry in [-h * 0.44, h * 0.44]:
			root.add_child(_make_mesh_box(Vector3(w + 0.02, 0.08, d + 0.02), mats.metal_dark if k == "heavy_crate" else base_mat, Vector3(0, ry, 0)))
		for lx in [-1, 1]:
			for lz in [-1, 1]:
				root.add_child(_make_mesh_box(Vector3(0.09, h + 0.02, 0.09), mats.metal_dark, Vector3(lx * (w * 0.46), 0, lz * (d * 0.46))))
	return root

static func _build_loot_mesh(l_def: Dictionary, mats: ProceduralMaterials) -> Dictionary:
	var root := Node3D.new()
	var led_mat: StandardMaterial3D = null
	var k: String = l_def["kind"]

	if k == "case":
		root.add_child(ModelLoader.spawn("lootbox.glb", 1.05, 15.0, Vector3(0, 0.0, 0), false))
		led_mat = StandardMaterial3D.new()
		led_mat.albedo_color = Color(0.95, 0.62, 0.22)
		led_mat.emission_enabled = true
		led_mat.emission = Color(0.95, 0.62, 0.22)
		led_mat.emission_energy_multiplier = 2.6
		root.add_child(_make_mesh_box(Vector3(0.14, 0.05, 0.08), led_mat, Vector3(0, 0.54, 0.16)))
	elif k == "medkit":
		root.add_child(ModelLoader.spawn("medkit.glb", 0.30, 20.0, Vector3(0, 0.22, 0), false))
	elif k == "scrap":
		root.add_child(ModelLoader.spawn("gascan.glb", 0.22, randf() * 180.0, Vector3(0, 0.0, 0), false))
	elif k == "sticks":
		for i in 3:
			var st := _make_mesh_box(Vector3(0.68, 0.06, 0.06), mats.bark_dark, Vector3(0, 0.06 + i * 0.03, (i - 1) * 0.09))
			st.rotation_degrees.y = float(i * 28 - 22)
			st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(st)
	elif k == "cloth":
		var cl := _make_mesh_box(Vector3(0.46, 0.12, 0.36), mats.bed_fabric, Vector3(0, 0.08, 0))
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cl)
	elif k == "stone":
		root.add_child(ModelLoader.spawn("rock.glb", 0.38, randf() * 180.0, Vector3(0, 0.0, 0), false))
	else:
		var a_mat := StandardMaterial3D.new()
		a_mat.albedo_color = Color(0.56, 0.20, 0.17) if k == "ammo_shotgun" else Color(0.36, 0.42, 0.28)
		a_mat.roughness = 0.54
		a_mat.metallic = 0.3
		root.add_child(_make_mesh_box(Vector3(0.40, 0.22, 0.28), a_mat, Vector3(0, 0.12, 0)))
	return {"root": root, "led_mat": led_mat}

static func _build_van(mats: ProceduralMaterials) -> StaticBody3D:
	var van := StaticBody3D.new()
	van.collision_layer = LAYER_WALL
	van.collision_mask = 0

	# Solid physics colliders for cargo box and hood
	var c_cargo := CollisionShape3D.new()
	var s_cargo := BoxShape3D.new()
	s_cargo.size = Vector3(4.35, 1.85, 2.04)
	c_cargo.shape = s_cargo
	c_cargo.position = Vector3(0.12, 0.95, 0)
	van.add_child(c_cargo)

	var c_hood := CollisionShape3D.new()
	var s_hood := BoxShape3D.new()
	s_hood.size = Vector3(1.4, 1.25, 1.98)
	c_hood.shape = s_hood
	c_hood.position = Vector3(-2.38, 0.65, 0)
	van.add_child(c_hood)

	var body_mat := mats.van_body

	van.add_child(_make_mesh_box(Vector3(4.2, 1.56, 1.96), body_mat, Vector3(0.1, 1.16, 0)))
	van.add_child(_make_mesh_box(Vector3(1.25, 0.88, 1.90), body_mat, Vector3(-2.35, 0.80, 0)))
	van.add_child(_make_mesh_box(Vector3(0.32, 0.22, 2.02), mats.metal_dark, Vector3(2.26, 0.48, 0)))
	van.add_child(_make_mesh_box(Vector3(0.28, 0.22, 2.00), mats.metal_dark, Vector3(-2.98, 0.48, 0)))

	# Windshield
	var ws := _make_mesh_box(Vector3(0.58, 0.68, 1.72), mats.glass_window, Vector3(-1.95, 1.50, 0))
	ws.rotation_degrees.z = -24.0
	van.add_child(ws)

	# Roof rack bars
	for rx in [-1.0, 0.1, 1.2]:
		van.add_child(_make_mesh_box(Vector3(0.08, 0.10, 1.75), mats.metal_dark, Vector3(rx, 2.0, 0)))

	# Rounded wheels + metal rims
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.06, 0.06, 0.07)
	rubber.roughness = 0.9
	for wx in [-1.75, 1.35]:
		for wz in [-0.95, 0.95]:
			var w := MeshInstance3D.new()
			var wc := CylinderMesh.new()
			wc.top_radius = 0.38
			wc.bottom_radius = 0.38
			wc.height = 0.26
			w.mesh = wc
			w.material_override = rubber
			w.rotation_degrees.x = 90.0
			w.position = Vector3(wx, 0.38, wz)
			van.add_child(w)

	# Headlights & taillights
	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.9, 0.2, 0.14)
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(0.95, 0.22, 0.14)
	tail_mat.emission_energy_multiplier = 3.2
	for tz in [-0.72, 0.72]:
		van.add_child(_make_mesh_box(Vector3(0.08, 0.24, 0.26), tail_mat, Vector3(2.22, 0.96, tz)))

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.9, 0.72)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.9, 0.72)
	head_mat.emission_energy_multiplier = 3.0
	for hz in [-0.66, 0.66]:
		van.add_child(_make_mesh_box(Vector3(0.08, 0.22, 0.30), head_mat, Vector3(-2.98, 0.84, hz)))

	var hl := SpotLight3D.new()
	hl.light_color = Color(1.0, 0.88, 0.70)
	hl.light_energy = 10.5
	hl.spot_range = 17.0
	hl.spot_angle = 34.0
	hl.spot_attenuation = 1.15
	hl.shadow_enabled = false
	hl.position = Vector3(-3.05, 0.88, 0)
	hl.rotation_degrees = Vector3(-8.0, 90.0, 0.0)
	van.add_child(hl)

	var rear_glow := OmniLight3D.new()
	rear_glow.light_color = Color(0.92, 0.30, 0.16)
	rear_glow.light_energy = 2.8
	rear_glow.omni_range = 6.5
	rear_glow.position = Vector3(2.8, 1.0, 0)
	van.add_child(rear_glow)

	return van

static func _add_streetlamp(parent: Node3D, mats: ProceduralMaterials, flicker_lights: Array, pos: Vector3, col: Color, energy: float, flicker: bool, dir_x: float) -> void:
	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.075
	pc.bottom_radius = 0.11
	pc.height = 5.4
	pole.mesh = pc
	pole.material_override = mats.metal_dark
	pole.position = pos + Vector3(0, 2.7, 0)
	parent.add_child(pole)

	var arm := _make_mesh_box(Vector3(1.15, 0.09, 0.10), mats.metal_dark, pos + Vector3(dir_x * 0.5, 5.32, 0))
	parent.add_child(arm)

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = col
	bulb_mat.emission_enabled = true
	bulb_mat.emission = col
	bulb_mat.emission_energy_multiplier = 3.2
	parent.add_child(_make_mesh_box(Vector3(0.42, 0.10, 0.24), bulb_mat, pos + Vector3(dir_x * 0.92, 5.24, 0)))

	var light := SpotLight3D.new()
	light.light_color = col
	light.light_energy = energy
	light.spot_range = 16.5
	light.spot_angle = 56.0
	light.spot_angle_attenuation = 1.25
	light.spot_attenuation = 1.15
	light.position = pos + Vector3(dir_x * 0.92, 5.1, 0)
	light.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	light.shadow_enabled = false
	parent.add_child(light)

	# Solid collider for lamp pole base
	var p_body := StaticBody3D.new()
	p_body.collision_layer = LAYER_WALL
	p_body.collision_mask = 0
	p_body.position = pos + Vector3(0, 1.2, 0)
	var p_col := CollisionShape3D.new()
	var p_sh := CylinderShape3D.new()
	p_sh.radius = 0.16
	p_sh.height = 2.4
	p_col.shape = p_sh
	p_body.add_child(p_col)
	parent.add_child(p_body)

	if flicker:
		flicker_lights.append({"light": light, "base": energy, "phase": randf() * 10.0})

static func _add_landmark_lamp(parent: Node3D, mats: ProceduralMaterials, flicker_lights: Array, pos: Vector3, col: Color, energy: float, phase: float) -> void:
	parent.add_child(_make_mesh_box(Vector3(0.28, 0.14, 0.18), mats.metal_dark, pos))
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = col
	b_mat.emission_enabled = true
	b_mat.emission = col
	b_mat.emission_energy_multiplier = 2.4
	parent.add_child(_make_mesh_box(Vector3(0.20, 0.08, 0.12), b_mat, pos + Vector3(0, -0.04, 0.02)))
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = energy
	light.omni_range = 8.4
	light.omni_attenuation = 1.45
	light.position = pos + Vector3(0, -0.18, 0.25 if pos.z > 0 else -0.25)
	parent.add_child(light)
	flicker_lights.append({"light": light, "base": energy, "phase": phase})

static func _add_tree(parent: Node3D, _mats: ProceduralMaterials, pos: Vector3, s: float, idx: int) -> Dictionary:
	var tree := StaticBody3D.new()
	tree.collision_layer = LAYER_WALL
	tree.collision_mask = 0
	tree.position = pos

	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.30 * s
	cs.height = 3.0 * s
	col.shape = cs
	col.position = Vector3(0, 1.5 * s, 0)
	tree.add_child(col)

	var variants := ["tree_dead1.glb", "tree_common.glb", "tree_pine.glb", "tree_dead2.glb"]
	var vf: String = variants[idx % variants.size()]
	var mesh_node := ModelLoader.spawn(vf, 2.25 * s, randf() * 360.0, Vector3.ZERO, false)
	tree.add_child(mesh_node)
	parent.add_child(tree)
	return {"body": tree, "pos": pos, "hp": 100.0, "max_hp": 100.0, "chopped": false}

static func _add_rock_node(parent: Node3D, pos: Vector3, idx: int) -> Dictionary:
	var rb := StaticBody3D.new()
	rb.collision_layer = LAYER_SILL
	rb.collision_mask = 0
	rb.position = pos
	var col := CollisionShape3D.new()
	var cs := SphereShape3D.new()
	cs.radius = 0.45
	col.shape = cs
	col.position = Vector3(0, 0.35, 0)
	rb.add_child(col)
	var mesh_node := ModelLoader.spawn("rock.glb", 0.85 + float(idx % 3) * 0.16, float(idx * 65), Vector3.ZERO, false)
	rb.add_child(mesh_node)
	parent.add_child(rb)
	return {"body": rb, "pos": pos, "hp": 90.0, "max_hp": 90.0, "mined": false}

static func build_base_flag(mats: ProceduralMaterials) -> Node3D:
	var root := Node3D.new()
	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.04; pc.bottom_radius = 0.055; pc.height = 3.2
	pole.mesh = pc
	pole.material_override = mats.door_wood
	pole.position.y = 1.6
	root.add_child(pole)
	var cloth_m := StandardMaterial3D.new()
	cloth_m.albedo_color = Color(0.86, 0.58, 0.20)
	cloth_m.roughness = 0.90
	cloth_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var banner := _make_mesh_box(Vector3(1.15, 0.65, 0.05), cloth_m, Vector3(0.58, 2.75, 0))
	banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(banner)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.74, 0.38)
	light.light_energy = 1.8
	light.omni_range = 7.5
	light.position = Vector3(0, 2.9, 0)
	root.add_child(light)
	return root

static func _add_wrecked_car(parent: Node3D, mats: ProceduralMaterials, pos: Vector3, rot_y: float, body_mat: Material) -> void:
	var car := StaticBody3D.new()
	car.collision_layer = LAYER_WALL
	car.collision_mask = 0
	car.position = pos
	car.rotation.y = rot_y

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(4.1, 1.4, 1.82)
	col.shape = cs
	col.position = Vector3(0, 0.72, 0)
	car.add_child(col)

	# Lower sedan body with sloped hood & trunk
	car.add_child(_make_mesh_box(Vector3(4.05, 0.56, 1.76), body_mat, Vector3(0, 0.56, 0)))
	var cab := _make_mesh_box(Vector3(2.05, 0.58, 1.56), body_mat, Vector3(-0.18, 1.08, 0))
	car.add_child(cab)
	var ws := _make_mesh_box(Vector3(0.55, 0.52, 1.48), mats.glass_window, Vector3(0.88, 1.04, 0))
	ws.rotation_degrees.z = -34.0
	car.add_child(ws)
	var rw := _make_mesh_box(Vector3(0.52, 0.48, 1.48), mats.glass_window, Vector3(-1.24, 1.02, 0))
	rw.rotation_degrees.z = 36.0
	car.add_child(rw)
	for bx in [-2.06, 2.06]:
		car.add_child(_make_mesh_box(Vector3(0.18, 0.18, 1.82), mats.metal_dark, Vector3(bx, 0.36, 0)))
	for wx in [-1.32, 1.32]:
		for wz in [-0.86, 0.86]:
			var w := MeshInstance3D.new()
			var wc := CylinderMesh.new()
			wc.top_radius = 0.33; wc.bottom_radius = 0.33; wc.height = 0.24; wc.radial_segments = 10
			w.mesh = wc
			w.material_override = mats.rubber_dark
			w.rotation_degrees.x = 90.0
			w.position = Vector3(wx, 0.33, wz)
			car.add_child(w)
	parent.add_child(car)

static func _add_awning(parent: Node3D, mats: ProceduralMaterials, pos: Vector3, size: Vector3, slope_deg: float, mat: Material, rot_y: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation_degrees.y = rot_y
	var roof := _make_mesh_box(size, mat, Vector3.ZERO)
	roof.rotation_degrees.x = slope_deg
	pivot.add_child(roof)
	for sx in [-size.x * 0.42, size.x * 0.42]:
		var bracket := _make_mesh_box(Vector3(0.08, 0.08, size.z * 0.7), mats.metal_dark, Vector3(sx, -0.22, -size.z * 0.15))
		bracket.rotation_degrees.x = 24.0
		pivot.add_child(bracket)
	parent.add_child(pivot)

static func _add_sign_3d(parent: Node3D, text: String, pos: Vector3, rot_y: float, col: Color) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 54
	lbl.pixel_size = 0.008
	lbl.modulate = col
	lbl.outline_modulate = Color(0.02, 0.03, 0.04)
	lbl.outline_size = 8
	lbl.position = pos
	lbl.rotation_degrees.y = rot_y
	parent.add_child(lbl)

static func _add_wire(parent: Node3D, mat: Material, a: Vector3, b: Vector3) -> void:
	var segs := 6
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var p0 := a.lerp(b, t0); p0.y -= sin(t0 * PI) * 0.85
		var p1 := a.lerp(b, t1); p1.y -= sin(t1 * PI) * 0.85
		var mid := (p0 + p1) * 0.5
		var seg_len := p0.distance_to(p1)
		var w := _make_mesh_box(Vector3(0.035, 0.035, seg_len), mat, mid)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(w)
		w.look_at(p1, Vector3.UP)

static func _add_interior_details(parent: Node3D, mats: ProceduralMaterials, static_room_props: Array) -> void:
	# Safehouse real 3D rug, bed, couch & chair (CC0 Quaternius GLBs!)
	var rug := ModelLoader.spawn("carpet.glb", 1.25, 0.0, Vector3(-20.8, 0.082, 20.4), false)
	parent.add_child(rug)
	static_room_props.append({"room": "safehouse", "node": rug})

	var bed := ModelLoader.spawn("bed.glb", 0.54, 90.0, Vector3(-24.2, 0.068, 22.8), false)
	parent.add_child(bed)
	static_room_props.append({"room": "safehouse", "node": bed})

	var couch := ModelLoader.spawn("couch.glb", 0.48, 270.0, Vector3(-16.8, 0.068, 18.2), false)
	parent.add_child(couch)
	static_room_props.append({"room": "safehouse", "node": couch})

	var chair := ModelLoader.spawn("chair.glb", 0.50, 140.0, Vector3(-22.2, 0.03, 21.6), false)
	parent.add_child(chair)
	static_room_props.append({"room": "safehouse", "node": chair})

	var office_chair := ModelLoader.spawn("chair.glb", 0.50, -35.0, Vector3(-1.2, 0.03, -5.2), false)
	parent.add_child(office_chair)
	static_room_props.append({"room": "office", "node": office_chair})

	var b_shelf := ModelLoader.spawn("bookshelf.glb", 0.46, 0.0, Vector3(8.5, 0.03, -9.2), false)
	parent.add_child(b_shelf)
	static_room_props.append({"room": "office", "node": b_shelf})

	# Garage stacked spare tires
	var tires := Node3D.new()
	tires.position = Vector3(-17.8, 0.0, -22.2)
	for i in 3:
		var t := MeshInstance3D.new()
		var tor := TorusMesh.new(); tor.inner_radius = 0.22; tor.outer_radius = 0.42
		t.mesh = tor; t.material_override = mats.rubber_dark
		t.position.y = 0.12 + float(i) * 0.23
		t.scale = Vector3(1, 0.55, 1)
		tires.add_child(t)
	parent.add_child(tires)
	static_room_props.append({"room": "north_garage", "node": tires})

	# Minimarket cardboard box stacks
	var boxes := Node3D.new()
	boxes.position = Vector3(21.8, 0.0, -23.8)
	boxes.add_child(_make_mesh_box(Vector3(0.72, 0.56, 0.65), mats.cardboard, Vector3(0, 0.28, 0)))
	boxes.add_child(_make_mesh_box(Vector3(0.58, 0.48, 0.54), mats.cardboard, Vector3(0.08, 0.78, -0.05)))
	boxes.add_child(_make_mesh_box(Vector3(0.62, 0.42, 0.58), mats.cardboard, Vector3(0.75, 0.21, 0.1)))
	parent.add_child(boxes)
	static_room_props.append({"room": "market", "node": boxes})

static func _make_mesh_box(size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi
