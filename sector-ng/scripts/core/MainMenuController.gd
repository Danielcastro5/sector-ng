class_name MainMenuController
extends Control

signal continue_requested
signal new_session_requested(session_name: String, style_idx: int, net_mode: String)
signal load_session_requested(session_id: String)
signal delete_session_requested(session_id: String)
signal settings_changed(settings: Dictionary)
signal resume_requested
signal save_requested
signal return_menu_requested
signal quit_requested

const LOBBY_SCENES := [
	{"path": "res://assets/branding/lobby/lobby_depot.jpg", "label": "DEPOSITO 04  ·  LLUVIA NOCTURNA"},
	{"path": "res://assets/branding/lobby/lobby_pharmacy.jpg", "label": "FARMACIA ABANDONADA  ·  APAGON"},
	{"path": "res://assets/branding/lobby/lobby_safehouse.jpg", "label": "REFUGIO  ·  TERRITORIO RECLAMADO"}
]
const SCENE_HOLD_SEC := 9.0
const SCENE_FADE_SEC := 1.6

var menu_backdrop: Control
var menu_layer: Control
var right_panel_host: Control
var new_session_panel: PanelContainer
var sessions_panel: PanelContainer
var settings_panel: PanelContainer
var pause_overlay: ColorRect
var pause_card: PanelContainer
var foot_left_box: HBoxContainer
var foot_right_lbl: Label
var scene_lbl: Label
var scene_next_btn: Button
var bg_art_a: TextureRect
var bg_art_b: TextureRect
var bg_textures: Array[Texture2D] = []
var scene_idx := 0
var scene_timer := 0.0
var scene_fading := false
var scene_fade_t := 0.0
var kb_time := 0.0
var bg_rect: TextureRect
var top_line_rect: ColorRect
var pause_session_lbl: Label
var pause_saved_lbl: Label

var continue_btn: Button
var continue_meta: Label
var sessions_list_box: VBoxContainer
var session_name_input: LineEdit
var new_style_opt: OptionButton
var new_mode_opt: OptionButton

var tab_gfx_btn: Button
var tab_audio_btn: Button
var tab_ctrl_btn: Button
var tab_gfx_box: Control
var tab_audio_box: Control
var tab_ctrl_box: Control

var qual_opt: OptionButton
var style_opt: OptionButton
var screen_opt: OptionButton
var fps_opt: OptionButton
var master_slider: HSlider
var master_val_lbl: Label
var sfx_slider: HSlider
var sfx_val_lbl: Label
var rain_slider: HSlider
var rain_val_lbl: Label
var mute_check: CheckButton
var sens_slider: HSlider
var sens_val_lbl: Label

var current_settings := SaveManager.default_settings()
var cached_sessions: Array = []
var active_subpanel := ""
var _syncing_ui := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_main_menu()
	_build_pause_menu()
	get_viewport().size_changed.connect(_sync_layout)
	_sync_layout()

func _process(delta: float) -> void:
	if not menu_layer or not menu_layer.visible or bg_textures.is_empty():
		return
	var dt := minf(0.05, delta)
	kb_time += dt
	if scene_fading:
		scene_fade_t += dt
		var t := clampf(scene_fade_t / SCENE_FADE_SEC, 0.0, 1.0)
		bg_art_b.modulate.a = t
		if t >= 1.0:
			scene_fading = false
			bg_art_a.texture = bg_art_b.texture
			bg_art_a.modulate.a = 1.0
			bg_art_b.visible = false
			_update_scene_label()
	else:
		scene_timer += dt
		if bg_textures.size() > 1 and scene_timer >= SCENE_HOLD_SEC:
			_cycle_lobby_scene()
	# Keep both layers on the exact same rock-steady GPU scale transform (zero layout snapping/jitter)
	var zoom := 1.02 + sin(kb_time * 0.16) * 0.015
	bg_art_a.scale = Vector2(zoom, zoom)
	if scene_fading:
		bg_art_b.scale = Vector2(zoom, zoom)

func _cycle_lobby_scene() -> void:
	if bg_textures.size() <= 1:
		return
	scene_timer = 0.0
	scene_idx = (scene_idx + 1) % bg_textures.size()
	bg_art_b.texture = bg_textures[scene_idx]
	bg_art_b.modulate.a = 0.0
	bg_art_b.visible = true
	scene_fading = true
	scene_fade_t = 0.0

func set_lobby_scene_immediate(idx: int) -> void:
	if bg_textures.is_empty():
		return
	scene_idx = clampi(idx, 0, bg_textures.size() - 1)
	scene_fading = false
	scene_timer = 0.0
	kb_time = 0.0
	bg_art_a.texture = bg_textures[scene_idx]
	bg_art_a.modulate.a = 1.0
	bg_art_b.visible = false
	_apply_ken_burns(bg_art_a, 0.0)
	_update_scene_label()

func _update_scene_label() -> void:
	if scene_lbl and scene_idx >= 0 and scene_idx < LOBBY_SCENES.size():
		scene_lbl.text = LOBBY_SCENES[scene_idx]["label"]

func _apply_ken_burns(tr: TextureRect, _t: float) -> void:
	if tr == null:
		return
	var vp := get_viewport_rect().size
	tr.position = Vector2.ZERO
	tr.size = vp
	tr.pivot_offset = vp * 0.5
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var zoom := 1.02 + sin(kb_time * 0.16) * 0.015
	tr.scale = Vector2(zoom, zoom)

func _sync_layout() -> void:
	var vp := get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	if menu_layer:
		menu_layer.position = Vector2.ZERO
		menu_layer.size = vp
	if bg_art_a:
		_apply_ken_burns(bg_art_a, kb_time)
	if bg_art_b:
		_apply_ken_burns(bg_art_b, scene_fade_t)
	if bg_rect:
		bg_rect.position = Vector2.ZERO
		bg_rect.size = vp
	if top_line_rect:
		top_line_rect.position = Vector2.ZERO
		top_line_rect.size = Vector2(vp.x, 1.0)
	if foot_left_box:
		foot_left_box.position = Vector2(64.0, vp.y - 42.0)
	if foot_right_lbl:
		foot_right_lbl.position = Vector2(vp.x - 310.0, vp.y - 34.0)
	if scene_lbl:
		scene_lbl.position = Vector2(vp.x - 332.0, vp.y - 56.0)
	if scene_next_btn:
		scene_next_btn.position = Vector2(vp.x - 116.0, 26.0)
	if right_panel_host:
		var pw := minf(560.0, vp.x * 0.48)
		var ph := clampf(vp.y - 160.0, 400.0, 560.0)
		right_panel_host.position = Vector2(vp.x - pw - 52.0, (vp.y - ph) * 0.5)
		right_panel_host.size = Vector2(pw, ph)
		for child in [new_session_panel, sessions_panel, settings_panel]:
			if child:
				child.position = Vector2.ZERO
				child.custom_minimum_size = Vector2(pw, ph)
				child.size = Vector2(pw, ph)
	if pause_overlay:
		pause_overlay.position = Vector2.ZERO
		pause_overlay.size = vp
	if pause_card:
		var cw := 380.0
		var ch := 390.0
		pause_card.position = Vector2(72.0, (vp.y - ch) * 0.5) if (right_panel_host and right_panel_host.visible) else Vector2((vp.x - cw) * 0.5, (vp.y - ch) * 0.5)
		pause_card.size = Vector2(cw, ch)

func show_main_menu(sessions: Array, settings: Dictionary) -> void:
	cached_sessions = sessions
	current_settings = settings.duplicate()
	_sync_settings_ui()
	_refresh_continue_state()
	_refresh_sessions_list()
	_close_subpanels()
	menu_layer.visible = true
	pause_overlay.visible = false
	right_panel_host.visible = false

func hide_all() -> void:
	menu_layer.visible = false
	pause_overlay.visible = false
	_close_subpanels()

func show_pause(session_name: String, settings: Dictionary) -> void:
	current_settings = settings.duplicate()
	_sync_settings_ui()
	pause_session_lbl.text = "SESION: %s" % session_name.to_upper()
	pause_saved_lbl.text = ""
	pause_overlay.visible = true
	menu_layer.visible = false

func notify_session_saved(msg: String) -> void:
	if pause_saved_lbl:
		pause_saved_lbl.text = msg

func is_pause_open() -> bool:
	return pause_overlay != null and pause_overlay.visible

func is_settings_open() -> bool:
	return settings_panel != null and settings_panel.visible

func _build_main_menu() -> void:
	menu_layer = Control.new()
	menu_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(menu_layer)

	# Solid obsidian base + rotating cinematic key art scenes (crossfade + slow Ken Burns)
	var base_dark := ColorRect.new()
	base_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_dark.color = Color(0.03, 0.038, 0.05, 1.0)
	base_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(base_dark)

	for sc in LOBBY_SCENES:
		var tex := load(sc["path"]) as Texture2D
		if tex:
			bg_textures.append(tex)

	bg_art_a = TextureRect.new()
	bg_art_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_art_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_art_a.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg_art_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(bg_art_a)

	bg_art_b = TextureRect.new()
	bg_art_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_art_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_art_b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg_art_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_art_b.visible = false
	menu_layer.add_child(bg_art_b)

	if not bg_textures.is_empty():
		scene_idx = randi() % bg_textures.size()
		bg_art_a.texture = bg_textures[scene_idx]

	# Sleek atmospheric horizontal gradient vignette (left dark editorial rail, right vivid key art)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.34, 0.65, 1.0])
	grad.colors = PackedColorArray([
		Color(0.025, 0.032, 0.044, 0.94),
		Color(0.030, 0.038, 0.052, 0.72),
		Color(0.030, 0.038, 0.052, 0.16),
		Color(0.020, 0.025, 0.035, 0.12)
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 512
	gtex.height = 16
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	var bg := TextureRect.new()
	bg.texture = gtex
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect = bg
	menu_layer.add_child(bg)

	# Subtle top cinematic accent rule
	var top_line := ColorRect.new()
	top_line.custom_minimum_size = Vector2(0, 1)
	top_line.color = Color(0.84, 0.66, 0.32, 0.25)
	top_line_rect = top_line
	menu_layer.add_child(top_line)

	# Left editorial rail: Emblem header + Navigation + Subtle footer
	var rail := VBoxContainer.new()
	rail.position = Vector2(64, 72)
	rail.custom_minimum_size = Vector2(400, 560)
	rail.add_theme_constant_override("separation", 18)

	# Integrated brand lockup (emblem + vertical amber rule + editorial typography)
	var lockup := HBoxContainer.new()
	lockup.add_theme_constant_override("separation", 16)
	var logo_tex := load("res://assets/branding/sector_ng_logo.png") as Texture2D
	if logo_tex:
		var logo_frame := PanelContainer.new()
		var lfs := StyleBoxFlat.new()
		lfs.bg_color = Color(0.04, 0.05, 0.065, 0.72)
		lfs.border_color = Color(0.84, 0.66, 0.32, 0.38)
		lfs.set_border_width_all(1)
		lfs.set_corner_radius_all(4)
		lfs.set_content_margin_all(6)
		logo_frame.add_theme_stylebox_override("panel", lfs)
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.custom_minimum_size = Vector2(88, 88)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_frame.add_child(logo)
		lockup.add_child(logo_frame)

	var vbar := ColorRect.new()
	vbar.custom_minimum_size = Vector2(2, 84)
	vbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vbar.color = Color(0.84, 0.66, 0.32, 0.85)
	lockup.add_child(vbar)

	var title_v := VBoxContainer.new()
	title_v.alignment = BoxContainer.ALIGNMENT_CENTER
	title_v.add_theme_constant_override("separation", 2)
	title_v.add_child(_lbl("DISTRITO 04  ·  PROTOCOLO NOCTURNO", 9, Color(0.84, 0.66, 0.32)))
	title_v.add_child(_lbl("SECTOR NG", 48, Color(0.95, 0.96, 0.97)))
	title_v.add_child(_lbl("Supervivencia tactica, base y crafting", 11, Color(0.62, 0.67, 0.72)))
	lockup.add_child(title_v)
	rail.add_child(lockup)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(360, 1)
	div.color = Color(0.75, 0.80, 0.84, 0.16)
	rail.add_child(div)

	# Primary vertical menu navigation
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)

	var cont_wrap := VBoxContainer.new()
	cont_wrap.add_theme_constant_override("separation", 2)
	continue_btn = _nav_btn("CONTINUAR", true, func(): continue_requested.emit())
	cont_wrap.add_child(continue_btn)
	continue_meta = _lbl("Sin sesiones guardadas", 10, Color(0.56, 0.61, 0.66))
	continue_meta.offset_left = 18
	var meta_pad := MarginContainer.new()
	meta_pad.add_theme_constant_override("margin_left", 18)
	meta_pad.add_child(continue_meta)
	cont_wrap.add_child(meta_pad)
	nav.add_child(cont_wrap)

	nav.add_child(_nav_btn("NUEVA SESION", false, func(): _toggle_subpanel("new")))
	nav.add_child(_nav_btn("SESIONES GUARDADAS", false, func(): _toggle_subpanel("sessions")))
	nav.add_child(_nav_btn("CONFIGURACION", false, func(): _toggle_subpanel("settings")))

	var nav_spacer := Control.new()
	nav_spacer.custom_minimum_size = Vector2(0, 10)
	nav.add_child(nav_spacer)
	nav.add_child(_nav_btn("SALIR AL ESCRITORIO", false, func(): quit_requested.emit()))
	rail.add_child(nav)
	menu_layer.add_child(rail)

	# Bottom status bar: Golden Ghost studio mark + future network readiness + Godot engine credit
	var foot_left := HBoxContainer.new()
	foot_left.add_theme_constant_override("separation", 8)
	var gg_tex := load("res://assets/branding/golden_ghost_logo.png") as Texture2D
	if gg_tex:
		var gg := TextureRect.new()
		gg.texture = gg_tex
		gg.custom_minimum_size = Vector2(22, 22)
		gg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot_left.add_child(gg)
	var gg_lbl := _lbl("GOLDEN GHOST", 10, Color(0.84, 0.70, 0.41, 0.90))
	gg_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot_left.add_child(gg_lbl)
	var sep_lbl := _lbl("  |  ONLINE / LAN EN ARQUITECTURA", 9, Color(0.62, 0.67, 0.72, 0.85))
	sep_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot_left.add_child(sep_lbl)
	foot_left_box = foot_left
	menu_layer.add_child(foot_left)

	var foot_right := _lbl("BUILD 0.4  ·  MOTOR: GODOT ENGINE 4.8", 10, Color(0.72, 0.76, 0.82, 0.85))
	foot_right_lbl = foot_right
	menu_layer.add_child(foot_right)

	scene_lbl = _lbl("", 9, Color(0.84, 0.66, 0.32, 0.86))
	scene_lbl.custom_minimum_size = Vector2(280, 18)
	scene_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_update_scene_label()
	menu_layer.add_child(scene_lbl)

	scene_next_btn = Button.new()
	scene_next_btn.text = "CAMBIAR ZONA"
	scene_next_btn.focus_mode = Control.FOCUS_NONE
	scene_next_btn.custom_minimum_size = Vector2(96, 24)
	scene_next_btn.add_theme_font_size_override("font_size", 9)
	var sn_sb := StyleBoxFlat.new()
	sn_sb.bg_color = Color(0.04, 0.05, 0.068, 0.66)
	sn_sb.border_color = Color(0.84, 0.66, 0.32, 0.38)
	sn_sb.set_border_width_all(1)
	sn_sb.set_corner_radius_all(3)
	scene_next_btn.add_theme_stylebox_override("normal", sn_sb)
	scene_next_btn.add_theme_color_override("font_color", Color(0.88, 0.84, 0.74))
	scene_next_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	scene_next_btn.pressed.connect(func(): _cycle_lobby_scene())
	menu_layer.add_child(scene_next_btn)

	# Contextual right-side workspace for New Session / Sessions / Settings
	right_panel_host = Control.new()
	right_panel_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel_host.visible = false
	add_child(right_panel_host)

	_build_new_session_panel()
	_build_sessions_panel()
	_build_settings_panel()

func _build_new_session_panel() -> void:
	new_session_panel = _card_panel()
	new_session_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 11)

	v.add_child(_panel_header("NUEVA SESION", func(): _close_subpanels()))
	v.add_child(_lbl("Nombre de la sesion", 11, Color(0.72, 0.76, 0.80)))
	session_name_input = LineEdit.new()
	session_name_input.text = "Sector Alpha"
	session_name_input.placeholder_text = "Ej: Refugio Norte"
	session_name_input.max_length = 28
	session_name_input.custom_minimum_size = Vector2(0, 36)
	v.add_child(session_name_input)

	v.add_child(_lbl("Atmosfera / Estilo visual inicial", 11, Color(0.72, 0.76, 0.80)))
	new_style_opt = OptionButton.new()
	new_style_opt.custom_minimum_size = Vector2(0, 34)
	for st in ProceduralMaterials.VISUAL_STYLES:
		new_style_opt.add_item(st["name"])
	v.add_child(new_style_opt)

	v.add_child(_lbl("Modo de red", 11, Color(0.72, 0.76, 0.80)))
	new_mode_opt = OptionButton.new()
	new_mode_opt.custom_minimum_size = Vector2(0, 34)
	new_mode_opt.add_item("Un jugador (Local)")
	new_mode_opt.add_item("Cooperativo LAN (Proximamente)")
	new_mode_opt.add_item("Multijugador Online (Proximamente)")
	new_mode_opt.set_item_disabled(1, true)
	new_mode_opt.set_item_disabled(2, true)
	v.add_child(new_mode_opt)

	var note_lbl := _lbl("La partida se guarda con ID unico, inventario, base, ventanas y mapa serializados en JSON para facilitar la sincronizacion futura en red.", 10, Color(0.58, 0.63, 0.68))
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	note_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_lbl.custom_minimum_size = Vector2(360, 0)
	v.add_child(note_lbl)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var start_btn := _accent_btn("CREAR E INICIAR SESION", func():
		var nm := session_name_input.text.strip_edges()
		if nm == "":
			nm = "Sector Alpha"
		new_session_requested.emit(nm, new_style_opt.selected, "solo")
	)
	v.add_child(start_btn)
	new_session_panel.add_child(v)
	right_panel_host.add_child(new_session_panel)

func _build_sessions_panel() -> void:
	sessions_panel = _card_panel()
	sessions_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(_panel_header("SESIONES GUARDADAS", func(): _close_subpanels()))

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sessions_list_box = VBoxContainer.new()
	sessions_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sessions_list_box.add_theme_constant_override("separation", 8)
	sc.add_child(sessions_list_box)
	v.add_child(sc)

	sessions_panel.add_child(v)
	right_panel_host.add_child(sessions_panel)

func _build_settings_panel() -> void:
	settings_panel = _card_panel()
	settings_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(_panel_header("CONFIGURACION", func(): _close_subpanels()))

	# Tab strip
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	tab_gfx_btn = _tab_btn("GRAFICOS", func(): _select_settings_tab("gfx"))
	tab_audio_btn = _tab_btn("AUDIO", func(): _select_settings_tab("audio"))
	tab_ctrl_btn = _tab_btn("CONTROLES", func(): _select_settings_tab("ctrl"))
	tabs.add_child(tab_gfx_btn)
	tabs.add_child(tab_audio_btn)
	tabs.add_child(tab_ctrl_btn)
	v.add_child(tabs)

	# --- GRAFICOS TAB ---
	tab_gfx_box = VBoxContainer.new()
	tab_gfx_box.add_theme_constant_override("separation", 12)
	tab_gfx_box.size_flags_vertical = Control.SIZE_EXPAND_FILL

	qual_opt = OptionButton.new()
	qual_opt.add_item("BAJO (Laptop / Integrada)")
	qual_opt.add_item("MEDIO (Equilibrado)")
	qual_opt.add_item("ALTO (PC Gaming)")
	qual_opt.item_selected.connect(func(_i): _emit_settings())
	tab_gfx_box.add_child(_setting_row("Calidad grafica", qual_opt))

	style_opt = OptionButton.new()
	for st in ProceduralMaterials.VISUAL_STYLES:
		style_opt.add_item(st["name"])
	style_opt.item_selected.connect(func(_i): _emit_settings())
	tab_gfx_box.add_child(_setting_row("Estilo visual", style_opt))

	screen_opt = OptionButton.new()
	screen_opt.add_item("Ventana (1280x720)")
	screen_opt.add_item("Pantalla completa")
	screen_opt.item_selected.connect(func(_i): _emit_settings())
	tab_gfx_box.add_child(_setting_row("Modo pantalla", screen_opt))

	fps_opt = OptionButton.new()
	fps_opt.add_item("30 FPS")
	fps_opt.add_item("45 FPS")
	fps_opt.add_item("60 FPS")
	fps_opt.add_item("Sin limite")
	fps_opt.item_selected.connect(func(_i): _emit_settings())
	tab_gfx_box.add_child(_setting_row("Limite de FPS", fps_opt))
	v.add_child(tab_gfx_box)

	# --- AUDIO TAB ---
	tab_audio_box = VBoxContainer.new()
	tab_audio_box.add_theme_constant_override("separation", 14)
	tab_audio_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_audio_box.visible = false

	var ms := _slider_row("Volumen general", 0.0, 100.0, 1.0, func(_val): _emit_settings())
	master_slider = ms["slider"]; master_val_lbl = ms["val"]
	tab_audio_box.add_child(ms["row"])

	var ss := _slider_row("Efectos y disparos", 0.0, 100.0, 1.0, func(_val): _emit_settings())
	sfx_slider = ss["slider"]; sfx_val_lbl = ss["val"]
	tab_audio_box.add_child(ss["row"])

	var rs := _slider_row("Lluvia y ambiente", 0.0, 100.0, 1.0, func(_val): _emit_settings())
	rain_slider = rs["slider"]; rain_val_lbl = rs["val"]
	tab_audio_box.add_child(rs["row"])

	mute_check = CheckButton.new()
	mute_check.text = "Silenciar todo el audio"
	mute_check.toggled.connect(func(_on): _emit_settings())
	tab_audio_box.add_child(mute_check)
	v.add_child(tab_audio_box)

	# --- CONTROLES TAB ---
	tab_ctrl_box = VBoxContainer.new()
	tab_ctrl_box.add_theme_constant_override("separation", 10)
	tab_ctrl_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_ctrl_box.visible = false

	var cs := _slider_row("Sensibilidad camara 360°", 15.0, 100.0, 1.0, func(_val): _emit_settings())
	sens_slider = cs["slider"]; sens_val_lbl = cs["val"]
	tab_ctrl_box.add_child(cs["row"])

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	var c1 := VBoxContainer.new(); c1.add_theme_constant_override("separation", 5); c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c2 := VBoxContainer.new(); c2.add_theme_constant_override("separation", 5); c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [
		["WASD", "Moverse"], ["SHIFT", "Correr"], ["C", "Sigilo"],
		["LMB", "Disparar"], ["R", "Recargar / Desatascar"],
		["1 / 2", "Pistola / Escopeta"], ["F", "Patear / Romper vidrio"]
	]:
		c1.add_child(_key_bind_row(pair[0], pair[1]))
	for pair in [
		["E", "Usar / Talar / Picar"], ["TAB", "Mochila y Crafteo"],
		["H", "Usar venda"], ["G", "Lanzar senuelo"],
		["B / V", "Barricada / Muro"], ["P", "Colocar bandera base"],
		["RMB / Q", "Rotar / Voltear 180°"], ["F3 / ESC", "HUD / Pausa"]
	]:
		c2.add_child(_key_bind_row(pair[0], pair[1]))
	cols.add_child(c1)
	cols.add_child(c2)
	tab_ctrl_box.add_child(cols)
	v.add_child(tab_ctrl_box)

	_select_settings_tab("gfx")
	settings_panel.add_child(v)
	right_panel_host.add_child(settings_panel)

func _build_pause_menu() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0.025, 0.032, 0.044, 0.74)
	pause_overlay.visible = false
	add_child(pause_overlay)

	pause_card = _card_panel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER

	v.add_child(_lbl("SECTOR NG", 10, Color(0.84, 0.66, 0.32)))
	v.add_child(_lbl("PAUSA", 34, Color(0.95, 0.96, 0.97)))
	pause_session_lbl = _lbl("SESION: ACTUAL", 10, Color(0.62, 0.67, 0.72))
	v.add_child(pause_session_lbl)

	var sp := Control.new(); sp.custom_minimum_size = Vector2(0, 8); v.add_child(sp)
	v.add_child(_accent_btn("REANUDAR", func(): resume_requested.emit()))
	v.add_child(_pause_btn("GUARDAR SESION", func(): save_requested.emit()))
	v.add_child(_pause_btn("CONFIGURACION", func(): _toggle_subpanel("settings")))
	v.add_child(_pause_btn("MENU PRINCIPAL", func(): return_menu_requested.emit()))
	pause_saved_lbl = _lbl("", 10, Color(0.55, 0.86, 0.58))
	pause_saved_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pause_saved_lbl)

	pause_card.add_child(v)
	pause_overlay.add_child(pause_card)

func _toggle_subpanel(which: String) -> void:
	if active_subpanel == which and right_panel_host.visible:
		_close_subpanels()
		return
	active_subpanel = which
	new_session_panel.visible = (which == "new")
	sessions_panel.visible = (which == "sessions")
	settings_panel.visible = (which == "settings")
	right_panel_host.visible = true
	move_child(right_panel_host, -1)
	_sync_layout()
	if which == "sessions":
		_refresh_sessions_list()

func _close_subpanels() -> void:
	active_subpanel = ""
	if right_panel_host:
		right_panel_host.visible = false
	if new_session_panel: new_session_panel.visible = false
	if sessions_panel: sessions_panel.visible = false
	if settings_panel: settings_panel.visible = false
	_sync_layout()

func _select_settings_tab(tab: String) -> void:
	tab_gfx_box.visible = (tab == "gfx")
	tab_audio_box.visible = (tab == "audio")
	tab_ctrl_box.visible = (tab == "ctrl")
	_style_tab_btn(tab_gfx_btn, tab == "gfx")
	_style_tab_btn(tab_audio_btn, tab == "audio")
	_style_tab_btn(tab_ctrl_btn, tab == "ctrl")

func _refresh_continue_state() -> void:
	if cached_sessions.is_empty():
		continue_btn.disabled = true
		continue_meta.text = "Sin sesiones guardadas todavia"
	else:
		var latest: Dictionary = cached_sessions[0]
		continue_btn.disabled = false
		var mins := int(float(latest.get("run_time", 0.0)) / 60.0)
		var secs := int(fmod(float(latest.get("run_time", 0.0)), 60.0))
		continue_meta.text = "%s  ·  %02d:%02d  ·  %d bajas" % [str(latest.get("name", "Sesion")), mins, secs, int(latest.get("kills", 0))]

func _refresh_sessions_list() -> void:
	for c in sessions_list_box.get_children():
		c.queue_free()
	if cached_sessions.is_empty():
		sessions_list_box.add_child(_lbl("No hay sesiones guardadas. Crea una nueva desde 'NUEVA SESION' o guarda desde Pausa [ESC].", 11, Color(0.58, 0.63, 0.68)))
		return
	for s in cached_sessions:
		var row := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.075, 0.095, 0.95)
		sb.border_color = Color(0.75, 0.80, 0.84, 0.16)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sb.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", sb)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sname: String = str(s.get("name", "Sesion"))
		var sid: String = str(s.get("session_id", ""))
		var mins := int(float(s.get("run_time", 0.0)) / 60.0)
		var secs := int(fmod(float(s.get("run_time", 0.0)), 60.0))
		var pdata: Dictionary = s.get("player", {})
		var base_txt := "Base SI" if bool(s.get("base", {}).get("placed", false)) else "Sin base"
		info.add_child(_lbl(sname, 13, Color(0.95, 0.96, 0.97)))
		info.add_child(_lbl("%02d:%02d  ·  Salud %d%%  ·  %d bajas  ·  %s" % [mins, secs, int(ceil(float(pdata.get("hp", 100.0)))), int(s.get("kills", 0)), base_txt], 10, Color(0.62, 0.67, 0.72)))
		info.add_child(_lbl(str(s.get("updated_at", "")), 9, Color(0.46, 0.51, 0.56)))
		hb.add_child(info)

		var load_b := Button.new()
		load_b.text = "CARGAR"
		load_b.custom_minimum_size = Vector2(76, 30)
		load_b.focus_mode = Control.FOCUS_NONE
		load_b.pressed.connect(func(): load_session_requested.emit(sid))
		hb.add_child(load_b)

		var del_b := Button.new()
		del_b.text = "BORRAR"
		del_b.custom_minimum_size = Vector2(68, 30)
		del_b.focus_mode = Control.FOCUS_NONE
		del_b.pressed.connect(func(): delete_session_requested.emit(sid))
		hb.add_child(del_b)

		row.add_child(hb)
		sessions_list_box.add_child(row)

func _sync_settings_ui() -> void:
	_syncing_ui = true
	qual_opt.selected = clampi(int(current_settings["quality_idx"]), 0, 2)
	style_opt.selected = clampi(int(current_settings["style_idx"]), 0, ProceduralMaterials.VISUAL_STYLES.size() - 1)
	new_style_opt.selected = style_opt.selected
	screen_opt.selected = 1 if bool(current_settings["fullscreen"]) else 0
	var fps_val := int(current_settings["fps_limit"])
	fps_opt.selected = 0 if fps_val == 30 else (1 if fps_val == 45 else (2 if fps_val == 60 else 3))

	master_slider.value = float(current_settings["master_vol"]) * 100.0
	sfx_slider.value = float(current_settings["sfx_vol"]) * 100.0
	rain_slider.value = float(current_settings["rain_vol"]) * 100.0
	mute_check.button_pressed = bool(current_settings["muted"])
	sens_slider.value = float(current_settings["cam_sens"]) * 100.0
	_update_slider_labels()
	_syncing_ui = false

func _update_slider_labels() -> void:
	master_val_lbl.text = "%d%%" % int(round(master_slider.value))
	sfx_val_lbl.text = "%d%%" % int(round(sfx_slider.value))
	rain_val_lbl.text = "%d%%" % int(round(rain_slider.value))
	sens_val_lbl.text = "%d%%" % int(round(sens_slider.value))

func _emit_settings() -> void:
	if _syncing_ui:
		return
	_update_slider_labels()
	var fps_choices := [30, 45, 60, 0]
	current_settings["quality_idx"] = qual_opt.selected
	current_settings["style_idx"] = style_opt.selected
	current_settings["fullscreen"] = (screen_opt.selected == 1)
	current_settings["fps_limit"] = fps_choices[clampi(fps_opt.selected, 0, 3)]
	current_settings["master_vol"] = master_slider.value / 100.0
	current_settings["sfx_vol"] = sfx_slider.value / 100.0
	current_settings["rain_vol"] = rain_slider.value / 100.0
	current_settings["muted"] = mute_check.button_pressed
	current_settings["cam_sens"] = sens_slider.value / 100.0
	settings_changed.emit(current_settings.duplicate())

func _panel_header(title: String, on_close: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	var l := _lbl(title, 15, Color(0.84, 0.68, 0.34))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	var x := Button.new()
	x.text = "  ×  "
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(on_close)
	hb.add_child(x)
	return hb

func _card_panel() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.036, 0.046, 0.062, 0.95)
	sb.border_color = Color(0.84, 0.66, 0.32, 0.32)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(22)
	pc.add_theme_stylebox_override("panel", sb)
	return pc

func _nav_btn(txt: String, accent: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = "   " + txt
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(310, 42)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 15 if accent else 13)
	b.add_theme_color_override("font_color", Color(0.96, 0.86, 0.60) if accent else Color(0.88, 0.91, 0.94))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.68))

	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.84, 0.66, 0.32, 0.16) if accent else Color(0.03, 0.04, 0.055, 0.64)
	n.border_color = Color(0.84, 0.66, 0.32, 0.95) if accent else Color(0.75, 0.80, 0.84, 0.28)
	n.border_width_left = 3
	n.set_corner_radius_all(2)

	var h := StyleBoxFlat.new()
	h.bg_color = Color(0.84, 0.66, 0.32, 0.24)
	h.border_color = Color(0.96, 0.76, 0.38, 1.0)
	h.border_width_left = 4
	h.set_corner_radius_all(2)

	var d := StyleBoxFlat.new()
	d.bg_color = Color(1, 1, 1, 0.01)
	d.border_color = Color(0.45, 0.48, 0.52, 0.20)
	d.border_width_left = 2

	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("disabled", d)
	b.pressed.connect(cb)
	return b

func _accent_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 42)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.84, 0.66, 0.32)
	s.set_corner_radius_all(3)
	b.add_theme_stylebox_override("normal", s)
	var h := StyleBoxFlat.new()
	h.bg_color = Color(0.92, 0.74, 0.38)
	h.set_corner_radius_all(3)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_color_override("font_color", Color(0.05, 0.06, 0.08))
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(cb)
	return b

func _pause_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 38)
	b.pressed.connect(cb)
	return b

func _tab_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 32)
	b.pressed.connect(cb)
	return b

func _style_tab_btn(b: Button, active: bool) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.84, 0.66, 0.32, 0.20) if active else Color(0.07, 0.085, 0.11, 0.85)
	s.border_color = Color(0.84, 0.66, 0.32, 0.90) if active else Color(0.60, 0.65, 0.70, 0.18)
	s.border_width_bottom = 2 if active else 1
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_color_override("font_color", Color(0.96, 0.84, 0.56) if active else Color(0.72, 0.76, 0.80))

func _setting_row(label_txt: String, ctrl: Control) -> HBoxContainer:
	var hb := HBoxContainer.new()
	var l := _lbl(label_txt, 12, Color(0.84, 0.88, 0.90))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	ctrl.custom_minimum_size = Vector2(230, 32)
	hb.add_child(ctrl)
	return hb

func _slider_row(label_txt: String, mn: float, mx: float, step: float, cb: Callable) -> Dictionary:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	var l := _lbl(label_txt, 12, Color(0.84, 0.88, 0.90))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	var v_lbl := _lbl("0%", 11, Color(0.84, 0.66, 0.32))
	top.add_child(v_lbl)
	vb.add_child(top)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step
	sl.value_changed.connect(cb)
	vb.add_child(sl)
	return {"row": vb, "slider": sl, "val": v_lbl}

func _key_bind_row(k_txt: String, desc: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var kc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.21, 0.24)
	sb.border_color = Color(0.45, 0.50, 0.56)
	sb.border_width_left = 1; sb.border_width_top = 1; sb.border_width_right = 1; sb.border_width_bottom = 3
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5; sb.content_margin_right = 5; sb.content_margin_top = 1; sb.content_margin_bottom = 1
	kc.add_theme_stylebox_override("panel", sb)
	kc.add_child(_lbl(k_txt, 9, Color(0.95, 0.97, 0.98)))
	hb.add_child(kc)
	hb.add_child(_lbl(desc, 10, Color(0.76, 0.80, 0.82)))
	return hb

func _lbl(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l
