class_name ModelLoader
extends RefCounted

static var _cache := {}
static var _matte_done := {}

static func spawn(filename: String, scale_val: float, rot_y_deg := 0.0, pos := Vector3.ZERO, shadows := false) -> Node3D:
	var path := "res://assets/models/" + filename
	if not _cache.has(path):
		_cache[path] = load(path) as PackedScene
	var scene: PackedScene = _cache[path]
	if scene == null:
		return Node3D.new()
	var inst := scene.instantiate() as Node3D
	inst.scale = Vector3.ONE * scale_val
	inst.rotation_degrees.y = rot_y_deg
	inst.position = pos
	_set_shadows_recursive(inst, shadows)
	if not _matte_done.has(path):
		_matte_done[path] = true
		var is_metal := filename in ["pistol.glb", "shotgun.glb", "ac_unit.glb", "dumpster.glb", "lootbox.glb", "gascan.glb", "streetlight.glb", "sign_stop.glb", "trashcan.glb"]
		_deplasticize(inst, is_metal)
	return inst

static func _set_shadows_recursive(node: Node, enabled: bool) -> void:
	if node is MeshInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_set_shadows_recursive(c, enabled)

static func _deplasticize(node: Node, is_metal: bool) -> void:
	# Modifies the shared imported material ONCE per GLB file:
	# kills the flat glossy toy/plastilina look with zero runtime duplication!
	if node is MeshInstance3D and node.mesh != null:
		for i in node.mesh.get_surface_count():
			var mat: Material = node.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				if is_metal:
					mat.roughness = maxf(mat.roughness, 0.62)
					mat.metallic = clampf(mat.metallic, 0.25, 0.55)
					mat.metallic_specular = 0.32
				else:
					mat.roughness = maxf(mat.roughness, 0.90)
					mat.metallic = 0.0
					mat.metallic_specular = 0.14
				# Grounded desaturated adult survival tone (never bright toy colors)
				var c: Color = mat.albedo_color
				mat.albedo_color = Color.from_hsv(c.h, c.s * 0.72, c.v * 0.86, c.a)
	for c in node.get_children():
		_deplasticize(c, is_metal)

static func find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var found := find_skeleton(c)
		if found != null:
			return found
	return null
