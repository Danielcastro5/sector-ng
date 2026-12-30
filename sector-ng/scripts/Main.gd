extends Node3D

var mats: ProceduralMaterials
var world_data: Dictionary
var audio: AudioSynth
var hud: HudController
var cam: Camera3D

var mode := "title" # title, playing, won, lost
var paused := false
var settings := SaveManager.default_settings()
var cam_sens := 0.42
var session_id := ""
var session_name := "Sector Alpha"
var session_net_mode := "solo"
var player_body: CharacterBody3D
var player_rig: Dictionary
var p_aim_angle := -PI * 0.5
var p_walk_phase := 0.0
var p_step_timer := 0.0
var p_hp := Tuning.HP_MAX
var p_stamina := Tuning.STAMINA_MAX
var p_crouch := false
var p_flash_on := true
var p_medkits := 2
var p_decoys := 3
var p_scrap := 0
var p_sticks := 0
var p_cloth := 0
var p_wood := 0
var p_stone := 0
var p_adobe := 0
var p_has_axe := false
var p_has_hammer := false
var p_has_flag := false
var p_bleeding := false
var bleed_tick := 0.0
var base_placed := false
var base_pos := Vector2.ZERO
var base_flag_node: Node3D = null
var base_alert_cd := 0.0
var vision_accum := 0.0
var active_action = null # {kind, ref, label, t, dur, target_pos}
var falling_trees: Array = []
var p_cases := 0
var p_noise := "BAJO"
var p_noise_timer := 0.0

var current_weapon := "pistol"
var weapon_rt := {
	"pistol": {"mag": 12, "reserve": 36, "jammed": false},
	"shotgun": {"mag": 6, "reserve": 18, "jammed": false}
}
var fire_cd := 0.0
var reload_timer := 0.0
var clearing_jam := false
var recoil_offset := 0.0
var muzzle_timer := 0.0
var cam_shake := 0.0
var heartbeat_timer := 0.0

var cam_yaw_deg := Tuning.CAM_YAW_DEG
var cam_target_yaw_deg := Tuning.CAM_YAW_DEG
var cam_dist := Tuning.CAM_DIST_DEFAULT
var cam_focus := Vector3(0, 0, 4)
var orbiting_cam := false
var title_time := 0.0
var current_room_id := "exterior"

var enemies: Array = []
var sound_rings: Array = []
var tracers: Array = []
var particles: Array = []
var decoys: Array = []
var blood_decals: Array = []
var interact_candidate = null

var run_time := 0.0
var kills := 0
var shots := 0
var barricades_built := 0
var built_barricades: Array = []
var dying_enemies: Array = []
var growing_blood: Array = []
var explored_rooms := {}
var rain_mesh: MultiMeshInstance3D
var rain_drops: Array = []
var env_node: WorldEnvironment
var moon_light: DirectionalLight3D
var quality_idx := 1 # 0=BAJO, 1=MEDIO, 2=ALTO
var style_idx := 0
var style_rain_enabled := true

# Pre-allocated shared FX resources (prevents OpenGL driver stalls/freezes!)
var fx_ring_mesh: TorusMesh
var fx_spark_mesh: BoxMesh
var fx_blood_mesh: CylinderMesh
var fx_decoy_mesh: CylinderMesh
var fx_decoy_shape: SphereShape3D
var fx_spark_mat_gold: StandardMaterial3D
var fx_spark_mat_wood: StandardMaterial3D
var fx_spark_mat_blood: StandardMaterial3D
var fx_spark_mat_glass: StandardMaterial3D
var fx_blood_mat: StandardMaterial3D
var fx_tracer_mat: StandardMaterial3D
var fx_decoy_mat: StandardMaterial3D
var aim_laser: MeshInstance3D
var aim_laser_mat: StandardMaterial3D
var aim_dot: MeshInstance3D
var aim_dot_mat: StandardMaterial3D
var hud_accum := 0.0
var ring_pool: Array = []
var ring_cursor := 0

func _ready() -> void:
	# Cap FPS slightly so integrated laptop GPU stays cool and never throttles/freezes!
	Engine.max_fps = 45
	mats = ProceduralMaterials.new()
	audio = AudioSynth.new()
	add_child(audio)
	_init_shared_fx()

	# World Environment (Forward+ ACES, SSAO, Glow, Volumetric Fog)
	env_node = WorldEnvironment.new()
	env_node.environment = ProceduralMaterials.create_world_environment()
	add_child(env_node)

	# Cold moonlight directional shadow light (readable silhouettes + crisp shadows)
	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.54, 0.68, 0.90)
	moon_light.light_energy = 0.36
	moon_light.shadow_enabled = true
	moon_light.shadow_bias = 0.05
	moon_light.directional_shadow_max_distance = 45.0
	moon_light.rotation_degrees = Vector3(-48.0, 38.0, 0.0)
	add_child(moon_light)

	cam = Camera3D.new()
	cam.fov = Tuning.CAM_FOV
	cam.near = 0.5
	cam.far = 110.0
	add_child(cam)

	world_data = WorldBuilder.build_world(self, mats)
	_build_rain()
	_build_player()

	hud = HudController.new()
	add_child(hud)
	hud.start_pressed.connect(_start_match)
	hud.restart_pressed.connect(_start_match)
	hud.quality_pressed.connect(_cycle_quality)
	hud.style_pressed.connect(_cycle_style)
	hud.craft_requested.connect(_handle_craft)

	hud.main_menu.continue_requested.connect(_continue_last_session)
	hud.main_menu.new_session_requested.connect(_start_new_session)
	hud.main_menu.load_session_requested.connect(_load_saved_session)
	hud.main_menu.delete_session_requested.connect(_delete_saved_session)
	hud.main_menu.settings_changed.connect(_on_settings_changed)
	hud.main_menu.resume_requested.connect(_toggle_pause)
	hud.main_menu.save_requested.connect(func():
		if _save_current_session():
			hud.main_menu.notify_session_saved("Sesion guardada correctamente")
		else:
			hud.main_menu.notify_session_saved("Error al guardar la sesion")
	)
	hud.main_menu.return_menu_requested.connect(_return_to_main_menu)
	hud.main_menu.quit_requested.connect(_quit_cleanly)

	settings = SaveManager.load_settings()
	_apply_settings(settings)

	_spawn_enemies()
	hud.show_main_menu(SaveManager.list_sessions(), settings)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_cleanly()

func _quit_cleanly() -> void:
	set_process(false)
	set_physics_process(false)
	if mode == "playing":
		_save_current_session()
	if audio:
		audio.stop_all()
	get_tree().quit(0)

func _build_player() -> void:
	player_body = CharacterBody3D.new()
	player_body.collision_layer = WorldBuilder.LAYER_PLAYER
	player_body.collision_mask = WorldBuilder.LAYER_FLOOR | WorldBuilder.LAYER_WALL | WorldBuilder.LAYER_SILL | WorldBuilder.LAYER_DOOR | WorldBuilder.LAYER_PROP | WorldBuilder.LAYER_ENEMY
	player_body.position = Vector3(SectorMap.PLAYER_SPAWN.x, 0.0, SectorMap.PLAYER_SPAWN.y)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = Tuning.PLAYER_RADIUS
	cap.height = Tuning.PLAYER_HEIGHT_STAND
	col.shape = cap
	col.position = Vector3(0, Tuning.PLAYER_HEIGHT_STAND * 0.5, 0)
	player_body.add_child(col)

	player_rig = CharacterRigBuilder.build_player_rig()
	player_body.add_child(player_rig["root"])
	add_child(player_body)

func _build_rain() -> void:
	var count := 150
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = count
	var bm := BoxMesh.new()
	bm.size = Vector3(0.005, 0.48, 0.005)
	mm.mesh = bm

	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.62, 0.74, 0.84, 0.16)
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	rain_mesh = MultiMeshInstance3D.new()
	rain_mesh.multimesh = mm
	rain_mesh.material_override = r_mat
	rain_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain_mesh)

	for i in count:
		rain_drops.append({
			"pos": Vector3(randf_range(-18, 18), randf_range(0.5, 14.0), randf_range(-14, 14)),
			"spd": randf_range(16.0, 24.0)
		})

func _spawn_enemies() -> void:
	for e in enemies:
		if is_instance_valid(e["body"]):
			e["body"].queue_free()
		if is_instance_valid(e["marker"]):
			e["marker"].queue_free()
	enemies.clear()

	for i in SectorMap.ENEMIES.size():
		var def: Dictionary = SectorMap.ENEMIES[i]
		var body := CharacterBody3D.new()
		body.collision_layer = WorldBuilder.LAYER_ENEMY
		body.collision_mask = WorldBuilder.LAYER_FLOOR | WorldBuilder.LAYER_WALL | WorldBuilder.LAYER_SILL | WorldBuilder.LAYER_DOOR | WorldBuilder.LAYER_PROP | WorldBuilder.LAYER_PLAYER | WorldBuilder.LAYER_ENEMY
		body.position = Vector3(def["x"], 0.0, def["z"])
		body.set_meta("enemy_id", def["id"])

		var col := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = Tuning.ENEMY_RADIUS
		cap.height = Tuning.PLAYER_HEIGHT_STAND
		col.shape = cap
		col.position = Vector3(0, Tuning.PLAYER_HEIGHT_STAND * 0.5, 0)
		body.add_child(col)

		var rig := CharacterRigBuilder.build_enemy_rig(i)
		body.add_child(rig["root"])
		add_child(body)

		var marker := Label.new()
		marker.text = "?"
		marker.add_theme_font_size_override("font_size", 20)
		marker.visible = false
		hud.marker_layer.add_child(marker) if hud else null

		enemies.append({
			"def": def,
			"body": body,
			"rig": rig,
			"marker": marker,
			"hp": def["hp"],
			"angle": randf() * TAU,
			"state": "patrol",
			"patrol_idx": 0,
			"inv_pos": Vector2(def["x"], def["z"]),
			"state_timer": 0.0,
			"atk_cd": 0.0,
			"bang_cd": 0.0,
			"walk_phase": randf() * 10.0,
			"stagger": 0.0,
			"dead": false
		})

func _start_match() -> void:
	mode = "playing"
	hud.set_mode_playing()
	player_body.position = Vector3(SectorMap.PLAYER_SPAWN.x, 0.0, SectorMap.PLAYER_SPAWN.y)
	p_aim_angle = -PI * 0.5
	p_hp = Tuning.HP_MAX
	p_stamina = Tuning.STAMINA_MAX
	p_crouch = false
	p_flash_on = true
	player_rig["flashlight"].visible = true
	p_medkits = 2
	p_decoys = 3
	p_scrap = 0
	p_sticks = 0
	p_cloth = 0
	p_wood = 0
	p_stone = 0
	p_adobe = 0
	p_has_axe = false
	p_has_hammer = false
	p_has_flag = false
	p_bleeding = false
	bleed_tick = 0.0
	base_placed = false
	base_alert_cd = 0.0
	if base_flag_node != null:
		base_flag_node.queue_free()
		base_flag_node = null
	p_cases = 0
	p_noise = "BAJO"
	current_weapon = "pistol"
	weapon_rt = {
		"pistol": {"mag": 12, "reserve": 36, "jammed": false},
		"shotgun": {"mag": 6, "reserve": 18, "jammed": false}
	}
	player_rig["pistol"].visible = true
	player_rig["shotgun"].visible = false
	fire_cd = 0.0
	reload_timer = 0.0
	clearing_jam = false
	run_time = 0.0
	kills = 0
	shots = 0
	cam_yaw_deg = Tuning.CAM_YAW_DEG
	cam_target_yaw_deg = Tuning.CAM_YAW_DEG
	cam_dist = Tuning.CAM_DIST_DEFAULT
	cam_focus = Vector3(player_body.position.x, 0.85, player_body.position.z - 1.5)

	# Reset dynamic world state
	for p in world_data["prop_initials"]:
		var rb: RigidBody3D = p["body"]
		rb.global_position = p["pos"]
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.rotation = Vector3.ZERO
	for d in world_data["doors"].values():
		d["is_open"] = false
		d["angle"] = 0.0
		d["target_angle"] = 0.0
		d["pivot"].rotation.y = d["base_rot"]
	for w in world_data["windows"].values():
		w["hp"] = w["max_hp"]
		w["broken"] = false
		w["mesh"].visible = true
		w["mesh"].material_override = mats.glass_window
		w["shards"].visible = false
		w["body"].collision_layer = WorldBuilder.LAYER_GLASS
	for tr in world_data["trees"]:
		tr["hp"] = tr["max_hp"]
		tr["chopped"] = false
		tr["body"].visible = true
		tr["body"].collision_layer = WorldBuilder.LAYER_WALL
	for rk in world_data["rocks"]:
		rk["hp"] = rk["max_hp"]
		rk["mined"] = false
		rk["body"].visible = true
		rk["body"].collision_layer = WorldBuilder.LAYER_SILL
	for wv in world_data["walls"]:
		wv["hp"] = 120.0
		wv["broken"] = false
		wv["mesh"].visible = true
		wv["body"].collision_layer = WorldBuilder.LAYER_SILL if wv["def"]["h"] <= Tuning.WINDOW_SILL_HEIGHT + 0.06 else WorldBuilder.LAYER_WALL
	for l in world_data["loot"]:
		l["collected"] = false
		l["node"].visible = true
	for r in world_data["rooms"].values():
		r["reveal"] = 0.0
		r["target_reveal"] = 0.0
		r["explored"] = false

	for b in blood_decals:
		b.queue_free()
	blood_decals.clear()
	growing_blood.clear()
	dying_enemies.clear()
	for bb in built_barricades:
		bb.queue_free()
	built_barricades.clear()
	falling_trees.clear()
	active_action = null
	_restore_weapon_visual()
	barricades_built = 0
	explored_rooms.clear()
	for dc in decoys:
		dc["body"].queue_free()
	decoys.clear()
	for sr in ring_pool:
		sr["active"] = false
		sr["node"].visible = false

	_spawn_enemies()
	# Attach markers cleanly after hud is ready
	for e in enemies:
		if e["marker"].get_parent() == null:
			hud.marker_layer.add_child(e["marker"])

func _input(event: InputEvent) -> void:
	if mode == "title" and hud.is_intro_active():
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
			hud.skip_intro()
			get_viewport().set_input_as_handled()
		return
	# Intercept TAB & ESC BEFORE Godot GUI focus consumes them so crafting & pause ALWAYS work!
	if mode != "playing":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB and not paused:
			hud.toggle_craft()
			if hud.is_craft_open():
				orbiting_cam = false
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if hud.is_craft_open():
				hud.close_craft()
			else:
				_toggle_pause()
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if mode != "playing":
		if event is InputEventKey and event.pressed and event.keycode == KEY_ENTER and mode != "title":
			_start_match()
		return
	if paused or hud.is_craft_open():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_C, KEY_CTRL:
				p_crouch = not p_crouch
			KEY_T:
				p_flash_on = not p_flash_on
				player_rig["flashlight"].visible = p_flash_on
				audio.play_click()
			KEY_P:
				_place_base_flag()
			KEY_V:
				_build_adobe_wall()
			KEY_1:
				_switch_weapon("pistol")
			KEY_2:
				_switch_weapon("shotgun")
			KEY_R:
				_start_reload_or_clear()
			KEY_E:
				_handle_interact()
			KEY_F:
				_handle_shove_or_kick()
			KEY_B:
				_build_barricade()
			KEY_G:
				_throw_decoy()
			KEY_H:
				_use_medkit()
			KEY_Q:
				cam_target_yaw_deg += 180.0
			KEY_F1:
				_cycle_quality()
			KEY_F2:
				_cycle_style()
			KEY_F3:
				hud.toggle_toolbar()
			KEY_Z:
				pass # Continuous hold handled in _update_aim_and_camera
			KEY_X:
				pass
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			orbiting_cam = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_try_fire()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist - 1.4, Tuning.CAM_DIST_MIN, Tuning.CAM_DIST_MAX)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist + 1.4, Tuning.CAM_DIST_MIN, Tuning.CAM_DIST_MAX)
	elif event is InputEventMouseMotion and orbiting_cam:
		cam_target_yaw_deg -= event.relative.x * cam_sens

func _process(delta: float) -> void:
	var dt := minf(0.05, delta)
	_update_rain(dt)
	_update_ambient_lights(Time.get_ticks_msec() * 0.001)
	_update_effects(dt)
	if mode == "title":
		_update_title_camera(dt)
	elif mode == "playing":
		hud_accum += dt
		if hud_accum >= 0.08:
			hud_accum = 0.0
			_push_hud()

func _physics_process(delta: float) -> void:
	if mode != "playing" or paused:
		return
	var dt := minf(0.05, delta)

	run_time += dt
	_update_player(dt)
	_update_doors(dt)
	_update_decoys(dt)
	_update_dying_enemies(dt)
	_update_active_action(dt)
	_update_falling_trees(dt)
	_update_enemies(dt)
	_update_aim_and_camera(dt)
	# Throttle expensive LOS/roof checks to ~15Hz for silky freeze-free laptop performance!
	vision_accum += dt
	if vision_accum >= 0.065:
		_update_vision(vision_accum)
		vision_accum = 0.0
	if base_alert_cd > 0.0:
		base_alert_cd -= dt
	if p_bleeding:
		bleed_tick += dt
		if bleed_tick >= 2.2:
			bleed_tick = 0.0
			p_hp = maxf(0.0, p_hp - 3.5)
			hud.trigger_damage_flash()
			if p_hp <= 0.0:
				_finish_match(false)
	audio.set_interior(current_room_id != "exterior")
	_update_interact_prompt()

func _update_title_camera(dt: float) -> void:
	title_time += dt
	var cx := -1.5 + sin(title_time * 0.14) * 3.0
	var cz := 4.4 + cos(title_time * 0.11) * 1.4
	var yaw := deg_to_rad(Tuning.CAM_YAW_DEG + sin(title_time * 0.09) * 14.0)
	var pitch := deg_to_rad(Tuning.CAM_PITCH_DEG)
	var dist := 18.8
	cam.position = Vector3(cx + sin(yaw) * cos(pitch) * dist, sin(pitch) * dist, cz + cos(yaw) * cos(pitch) * dist)
	cam.look_at(Vector3(cx, 0.9, cz - 1.2), Vector3.UP)

func _update_player(dt: float) -> void:
	if hud.is_craft_open():
		player_body.velocity = Vector3.ZERO
		return
	var in_fwd := (1.0 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 0.0)
	var in_right := (1.0 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) else 0.0)

	var moving := in_fwd != 0.0 or in_right != 0.0
	if moving and active_action != null:
		_cancel_action()
	var sprinting := Input.is_key_pressed(KEY_SHIFT) and moving and not p_crouch and p_stamina > 6.0

	if sprinting:
		p_stamina = maxf(0.0, p_stamina - Tuning.STAMINA_DRAIN_SPRINT * dt)
	else:
		p_stamina = minf(Tuning.STAMINA_MAX, p_stamina + (Tuning.STAMINA_REGEN_CROUCH if p_crouch else Tuning.STAMINA_REGEN) * dt)

	var speed := Tuning.PLAYER_CROUCH_SPEED if p_crouch else (Tuning.PLAYER_SPRINT_SPEED if sprinting else Tuning.PLAYER_WALK_SPEED)

	if moving:
		var fwd := -cam.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var dir := (fwd * in_fwd + right * in_right).normalized()
		player_body.velocity = Vector3(dir.x * speed, 0.0, dir.z * speed)
		player_body.move_and_slide()
		# Gently push dynamic RigidBody3D props player walks into
		for i in player_body.get_slide_collision_count():
			var col := player_body.get_slide_collision(i)
			var obj := col.get_collider()
			if obj is RigidBody3D:
				obj.apply_central_impulse(-col.get_normal() * 1.9)

		p_walk_phase += dt * speed * 2.55
		p_step_timer -= dt
		if p_step_timer <= 0.0:
			if sprinting:
				p_step_timer = Tuning.STEP_INTERVAL_SPRINT
				audio.play_step("sprint")
				_emit_noise(player_body.position.x, player_body.position.z, Tuning.NOISE_SPRINT, Color(0.84, 0.56, 0.25), true)
				p_noise = "ALTO"
				p_noise_timer = 0.65
			elif p_crouch:
				p_step_timer = Tuning.STEP_INTERVAL_CROUCH
				audio.play_step("crouch")
				_emit_noise(player_body.position.x, player_body.position.z, Tuning.NOISE_CROUCH, Color(0.38, 0.52, 0.62), false)
			else:
				p_step_timer = Tuning.STEP_INTERVAL_WALK
				audio.play_step("walk")
				_emit_noise(player_body.position.x, player_body.position.z, Tuning.NOISE_WALK, Color(0.58, 0.68, 0.78), true)
				if p_noise_timer <= 0.0:
					p_noise = "MEDIO"
					p_noise_timer = 0.45
	else:
		player_body.velocity = Vector3.ZERO
		p_walk_phase = 0.0

	if p_noise_timer > 0.0:
		p_noise_timer -= dt
		if p_noise_timer <= 0.0:
			p_noise = "BAJO"

	# Keep grounded
	player_body.position.y = 0.0

	if fire_cd > 0.0:
		fire_cd -= dt
	if reload_timer > 0.0:
		reload_timer -= dt
		if reload_timer <= 0.0:
			var wdef: Dictionary = Weapons.DEFS[current_weapon]
			var rt: Dictionary = weapon_rt[current_weapon]
			if clearing_jam:
				rt["jammed"] = false
				hud.show_toast("Arma desatascada")
			else:
				var take := mini(wdef["mag_size"] - rt["mag"], rt["reserve"])
				rt["mag"] += take
				rt["reserve"] -= take
			clearing_jam = false

	if p_hp < 38.0:
		heartbeat_timer -= dt
		if heartbeat_timer <= 0.0:
			audio.play_heartbeat()
			heartbeat_timer = 0.85 + (p_hp / 100.0) * 0.65

	# Animate real 49-bone SWAT skeleton (breathing idle, walking legs, knees, crouch, recoil!)
	recoil_offset *= pow(0.001, dt)
	player_rig["root"].rotation.y = -p_aim_angle
	var crouch_drop := -0.18 if (p_crouch or (active_action != null and active_action["kind"] in ["loot", "zombie_loot"])) else 0.0
	player_rig["upper"].position.y = crouch_drop - (absf(sin(p_walk_phase)) * 0.055 if moving else 0.0)
	player_rig["upper"].position.x = -recoil_offset * 0.35
	player_rig["upper"].rotation.z = -0.10 if crouch_drop < -0.05 else 0.0
	var move_amt := 1.0 if moving else 0.0
	CharacterRigBuilder.animate_player(player_rig, move_amt, crouch_drop < -0.05, p_walk_phase, recoil_offset)

	if muzzle_timer > 0.0:
		muzzle_timer -= dt
		if muzzle_timer <= 0.0:
			player_rig["muzzle_light"].light_energy = 0.001

func _update_aim_and_camera(dt: float) -> void:
	# Smooth continuous 360 camera orbit while holding Z / X
	if Input.is_key_pressed(KEY_Z):
		cam_target_yaw_deg -= 105.0 * dt
	if Input.is_key_pressed(KEY_X):
		cam_target_yaw_deg += 105.0 * dt
	cam_yaw_deg = lerpf(cam_yaw_deg, cam_target_yaw_deg, minf(1.0, dt * 8.5))
	var yaw := deg_to_rad(cam_yaw_deg)
	var pitch := deg_to_rad(Tuning.CAM_PITCH_DEG)

	var m_pos := get_viewport().get_mouse_position()
	var aim_height := 1.32
	if not hud.is_craft_open():
		var ro := cam.project_ray_origin(m_pos)
		var rd := cam.project_ray_normal(m_pos)
		var aim_plane := Plane(Vector3.UP, aim_height)
		var hit = aim_plane.intersects_ray(ro, rd)
		if hit != null:
			p_aim_angle = atan2(hit.z - player_body.position.z, hit.x - player_body.position.x)

	var look_x := cos(p_aim_angle) * Tuning.CAM_LOOK_AHEAD
	var look_z := sin(p_aim_angle) * Tuning.CAM_LOOK_AHEAD
	var target_focus := Vector3(player_body.position.x + look_x, 0.85, player_body.position.z + look_z)
	cam_focus = cam_focus.lerp(target_focus, minf(1.0, dt * Tuning.CAM_FOLLOW_SMOOTH))

	cam_shake *= pow(0.0005, dt)
	var sx := randf_range(-1.0, 1.0) * cam_shake * 0.35
	var sy := randf_range(-1.0, 1.0) * cam_shake * 0.25

	cam.position = Vector3(
		cam_focus.x + sin(yaw) * cos(pitch) * cam_dist + sx,
		cam_focus.y + sin(pitch) * cam_dist + sy,
		cam_focus.z + cos(yaw) * cos(pitch) * cam_dist
	)
	cam.look_at(cam_focus, Vector3.UP)
	_update_aim_reticle(m_pos, aim_height)

func _update_aim_reticle(m_pos: Vector2, aim_height: float) -> void:
	if mode != "playing" or hud.is_craft_open() or active_action != null:
		if aim_laser: aim_laser.visible = false
		if aim_dot: aim_dot.visible = false
		hud.set_crosshair(false, m_pos, 0.0, "none", false, false, 0.0)
		return

	var wdef: Dictionary = Weapons.DEFS[current_weapon]
	var rt: Dictionary = weapon_rt[current_weapon]
	var origin := Vector3(player_body.position.x, aim_height, player_body.position.z)
	var dir := Vector3(cos(p_aim_angle), 0.0, sin(p_aim_angle))
	var max_range: float = float(wdef["range"])

	# Stop the sight line right where the mouse sits (if closer than max_range) or on the first collider!
	var ro := cam.project_ray_origin(m_pos)
	var rd := cam.project_ray_normal(m_pos)
	var hit_plane = Plane(Vector3.UP, aim_height).intersects_ray(ro, rd)
	var desired_dist := max_range
	if hit_plane != null:
		desired_dist = clampf(Vector2(hit_plane.x - origin.x, hit_plane.z - origin.z).length(), 1.2, max_range)

	var space := get_world_3d().direct_space_state
	var mask := WorldBuilder.LAYER_WALL | WorldBuilder.LAYER_DOOR | WorldBuilder.LAYER_PROP | WorldBuilder.LAYER_ENEMY | WorldBuilder.LAYER_GLASS
	# Raycast full weapon range (matches _try_fire exactly!) so laser never stops short of a target
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_range, mask)
	var res := space.intersect_ray(query)

	var target_kind := "none"
	var end_pt: Vector3 = origin + dir * desired_dist
	if not res.is_empty():
		var hit_dist := origin.distance_to(res["position"])
		var col = res["collider"]
		var hit_kind := "wall"
		if col is CharacterBody3D and col.has_meta("enemy_id"):
			hit_kind = "enemy"
		elif col is StaticBody3D and col.has_meta("window_id"):
			hit_kind = "glass"
		elif col is RigidBody3D:
			hit_kind = "prop"
		# Always snap laser & reticle to blocking obstacle before cursor, or enemy/glass directly on the line
		if hit_dist <= desired_dist + 0.6 or hit_kind == "enemy":
			end_pt = res["position"]
			target_kind = hit_kind

	var col_laser := Color(0.96, 0.74, 0.28, 0.24)
	var col_dot := Color(0.98, 0.86, 0.45, 0.92)
	if target_kind == "enemy":
		col_laser = Color(1.0, 0.22, 0.18, 0.46)
		col_dot = Color(1.0, 0.22, 0.18, 1.0)
	elif target_kind == "glass":
		col_laser = Color(0.50, 0.86, 1.0, 0.36)
		col_dot = Color(0.60, 0.92, 1.0, 0.95)
	elif rt["jammed"] or rt["mag"] <= 0:
		col_laser = Color(0.96, 0.42, 0.22, 0.16)
		col_dot = Color(0.96, 0.42, 0.22, 0.78)

	var muzzle_pos: Vector3 = player_rig["muzzle"].global_position
	var seg := end_pt - muzzle_pos
	var seg_len := seg.length()
	if aim_laser and aim_dot:
		var show_laser := seg_len > 0.18 and reload_timer <= 0.0
		aim_laser.visible = show_laser
		aim_dot.visible = show_laser and target_kind != "none"
		if show_laser:
			aim_laser_mat.albedo_color = col_laser
			aim_laser.position = (muzzle_pos + end_pt) * 0.5
			aim_laser.scale = Vector3(1.0, 1.0, seg_len)
			aim_laser.look_at(end_pt, Vector3.UP)
		if aim_dot.visible:
			aim_dot_mat.albedo_color = col_dot
			aim_dot.position = end_pt - dir * 0.03

	var move_spd := Vector2(player_body.velocity.x, player_body.velocity.z).length()
	var base_spread: float = 5.5 if current_weapon == "shotgun" else 1.5
	var spread_px: float = base_spread + (move_spd * 0.9) + (recoil_offset * 34.0) - (1.8 if p_crouch else 0.0)
	var rel_ratio := 0.0
	if reload_timer > 0.0:
		var tot: float = float(wdef["clear_jam_time"] if clearing_jam else wdef["reload_time"])
		rel_ratio = clampf(1.0 - (reload_timer / maxf(0.05, tot)), 0.0, 1.0)

	var ch_screen := cam.unproject_position(end_pt) if not cam.is_position_behind(end_pt) else m_pos
	hud.set_crosshair(true, ch_screen, spread_px, target_kind, bool(rt["jammed"]), int(rt["mag"]) <= 0, rel_ratio)

func _switch_weapon(id: String) -> void:
	if current_weapon == id:
		return
	current_weapon = id
	reload_timer = 0.0
	clearing_jam = false
	player_rig["pistol"].visible = (id == "pistol")
	player_rig["shotgun"].visible = (id == "shotgun")
	audio.play_click()

func _start_reload_or_clear() -> void:
	if reload_timer > 0.0:
		return
	var wdef: Dictionary = Weapons.DEFS[current_weapon]
	var rt: Dictionary = weapon_rt[current_weapon]
	if rt["jammed"]:
		clearing_jam = true
		reload_timer = wdef["clear_jam_time"]
		audio.play_reload()
		return
	if rt["mag"] >= wdef["mag_size"] or rt["reserve"] <= 0:
		return
	clearing_jam = false
	reload_timer = wdef["reload_time"]
	audio.play_reload()

func _try_fire() -> void:
	if fire_cd > 0.0 or reload_timer > 0.0:
		return
	var wdef: Dictionary = Weapons.DEFS[current_weapon]
	var rt: Dictionary = weapon_rt[current_weapon]
	if rt["jammed"]:
		audio.play_jam()
		hud.show_toast("Arma atascada — Pulsa [R]")
		fire_cd = 0.25
		return
	if rt["mag"] <= 0:
		audio.play_click()
		fire_cd = 0.25
		if rt["reserve"] > 0:
			_start_reload_or_clear()
		return
	if rt["mag"] < wdef["mag_size"] and randf() < wdef["jam_chance"]:
		rt["jammed"] = true
		audio.play_jam()
		hud.show_toast("ARMA ATASCADA! Pulsa [R]")
		fire_cd = 0.3
		return

	rt["mag"] -= 1
	shots += 1
	fire_cd = wdef["fire_interval"]
	recoil_offset = minf(0.28, recoil_offset + wdef["recoil_kick"])
	cam_shake = minf(0.45, cam_shake + wdef["recoil_kick"] * 0.9)
	muzzle_timer = 0.06
	player_rig["muzzle_light"].light_color = wdef["muzzle_color"]
	player_rig["muzzle_light"].light_energy = 8.0
	audio.play_gunshot(current_weapon == "shotgun")

	_emit_noise(player_body.position.x, player_body.position.z, wdef["sound_radius"], Color(0.92, 0.62, 0.24), true)
	p_noise = "ALTO"
	p_noise_timer = 1.6

	var m_pos: Vector3 = player_rig["muzzle"].global_position
	var origin := Vector3(player_body.position.x, 1.32, player_body.position.z)
	var space := get_world_3d().direct_space_state
	var mask := WorldBuilder.LAYER_WALL | WorldBuilder.LAYER_DOOR | WorldBuilder.LAYER_PROP | WorldBuilder.LAYER_ENEMY | WorldBuilder.LAYER_GLASS

	for p in int(wdef["pellets"]):
		var ang: float = p_aim_angle + randf_range(-wdef["spread_rad"] * 0.5, wdef["spread_rad"] * 0.5)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * wdef["range"], mask)
		var res := space.intersect_ray(query)
		var end_pt: Vector3 = res["position"] if not res.is_empty() else origin + dir * wdef["range"]
		_spawn_tracer(m_pos, end_pt)

		if not res.is_empty():
			var collider = res["collider"]
			if collider is StaticBody3D and collider.has_meta("window_id"):
				_damage_window(collider.get_meta("window_id"), wdef["damage"] * 1.45, end_pt)
			elif collider is CharacterBody3D and collider.has_meta("enemy_id"):
				var eid: String = collider.get_meta("enemy_id")
				_damage_enemy(eid, wdef["damage"], dir, wdef["knockback_impulse"])
				_spawn_sparks(end_pt, Color(0.55, 0.10, 0.08), 6)
			elif collider is RigidBody3D:
				collider.apply_impulse(dir * wdef["knockback_impulse"], end_pt - collider.global_position)
				audio.play_bump()
				_spawn_sparks(end_pt, Color(0.82, 0.66, 0.42), 4)
			else:
				_spawn_sparks(end_pt, Color(1.0, 0.78, 0.42), 5)

func _damage_enemy(eid: String, dmg: float, dir: Vector3, kb: float) -> void:
	for e in enemies:
		if e["dead"] or e["def"]["id"] != eid:
			continue
		e["hp"] -= dmg
		e["stagger"] = 0.22
		e["state"] = "chase"
		e["inv_pos"] = Vector2(player_body.position.x, player_body.position.z)
		e["state_timer"] = 0.0
		var eb: CharacterBody3D = e["body"]
		eb.velocity = dir * kb * 0.45
		eb.move_and_slide()
		if e["hp"] <= 0.0:
			e["dead"] = true
			e["marker"].visible = false
			eb.collision_layer = 0
			eb.collision_mask = WorldBuilder.LAYER_FLOOR | WorldBuilder.LAYER_WALL
			kills += 1
			# Start realistic multi-stage collapse away from the bullet impact!
			var fall_back := 1.0 if randf() > 0.25 else -1.0
			dying_enemies.append({
				"body": eb,
				"rig": e["rig"],
				"vel": dir * clampf(kb * 0.28, 1.4, 4.6),
				"t": 0.0,
				"dur": randf_range(0.68, 0.96),
				"fall_sign": fall_back,
				"twist": randf_range(-0.42, 0.42),
				"arm_spread": randf_range(0.55, 1.15),
				"bounced": false,
				"blood_spawned": false
			})
		return

func _handle_interact() -> void:
	if interact_candidate == null:
		return
	var k: String = interact_candidate["kind"]
	if k == "door":
		var d: Dictionary = interact_candidate["ref"]
		d["is_open"] = not d["is_open"]
		d["target_angle"] = d["def"]["open_angle"] if d["is_open"] else 0.0
		audio.play_door(false)
		_emit_noise(d["def"]["x"], d["def"]["z"], Tuning.DOOR_OPEN_SLOW_NOISE, Color(0.55, 0.68, 0.78), false)
	elif k == "loot":
		var l: Dictionary = interact_candidate["ref"]
		_begin_action("loot", l, "Recogiendo...", 0.50, Vector3(l["def"]["x"], 0.2, l["def"]["z"]))
	elif k == "tree_chop":
		var tr: Dictionary = interact_candidate["ref"]
		if not p_has_axe:
			hud.show_toast("Necesitas craftear un HACHA [TAB]")
			return
		_begin_action("tree_chop", tr, "Talando arbol...", 0.92, tr["pos"])
	elif k == "rock_mine":
		var rk: Dictionary = interact_candidate["ref"]
		if not p_has_hammer:
			hud.show_toast("Necesitas craftear un MARTILLO [TAB]")
			return
		_begin_action("rock_mine", rk, "Picando roca...", 0.85, rk["pos"])
	elif k == "wall_demolish":
		var wv: Dictionary = interact_candidate["ref"]
		if not p_has_hammer:
			hud.show_toast("Necesitas un MARTILLO [TAB] para sacar adobe")
			return
		_begin_action("wall_demolish", wv, "Martillando muro...", 0.90, Vector3(wv["def"]["x"], 1.2, wv["def"]["z"]))
	elif k == "zombie_loot":
		var z: Dictionary = interact_candidate["ref"]
		_begin_action("zombie_loot", z, "Rasgando tela...", 0.80, z["body"].position)
	elif k == "window_vault":
		var w: Dictionary = interact_candidate["ref"]
		var wd: Dictionary = w["def"]
		var wx: float = wd["x"]
		var wz: float = wd["z"]
		if wd["ori"] == "h":
			var side := -1.0 if player_body.position.z > wz else 1.0
			player_body.position = Vector3(wx, 0.0, wz + side * 1.05)
		else:
			var side := -1.0 if player_body.position.x > wx else 1.0
			player_body.position = Vector3(wx + side * 1.05, 0.0, wz)
		audio.play_bump()
		_emit_noise(wx, wz, 5.2, Color(0.75, 0.85, 0.92), true)
		hud.show_toast("Trepaste por la ventana rota")
	elif k == "window_break":
		var w: Dictionary = interact_candidate["ref"]
		_damage_window(w["def"]["id"], 55.0, Vector3(w["def"]["x"], 1.5, w["def"]["z"]))
	elif k == "extract":
		hud.show_toast("Modo mundo abierto: lleva chatarra al Refugio [B]")

func _begin_action(kind: String, ref_obj: Dictionary, label: String, dur: float, target_pos: Vector3) -> void:
	active_action = {"kind": kind, "ref": ref_obj, "label": label, "t": 0.0, "dur": dur, "target_pos": target_pos}
	p_aim_angle = atan2(target_pos.z - player_body.position.z, target_pos.x - player_body.position.x)
	if kind == "tree_chop":
		player_rig["pistol"].visible = false
		player_rig["shotgun"].visible = false
		player_rig["axe_tool"].visible = true
		player_rig["hammer_tool"].visible = false
	elif kind in ["rock_mine", "wall_demolish"]:
		player_rig["pistol"].visible = false
		player_rig["shotgun"].visible = false
		player_rig["axe_tool"].visible = false
		player_rig["hammer_tool"].visible = true

func _cancel_action() -> void:
	if active_action != null:
		var k: String = active_action["kind"]
		var ref_obj: Dictionary = active_action["ref"]
		if k == "tree_chop" and ref_obj.has("body") and is_instance_valid(ref_obj["body"]):
			ref_obj["body"].rotation.z = 0.0
		elif k == "rock_mine" and ref_obj.has("body") and is_instance_valid(ref_obj["body"]):
			ref_obj["body"].position.y = 0.0
	active_action = null
	_restore_weapon_visual()
	hud.set_action_bar(false, Vector2.ZERO, "", 0.0)

func _restore_weapon_visual() -> void:
	if player_rig.is_empty(): return
	player_rig["axe_tool"].visible = false
	player_rig["hammer_tool"].visible = false
	player_rig["axe_tool"].rotation = Vector3.ZERO
	player_rig["hammer_tool"].rotation = Vector3.ZERO
	player_rig["pistol"].visible = (current_weapon == "pistol")
	player_rig["shotgun"].visible = (current_weapon == "shotgun")

func _update_active_action(dt: float) -> void:
	if active_action == null:
		hud.set_action_bar(false, Vector2.ZERO, "", 0.0)
		return
	active_action["t"] += dt
	var ratio: float = clampf(active_action["t"] / active_action["dur"], 0.0, 1.0)
	var sp := cam.unproject_position(player_body.position + Vector3(0, 2.25, 0))
	hud.set_action_bar(true, sp, active_action["label"], ratio)

	var kind: String = active_action["kind"]
	# Live physical swing of 3D Axe / Hammer + wobble on the target!
	if kind == "tree_chop":
		player_rig["axe_tool"].rotation.z = -sin(ratio * PI * 2.0) * 1.15
		if ratio > 0.72 and ratio < 0.88:
			active_action["ref"]["body"].rotation.z = sin(ratio * 60.0) * 0.04
	elif kind in ["rock_mine", "wall_demolish"]:
		player_rig["hammer_tool"].rotation.z = -sin(ratio * PI * 2.0) * 1.25
		if ratio > 0.72 and ratio < 0.88:
			if kind == "rock_mine":
				active_action["ref"]["body"].position.y = absf(sin(ratio * 80.0)) * 0.04

	if active_action["t"] >= active_action["dur"]:
		var done_action: Dictionary = active_action
		_cancel_action()
		_complete_action(done_action)

func _complete_action(act: Dictionary) -> void:
	var k: String = act["kind"]
	if k == "loot":
		var l: Dictionary = act["ref"]
		if l["collected"]: return
		l["collected"] = true
		l["node"].visible = false
		audio.play_pickup()
		var lk: String = l["def"]["kind"]
		if lk == "case": p_cases += 1
		elif lk == "ammo_pistol": weapon_rt["pistol"]["reserve"] += int(l["def"]["amount"])
		elif lk == "ammo_shotgun": weapon_rt["shotgun"]["reserve"] += int(l["def"]["amount"])
		elif lk == "medkit": p_medkits += int(l["def"]["amount"])
		elif lk == "scrap": p_scrap += int(l["def"]["amount"])
		elif lk == "sticks": p_sticks += int(l["def"]["amount"])
		elif lk == "cloth": p_cloth += int(l["def"]["amount"])
		elif lk == "stone": p_stone += int(l["def"]["amount"])
		hud.show_toast(l["def"]["label"])
	elif k == "zombie_loot":
		var z: Dictionary = act["ref"]
		z["looted"] = true
		p_cloth += 1
		audio.play_pickup()
		hud.show_toast("+1 Tela")
	elif k == "tree_chop":
		var tr: Dictionary = act["ref"]
		tr["body"].rotation.z = 0.0
		tr["hp"] = maxf(0.0, float(tr["hp"]) - 35.0)
		audio.play_bump()
		cam_shake = maxf(cam_shake, 0.14)
		_spawn_sparks(tr["pos"] + Vector3(0, 1.1, 0), Color(0.55, 0.36, 0.20), 6)
		_emit_noise(tr["pos"].x, tr["pos"].z, 8.2, Color(0.75, 0.56, 0.30), true)
		if tr["hp"] <= 0.0:
			tr["chopped"] = true
			tr["body"].collision_layer = 0
			falling_trees.append({"body": tr["body"], "t": 0.0, "dir": 1.0 if randf() > 0.5 else -1.0})
			p_wood += 3; p_sticks += 2
			hud.show_toast("+3 Madera · +2 Palos")
	elif k == "rock_mine":
		var rk: Dictionary = act["ref"]
		rk["body"].position.y = 0.0
		rk["hp"] = maxf(0.0, float(rk["hp"]) - 32.0)
		audio.play_bump()
		cam_shake = maxf(cam_shake, 0.12)
		_spawn_sparks(rk["pos"] + Vector3(0, 0.4, 0), Color(0.72, 0.74, 0.76), 6)
		_emit_noise(rk["pos"].x, rk["pos"].z, 8.8, Color(0.72, 0.74, 0.76), true)
		if rk["hp"] <= 0.0:
			rk["mined"] = true
			rk["body"].visible = false
			rk["body"].collision_layer = 0
			p_stone += 3
			hud.show_toast("+3 Piedra")
	elif k == "wall_demolish":
		var wv: Dictionary = act["ref"]
		wv["hp"] = maxf(0.0, float(wv["hp"]) - 42.0)
		audio.play_bump()
		cam_shake = maxf(cam_shake, 0.18)
		_spawn_sparks(Vector3(wv["def"]["x"], 1.2, wv["def"]["z"]), Color(0.62, 0.36, 0.25), 7)
		_emit_noise(wv["def"]["x"], wv["def"]["z"], 11.5, Color(0.72, 0.46, 0.32), true)
		if wv["hp"] <= 0.0:
			wv["broken"] = true
			wv["mesh"].visible = false
			wv["body"].collision_layer = 0
			p_adobe += 3
			hud.show_toast("+3 Adobe")

func _update_falling_trees(dt: float) -> void:
	for i in range(falling_trees.size() - 1, -1, -1):
		var ft: Dictionary = falling_trees[i]
		ft["t"] += dt
		var p: float = minf(1.0, ft["t"] / 1.1)
		var fall_eased := pow(p, 2.2)
		ft["body"].rotation.z = ft["dir"] * fall_eased * 1.48
		if p >= 1.0:
			ft["body"].visible = false
			falling_trees.remove_at(i)

func _build_barricade() -> void:
	if p_wood >= 2:
		p_wood -= 2
	elif p_scrap >= Tuning.BARRICADE_SCRAP_COST:
		p_scrap -= Tuning.BARRICADE_SCRAP_COST
	else:
		hud.show_toast("Necesitas 2 Madera o %d Chatarra" % Tuning.BARRICADE_SCRAP_COST)
		return
	barricades_built += 1
	var dir := Vector3(cos(p_aim_angle), 0.0, sin(p_aim_angle))
	var spawn_pos := player_body.position + dir * 1.45 + Vector3(0, 0.55, 0)

	var rb := RigidBody3D.new()
	rb.collision_layer = WorldBuilder.LAYER_PROP
	rb.collision_mask = WorldBuilder.LAYER_FLOOR | WorldBuilder.LAYER_WALL | WorldBuilder.LAYER_SILL | WorldBuilder.LAYER_DOOR | WorldBuilder.LAYER_PROP | WorldBuilder.LAYER_PLAYER | WorldBuilder.LAYER_ENEMY
	rb.mass = 40.0
	rb.linear_damp = 5.5
	rb.angular_damp = 6.5
	rb.axis_lock_angular_x = true
	rb.axis_lock_angular_z = true
	rb.position = spawn_pos
	rb.rotation.y = -p_aim_angle + PI * 0.5

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.65, 1.05, 0.28)
	col.shape = bs
	rb.add_child(col)

	# Heavy crossed wooden plank barricade mesh
	for py in [-0.28, 0.05, 0.34]:
		var plank := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(1.65, 0.22, 0.14)
		plank.mesh = pm
		plank.material_override = mats.crate_wood
		plank.position = Vector3(0, py, 0)
		rb.add_child(plank)
	for px in [-0.58, 0.58]:
		var post := MeshInstance3D.new()
		var pm2 := BoxMesh.new(); pm2.size = Vector3(0.14, 1.05, 0.22)
		post.mesh = pm2
		post.material_override = mats.metal_dark
		post.position = Vector3(px, 0, 0)
		rb.add_child(post)

	add_child(rb)
	built_barricades.append(rb)
	world_data["props"].append({"id": "barricade_%d" % barricades_built, "kind": "heavy_crate", "room": "", "body": rb, "alarm": 0.0})
	audio.play_bump()
	_emit_noise(spawn_pos.x, spawn_pos.z, 6.2, Color(0.84, 0.62, 0.24), true)

func _build_adobe_wall() -> void:
	if p_adobe < 3 or p_wood < 1:
		hud.show_toast("Necesitas 3 Adobe + 1 Madera")
		return
	p_adobe -= 3
	p_wood -= 1
	barricades_built += 1
	var dir := Vector3(cos(p_aim_angle), 0.0, sin(p_aim_angle))
	var spawn_pos := player_body.position + dir * 1.65 + Vector3(0, 1.15, 0)
	var sb := StaticBody3D.new()
	sb.collision_layer = WorldBuilder.LAYER_WALL
	sb.collision_mask = 0
	sb.position = spawn_pos
	sb.rotation.y = -p_aim_angle + PI * 0.5
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(2.2, 2.3, 0.34)
	col.shape = bs; sb.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(2.2, 2.3, 0.34)
	mi.mesh = bm; mi.material_override = mats.brick_wall
	sb.add_child(mi)
	add_child(sb)
	built_barricades.append(sb)
	audio.play_bump()
	hud.show_toast("Muro de adobe construido")

func _handle_craft(recipe_id: String) -> void:
	if recipe_id == "axe":
		if p_has_axe: return
		if p_sticks < 2 or p_stone < 2 or p_scrap < 10:
			hud.show_toast("Faltan materiales: 2 Palos, 2 Piedra, 10 Chatarra")
			return
		p_sticks -= 2; p_stone -= 2; p_scrap -= 10
		p_has_axe = true
		audio.play_pickup()
		hud.show_toast("¡HACHA crafteada! Acercate a un arbol [E]")
	elif recipe_id == "hammer":
		if p_has_hammer: return
		if p_sticks < 1 or p_scrap < 15:
			hud.show_toast("Faltan materiales: 1 Palo, 15 Chatarra")
			return
		p_sticks -= 1; p_scrap -= 15
		p_has_hammer = true
		audio.play_pickup()
		hud.show_toast("¡MARTILLO crafteado! Pica rocas o muros [E]")
	elif recipe_id == "flag":
		if p_has_flag or base_placed: return
		if p_sticks < 2 or p_cloth < 2:
			hud.show_toast("Faltan materiales: 2 Palos, 2 Tela")
			return
		p_sticks -= 2; p_cloth -= 2
		p_has_flag = true
		audio.play_pickup()
		hud.show_toast("¡BANDERA lista! Pulsa [P] para reclamar tu base")
	elif recipe_id == "bandage":
		if p_cloth < 2:
			hud.show_toast("Necesitas 2 Tela")
			return
		p_cloth -= 2; p_medkits += 1
		audio.play_pickup()
	elif recipe_id == "barricade":
		_build_barricade()
	elif recipe_id == "adobe_wall":
		_build_adobe_wall()

func _place_base_flag() -> void:
	if not p_has_flag or base_placed:
		return
	p_has_flag = false
	base_placed = true
	base_pos = Vector2(player_body.position.x, player_body.position.z)
	base_flag_node = WorldBuilder.build_base_flag(mats)
	base_flag_node.position = Vector3(base_pos.x, 0.0, base_pos.y)
	add_child(base_flag_node)
	audio.play_pickup()
	hud.show_toast("¡BASE RECLAMADA! Te avisaremos si la atacan")

func _notify_if_base_under_attack(x: float, z: float) -> void:
	if not base_placed or base_alert_cd > 0.0:
		return
	if base_pos.distance_to(Vector2(x, z)) <= 14.0:
		base_alert_cd = 4.5
		hud.show_toast("¡ALERTA: Estan atacando tu base!")

func _update_dying_enemies(dt: float) -> void:
	for i in range(dying_enemies.size() - 1, -1, -1):
		var d: Dictionary = dying_enemies[i]
		d["t"] += dt
		var t: float = minf(1.0, d["t"] / d["dur"])
		var eb: CharacterBody3D = d["body"]
		var rig: Dictionary = d["rig"]
		var root: Node3D = rig["root"]

		# Slide back smoothly from bullet impact with wet asphalt friction
		var vel: Vector3 = d["vel"]
		vel *= pow(0.06, dt)
		d["vel"] = vel
		eb.position += Vector3(vel.x * dt, 0.0, vel.z * dt)
		eb.position.y = 0.0

		# Ease-in gravity acceleration + tiny ground settle bounce!
		var fall_p := pow(t, 2.05)
		if t > 0.78 and not d["bounced"]:
			d["bounced"] = true
			if not d["blood_spawned"]:
				d["blood_spawned"] = true
				_spawn_blood_pool(eb.position.x, eb.position.z)
		var bounce := 0.0
		if t > 0.78:
			var bt := (t - 0.78) / 0.22
			bounce = sin(bt * PI) * 0.07

		# Collapse angle (falls onto back or face-down with natural twist)
		root.rotation.z = d["fall_sign"] * fall_p * 1.48
		root.rotation.x = d["twist"] * fall_p
		root.position.y = lerpf(0.0, 0.16, fall_p) + bounce

		# Limbs buckle & splay organically
		rig["torso"].rotation.z = -d["fall_sign"] * 0.25 * (1.0 - fall_p)
		rig["left_arm"].rotation.x = -d["arm_spread"] * fall_p
		rig["right_arm"].rotation.x = d["arm_spread"] * 0.85 * fall_p
		rig["left_leg"].rotation.z = 0.42 * fall_p
		rig["right_leg"].rotation.z = -0.30 * fall_p

		# Eye glow fades out on collapse
		var eye_mat: StandardMaterial3D = rig["eye_mat"]
		eye_mat.emission_energy_multiplier = maxf(0.0, (1.0 - t) * 1.5)

		if t >= 1.0:
			dying_enemies.remove_at(i)

func _damage_window(win_id: String, dmg: float, hit_pos: Vector3) -> void:
	if not world_data["windows"].has(win_id):
		return
	var w: Dictionary = world_data["windows"][win_id]
	if w["broken"]:
		return
	w["hp"] = maxf(0.0, float(w["hp"]) - dmg)
	var wd: Dictionary = w["def"]
	if w["hp"] <= 0.0:
		w["broken"] = true
		w["mesh"].visible = false
		w["shards"].visible = true
		w["body"].collision_layer = 0
		audio.play_glass_break()
		cam_shake = maxf(cam_shake, 0.22)
		_spawn_sparks(hit_pos, Color(0.72, 0.88, 0.98), 8)
		_emit_noise(wd["x"], wd["z"], 14.5, Color(0.72, 0.88, 0.98), true)
	else:
		audio.play_glass_hit()
		_spawn_sparks(hit_pos, Color(0.76, 0.90, 0.98), 4)
		_emit_noise(wd["x"], wd["z"], 6.8, Color(0.72, 0.88, 0.98), true)
		if w["hp"] <= w["max_hp"] * 0.55:
			w["mesh"].material_override = mats.glass_cracked

func _has_melee_path(ax: float, az: float, bx: float, bz: float) -> bool:
	var a := Vector3(ax, 1.38, az)
	var b := Vector3(bx, 1.38, bz)
	# Blocks melee strikes through walls, closed doors, AND INTACT window glass!
	var q := PhysicsRayQueryParameters3D.create(a, b, WorldBuilder.LAYER_WALL | WorldBuilder.LAYER_DOOR | WorldBuilder.LAYER_GLASS)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _handle_shove_or_kick() -> void:
	var dir := Vector3(cos(p_aim_angle), 0.0, sin(p_aim_angle))
	# Smash nearby intact window with [F]
	for w in world_data["windows"].values():
		if w["broken"]: continue
		var wd: Dictionary = w["def"]
		if Vector2(wd["x"] - player_body.position.x, wd["z"] - player_body.position.z).length() < 2.2:
			_damage_window(wd["id"], 60.0, Vector3(wd["x"], 1.5, wd["z"]))
			return
	# Kick nearby door violently
	for d in world_data["doors"].values():
		var dist := Vector2(d["def"]["x"] - player_body.position.x, d["def"]["z"] - player_body.position.z).length()
		if dist < 2.25:
			d["is_open"] = not d["is_open"]
			d["target_angle"] = d["def"]["open_angle"] if d["is_open"] else 0.0
			audio.play_door(true)
			cam_shake = maxf(cam_shake, 0.24)
			_emit_noise(d["def"]["x"], d["def"]["z"], Tuning.DOOR_SLAM_NOISE, Color(0.86, 0.42, 0.22), true)
			for e in enemies:
				if not e["dead"]:
					var ed := Vector2(e["body"].position.x - d["def"]["x"], e["body"].position.z - d["def"]["z"]).length()
					if ed < 2.0:
						e["stagger"] = 1.4
			return
	# Push dynamic props (barricading doors!)
	var pushed := false
	for p in world_data["props"]:
		var rb: RigidBody3D = p["body"]
		var diff := rb.global_position - player_body.position
		diff.y = 0.0
		if diff.length() < Tuning.SHOVE_RADIUS + 0.45:
			rb.apply_central_impulse(dir * Tuning.SHOVE_IMPULSE * 2.2)
			pushed = true
	if pushed:
		audio.play_bump()
		_emit_noise(player_body.position.x, player_body.position.z, Tuning.PROP_BUMP_NOISE, Color(0.75, 0.65, 0.42), true)

	for e in enemies:
		if e["dead"]:
			continue
		var eb: CharacterBody3D = e["body"]
		if (eb.position - player_body.position).length() < 1.95:
			eb.velocity = dir * 14.0
			eb.move_and_slide()
			e["stagger"] = 0.75
			audio.play_hit()

func _throw_decoy() -> void:
	if p_decoys <= 0:
		hud.show_toast("Sin senuelos")
		return
	p_decoys -= 1
	var dir := Vector3(cos(p_aim_angle), 0.0, sin(p_aim_angle))
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = WorldBuilder.LAYER_FLOOR | WorldBuilder.LAYER_WALL | WorldBuilder.LAYER_DOOR
	rb.mass = 0.4
	rb.position = player_body.position + dir * 0.55 + Vector3(0, 1.35, 0)
	var cs := CollisionShape3D.new()
	cs.shape = fx_decoy_shape
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = fx_decoy_mesh
	mi.material_override = fx_decoy_mat
	rb.add_child(mi)
	add_child(rb)
	rb.linear_velocity = dir * Tuning.DECOY_THROW_SPEED + Vector3(0, Tuning.DECOY_UP_SPEED, 0)
	decoys.append({"body": rb, "life": 4.2, "clinked": false})

func _use_medkit() -> void:
	if p_medkits <= 0 or (p_hp >= Tuning.HP_MAX and not p_bleeding):
		return
	p_medkits -= 1
	p_hp = minf(Tuning.HP_MAX, p_hp + Tuning.MEDKIT_HEAL)
	if p_bleeding:
		p_bleeding = false
		hud.show_toast("Sangrado detenido")
	audio.play_pickup()

func _update_doors(dt: float) -> void:
	for d in world_data["doors"].values():
		var diff: float = d["target_angle"] - d["angle"]
		if absf(diff) > 0.005:
			d["angle"] += diff * minf(1.0, dt * 8.4)
		else:
			d["angle"] = d["target_angle"]
		d["pivot"].rotation.y = d["base_rot"] + d["angle"]

func _update_decoys(dt: float) -> void:
	for i in range(decoys.size() - 1, -1, -1):
		var dc: Dictionary = decoys[i]
		dc["life"] -= dt
		var rb: RigidBody3D = dc["body"]
		if not dc["clinked"] and rb.global_position.y <= 0.22:
			dc["clinked"] = true
			audio.play_clink()
			_emit_noise(rb.global_position.x, rb.global_position.z, Tuning.DECOY_SOUND_RADIUS, Color(0.92, 0.72, 0.34), true)
		if dc["life"] <= 0.0:
			rb.queue_free()
			decoys.remove_at(i)

func _update_enemies(dt: float) -> void:
	var any_chase := false
	for e in enemies:
		if e["dead"]:
			continue
		if e["atk_cd"] > 0.0: e["atk_cd"] -= dt
		if e["bang_cd"] > 0.0: e["bang_cd"] -= dt
		var eb: CharacterBody3D = e["body"]
		var dist_to_player_sq := (eb.position - player_body.position).length_squared()
		# Freeze far-away sleeping zombies (>30m) to save massive laptop CPU/GPU load!
		if dist_to_player_sq > 900.0 and e["state"] == "patrol":
			e["rig"]["root"].visible = false
			e["marker"].visible = false
			continue
		var e_room := _find_room(eb.position.x, eb.position.z)

		# Enemy visibility obeys real LOS + revealed room
		var can_player_see := _is_point_visible(eb.position.x, eb.position.z, e_room)
		var r_ok := true
		if e_room != "exterior":
			r_ok = world_data["rooms"][e_room]["reveal"] > 0.25
		e["rig"]["root"].visible = can_player_see and r_ok

		if e["stagger"] > 0.0:
			e["stagger"] -= dt
			e["marker"].visible = false
			continue

		var to_p := Vector2(player_body.position.x - eb.position.x, player_body.position.z - eb.position.z)
		var dist_p := to_p.length()
		var s_range := Tuning.ENEMY_SIGHT_RANGE
		if p_crouch: s_range *= Tuning.ENEMY_CROUCH_SIGHT_FACTOR
		if p_flash_on: s_range *= Tuning.ENEMY_FLASHLIGHT_SPOT_BONUS

		var sees_p := false
		if dist_p < s_range:
			var ang_p := atan2(to_p.y, to_p.x)
			var adiff := wrapf(ang_p - e["angle"], -PI, PI)
			if absf(adiff) < Tuning.ENEMY_SIGHT_ANGLE_RAD or dist_p < 2.3:
				sees_p = _has_los(eb.position.x, eb.position.z, player_body.position.x, player_body.position.z)

		if sees_p:
			if e["state"] != "chase":
				audio.play_alert()
			e["state"] = "chase"
			e["inv_pos"] = Vector2(player_body.position.x, player_body.position.z)
			e["state_timer"] = 0.0
		else:
			e["state_timer"] += dt
			if e["state"] == "chase" and e["state_timer"] > Tuning.ENEMY_LOSE_TARGET_TIME:
				e["state"] = "suspicious"
				e["state_timer"] = 0.0
			elif e["state"] == "suspicious" and e["state_timer"] > Tuning.ENEMY_SUSPICIOUS_DURATION:
				e["state"] = "patrol"
				e["state_timer"] = 0.0

		var eye_mat: StandardMaterial3D = e["rig"]["eye_mat"]
		if e["state"] == "chase":
			any_chase = true
			eye_mat.emission = Color(0.92, 0.24, 0.20)
			eye_mat.emission_energy_multiplier = 2.6
		elif e["state"] == "suspicious":
			eye_mat.emission = Color(0.88, 0.62, 0.22)
			eye_mat.emission_energy_multiplier = 1.8
		else:
			eye_mat.emission = Color(0.18, 0.16, 0.14)
			eye_mat.emission_energy_multiplier = 0.2

		var target := Vector2(eb.position.x, eb.position.z)
		var spd: float = e["def"]["speed"]
		if e["state"] == "patrol":
			var wp: Vector2 = e["def"]["patrol"][e["patrol_idx"]]
			target = wp
			spd *= 0.56
			if wp.distance_to(Vector2(eb.position.x, eb.position.z)) < 0.75:
				e["patrol_idx"] = (e["patrol_idx"] + 1) % e["def"]["patrol"].size()
		elif e["state"] == "suspicious":
			target = e["inv_pos"]
			spd *= 0.85
		elif e["state"] == "chase":
			target = e["inv_pos"]
			spd *= 1.48

		# Check closed / barricaded doors in path
		if e["state"] != "patrol":
			for d in world_data["doors"].values():
				if d["is_open"]: continue
				if Vector2(d["def"]["x"] - eb.position.x, d["def"]["z"] - eb.position.z).length() < 1.55:
					var blocked := false
					for pr in world_data["props"]:
						var pt: Vector3 = pr["body"].global_position
						if Vector2(pt.x - d["def"]["x"], pt.z - d["def"]["z"]).length() < 1.25:
							blocked = true
							break
					if e["bang_cd"] <= 0.0:
						e["bang_cd"] = Tuning.ENEMY_DOOR_BANG_INTERVAL
						audio.play_door(true)
						_emit_noise(d["def"]["x"], d["def"]["z"], 7.5, Color(0.84, 0.24, 0.22), false)
						if not blocked:
							d["is_open"] = true
							d["target_angle"] = d["def"]["open_angle"]
						else:
							_notify_if_base_under_attack(d["def"]["x"], d["def"]["z"])

		var tv := target - Vector2(eb.position.x, eb.position.z)
		if tv.length() > 0.35 and not (e["state"] == "chase" and dist_p < Tuning.ENEMY_ATTACK_RANGE - 0.1):
			var mv := tv.normalized() * spd
			eb.velocity = Vector3(mv.x, 0.0, mv.y)
			eb.move_and_slide()
			eb.position.y = 0.0
			e["angle"] = atan2(mv.y, mv.x)
			e["walk_phase"] += dt * spd * 2.8

		# Zombies pounding on INTACT windows (cannot hurt player through glass until shattered!)
		if e["state"] != "patrol" and e["bang_cd"] <= 0.0:
			for w in world_data["windows"].values():
				if w["broken"]: continue
				var wd: Dictionary = w["def"]
				if Vector2(wd["x"] - eb.position.x, wd["z"] - eb.position.z).length() < 1.65:
					e["bang_cd"] = Tuning.ENEMY_DOOR_BANG_INTERVAL
					_damage_window(wd["id"], 36.0, Vector3(wd["x"], 1.5, wd["z"]))
					_notify_if_base_under_attack(wd["x"], wd["z"])
					break

		# Melee lunge ONLY if no wall, closed door, OR intact window blocks the strike!
		if e["state"] == "chase" and dist_p < Tuning.ENEMY_ATTACK_RANGE and e["atk_cd"] <= 0.0:
			if _has_melee_path(eb.position.x, eb.position.z, player_body.position.x, player_body.position.z):
				e["atk_cd"] = Tuning.ENEMY_ATTACK_COOLDOWN
				_apply_player_damage(Tuning.ENEMY_ATTACK_DAMAGE)

		e["rig"]["root"].rotation.y = -e["angle"]
		# Animate real 49-bone zombie skeleton (only when visible — huge perf win!)
		var z_moving := 1.0 if (tv.length() > 0.35 and not (e["state"] == "chase" and dist_p < Tuning.ENEMY_ATTACK_RANGE - 0.1)) else 0.0
		if e["rig"]["root"].visible:
			var atk_t := maxf(0.0, e["atk_cd"] / Tuning.ENEMY_ATTACK_COOLDOWN)
			CharacterRigBuilder.animate_zombie(e["rig"], z_moving, e["walk_phase"], e["state"], atk_t)
			e["rig"]["torso"].position.y = absf(sin(e["walk_phase"])) * 0.035 * z_moving

		# Diegetic marker
		var mk: Label = e["marker"]
		if e["rig"]["root"].visible and e["state"] != "patrol":
			var sp := cam.unproject_position(eb.position + Vector3(0, 2.25, 0))
			mk.visible = not cam.is_position_behind(eb.position + Vector3(0, 2.25, 0))
			mk.position = sp - Vector2(6, 20)
			mk.text = "!" if e["state"] == "chase" else "?"
			mk.add_theme_color_override("font_color", Color(0.92, 0.28, 0.24) if e["state"] == "chase" else Color(0.86, 0.62, 0.25))
		else:
			mk.visible = false

	hud.set_meta("any_alert", any_chase)

func _update_vision(dt: float) -> void:
	var px := player_body.position.x
	var pz := player_body.position.z
	current_room_id = _find_room(px, pz)

	for r_id in world_data["rooms"].keys():
		var r: Dictionary = world_data["rooms"][r_id]
		var revealed: bool = (current_room_id == r_id)
		if not revealed:
			# Check OPEN doors leading into this room
			for d in world_data["doors"].values():
				if d["def"]["room_a"] != r_id and d["def"]["room_b"] != r_id:
					continue
				if absf(d["angle"]) < 0.25:
					continue
				if Vector2(d["def"]["x"] - px, d["def"]["z"] - pz).length() < 12.0 and _looking_toward(px, pz, d["def"]["x"], d["def"]["z"], 1.08):
					var rc := Vector2((r["def"]["min_x"] + r["def"]["max_x"]) * 0.5, (r["def"]["min_z"] + r["def"]["max_z"]) * 0.5)
					var sx: float = d["def"]["x"] + (signf(rc.x - d["def"]["x"]) * 1.15 if d["def"]["ori"] == "v" else 0.0)
					var sz: float = d["def"]["z"] + (signf(rc.y - d["def"]["z"]) * 1.15 if d["def"]["ori"] == "h" else 0.0)
					if _has_los(px, pz, sx, sz):
						revealed = true
						break
		if not revealed:
			# Check WINDOWS peeking into this room
			for w in SectorMap.WINDOWS:
				if w["room_a"] != r_id and w["room_b"] != r_id:
					continue
				var dist := Vector2(w["x"] - px, w["z"] - pz).length()
				if dist < (6.2 if p_flash_on else 3.8) and _looking_toward(px, pz, w["x"], w["z"], 0.90):
					var rc := Vector2((r["def"]["min_x"] + r["def"]["max_x"]) * 0.5, (r["def"]["min_z"] + r["def"]["max_z"]) * 0.5)
					var sx: float = w["x"] + (signf(rc.x - w["x"]) * 1.1 if w["ori"] == "v" else 0.0)
					var sz: float = w["z"] + (signf(rc.y - w["z"]) * 1.1 if w["ori"] == "h" else 0.0)
					if _has_los(px, pz, sx, sz):
						revealed = true
						break

		r["target_reveal"] = 1.0 if revealed else 0.0
		if revealed:
			r["explored"] = true
			explored_rooms[r_id] = true
		r["reveal"] = lerpf(r["reveal"], r["target_reveal"], minf(1.0, dt * Tuning.ROOF_FADE_SPEED))
		var rev: float = float(r["reveal"])
		# Never toggle material transparency at runtime (prevents OpenGL driver stalls!)
		r["roof_root"].visible = rev < 0.45
		r["roof_root"].position.y = rev * 0.9
		r["dark_mesh"].visible = false
		r["em_light"].visible = rev > 0.08

	# Dynamic wall cutaway for walls between camera and revealed rooms
	var cam_dir := Vector2(cam.position.x - px, cam.position.z - pz).normalized()
	var any_rev := false
	for r in world_data["rooms"].values():
		if r["reveal"] > 0.25: any_rev = true
	for wv in world_data["walls"]:
		var wd: Dictionary = wv["def"]
		if wd["mat"] == "fence" or wd["h"] <= Tuning.WINDOW_SILL_HEIGHT + 0.06:
			continue
		var should_cut := false
		if any_rev and wd["room"] != "":
			var dot: float = Vector2(wd["x"] - px, wd["z"] - pz).dot(cam_dir)
			if dot > -0.35 and _touches_revealed_room(wd["x"], wd["z"]):
				should_cut = true
			if current_room_id != "exterior" and dot > 0.12 and Vector2(wd["x"] - px, wd["z"] - pz).length() < 12.0:
				should_cut = true
		wv["cut"] = lerpf(wv["cut"], 0.22 if should_cut else 1.0, minf(1.0, dt * 8.5))
		wv["mesh"].scale.y = wv["cut"]
		wv["mesh"].position.y = wd["h"] * wv["cut"] * 0.5

	# Conceal props & loot inside dark unseen rooms
	for p in world_data["props"]:
		var rb: RigidBody3D = p["body"]
		var pr := _find_room(rb.global_position.x, rb.global_position.z)
		p["room"] = "" if pr == "exterior" else pr
		rb.visible = true if pr == "exterior" else (world_data["rooms"][pr]["reveal"] > 0.1)
	for sp in world_data["static_room_props"]:
		sp["node"].visible = world_data["rooms"][sp["room"]]["reveal"] > 0.1
	for l in world_data["loot"]:
		if l["collected"]:
			l["node"].visible = false
		elif l["def"]["room"] == "exterior":
			l["node"].visible = true
		else:
			l["node"].visible = world_data["rooms"][l["def"]["room"]]["reveal"] > 0.14

func _touches_revealed_room(wx: float, wz: float) -> bool:
	for r in world_data["rooms"].values():
		if r["reveal"] < 0.25: continue
		if wx >= r["def"]["min_x"] - 0.65 and wx <= r["def"]["max_x"] + 0.65 and wz >= r["def"]["min_z"] - 0.65 and wz <= r["def"]["max_z"] + 0.65:
			return true
	return false

func _find_room(x: float, z: float) -> String:
	for r in SectorMap.ROOMS:
		if x >= r["min_x"] and x <= r["max_x"] and z >= r["min_z"] and z <= r["max_z"]:
			return r["id"]
	return "exterior"

func _looking_toward(px: float, pz: float, tx: float, tz: float, half_cone: float) -> bool:
	if Vector2(tx - px, tz - pz).length() < 2.2:
		return true
	var ang := atan2(tz - pz, tx - px)
	return absf(wrapf(ang - p_aim_angle, -PI, PI)) <= half_cone

func _has_los(ax: float, az: float, bx: float, bz: float) -> bool:
	var a := Vector3(ax, 1.48, az)
	var b := Vector3(bx, 1.48, bz)
	if a.distance_to(b) < 0.12:
		return true
	var q := PhysicsRayQueryParameters3D.create(a, b, WorldBuilder.LAYER_WALL | WorldBuilder.LAYER_DOOR)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _is_point_visible(tx: float, tz: float, room_id: String) -> bool:
	var px := player_body.position.x
	var pz := player_body.position.z
	var dist := Vector2(tx - px, tz - pz).length()
	var max_r := Tuning.VISION_MAX_RANGE if p_flash_on else Tuning.VISION_MAX_RANGE_DARK
	if dist > max_r:
		return false
	if dist > Tuning.VISION_PERIPHERAL_RADIUS:
		var ang := atan2(tz - pz, tx - px)
		var hc := Tuning.VISION_CONE_HALF_RAD if p_flash_on else 0.64
		if absf(wrapf(ang - p_aim_angle, -PI, PI)) > hc:
			return false
	if room_id != "exterior" and room_id != current_room_id:
		return _has_los(px, pz, tx, tz)
	return _has_los(px, pz, tx, tz)

func _init_shared_fx() -> void:
	fx_ring_mesh = TorusMesh.new()
	fx_ring_mesh.inner_radius = 0.92
	fx_ring_mesh.outer_radius = 1.0

	fx_spark_mesh = BoxMesh.new()
	fx_spark_mesh.size = Vector3(0.06, 0.06, 0.06)

	fx_blood_mesh = CylinderMesh.new()
	fx_blood_mesh.top_radius = 0.65
	fx_blood_mesh.bottom_radius = 0.65
	fx_blood_mesh.height = 0.015

	fx_decoy_mesh = CylinderMesh.new()
	fx_decoy_mesh.top_radius = 0.06
	fx_decoy_mesh.bottom_radius = 0.06
	fx_decoy_mesh.height = 0.22
	fx_decoy_shape = SphereShape3D.new()
	fx_decoy_shape.radius = 0.1

	fx_spark_mat_gold = StandardMaterial3D.new()
	fx_spark_mat_gold.albedo_color = Color(1.0, 0.78, 0.42)
	fx_spark_mat_gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	fx_spark_mat_wood = StandardMaterial3D.new()
	fx_spark_mat_wood.albedo_color = Color(0.82, 0.66, 0.42)
	fx_spark_mat_wood.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	fx_spark_mat_blood = StandardMaterial3D.new()
	fx_spark_mat_blood.albedo_color = Color(0.55, 0.10, 0.08)
	fx_spark_mat_blood.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	fx_spark_mat_glass = StandardMaterial3D.new()
	fx_spark_mat_glass.albedo_color = Color(0.78, 0.92, 1.0)
	fx_spark_mat_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	fx_blood_mat = StandardMaterial3D.new()
	fx_blood_mat.albedo_color = Color(0.28, 0.05, 0.05)
	fx_blood_mat.roughness = 0.30

	fx_tracer_mat = StandardMaterial3D.new()
	fx_tracer_mat.albedo_color = Color(1.0, 0.88, 0.62)
	fx_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	fx_decoy_mat = StandardMaterial3D.new()
	fx_decoy_mat.albedo_color = Color(0.84, 0.62, 0.28)
	fx_decoy_mat.metallic = 0.8
	fx_decoy_mat.roughness = 0.3

	# Pre-allocated tactical laser sight & impact dot (zero shadows / zero per-frame alloc)
	aim_laser_mat = StandardMaterial3D.new()
	aim_laser_mat.albedo_color = Color(0.96, 0.74, 0.28, 0.24)
	aim_laser_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aim_laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_laser_mat.no_depth_test = false
	var lm := BoxMesh.new()
	lm.size = Vector3(0.014, 0.014, 1.0)
	aim_laser = MeshInstance3D.new()
	aim_laser.mesh = lm
	aim_laser.material_override = aim_laser_mat
	aim_laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aim_laser.visible = false
	add_child(aim_laser)

	aim_dot_mat = StandardMaterial3D.new()
	aim_dot_mat.albedo_color = Color(0.98, 0.86, 0.45, 0.92)
	aim_dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aim_dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var dm := SphereMesh.new()
	dm.radius = 0.06
	dm.height = 0.12
	dm.radial_segments = 8
	dm.rings = 4
	aim_dot = MeshInstance3D.new()
	aim_dot.mesh = dm
	aim_dot.material_override = aim_dot_mat
	aim_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aim_dot.visible = false
	add_child(aim_dot)

	# Pre-allocate reusable pool of 10 sound rings (zero shader/mesh allocs during play!)
	for i in 10:
		var ring := MeshInstance3D.new()
		ring.mesh = fx_ring_mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.62, 0.25, 0.0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = m
		ring.visible = false
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		ring_pool.append({"node": ring, "mat": m, "age": 0.0, "max_age": 0.6, "max_r": 4.0, "active": false})

func _emit_noise(x: float, z: float, radius: float, col: Color, alert: bool) -> void:
	if ring_pool.size() > 0:
		var sr: Dictionary = ring_pool[ring_cursor]
		ring_cursor = (ring_cursor + 1) % ring_pool.size()
		sr["active"] = true
		sr["age"] = 0.0
		sr["max_age"] = clampf(radius * 0.072, 0.45, 1.15)
		sr["max_r"] = radius
		sr["mat"].albedo_color = Color(col.r, col.g, col.b, 0.55)
		sr["node"].position = Vector3(x, 0.06, z)
		sr["node"].scale = Vector3(0.3, 0.1, 0.3)
		sr["node"].visible = true

	if not alert:
		return
	for e in enemies:
		if e["dead"]: continue
		var eb: CharacterBody3D = e["body"]
		if Vector2(eb.position.x - x, eb.position.z - z).length() <= radius:
			if e["state"] != "chase":
				e["state"] = "suspicious"
				e["state_timer"] = 0.0
			e["inv_pos"] = Vector2(x, z)

func _update_interact_prompt() -> void:
	interact_candidate = null
	var best := Tuning.INTERACT_RADIUS
	for l in world_data["loot"]:
		if l["collected"] or not l["node"].visible: continue
		var d := Vector2(l["def"]["x"] - player_body.position.x, l["def"]["z"] - player_body.position.z).length()
		if d < best:
			best = d
			interact_candidate = {"kind": "loot", "ref": l, "label": l["def"]["label"], "pos": Vector3(l["def"]["x"], 1.0, l["def"]["z"])}
	if interact_candidate == null:
		for d_ent in world_data["doors"].values():
			var d := Vector2(d_ent["def"]["x"] - player_body.position.x, d_ent["def"]["z"] - player_body.position.z).length()
			if d < best:
				best = d
				interact_candidate = {"kind": "door", "ref": d_ent, "label": "Cerrar puerta · [F] Golpear" if d_ent["is_open"] else "Abrir puerta · [F] Patear", "pos": Vector3(d_ent["def"]["x"], 1.9, d_ent["def"]["z"])}
	if interact_candidate == null:
		for w_ent in world_data["windows"].values():
			var wd: Dictionary = w_ent["def"]
			var d := Vector2(wd["x"] - player_body.position.x, wd["z"] - player_body.position.z).length()
			if d < best:
				best = d
				if w_ent["broken"]:
					interact_candidate = {"kind": "window_vault", "ref": w_ent, "label": "Trepar ventana rota", "pos": Vector3(wd["x"], 1.65, wd["z"])}
				else:
					interact_candidate = {"kind": "window_break", "ref": w_ent, "label": "Romper ventana (%d%%)" % int(w_ent["hp"]), "pos": Vector3(wd["x"], 1.65, wd["z"])}
	if interact_candidate == null:
		for tr in world_data["trees"]:
			if tr["chopped"]: continue
			var d := Vector2(tr["pos"].x - player_body.position.x, tr["pos"].z - player_body.position.z).length()
			if d < best:
				best = d
				interact_candidate = {"kind": "tree_chop", "ref": tr, "label": "Talar arbol (%d%%)" % int(tr["hp"]) if p_has_axe else "Arbol (Requiere Hacha)", "pos": tr["pos"] + Vector3(0, 1.5, 0)}
	if interact_candidate == null:
		for rk in world_data["rocks"]:
			if rk["mined"]: continue
			var d := Vector2(rk["pos"].x - player_body.position.x, rk["pos"].z - player_body.position.z).length()
			if d < best:
				best = d
				interact_candidate = {"kind": "rock_mine", "ref": rk, "label": "Picar roca (%d%%)" % int(rk["hp"]) if p_has_hammer else "Roca (Requiere Martillo)", "pos": rk["pos"] + Vector3(0, 0.9, 0)}
	if interact_candidate == null:
		for e in enemies:
			if not e["dead"] or e.get("looted", false): continue
			var eb: CharacterBody3D = e["body"]
			var d := Vector2(eb.position.x - player_body.position.x, eb.position.z - player_body.position.z).length()
			if d < best:
				best = d
				interact_candidate = {"kind": "zombie_loot", "ref": e, "label": "Rasgar tela (+1)", "pos": eb.position + Vector3(0, 0.6, 0)}
	if interact_candidate == null and p_has_hammer:
		for wv in world_data["walls"]:
			if wv["broken"] or wv["def"]["mat"] == "fence" or wv["def"]["h"] <= 1.2: continue
			var d := Vector2(wv["def"]["x"] - player_body.position.x, wv["def"]["z"] - player_body.position.z).length()
			if d < best:
				best = d
				interact_candidate = {"kind": "wall_demolish", "ref": wv, "label": "Demoler muro → Adobe (%d%%)" % int(wv["hp"]), "pos": Vector3(wv["def"]["x"], 1.5, wv["def"]["z"])}
	# Hide interior props/loot inside dark unseen rooms, and keep rain outside all buildings
	if interact_candidate == null:
		pass

	if interact_candidate != null and active_action == null:
		var sp := cam.unproject_position(interact_candidate["pos"])
		hud.set_world_prompt(true, sp, interact_candidate["label"])
	else:
		hud.set_world_prompt(false, Vector2.ZERO, "")

func _cycle_quality() -> void:
	quality_idx = (quality_idx + 1) % 3
	settings["quality_idx"] = quality_idx
	_apply_quality_preset()
	SaveManager.save_settings(settings)

func _apply_quality_preset() -> void:
	var labels := ["BAJO", "MEDIO", "ALTO"]
	if quality_idx == 0:
		# Ultra-lightweight mode for modest laptops / integrated GPUs
		moon_light.shadow_enabled = false
		env_node.environment.glow_enabled = false
		get_viewport().scaling_3d_scale = 0.78
	elif quality_idx == 1:
		# Balanced crisp mode
		moon_light.shadow_enabled = true
		env_node.environment.glow_enabled = false
		get_viewport().scaling_3d_scale = 0.88
	else:
		# Full fidelity mode for gaming PCs (RX 9060 XT / RTX / desktop)
		moon_light.shadow_enabled = true
		env_node.environment.glow_enabled = true
		env_node.environment.glow_intensity = 0.35
		get_viewport().scaling_3d_scale = 1.0
	Engine.max_fps = int(settings.get("fps_limit", 45))
	var s_name: String = ProceduralMaterials.VISUAL_STYLES[style_idx]["name"]
	hud.set_style_quality_labels(labels[quality_idx], s_name)

func _cycle_style() -> void:
	style_idx = (style_idx + 1) % ProceduralMaterials.VISUAL_STYLES.size()
	settings["style_idx"] = style_idx
	_apply_style_preset()
	SaveManager.save_settings(settings)

func _apply_style_preset() -> void:
	var labels := ["BAJO", "MEDIO", "ALTO"]
	var s := ProceduralMaterials.apply_style(env_node.environment, moon_light, style_idx)
	style_rain_enabled = bool(s["rain"])
	rain_mesh.visible = style_rain_enabled
	hud.set_style_quality_labels(labels[quality_idx], s["name"])

func _update_rain(dt: float) -> void:
	if not style_rain_enabled:
		return
	var mm := rain_mesh.multimesh
	var focus := cam_focus
	for i in rain_drops.size():
		var d: Dictionary = rain_drops[i]
		var pos: Vector3 = d["pos"]
		pos.y -= d["spd"] * dt
		pos.x -= 0.9 * dt
		pos.z += 0.65 * dt
		if pos.y < 0.1:
			pos = Vector3(focus.x + randf_range(-18, 18), randf_range(12.0, 15.0), focus.z + randf_range(-14, 14))
		d["pos"] = pos
		var inside_roof := false
		if pos.y < 3.55:
			for r in SectorMap.ROOMS:
				if pos.x >= r["min_x"] - 0.3 and pos.x <= r["max_x"] + 0.3 and pos.z >= r["min_z"] - 0.3 and pos.z <= r["max_z"] + 0.3:
					inside_roof = true
					break
		var xf := Transform3D.IDENTITY
		if inside_roof:
			xf.origin = Vector3(0, -50, 0)
		else:
			xf.origin = pos
		mm.set_instance_transform(i, xf)

func _update_ambient_lights(t: float) -> void:
	for fl in world_data["flicker_lights"]:
		var wave := sin(t * 9.5 + fl["phase"]) * sin(t * 23.0 + fl["phase"] * 2.1)
		fl["light"].light_energy = fl["base"] * (0.35 if wave > 0.72 else 0.92 + sin(t * 2.2 + fl["phase"]) * 0.08)
	var ex_mat: StandardMaterial3D = world_data["extraction_mat"]
	ex_mat.albedo_color.a = clampf(0.42 + sin(t * 3.1) * 0.28, 0.25, 0.92) if p_cases >= 2 else 0.28

func _update_effects(dt: float) -> void:
	for sr in ring_pool:
		if not sr["active"]:
			continue
		sr["age"] += dt
		var t: float = minf(1.0, sr["age"] / sr["max_age"])
		var s: float = 0.35 + (1.0 - pow(1.0 - t, 2.2)) * sr["max_r"]
		sr["node"].scale = Vector3(s, 0.1, s)
		sr["mat"].albedo_color.a = (1.0 - t) * 0.52
		if t >= 1.0:
			sr["active"] = false
			sr["node"].visible = false

	for i in range(tracers.size() - 1, -1, -1):
		var tr: Dictionary = tracers[i]
		tr["age"] += dt
		if tr["age"] >= 0.07:
			tr["node"].queue_free()
			tracers.remove_at(i)

	for i in range(growing_blood.size() - 1, -1, -1):
		var gb: Dictionary = growing_blood[i]
		gb["age"] += dt
		var t: float = minf(1.0, gb["age"] / 2.4)
		var eased: float = 1.0 - pow(1.0 - t, 2.0)
		var s: float = lerpf(0.18, gb["target_s"], eased)
		gb["node"].scale = Vector3(s, 1.0, s)
		if t >= 1.0:
			growing_blood.remove_at(i)

	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["age"] += dt
		pt["vel"].y -= 12.0 * dt
		pt["node"].position += pt["vel"] * dt
		if pt["node"].position.y < 0.05: pt["node"].position.y = 0.05
		if pt["age"] >= pt["max_age"]:
			pt["node"].queue_free()
			particles.remove_at(i)

func _spawn_tracer(a: Vector3, b: Vector3) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.1:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = fx_spark_mesh
	mi.material_override = fx_tracer_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(0.45, 0.45, length / 0.06)
	mi.position = (a + b) * 0.5
	add_child(mi)
	mi.look_at(b, Vector3.UP)
	tracers.append({"node": mi, "age": 0.0})

func _spawn_sparks(pos: Vector3, col: Color, count: int) -> void:
	if particles.size() > 32:
		return
	var mat := fx_spark_mat_gold
	if col.b > 0.9 and col.g > 0.8:
		mat = fx_spark_mat_glass
	elif col.r < 0.7 and col.g < 0.3:
		mat = fx_spark_mat_blood
	elif col.g > 0.55 and col.r < 0.9:
		mat = fx_spark_mat_wood
	var n := mini(count, 4)
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = fx_spark_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos
		add_child(mi)
		particles.append({"node": mi, "vel": Vector3(randf_range(-3.0, 3.0), randf_range(1.5, 3.6), randf_range(-3.0, 3.0)), "age": 0.0, "max_age": randf_range(0.20, 0.36)})

func _spawn_blood_pool(x: float, z: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = fx_blood_mesh
	mi.material_override = fx_blood_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var target_s := randf_range(0.95, 1.48)
	mi.scale = Vector3(0.18, 1.0, 0.18)
	mi.position = Vector3(x, 0.032, z)
	add_child(mi)
	blood_decals.append(mi)
	growing_blood.append({"node": mi, "age": 0.0, "target_s": target_s})

func _apply_player_damage(dmg: float) -> void:
	p_hp = maxf(0.0, p_hp - dmg)
	audio.play_hit()
	cam_shake = 0.45
	hud.trigger_damage_flash()
	if not p_bleeding and randf() < 0.42:
		p_bleeding = true
		bleed_tick = 0.0
		hud.show_toast("¡SANGRADO! Usa una venda [H]")
	if p_hp <= 0.0:
		_finish_match(false)

func _finish_match(won: bool) -> void:
	mode = "won" if won else "lost"
	if aim_laser: aim_laser.visible = false
	if aim_dot: aim_dot.visible = false
	hud.set_crosshair(false, Vector2.ZERO, 0.0, "none", false, false, 0.0)
	var mins := int(run_time / 60.0)
	var secs := int(fmod(run_time, 60.0))
	var stats := "Tiempo: %02d:%02d   |   Maletines: %d/2\nHostiles: %d/%d   |   Chatarra: %d\nDisparos: %d   |   Salud: %d%%" % [
		mins, secs, p_cases, kills, SectorMap.ENEMIES.size(), p_scrap, shots, int(ceil(p_hp))
	]
	var desc := "Saliste vivo del sector con los suministros." if won else "El ruido o un angulo sin revisar te costaron la partida."
	hud.set_mode_end(won, desc, stats)

func _push_hud() -> void:
	var rt: Dictionary = weapon_rt[current_weapon]
	var ws := "LISTA"
	var wc := Color(0.42, 0.72, 0.50)
	if reload_timer > 0.0:
		ws = "DESATASCANDO..." if clearing_jam else "RECARGANDO..."
		wc = Color(0.86, 0.62, 0.25)
	elif rt["jammed"]:
		ws = "ATASCADA — [R]"
		wc = Color(0.86, 0.28, 0.24)
	elif rt["mag"] == 0:
		ws = "VACIA — [R]"
		wc = Color(0.86, 0.62, 0.25)

	var r_label := ""
	if current_room_id != "exterior":
		r_label = world_data["rooms"][current_room_id]["def"]["label"]

	hud.update_hud({
		"hp": p_hp, "stamina": p_stamina, "crouch": p_crouch, "flash": p_flash_on,
		"noise": p_noise, "room": r_label, "weapon": current_weapon,
		"mag": rt["mag"], "reserve": rt["reserve"], "w_state": ws, "w_state_col": wc,
		"meds": p_medkits, "decoys": p_decoys, "scrap": p_scrap, "cases": p_cases,
		"sticks": p_sticks, "cloth": p_cloth, "wood": p_wood, "stone": p_stone, "adobe": p_adobe,
		"has_axe": p_has_axe, "has_hammer": p_has_hammer, "has_flag": p_has_flag,
		"bleeding": p_bleeding, "base_placed": base_placed, "base_pos": base_pos,
		"barricades": barricades_built,
		"player_pos": Vector2(player_body.position.x, player_body.position.z),
		"player_ang": p_aim_angle,
		"explored": explored_rooms,
		"alert": bool(hud.get_meta("any_alert", false))
	})

func _on_settings_changed(new_settings: Dictionary) -> void:
	settings = new_settings.duplicate()
	_apply_settings(settings)
	SaveManager.save_settings(settings)

func _apply_settings(s: Dictionary) -> void:
	quality_idx = clampi(int(s.get("quality_idx", 1)), 0, 2)
	style_idx = clampi(int(s.get("style_idx", 0)), 0, ProceduralMaterials.VISUAL_STYLES.size() - 1)
	cam_sens = clampf(float(s.get("cam_sens", 0.42)), 0.15, 1.0)
	_apply_quality_preset()
	_apply_style_preset()
	var fs := bool(s.get("fullscreen", false))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED)
	audio.apply_audio_settings(
		float(s.get("master_vol", 0.85)),
		float(s.get("sfx_vol", 0.90)),
		float(s.get("rain_vol", 0.65)),
		bool(s.get("muted", false))
	)

func _toggle_pause() -> void:
	paused = not paused
	if paused:
		orbiting_cam = false
		if aim_laser: aim_laser.visible = false
		if aim_dot: aim_dot.visible = false
		hud.set_crosshair(false, Vector2.ZERO, 0.0, "none", false, false, 0.0)
		hud.main_menu.show_pause(session_name, settings)
	else:
		hud.main_menu.hide_all()

func _return_to_main_menu() -> void:
	if mode == "playing":
		_save_current_session()
	paused = false
	mode = "title"
	if aim_laser: aim_laser.visible = false
	if aim_dot: aim_dot.visible = false
	hud.set_crosshair(false, Vector2.ZERO, 0.0, "none", false, false, 0.0)
	hud.show_main_menu(SaveManager.list_sessions(), settings)

func _start_new_session(new_name: String, chosen_style: int, net_mode: String) -> void:
	session_name = new_name
	session_net_mode = net_mode
	session_id = SaveManager.make_session_id(new_name)
	style_idx = clampi(chosen_style, 0, ProceduralMaterials.VISUAL_STYLES.size() - 1)
	settings["style_idx"] = style_idx
	_apply_style_preset()
	SaveManager.save_settings(settings)
	paused = false
	_start_match()
	_save_current_session()

func _continue_last_session() -> void:
	var list := SaveManager.list_sessions()
	if list.is_empty():
		return
	_load_saved_session(str(list[0].get("session_id", "")))

func _delete_saved_session(sid: String) -> void:
	SaveManager.delete_session(sid)
	hud.show_main_menu(SaveManager.list_sessions(), settings)

func _save_current_session() -> bool:
	if session_id == "":
		session_id = SaveManager.make_session_id(session_name)
	return SaveManager.save_session(_build_session_snapshot())

func _build_session_snapshot() -> Dictionary:
	var collected_loot: Array = []
	for l in world_data["loot"]:
		if l["collected"]:
			collected_loot.append(l["def"]["id"])

	var broken_windows: Array = []
	for wid in world_data["windows"].keys():
		if world_data["windows"][wid]["broken"]:
			broken_windows.append(wid)

	var chopped_trees: Array = []
	for i in world_data["trees"].size():
		if world_data["trees"][i]["chopped"]:
			chopped_trees.append(i)

	var mined_rocks: Array = []
	for i in world_data["rocks"].size():
		if world_data["rocks"][i]["mined"]:
			mined_rocks.append(i)

	var broken_walls: Array = []
	for i in world_data["walls"].size():
		if world_data["walls"][i]["broken"]:
			broken_walls.append(i)

	var dead_enemies: Array = []
	for e in enemies:
		if e["dead"]:
			dead_enemies.append(e["def"]["id"])

	return {
		"session_id": session_id,
		"name": session_name,
		"net_mode": session_net_mode,
		"style_idx": style_idx,
		"run_time": run_time,
		"kills": kills,
		"shots": shots,
		"barricades_built": barricades_built,
		"explored_rooms": explored_rooms.duplicate(),
		"base": {
			"placed": base_placed,
			"x": base_pos.x,
			"z": base_pos.y
		},
		"player": {
			"x": player_body.position.x,
			"z": player_body.position.z,
			"aim_angle": p_aim_angle,
			"hp": p_hp,
			"stamina": p_stamina,
			"crouch": p_crouch,
			"flash": p_flash_on,
			"bleeding": p_bleeding,
			"weapon": current_weapon,
			"weapon_rt": weapon_rt.duplicate(true),
			"medkits": p_medkits,
			"decoys": p_decoys,
			"scrap": p_scrap,
			"sticks": p_sticks,
			"cloth": p_cloth,
			"wood": p_wood,
			"stone": p_stone,
			"adobe": p_adobe,
			"cases": p_cases,
			"has_axe": p_has_axe,
			"has_hammer": p_has_hammer,
			"has_flag": p_has_flag
		},
		"world": {
			"collected_loot": collected_loot,
			"broken_windows": broken_windows,
			"chopped_trees": chopped_trees,
			"mined_rocks": mined_rocks,
			"broken_walls": broken_walls,
			"dead_enemies": dead_enemies
		}
	}

func _load_saved_session(sid: String) -> void:
	var data := SaveManager.load_session(sid)
	if data.is_empty():
		return
	session_id = sid
	session_name = str(data.get("name", "Sesion"))
	session_net_mode = str(data.get("net_mode", "solo"))
	style_idx = clampi(int(data.get("style_idx", style_idx)), 0, ProceduralMaterials.VISUAL_STYLES.size() - 1)
	_apply_style_preset()
	paused = false
	_start_match()

	run_time = float(data.get("run_time", 0.0))
	kills = int(data.get("kills", 0))
	shots = int(data.get("shots", 0))
	barricades_built = int(data.get("barricades_built", 0))
	explored_rooms = data.get("explored_rooms", {}).duplicate()

	var p: Dictionary = data.get("player", {})
	player_body.position = Vector3(float(p.get("x", SectorMap.PLAYER_SPAWN.x)), 0.0, float(p.get("z", SectorMap.PLAYER_SPAWN.y)))
	p_aim_angle = float(p.get("aim_angle", -PI * 0.5))
	p_hp = float(p.get("hp", Tuning.HP_MAX))
	p_stamina = float(p.get("stamina", Tuning.STAMINA_MAX))
	p_crouch = bool(p.get("crouch", false))
	p_flash_on = bool(p.get("flash", true))
	player_rig["flashlight"].visible = p_flash_on
	p_bleeding = bool(p.get("bleeding", false))
	p_medkits = int(p.get("medkits", 2))
	p_decoys = int(p.get("decoys", 3))
	p_scrap = int(p.get("scrap", 0))
	p_sticks = int(p.get("sticks", 0))
	p_cloth = int(p.get("cloth", 0))
	p_wood = int(p.get("wood", 0))
	p_stone = int(p.get("stone", 0))
	p_adobe = int(p.get("adobe", 0))
	p_cases = int(p.get("cases", 0))
	p_has_axe = bool(p.get("has_axe", false))
	p_has_hammer = bool(p.get("has_hammer", false))
	p_has_flag = bool(p.get("has_flag", false))
	if p.has("weapon_rt"):
		weapon_rt = p["weapon_rt"].duplicate(true)
	_switch_weapon(str(p.get("weapon", "pistol")))

	var b: Dictionary = data.get("base", {})
	if bool(b.get("placed", false)):
		base_placed = true
		base_pos = Vector2(float(b.get("x", 0.0)), float(b.get("z", 0.0)))
		base_flag_node = WorldBuilder.build_base_flag(mats)
		base_flag_node.position = Vector3(base_pos.x, 0.0, base_pos.y)
		add_child(base_flag_node)

	var w: Dictionary = data.get("world", {})
	var c_loot: Array = w.get("collected_loot", [])
	for l in world_data["loot"]:
		if l["def"]["id"] in c_loot:
			l["collected"] = true
			l["node"].visible = false
	for wid in w.get("broken_windows", []):
		if world_data["windows"].has(wid):
			var win: Dictionary = world_data["windows"][wid]
			win["hp"] = 0.0
			win["broken"] = true
			win["mesh"].visible = false
			win["shards"].visible = true
			win["body"].collision_layer = 0
	for ti in w.get("chopped_trees", []):
		var idx := int(ti)
		if idx >= 0 and idx < world_data["trees"].size():
			var tr: Dictionary = world_data["trees"][idx]
			tr["hp"] = 0.0
			tr["chopped"] = true
			tr["body"].visible = false
			tr["body"].collision_layer = 0
	for ri in w.get("mined_rocks", []):
		var idx := int(ri)
		if idx >= 0 and idx < world_data["rocks"].size():
			var rk: Dictionary = world_data["rocks"][idx]
			rk["hp"] = 0.0
			rk["mined"] = true
			rk["body"].visible = false
			rk["body"].collision_layer = 0
	for wi in w.get("broken_walls", []):
		var idx := int(wi)
		if idx >= 0 and idx < world_data["walls"].size():
			var wv: Dictionary = world_data["walls"][idx]
			wv["hp"] = 0.0
			wv["broken"] = true
			wv["mesh"].visible = false
			wv["body"].collision_layer = 0
	var dead_ids: Array = w.get("dead_enemies", [])
	for e in enemies:
		if e["def"]["id"] in dead_ids:
			e["dead"] = true
			e["hp"] = 0.0
			e["body"].visible = false
			e["body"].collision_layer = 0
			e["marker"].visible = false

	cam_focus = Vector3(player_body.position.x, 0.85, player_body.position.z - 1.5)
	hud.show_toast("Sesion cargada: %s" % session_name)
