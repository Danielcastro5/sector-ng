class_name CharacterRigBuilder
extends RefCounted

static var _shadow_mesh: CylinderMesh
static var _shadow_mat: StandardMaterial3D

static func _get_contact_shadow() -> MeshInstance3D:
	if _shadow_mesh == null:
		_shadow_mesh = CylinderMesh.new()
		_shadow_mesh.top_radius = 0.42
		_shadow_mesh.bottom_radius = 0.42
		_shadow_mesh.height = 0.01
		_shadow_mesh.radial_segments = 10
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.48)
		_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = _shadow_mesh
	mi.material_override = _shadow_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0.03, 0)
	return mi

static func build_player_rig() -> Dictionary:
	var root := Node3D.new()
	root.add_child(_get_contact_shadow())

	var upper := Node3D.new()
	root.add_child(upper)

	# Disable heavy skinned shadow pass on Intel UHD; grounded contact shadow + flashlight carry realism
	var model := ModelLoader.spawn("swat.glb", 0.96, 90.0, Vector3.ZERO, false)
	upper.add_child(model)
	var skel := ModelLoader.find_skeleton(model)
	var bone_cache := _cache_bones(skel)

	# Real sculpted 3D Pistol & Shotgun GLB models seated right in the operator's raised hands
	var pistol := Node3D.new()
	var p_model := ModelLoader.spawn("pistol.glb", 0.17, 0.0, Vector3(0.56, 1.32, 0.06), false)
	pistol.add_child(p_model)
	upper.add_child(pistol)

	var shotgun := Node3D.new()
	var s_model := ModelLoader.spawn("shotgun.glb", 0.16, 0.0, Vector3(0.62, 1.31, 0.05), false)
	shotgun.add_child(s_model)
	shotgun.visible = false
	upper.add_child(shotgun)

	# Visible swinging 3D Axe & Hammer tool pivots (hidden until chopping/mining!)
	var axe_pivot := Node3D.new()
	axe_pivot.position = Vector3(0.32, 1.24, 0.22)
	axe_pivot.visible = false
	var a_handle := MeshInstance3D.new()
	var ah_m := BoxMesh.new(); ah_m.size = Vector3(0.05, 0.72, 0.05)
	a_handle.mesh = ah_m
	var wood_m := StandardMaterial3D.new(); wood_m.albedo_color = Color(0.48, 0.30, 0.16); wood_m.roughness = 0.9
	a_handle.material_override = wood_m
	a_handle.position = Vector3(0, 0.32, 0)
	axe_pivot.add_child(a_handle)
	var a_blade := MeshInstance3D.new()
	var ab_m := BoxMesh.new(); ab_m.size = Vector3(0.24, 0.18, 0.04)
	a_blade.mesh = ab_m
	var steel_m := StandardMaterial3D.new(); steel_m.albedo_color = Color(0.68, 0.72, 0.76); steel_m.roughness = 0.55; steel_m.metallic = 0.6
	a_blade.material_override = steel_m
	a_blade.position = Vector3(0.11, 0.60, 0)
	axe_pivot.add_child(a_blade)
	upper.add_child(axe_pivot)

	var hammer_pivot := Node3D.new()
	hammer_pivot.position = Vector3(0.32, 1.24, 0.22)
	hammer_pivot.visible = false
	var h_handle := MeshInstance3D.new()
	var hh_m := BoxMesh.new(); hh_m.size = Vector3(0.045, 0.56, 0.045)
	h_handle.mesh = hh_m; h_handle.material_override = wood_m; h_handle.position = Vector3(0, 0.24, 0)
	hammer_pivot.add_child(h_handle)
	var h_head := MeshInstance3D.new()
	var hd_m := BoxMesh.new(); hd_m.size = Vector3(0.26, 0.12, 0.11)
	h_head.mesh = hd_m; h_head.material_override = steel_m; h_head.position = Vector3(0.02, 0.50, 0)
	hammer_pivot.add_child(h_head)
	upper.add_child(hammer_pivot)

	var muzzle := Node3D.new()
	muzzle.position = Vector3(0.92, 1.34, 0.06)
	upper.add_child(muzzle)

	# High-contrast shadow-casting tactical flashlight (points along +X)
	var flash := SpotLight3D.new()
	flash.light_color = Color(0.92, 0.96, 1.0)
	flash.light_energy = 14.0
	flash.spot_range = 22.0
	flash.spot_angle = 31.0
	flash.spot_angle_attenuation = 1.42
	flash.spot_attenuation = 1.06
	flash.shadow_enabled = true
	flash.shadow_bias = 0.035
	flash.position = Vector3(0.42, 1.32, 0.06)
	flash.rotation_degrees = Vector3(-6.0, -90.0, 0.0)
	upper.add_child(flash)

	# Close-range peripheral glow so player silhouette stays crisp in darkness
	var near_glow := OmniLight3D.new()
	near_glow.light_color = Color(0.68, 0.78, 0.90)
	near_glow.light_energy = 0.95
	near_glow.omni_range = 3.6
	near_glow.omni_attenuation = 1.5
	near_glow.position = Vector3(0.05, 1.45, 0.0)
	upper.add_child(near_glow)

	# Dynamic muzzle flash point light (kept faintly >0 to prevent first-shot shader hitch)
	var muzzle_light := OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.72, 0.35)
	muzzle_light.light_energy = 0.001
	muzzle_light.omni_range = 9.0
	muzzle_light.position = Vector3(0.98, 1.28, 0.13)
	upper.add_child(muzzle_light)

	var l_leg := Node3D.new()
	var r_leg := Node3D.new()
	root.add_child(l_leg)
	root.add_child(r_leg)

	var rig := {
		"root": root,
		"upper": upper,
		"skel": skel,
		"bones": bone_cache,
		"pistol": pistol,
		"shotgun": shotgun,
		"axe_tool": axe_pivot,
		"hammer_tool": hammer_pivot,
		"muzzle": muzzle,
		"flashlight": flash,
		"muzzle_light": muzzle_light,
		"left_leg": l_leg,
		"right_leg": r_leg
	}
	animate_player(rig, 0.0, false, 0.0, 0.0)
	return rig

static func build_enemy_rig(variant: int) -> Dictionary:
	var root := Node3D.new()
	root.add_child(_get_contact_shadow())

	var models := ["zombie_worker.glb", "zombie_casual.glb", "zombie_farmer.glb"]
	var torso := Node3D.new()
	root.add_child(torso)

	# ZERO per-zombie material duplication & ZERO heavy skinned shadow passes (massive stability boost!)
	var m_file: String = models[variant % models.size()]
	var model := ModelLoader.spawn(m_file, 0.94 + float(variant % 3) * 0.04, 90.0, Vector3.ZERO, false)
	torso.add_child(model)

	var skel := ModelLoader.find_skeleton(model)
	var bone_cache := _cache_bones(skel)

	# Faint eerie eyes that glow amber/red when investigating/chasing
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.2, 0.18, 0.16)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.2, 0.18, 0.16)
	eye_mat.emission_energy_multiplier = 0.4
	for ez in [-0.042, 0.042]:
		var eye := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.017
		sp.height = 0.034
		eye.mesh = sp
		eye.material_override = eye_mat
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.position = Vector3(0.16, 1.56, ez)
		torso.add_child(eye)

	var el_leg := Node3D.new()
	var er_leg := Node3D.new()
	var el_arm := Node3D.new()
	var er_arm := Node3D.new()
	root.add_child(el_leg)
	root.add_child(er_leg)
	torso.add_child(el_arm)
	torso.add_child(er_arm)

	var rig := {
		"root": root,
		"torso": torso,
		"skel": skel,
		"bones": bone_cache,
		"left_leg": el_leg,
		"right_leg": er_leg,
		"left_arm": el_arm,
		"right_arm": er_arm,
		"eye_mat": eye_mat
	}
	animate_zombie(rig, 0.0, 0.0, "patrol", 0.0)
	return rig

static func animate_player(rig: Dictionary, move_amt: float, crouch: bool, phase: float, recoil: float) -> void:
	var skel: Skeleton3D = rig["skel"]
	if skel == null:
		return
	var bc: Dictionary = rig["bones"]
	var breath := sin(Time.get_ticks_msec() * 0.0028) * 0.032

	# Exact measured axes on swat.glb (rig +X=fwd, +Y=up, +Z=right):
	# UpperLeg.L: +Z swings FORWARD | UpperLeg.R: -Z swings FORWARD
	# LowerLeg.L/R: +X bends knee BACKWARD
	var stride := sin(phase) * 0.50 * move_amt
	var crouch_hip := 0.42 if crouch else 0.0
	var l_knee := maxf(0.0, -cos(phase)) * 0.58 * move_amt + (0.68 if crouch else 0.08)
	var r_knee := maxf(0.0, cos(phase)) * 0.58 * move_amt + (0.68 if crouch else 0.08)

	_set_pose(skel, bc, "UpperLeg.L", Vector3(0.0, 0.0, stride + crouch_hip))
	_set_pose(skel, bc, "UpperLeg.R", Vector3(0.0, 0.0, stride - crouch_hip))
	_set_pose(skel, bc, "LowerLeg.L", Vector3(l_knee, 0.0, 0.0))
	_set_pose(skel, bc, "LowerLeg.R", Vector3(r_knee, 0.0, 0.0))

	# Natural weight shift & slight counter-twist
	_set_pose(skel, bc, "Hips", Vector3(0.0, 0.0, -stride * 0.08))
	_set_pose(skel, bc, "Torso", Vector3((0.18 if crouch else 0.05) + breath - recoil * 0.35, stride * 0.14, 0.0))
	_set_pose(skel, bc, "Head", Vector3(-breath * 0.6, -stride * 0.08, 0.0))

	# Both arms raised FORWARD holding the weapon cleanly (measured: L=-Z fwd, R=+Z fwd, -X down!)
	var rec := recoil * 0.62
	var aim_bob := sin(phase * 2.0) * 0.05 * move_amt + breath
	var hand_sway := sin(phase) * 0.06 * move_amt
	_set_pose(skel, bc, "UpperArm.L", Vector3(-0.26 + rec + aim_bob, 0.0, -1.32 + hand_sway))
	_set_pose(skel, bc, "UpperArm.R", Vector3(-0.24 + rec + aim_bob, 0.0, 1.38 + hand_sway))
	_set_pose(skel, bc, "LowerArm.L", Vector3(-0.08, 0.0, -0.34))
	_set_pose(skel, bc, "LowerArm.R", Vector3(-0.08, 0.0, 0.14))

static func animate_zombie(rig: Dictionary, move_amt: float, phase: float, state: String, atk_t: float) -> void:
	var skel: Skeleton3D = rig["skel"]
	if skel == null:
		return
	var bc: Dictionary = rig["bones"]
	var chase := (state == "chase")
	var sway := sin(phase * 0.5) * (0.16 if chase else 0.10) * move_amt
	var amp := 0.72 if chase else 0.48
	var stride := sin(phase) * amp * move_amt

	# Real alternating forward/backward zombie stride (L=+Z fwd, R=-Z fwd, knee=+X back!)
	var l_knee := maxf(0.0, -cos(phase)) * 0.65 * move_amt + 0.10
	var r_knee := maxf(0.0, cos(phase)) * 0.85 * move_amt + 0.18 # asymmetric drag limp!
	_set_pose(skel, bc, "UpperLeg.L", Vector3(0.0, 0.0, stride))
	_set_pose(skel, bc, "UpperLeg.R", Vector3(0.0, 0.0, stride * 0.88))
	_set_pose(skel, bc, "LowerLeg.L", Vector3(l_knee, 0.0, 0.0))
	_set_pose(skel, bc, "LowerLeg.R", Vector3(r_knee, 0.0, 0.0))

	# Hunched shambling spine & tilted head
	_set_pose(skel, bc, "Torso", Vector3(0.32 if chase else 0.22, sway, sway * 0.6))
	_set_pose(skel, bc, "Head", Vector3(0.18, -sway * 0.8, sin(phase * 0.7) * 0.16))

	# Creepy swaying arms: drooping down when patrolling, reaching STRAIGHT FORWARD when chasing!
	var lunge := sin(atk_t * PI) * 0.85 if atk_t > 0.0 else 0.0
	var arm_sway := sin(phase) * (0.28 if chase else 0.22) * move_amt
	if chase:
		_set_pose(skel, bc, "UpperArm.L", Vector3(-0.22 - lunge * 0.5, 0.0, -1.28 + arm_sway))
		_set_pose(skel, bc, "UpperArm.R", Vector3(-0.18 + lunge * 0.35, 0.0, 1.24 + arm_sway))
		_set_pose(skel, bc, "LowerArm.L", Vector3(-0.12, 0.0, -0.22))
		_set_pose(skel, bc, "LowerArm.R", Vector3(-0.12, 0.0, 0.18))
	else:
		# Patrolling: creepy loose hanging arms swinging forward & back with every step
		_set_pose(skel, bc, "UpperArm.L", Vector3(-0.98, 0.0, -0.35 + arm_sway))
		_set_pose(skel, bc, "UpperArm.R", Vector3(-0.94, 0.0, 0.35 - arm_sway))
		_set_pose(skel, bc, "LowerArm.L", Vector3(-0.18, 0.0, -0.25))
		_set_pose(skel, bc, "LowerArm.R", Vector3(-0.18, 0.0, 0.25))

static func _cache_bones(skel: Skeleton3D) -> Dictionary:
	var d := {}
	if skel == null:
		return d
	for bn in ["Hips", "Torso", "Chest", "Neck", "Head", "UpperArm.L", "LowerArm.L", "UpperArm.R", "LowerArm.R", "UpperLeg.L", "LowerLeg.L", "UpperLeg.R", "LowerLeg.R"]:
		var idx := skel.find_bone(bn)
		if idx != -1:
			d[bn] = {"idx": idx, "rest": skel.get_bone_rest(idx).basis.get_rotation_quaternion()}
	return d

static func _set_pose(skel: Skeleton3D, bc: Dictionary, bn: String, euler: Vector3) -> void:
	if not bc.has(bn):
		return
	var entry: Dictionary = bc[bn]
	skel.set_bone_pose_rotation(entry["idx"], entry["rest"] * Quaternion.from_euler(euler))
