class_name SaveManager
extends RefCounted

const SAVES_DIR := "user://saves"
const SETTINGS_PATH := "user://settings.cfg"
const SCHEMA_VERSION := 1

static func ensure_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(SAVES_DIR)

static func default_settings() -> Dictionary:
	return {
		"quality_idx": 1,
		"style_idx": 0,
		"fullscreen": false,
		"fps_limit": 45,
		"master_vol": 0.85,
		"sfx_vol": 0.90,
		"rain_vol": 0.65,
		"muted": false,
		"cam_sens": 0.42
	}

static func load_settings() -> Dictionary:
	var s := default_settings()
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return s
	for k in s.keys():
		s[k] = cfg.get_value("general", k, s[k])
	return s

static func save_settings(s: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for k in s.keys():
		cfg.set_value("general", k, s[k])
	cfg.save(SETTINGS_PATH)

static func sanitize_id(raw_name: String) -> String:
	var cleaned := raw_name.strip_edges().to_lower()
	var out := ""
	for i in cleaned.length():
		var c := cleaned.unicode_at(i)
		if (c >= 97 and c <= 122) or (c >= 48 and c <= 57):
			out += cleaned[i]
		elif cleaned[i] == " " or cleaned[i] == "-" or cleaned[i] == "_":
			if out.length() > 0 and out[out.length() - 1] != "_":
				out += "_"
	if out == "":
		out = "sesion"
	return out.substr(0, 28)

static func make_session_id(session_name: String) -> String:
	return "%s_%d" % [sanitize_id(session_name), int(Time.get_unix_time_from_system())]

static func save_session(data: Dictionary) -> bool:
	ensure_dirs()
	var sid: String = str(data.get("session_id", ""))
	if sid == "":
		return false
	data["schema_version"] = SCHEMA_VERSION
	data["updated_at"] = Time.get_datetime_string_from_system(false, true)
	var path := "%s/%s.json" % [SAVES_DIR, sid]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true

static func load_session(session_id: String) -> Dictionary:
	var path := "%s/%s.json" % [SAVES_DIR, session_id]
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}

static func delete_session(session_id: String) -> bool:
	var path := "%s/%s.json" % [SAVES_DIR, session_id]
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK

static func list_sessions() -> Array:
	ensure_dirs()
	var items: Array = []
	var dir := DirAccess.open(SAVES_DIR)
	if dir == null:
		return items
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".json"):
			var sid := fname.trim_suffix(".json")
			var data := load_session(sid)
			if not data.is_empty():
				items.append(data)
		fname = dir.get_next()
	dir.list_dir_end()
	items.sort_custom(func(a, b): return str(a.get("updated_at", "")) > str(b.get("updated_at", "")))
	return items
