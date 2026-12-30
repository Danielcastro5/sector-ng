class_name HudController
extends CanvasLayer

signal start_pressed
signal restart_pressed
signal quality_pressed
signal style_pressed
signal craft_requested(recipe_id: String)

var hud_root: Control
var intro_overlay: ColorRect
var intro_brand_box: VBoxContainer
var intro_engine_box: VBoxContainer
var intro_time := 0.0
var intro_done := false
var main_menu: MainMenuController
var end_overlay: Control
var damage_flash: ColorRect
var world_prompt: Label
var action_box: VBoxContainer
var action_label: Label
var action_bar: ProgressBar
var objective_lbl: Label
var alert_lbl: Label
var fps_lbl: Label
var hp_bar: ProgressBar
var hp_val: Label
var stam_bar: ProgressBar
var stam_val: Label
var stance_pill: Label
var light_pill: Label
var noise_pill: Label
var room_pill: Label
var bleed_pill: Label
var slot1_lbl: Label
var slot2_lbl: Label
var ammo_mag: Label
var ammo_res: Label
var weapon_state: Label
var util_lbl: Label
var toast_lbl: Label
var end_title: Label
var end_desc: Label
var end_stats: Label
var controls_box: PanelContainer
var toolbar_box: VBoxContainer
var toolbar_toggle_lbl: Label
var crosshair_draw: Control
var ch_visible := false
var ch_pos := Vector2.ZERO
var ch_spread := 0.0
var ch_target := "none"
var ch_jammed := false
var ch_empty := false
var ch_reload_ratio := 0.0
var craft_panel: PanelContainer
var inv_counts := {}
var tool_badges := {}
var recipe_cards := {}
var marker_layer: Control
var map_draw: Control
var quality_lbl: Label
var style_lbl: Label
var map_player_pos := Vector2.ZERO
var map_player_ang := 0.0
var map_explored := {}
var map_base_placed := false
var map_base_pos := Vector2.ZERO

var toast_timer := 0.0
var flash_alpha := 0.0

func _ready() -> void:
	layer = 10

	damage_flash = ColorRect.new()
	damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_flash.color = Color(0.68, 0.12, 0.10, 0.0)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(damage_flash)

	marker_layer = Control.new()
	marker_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	marker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marker_layer)

	_build_hud()
	main_menu = MainMenuController.new()
	add_child(main_menu)
	_build_intro()
	_build_end()

func _process(delta: float) -> void:
	if not intro_done and intro_overlay and intro_overlay.visible:
		_update_intro(minf(0.05, delta))
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_lbl.visible = false
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 2.8)
		damage_flash.color.a = flash_alpha

func is_craft_open() -> bool:
	return craft_panel != null and craft_panel.visible

func toggle_craft() -> void:
	if craft_panel:
		craft_panel.visible = not craft_panel.visible
		if not craft_panel.visible:
			var fo := get_viewport().gui_get_focus_owner()
			if fo:
				fo.release_focus()

func close_craft() -> void:
	if craft_panel:
		craft_panel.visible = false
		var fo := get_viewport().gui_get_focus_owner()
		if fo:
			fo.release_focus()

func trigger_damage_flash() -> void:
	flash_alpha = 0.42

func show_toast(msg: String) -> void:
	toast_lbl.text = msg.to_upper()
	toast_lbl.visible = true
	toast_timer = 2.6

func set_mode_playing() -> void:
	skip_intro()
	if main_menu:
		main_menu.hide_all()
	end_overlay.visible = false
	hud_root.visible = true

func show_main_menu(sessions: Array, settings: Dictionary) -> void:
	hud_root.visible = false
	end_overlay.visible = false
	close_craft()
	if main_menu:
		main_menu.show_main_menu(sessions, settings)

func set_mode_end(won: bool, desc: String, stats_text: String) -> void:
	hud_root.visible = false
	if main_menu:
		main_menu.hide_all()
	end_overlay.visible = true
	end_title.text = "EXTRACCION EXITOSA" if won else "SIN SENAL"
	end_title.add_theme_color_override("font_color", Color(0.86, 0.62, 0.25) if won else Color(0.82, 0.24, 0.22))
	end_desc.text = desc
	end_stats.text = stats_text

func is_intro_active() -> bool:
	return not intro_done and intro_overlay != null and intro_overlay.visible

func skip_intro() -> void:
	intro_done = true
	if intro_overlay:
		intro_overlay.visible = false

func _update_intro(dt: float) -> void:
	intro_time += dt
	# Phase 1: Golden Ghost emblem & studio name first (0.0 -> 2.4s)
	if intro_time < 2.4:
		intro_brand_box.visible = true
		intro_engine_box.visible = false
		var a := 1.0
		if intro_time < 0.55:
			a = intro_time / 0.55
		elif intro_time > 1.85:
			a = (2.4 - intro_time) / 0.55
		intro_brand_box.modulate.a = clampf(a, 0.0, 1.0)
	# Phase 2: Engine credit second (2.4 -> 4.1s)
	elif intro_time < 4.1:
		intro_brand_box.visible = false
		intro_engine_box.visible = true
		var t2 := intro_time - 2.4
		var a2 := 1.0
		if t2 < 0.4:
			a2 = t2 / 0.4
		elif t2 > 1.25:
			a2 = (1.7 - t2) / 0.45
		intro_engine_box.modulate.a = clampf(a2, 0.0, 1.0)
	# Phase 3: Fade out black backdrop to reveal SECTOR NG title screen (4.1 -> 4.6s)
	elif intro_time < 4.6:
		intro_brand_box.visible = false
		intro_engine_box.visible = false
		intro_overlay.color.a = clampf((4.6 - intro_time) / 0.5, 0.0, 1.0)
	else:
		skip_intro()

func set_style_quality_labels(q_name: String, s_name: String) -> void:
	if quality_lbl:
		quality_lbl.text = q_name
	if style_lbl:
		style_lbl.text = s_name

func toggle_toolbar() -> void:
	if toolbar_box == null:
		return
	toolbar_box.visible = not toolbar_box.visible
	if not toolbar_box.visible and controls_box:
		controls_box.visible = false
	if toolbar_toggle_lbl:
		toolbar_toggle_lbl.text = "OCULTAR" if toolbar_box.visible else "MENU"

func is_toolbar_visible() -> bool:
	return toolbar_box != null and toolbar_box.visible

func set_crosshair(show: bool, screen_pos: Vector2, spread_px: float, target_kind: String, jammed: bool, empty: bool, reload_ratio: float) -> void:
	ch_visible = show and not is_craft_open()
	ch_pos = screen_pos
	ch_spread = spread_px
	ch_target = target_kind
	ch_jammed = jammed
	ch_empty = empty
	ch_reload_ratio = reload_ratio
	if crosshair_draw:
		crosshair_draw.queue_redraw()

func set_world_prompt(show: bool, screen_pos: Vector2, text: String) -> void:
	world_prompt.visible = show
	if show:
		world_prompt.text = "[E] %s" % text
		world_prompt.position = screen_pos - Vector2(world_prompt.size.x * 0.5, 42.0)

func set_action_bar(show: bool, screen_pos: Vector2, label: String, ratio: float) -> void:
	action_box.visible = show
	if show:
		action_label.text = label
		action_bar.value = clampf(ratio * 100.0, 0.0, 100.0)
		action_box.position = screen_pos - Vector2(72.0, 56.0)

func update_hud(data: Dictionary) -> void:
	fps_lbl.text = "%d FPS" % int(Engine.get_frames_per_second())
	hp_val.text = "%d" % int(ceil(data["hp"]))
	hp_bar.value = data["hp"]
	stam_val.text = "%d" % int(round(data["stamina"]))
	stam_bar.value = data["stamina"]

	stance_pill.text = "SIGILO" if data["crouch"] else "DE PIE"
	stance_pill.add_theme_color_override("font_color", Color(0.86, 0.62, 0.25) if data["crouch"] else Color(0.55, 0.60, 0.64))

	light_pill.text = "LINTERNA ON" if data["flash"] else "LINTERNA OFF"
	light_pill.add_theme_color_override("font_color", Color(0.86, 0.62, 0.25) if data["flash"] else Color(0.55, 0.60, 0.64))

	noise_pill.text = "RUIDO: %s" % data["noise"]
	var n_col := Color(0.55, 0.60, 0.64)
	if data["noise"] == "ALTO":
		n_col = Color(0.90, 0.34, 0.30)
	elif data["noise"] == "MEDIO":
		n_col = Color(0.86, 0.62, 0.25)
	noise_pill.add_theme_color_override("font_color", n_col)

	room_pill.visible = data["room"] != ""
	room_pill.text = str(data["room"]).to_upper()
	bleed_pill.visible = data["bleeding"]

	slot1_lbl.add_theme_color_override("font_color", Color(0.86, 0.62, 0.25) if data["weapon"] == "pistol" else Color(0.48, 0.52, 0.56))
	slot2_lbl.add_theme_color_override("font_color", Color(0.86, 0.62, 0.25) if data["weapon"] == "shotgun" else Color(0.48, 0.52, 0.56))
	ammo_mag.text = "%d" % data["mag"]
	ammo_res.text = "/ %d" % data["reserve"]
	weapon_state.text = data["w_state"]
	weapon_state.add_theme_color_override("font_color", data["w_state_col"])
	util_lbl.text = "VENDAS %d [H] · SENUELOS %d [G] · MAD %d · CHT %d" % [data["meds"], data["decoys"], data["wood"], data["scrap"]]

	objective_lbl.text = "Propiedad reclamada · Defende tu base" if data["base_placed"] else "Sin base · Craftea bandera [TAB] y colocala [P]"
	alert_lbl.visible = data["alert"]
	map_player_pos = data["player_pos"]
	map_player_ang = data["player_ang"]
	map_explored = data["explored"]
	map_base_placed = data["base_placed"]
	map_base_pos = data["base_pos"]
	if map_draw:
		map_draw.queue_redraw()
	if craft_panel and craft_panel.visible:
		_refresh_craft_ui(data)

func _refresh_craft_ui(data: Dictionary) -> void:
	for k in ["sticks", "cloth", "wood", "stone", "adobe", "scrap"]:
		if inv_counts.has(k):
			inv_counts[k].text = "×%d" % int(data[k])

	for tk in ["has_axe", "has_hammer", "has_flag"]:
		if tool_badges.has(tk):
			var owned: bool = bool(data[tk])
			tool_badges[tk].modulate = Color(1, 1, 1, 1) if owned else Color(0.45, 0.48, 0.52, 0.45)

	var checks := {
		"axe": [data["sticks"] >= 2 and data["stone"] >= 2 and data["scrap"] >= 10, bool(data["has_axe"]), "2P · 2Pd · 10Ch"],
		"hammer": [data["sticks"] >= 1 and data["scrap"] >= 15, bool(data["has_hammer"]), "1P · 15Ch"],
		"flag": [data["sticks"] >= 2 and data["cloth"] >= 2, bool(data["has_flag"]) or bool(data["base_placed"]), "2P · 2T"],
		"bandage": [data["cloth"] >= 2, false, "2T"],
		"barricade": [data["wood"] >= 2 or data["scrap"] >= 15, false, "2M o 15Ch"],
		"adobe_wall": [data["adobe"] >= 3 and data["wood"] >= 1, false, "3Ad · 1M"]
	}
	for rid in recipe_cards.keys():
		var card: Dictionary = recipe_cards[rid]
		var info: Array = checks[rid]
		var can: bool = info[0]
		var owned: bool = info[1]
		var btn: Button = card["btn"]
		var req: Label = card["req"]
		req.text = info[2]
		if owned:
			btn.text = "LISTO"
			btn.disabled = true
			req.add_theme_color_override("font_color", Color(0.45, 0.78, 0.52))
		elif can:
			btn.text = "CONSTRUIR" if rid in ["barricade", "adobe_wall"] else "CRAFTEAR"
			btn.disabled = false
			req.add_theme_color_override("font_color", Color(0.55, 0.88, 0.58))
		else:
			btn.text = "FALTA"
			btn.disabled = true
			req.add_theme_color_override("font_color", Color(0.84, 0.44, 0.40))

func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	add_child(hud_root)

	world_prompt = _label("", 12, Color(0.92, 0.94, 0.96))
	world_prompt.visible = false
	hud_root.add_child(world_prompt)

	# Dynamic tactical aiming crosshair (drawn beneath crafting window)
	crosshair_draw = Control.new()
	crosshair_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair_draw.draw.connect(_draw_crosshair)
	hud_root.add_child(crosshair_draw)

	# Diegetic action progress bar (looting / chopping / mining)
	action_box = VBoxContainer.new()
	action_box.visible = false
	action_box.custom_minimum_size = Vector2(144, 28)
	action_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_label = _label("RECOGIENDO...", 10, Color(0.96, 0.80, 0.40))
	action_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action_box.add_child(action_label)
	action_bar = _bar(Color(0.90, 0.65, 0.24))
	action_bar.custom_minimum_size = Vector2(144, 7)
	action_box.add_child(action_bar)
	hud_root.add_child(action_box)

	# Top-left header
	var tl := VBoxContainer.new()
	tl.position = Vector2(22, 18)
	tl.add_child(_label("SECTOR NG · DISTRITO ABIERTO", 10, Color(0.54, 0.60, 0.65)))
	objective_lbl = _label("Sin base · Craftea bandera [TAB] y colocala [P]", 17, Color(0.90, 0.93, 0.95))
	tl.add_child(objective_lbl)
	alert_lbl = _label("ALERTA: MOVIMIENTO HOSTIL", 11, Color(0.94, 0.30, 0.26))
	alert_lbl.visible = false
	tl.add_child(alert_lbl)
	hud_root.add_child(tl)

	# Sleek compact top-right toolbar with physical 3D keycap widgets!
	var tr := VBoxContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.position = Vector2(-216, 16)
	tr.custom_minimum_size = Vector2(198, 0)
	tr.add_theme_constant_override("separation", 4)

	var top_line := HBoxContainer.new()
	top_line.alignment = BoxContainer.ALIGNMENT_END
	top_line.add_theme_constant_override("separation", 6)
	fps_lbl = _label("45 FPS", 10, Color(0.60, 0.65, 0.68))
	fps_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_line.add_child(fps_lbl)

	var toggle_panel := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.05, 0.065, 0.08, 0.78)
	tsb.border_color = Color(0.68, 0.74, 0.78, 0.22)
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(3)
	tsb.set_content_margin_all(2)
	toggle_panel.add_theme_stylebox_override("panel", tsb)

	var toggle_btn := Button.new()
	toggle_btn.flat = true
	toggle_btn.focus_mode = Control.FOCUS_NONE
	toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle_btn.custom_minimum_size = Vector2(82, 20)
	toggle_btn.pressed.connect(func(): toggle_toolbar())
	var thb := HBoxContainer.new()
	thb.set_anchors_preset(Control.PRESET_FULL_RECT)
	thb.offset_left = 3
	thb.offset_right = -3
	thb.add_theme_constant_override("separation", 5)
	thb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tkc := _keycap("F3")
	tkc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thb.add_child(tkc)
	toolbar_toggle_lbl = _label("OCULTAR", 9, Color(0.84, 0.88, 0.90))
	toolbar_toggle_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thb.add_child(toolbar_toggle_lbl)
	toggle_btn.add_child(thb)
	toggle_panel.add_child(toggle_btn)
	top_line.add_child(toggle_panel)
	tr.add_child(top_line)

	toolbar_box = VBoxContainer.new()
	toolbar_box.add_theme_constant_override("separation", 4)

	var q_row := _key_action_row("F1", "MEDIO", func(): quality_pressed.emit())
	quality_lbl = q_row["lbl"]
	toolbar_box.add_child(q_row["row"])

	var s_row := _key_action_row("F2", "LLUVIA NOCTURNA", func(): style_pressed.emit())
	style_lbl = s_row["lbl"]
	toolbar_box.add_child(s_row["row"])

	var c_row := _key_action_row("TAB", "CRAFTEO / MOCHILA", func(): toggle_craft())
	toolbar_box.add_child(c_row["row"])

	var h_row := _key_action_row("?", "CONTROLES", func(): controls_box.visible = not controls_box.visible)
	toolbar_box.add_child(h_row["row"])

	controls_box = _panel(Vector2.ZERO, Vector2(198, 0), Control.PRESET_TOP_LEFT)
	controls_box.visible = false
	var help_v := VBoxContainer.new()
	help_v.add_theme_constant_override("separation", 3)
	for pair in [
		["WASD", "Moverse"],
		["SHIFT/C", "Correr / Sigilo"],
		["E", "Usar / Talar / Picar"],
		["F", "Patear / Romper vidrio"],
		["R", "Recargar / Desatascar"],
		["B / V", "Barricada / Muro adobe"],
		["P", "Colocar bandera base"],
		["RMB", "Girar camara 360°"],
		["Q", "Voltear 180°"],
		["F3", "Ocultar / Ver menu"]
	]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(_keycap(pair[0]))
		line.add_child(_label(pair[1], 9, Color(0.76, 0.80, 0.82)))
		help_v.add_child(line)
	controls_box.add_child(help_v)
	toolbar_box.add_child(controls_box)
	tr.add_child(toolbar_box)

	# Compact neighborhood minimap directly under toolbar (never overlaps buttons or controls list!)
	var map_align := HBoxContainer.new()
	map_align.alignment = BoxContainer.ALIGNMENT_END
	var map_panel := _panel(Vector2.ZERO, Vector2(144, 118), Control.PRESET_TOP_LEFT)
	map_draw = Control.new()
	map_draw.custom_minimum_size = Vector2(124, 98)
	map_draw.draw.connect(_draw_minimap)
	map_panel.add_child(map_draw)
	map_align.add_child(map_panel)
	tr.add_child(map_align)
	hud_root.add_child(tr)

	# Polished Survival Crafting & Inventory Window ([TAB])
	_build_craft_window()

	# Bottom-left Vitals
	var bl_panel := _panel(Vector2(22, -138), Vector2(288, 114), Control.PRESET_BOTTOM_LEFT)
	var bl := VBoxContainer.new()
	bl.add_theme_constant_override("separation", 6)
	var hp_row := HBoxContainer.new()
	hp_row.add_child(_label("SALUD", 10, Color(0.6, 0.65, 0.68)))
	var sp1 := Control.new(); sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hp_row.add_child(sp1)
	hp_val = _label("100", 11, Color(0.92, 0.94, 0.96)); hp_row.add_child(hp_val)
	bl.add_child(hp_row)
	hp_bar = _bar(Color(0.78, 0.24, 0.22))
	bl.add_child(hp_bar)

	var st_row := HBoxContainer.new()
	st_row.add_child(_label("RESISTENCIA", 10, Color(0.6, 0.65, 0.68)))
	var sp2 := Control.new(); sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; st_row.add_child(sp2)
	stam_val = _label("100", 11, Color(0.92, 0.94, 0.96)); st_row.add_child(stam_val)
	bl.add_child(st_row)
	stam_bar = _bar(Color(0.38, 0.62, 0.74))
	bl.add_child(stam_bar)

	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 8)
	stance_pill = _label("DE PIE", 9, Color(0.55, 0.6, 0.64))
	light_pill = _label("LINTERNA ON", 9, Color(0.86, 0.62, 0.25))
	noise_pill = _label("RUIDO: BAJO", 9, Color(0.55, 0.6, 0.64))
	room_pill = _label("", 9, Color(0.76, 0.80, 0.82)); room_pill.visible = false
	bleed_pill = _label("SANGRADO [H]", 9, Color(0.96, 0.28, 0.24)); bleed_pill.visible = false
	pills.add_child(stance_pill)
	pills.add_child(light_pill)
	pills.add_child(noise_pill)
	pills.add_child(room_pill)
	pills.add_child(bleed_pill)
	bl.add_child(pills)
	bl_panel.add_child(bl)
	hud_root.add_child(bl_panel)

	# Bottom-right Weapons
	var br_panel := _panel(Vector2(-328, -138), Vector2(306, 114), Control.PRESET_BOTTOM_RIGHT)
	var br := VBoxContainer.new()
	br.add_theme_constant_override("separation", 4)
	var w_row := HBoxContainer.new()
	w_row.alignment = BoxContainer.ALIGNMENT_END
	w_row.add_theme_constant_override("separation", 12)
	slot1_lbl = _label("1 · PISTOLA 9MM", 10, Color(0.86, 0.62, 0.25))
	slot2_lbl = _label("2 · ESCOPETA 12G", 10, Color(0.5, 0.54, 0.58))
	w_row.add_child(slot1_lbl)
	w_row.add_child(slot2_lbl)
	br.add_child(w_row)

	var a_row := HBoxContainer.new()
	a_row.alignment = BoxContainer.ALIGNMENT_END
	ammo_mag = _label("12", 32, Color(0.92, 0.94, 0.96))
	ammo_res = _label("/ 36", 17, Color(0.55, 0.6, 0.64))
	a_row.add_child(ammo_mag)
	a_row.add_child(ammo_res)
	br.add_child(a_row)

	weapon_state = _label("LISTA", 10, Color(0.42, 0.72, 0.50))
	weapon_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	br.add_child(weapon_state)

	util_lbl = _label("VENDAS 2 [H] · SENUELOS 3 [G] · MAD 0 · CHT 0", 9, Color(0.62, 0.66, 0.69))
	util_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	br.add_child(util_lbl)
	br_panel.add_child(br)
	hud_root.add_child(br_panel)

	toast_lbl = _label("", 12, Color(0.94, 0.78, 0.42))
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_lbl.position = Vector2(-240, -166)
	toast_lbl.custom_minimum_size = Vector2(480, 26)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.visible = false
	hud_root.add_child(toast_lbl)

func _build_craft_window() -> void:
	craft_panel = _panel(Vector2(-340, -250), Vector2(680, 440), Control.PRESET_CENTER)
	craft_panel.visible = false
	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 10)

	# Title bar with keycaps & working close [X] button
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr.add_child(_label("MOCHILA Y CRAFTEO", 16, Color(0.92, 0.70, 0.28)))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	hdr.add_child(_keycap("TAB"))
	hdr.add_child(_keycap("ESC"))
	var close_btn := Button.new()
	close_btn.text = "  ×  "
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(36, 26)
	close_btn.pressed.connect(func(): close_craft())
	hdr.add_child(close_btn)
	main_v.add_child(hdr)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)

	# LEFT: Materials grid + Equipped Tools
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(228, 0)
	left.add_theme_constant_override("separation", 8)
	left.add_child(_label("MATERIALES", 10, Color(0.62, 0.68, 0.72)))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for mat_info in [
		["sticks", "Palos"], ["cloth", "Tela"],
		["wood", "Madera"], ["stone", "Piedra"],
		["adobe", "Adobe"], ["scrap", "Chatarra"]
	]:
		var slot := _sub_panel()
		slot.custom_minimum_size = Vector2(108, 56)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		var icon := TextureRect.new()
		icon.texture = ItemIcons.get_icon(mat_info[0])
		icon.custom_minimum_size = Vector2(34, 34)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(icon)
		var vv := VBoxContainer.new()
		vv.add_child(_label(mat_info[1], 9, Color(0.65, 0.70, 0.74)))
		var cnt := _label("×0", 14, Color(0.94, 0.96, 0.98))
		vv.add_child(cnt)
		hb.add_child(vv)
		slot.add_child(hb)
		grid.add_child(slot)
		inv_counts[mat_info[0]] = cnt
	left.add_child(grid)

	left.add_child(_label("EQUIPO / PROPIEDAD", 10, Color(0.62, 0.68, 0.72)))
	var tools_h := HBoxContainer.new()
	tools_h.add_theme_constant_override("separation", 6)
	for tk in [["has_axe", "axe", "Hacha"], ["has_hammer", "hammer", "Martillo"], ["has_flag", "flag", "Bandera"]]:
		var tb := _sub_panel()
		tb.custom_minimum_size = Vector2(70, 62)
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		var ti := TextureRect.new()
		ti.texture = ItemIcons.get_icon(tk[1])
		ti.custom_minimum_size = Vector2(32, 32)
		ti.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tv.add_child(ti)
		var tl := _label(tk[2], 9, Color(0.84, 0.88, 0.90))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(tl)
		tb.add_child(tv)
		tb.modulate = Color(0.45, 0.48, 0.52, 0.45)
		tools_h.add_child(tb)
		tool_badges[tk[0]] = tb
	left.add_child(tools_h)
	cols.add_child(left)

	# RIGHT: Recipe cards with crisp icons & ingredient indicators
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	right.add_child(_label("RECETAS Y CONSTRUCCION", 10, Color(0.62, 0.68, 0.72)))

	var recs := [
		["axe", "axe", "Hacha de mano", "Talar arboles → Madera"],
		["hammer", "hammer", "Martillo", "Picar rocas / muros → Piedra, Adobe"],
		["flag", "flag", "Bandera de base", "Reclama propiedad 14m [P]"],
		["bandage", "bandage", "Venda medica", "Cura + detiene sangrado [H]"],
		["barricade", "barricade", "Barricada madera", "Bloquea puertas y pasos [B]"],
		["adobe_wall", "adobe_wall", "Muro de adobe", "Defensa solida de base [V]"]
	]
	for r in recs:
		var card := _sub_panel()
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		var ic := TextureRect.new()
		ic.texture = ItemIcons.get_icon(r[1])
		ic.custom_minimum_size = Vector2(36, 36)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(_label(r[2], 12, Color(0.92, 0.94, 0.96)))
		info.add_child(_label(r[3], 9, Color(0.60, 0.65, 0.69)))
		hb.add_child(info)

		var req_lbl := _label("", 9, Color(0.84, 0.44, 0.40))
		req_lbl.custom_minimum_size = Vector2(74, 0)
		req_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hb.add_child(req_lbl)

		var rid: String = r[0]
		var btn := Button.new()
		btn.text = "CRAFTEAR"
		btn.custom_minimum_size = Vector2(82, 30)
		btn.add_theme_font_size_override("font_size", 10)
		btn.pressed.connect(func(): craft_requested.emit(rid))
		hb.add_child(btn)

		card.add_child(hb)
		right.add_child(card)
		recipe_cards[rid] = {"btn": btn, "req": req_lbl}

	cols.add_child(right)
	main_v.add_child(cols)
	craft_panel.add_child(main_v)
	hud_root.add_child(craft_panel)

func _key_action_row(key_text: String, desc_text: String, cb: Callable) -> Dictionary:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.065, 0.08, 0.78)
	sb.border_color = Color(0.68, 0.74, 0.78, 0.18)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", sb)

	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(cb)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 2
	hb.offset_right = -2
	hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kc := _keycap(key_text)
	kc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(kc)
	var lbl := _label(desc_text, 10, Color(0.84, 0.88, 0.90))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(lbl)

	btn.add_child(hb)
	btn.custom_minimum_size = Vector2(186, 24)
	panel.add_child(btn)
	return {"row": panel, "lbl": lbl}

func _keycap(txt: String) -> PanelContainer:
	var kc := PanelContainer.new()
	kc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.21, 0.24)
	sb.border_color = Color(0.45, 0.50, 0.56)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	kc.add_theme_stylebox_override("panel", sb)
	var l := _label(txt, 9, Color(0.95, 0.97, 0.98))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kc.add_child(l)
	return kc

func _sub_panel() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.125, 0.92)
	sb.border_color = Color(0.70, 0.76, 0.80, 0.16)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(6)
	pc.add_theme_stylebox_override("panel", sb)
	return pc

func _build_intro() -> void:
	intro_overlay = ColorRect.new()
	intro_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_overlay.color = Color(0.031, 0.039, 0.051, 1.0)
	intro_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(intro_overlay)

	intro_brand_box = VBoxContainer.new()
	intro_brand_box.set_anchors_preset(Control.PRESET_CENTER)
	intro_brand_box.position = Vector2(-220, -170)
	intro_brand_box.custom_minimum_size = Vector2(440, 320)
	intro_brand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	intro_brand_box.add_theme_constant_override("separation", 14)
	intro_brand_box.modulate.a = 0.0

	var logo_tex := load("res://assets/branding/golden_ghost_logo.png") as Texture2D
	if logo_tex:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.custom_minimum_size = Vector2(184, 184)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		intro_brand_box.add_child(logo)

	var gg_lbl := _label("G O L D E N   G H O S T", 26, Color(0.84, 0.70, 0.41))
	gg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_brand_box.add_child(gg_lbl)

	var pres_lbl := _label("PRESENTA", 10, Color(0.58, 0.62, 0.66))
	pres_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_brand_box.add_child(pres_lbl)
	intro_overlay.add_child(intro_brand_box)

	intro_engine_box = VBoxContainer.new()
	intro_engine_box.set_anchors_preset(Control.PRESET_CENTER)
	intro_engine_box.position = Vector2(-200, -40)
	intro_engine_box.custom_minimum_size = Vector2(400, 80)
	intro_engine_box.alignment = BoxContainer.ALIGNMENT_CENTER
	intro_engine_box.add_theme_constant_override("separation", 8)
	intro_engine_box.visible = false
	intro_engine_box.modulate.a = 0.0
	var pow_lbl := _label("DESARROLLADO CON", 10, Color(0.55, 0.60, 0.66))
	pow_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_engine_box.add_child(pow_lbl)
	var god_lbl := _label("GODOT ENGINE 4.8", 22, Color(0.84, 0.88, 0.92))
	god_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_engine_box.add_child(god_lbl)
	intro_overlay.add_child(intro_engine_box)

	var skip_hint := _label("CLICK O TECLA PARA OMITIR", 9, Color(0.42, 0.46, 0.50, 0.75))
	skip_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	skip_hint.position = Vector2(-120, -34)
	skip_hint.custom_minimum_size = Vector2(240, 20)
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_overlay.add_child(skip_hint)

func _build_end() -> void:
	end_overlay = ColorRect.new()
	end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.color = Color(0.02, 0.03, 0.04, 0.78)
	end_overlay.visible = false
	add_child(end_overlay)

	var panel := _panel(Vector2(-240, -180), Vector2(480, 340), Control.PRESET_CENTER)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	end_title = _label("SIN SENAL", 40, Color(0.82, 0.24, 0.22))
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_title)
	end_desc = _label("", 13, Color(0.76, 0.80, 0.83))
	end_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(end_desc)
	end_stats = _label("", 14, Color(0.90, 0.92, 0.94))
	end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_stats)

	var btn := Button.new()
	btn.text = "REINTENTAR SECTOR"
	btn.custom_minimum_size = Vector2(220, 46)
	btn.pressed.connect(func(): restart_pressed.emit())
	box.add_child(btn)
	panel.add_child(box)
	end_overlay.add_child(panel)

func _draw_crosshair() -> void:
	if not ch_visible:
		return
	var col := Color(0.96, 0.90, 0.68, 0.92)
	if ch_jammed or ch_empty:
		col = Color(0.96, 0.42, 0.22, 0.95)
	elif ch_target == "enemy":
		col = Color(1.0, 0.24, 0.20, 0.98)
	elif ch_target == "glass":
		col = Color(0.55, 0.88, 1.0, 0.95)

	var shadow := Color(0.0, 0.0, 0.0, 0.65)
	var gap := clampf(5.0 + ch_spread, 5.0, 22.0)
	var tick := 6.5

	# Reloading / unjamming progress ring
	if ch_reload_ratio > 0.0:
		var r := 13.0
		crosshair_draw.draw_arc(ch_pos, r, 0.0, TAU, 24, Color(0.08, 0.10, 0.12, 0.65), 3.0)
		crosshair_draw.draw_arc(ch_pos, r, -PI * 0.5, -PI * 0.5 + ch_reload_ratio * TAU, 24, Color(0.96, 0.72, 0.26, 0.95), 2.5)
		return

	# Center dot with dark halo for crisp contrast on dark asphalt and bright lights
	crosshair_draw.draw_circle(ch_pos, 3.0, shadow)
	crosshair_draw.draw_circle(ch_pos, 1.8, col)

	if ch_jammed or ch_empty:
		crosshair_draw.draw_line(ch_pos + Vector2(-5, -5), ch_pos + Vector2(5, 5), shadow, 3.0)
		crosshair_draw.draw_line(ch_pos + Vector2(-5, 5), ch_pos + Vector2(5, -5), shadow, 3.0)
		crosshair_draw.draw_line(ch_pos + Vector2(-5, -5), ch_pos + Vector2(5, 5), col, 1.8)
		crosshair_draw.draw_line(ch_pos + Vector2(-5, 5), ch_pos + Vector2(5, -5), col, 1.8)
		return

	# Four tactical crosshair ticks
	var dirs := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
	for d in dirs:
		var a: Vector2 = ch_pos + d * gap
		var b: Vector2 = ch_pos + d * (gap + tick)
		crosshair_draw.draw_line(a, b, shadow, 3.2)
		crosshair_draw.draw_line(a, b, col, 1.6)

	# Extra subtle target-lock ring when laser hits a zombie
	if ch_target == "enemy":
		crosshair_draw.draw_arc(ch_pos, gap + 2.0, 0.0, TAU, 20, Color(1.0, 0.24, 0.20, 0.45), 1.2)

func _draw_minimap() -> void:
	var sz := map_draw.size
	var map_scale := 1.40
	var center := sz * 0.5
	map_draw.draw_line(Vector2(0, center.y + 11.4 * map_scale), Vector2(sz.x, center.y + 11.4 * map_scale), Color(0.24, 0.28, 0.32, 0.65), 4.0)
	map_draw.draw_line(Vector2(center.x + 15.0 * map_scale, 0), Vector2(center.x + 15.0 * map_scale, sz.y), Color(0.24, 0.28, 0.32, 0.65), 4.0)
	for r in SectorMap.ROOMS:
		var rx: float = center.x + r["min_x"] * map_scale
		var rz: float = center.y + r["min_z"] * map_scale
		var rw: float = (r["max_x"] - r["min_x"]) * map_scale
		var rh: float = (r["max_z"] - r["min_z"]) * map_scale
		var col := Color(0.22, 0.26, 0.30, 0.85)
		if r["id"] == "safehouse":
			col = Color(0.72, 0.54, 0.22, 0.90)
		elif r["id"] == "pharmacy":
			col = Color(0.24, 0.58, 0.42, 0.85)
		elif bool(map_explored.get(r["id"], false)):
			col = Color(0.38, 0.44, 0.50, 0.90)
		map_draw.draw_rect(Rect2(rx, rz, rw, rh), col, true)
		map_draw.draw_rect(Rect2(rx, rz, rw, rh), Color(0.65, 0.72, 0.78, 0.4), false, 1.0)
	if map_base_placed:
		var bp := center + map_base_pos * map_scale
		map_draw.draw_arc(bp, 14.0 * map_scale, 0.0, TAU, 24, Color(0.96, 0.72, 0.24, 0.9), 1.5)
	var pp := center + map_player_pos * map_scale
	map_draw.draw_circle(pp, 3.0, Color(0.96, 0.80, 0.40))
	map_draw.draw_line(pp, pp + Vector2(cos(map_player_ang), sin(map_player_ang)) * 6.5, Color(1.0, 0.92, 0.65), 1.5)

func _panel(offset: Vector2, min_sz: Vector2, preset: Control.LayoutPreset) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.set_anchors_preset(preset)
	pc.position = offset
	pc.custom_minimum_size = min_sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.052, 0.068, 0.88)
	sb.border_color = Color(0.72, 0.78, 0.82, 0.22)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	pc.add_theme_stylebox_override("panel", sb)
	return pc

func _bar(fill_col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 100.0
	b.value = 100.0
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 7)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b

func _label(txt: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l
