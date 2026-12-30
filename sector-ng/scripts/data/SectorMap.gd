class_name SectorMap
extends RefCounted

# Player starts right outside the Safehouse / main street intersection
const PLAYER_SPAWN := Vector2(-4.0, 14.5)
const SAFEHOUSE_CENTER := Vector2(-21.0, 20.0)
const VAN_TRANSFORM := {"x": 2.6, "z": 12.85, "rot_y": -0.14}

# 5 distinct explorable buildings across an open dark town district
const ROOMS := [
	# --- DEPÓSITO INDUSTRIAL (Center) ---
	{
		"id": "lobby", "label": "Deposito · Recepcion",
		"min_x": -4.0, "max_x": 4.0, "min_z": -2.0, "max_z": 4.0,
		"floor": "tile", "light_color": Color(1.0, 0.65, 0.34),
		"light_energy": 3.8, "light_pos": Vector3(0.0, 2.75, 0.8)
	},
	{
		"id": "storage", "label": "Deposito · Almacen",
		"min_x": -12.0, "max_x": -4.0, "min_z": -10.0, "max_z": 4.0,
		"floor": "concrete", "light_color": Color(0.58, 0.72, 0.84),
		"light_energy": 2.8, "light_pos": Vector3(-8.0, 2.78, -3.5)
	},
	{
		"id": "office", "label": "Deposito · Control",
		"min_x": -4.0, "max_x": 10.0, "min_z": -10.0, "max_z": -2.0,
		"floor": "wood", "light_color": Color(0.95, 0.54, 0.33),
		"light_energy": 3.4, "light_pos": Vector3(3.2, 2.72, -6.2)
	},
	{
		"id": "garage", "label": "Deposito · Taller",
		"min_x": 4.0, "max_x": 10.0, "min_z": -2.0, "max_z": 4.0,
		"floor": "concrete", "light_color": Color(0.75, 0.82, 0.88),
		"light_energy": 2.9, "light_pos": Vector3(7.0, 2.75, 1.0)
	},

	# --- REFUGIO / BASE (South-West) ---
	{
		"id": "safehouse", "label": "Refugio (Tu Base)",
		"min_x": -27.0, "max_x": -15.0, "min_z": 16.0, "max_z": 25.0,
		"floor": "wood", "light_color": Color(1.0, 0.76, 0.44),
		"light_energy": 4.2, "light_pos": Vector3(-21.0, 2.75, 20.5)
	},

	# --- FARMACIA / CLINICA (East) ---
	{
		"id": "pharmacy", "label": "Farmacia Abandonada",
		"min_x": 20.0, "max_x": 32.0, "min_z": -6.0, "max_z": 5.0,
		"floor": "tile", "light_color": Color(0.45, 0.92, 0.68),
		"light_energy": 3.4, "light_pos": Vector3(26.0, 2.75, -0.5)
	},

	# --- MINIMARKET (North-East) ---
	{
		"id": "market", "label": "Minimarket Esquina",
		"min_x": 20.0, "max_x": 32.0, "min_z": -26.0, "max_z": -15.0,
		"floor": "tile", "light_color": Color(0.78, 0.88, 1.0),
		"light_energy": 3.2, "light_pos": Vector3(26.0, 2.75, -20.5)
	},

	# --- GARAJE NORTE (North-West) ---
	{
		"id": "north_garage", "label": "Garaje Norte",
		"min_x": -28.0, "max_x": -16.0, "min_z": -24.0, "max_z": -13.0,
		"floor": "concrete", "light_color": Color(1.0, 0.60, 0.32),
		"light_energy": 3.0, "light_pos": Vector3(-22.0, 2.75, -18.5)
	}
]

const DOORS := [
	# Depósito Industrial
	{"id": "d_front", "x": 0.0, "z": 4.0, "width": 1.48, "ori": "h", "hinge": -1.0, "open_angle": -1.78, "room_a": "exterior", "room_b": "lobby", "mat": "metal"},
	{"id": "d_lobby_west", "x": -4.0, "z": 1.0, "width": 1.38, "ori": "v", "hinge": -1.0, "open_angle": 1.72, "room_a": "storage", "room_b": "lobby", "mat": "wood"},
	{"id": "d_lobby_east", "x": 4.0, "z": 1.0, "width": 1.38, "ori": "v", "hinge": -1.0, "open_angle": -1.72, "room_a": "lobby", "room_b": "garage", "mat": "metal"},
	{"id": "d_lobby_north", "x": 0.0, "z": -2.0, "width": 1.38, "ori": "h", "hinge": 1.0, "open_angle": 1.72, "room_a": "office", "room_b": "lobby", "mat": "wood"},
	{"id": "d_stor_side", "x": -12.0, "z": -3.0, "width": 1.48, "ori": "v", "hinge": -1.0, "open_angle": 1.75, "room_a": "exterior", "room_b": "storage", "mat": "metal"},
	{"id": "d_stor_office", "x": -4.0, "z": -6.0, "width": 1.38, "ori": "v", "hinge": 1.0, "open_angle": -1.72, "room_a": "storage", "room_b": "office", "mat": "wood"},
	{"id": "d_off_garage", "x": 7.0, "z": -2.0, "width": 1.38, "ori": "h", "hinge": -1.0, "open_angle": -1.72, "room_a": "office", "room_b": "garage", "mat": "metal"},
	{"id": "d_garage_s", "x": 7.0, "z": 4.0, "width": 1.52, "ori": "h", "hinge": 1.0, "open_angle": 1.75, "room_a": "exterior", "room_b": "garage", "mat": "metal"},
	{"id": "d_back", "x": 3.0, "z": -10.0, "width": 1.48, "ori": "h", "hinge": -1.0, "open_angle": 1.75, "room_a": "exterior", "room_b": "office", "mat": "metal"},

	# Refugio
	{"id": "d_safe_n", "x": -19.0, "z": 16.0, "width": 1.42, "ori": "h", "hinge": -1.0, "open_angle": -1.75, "room_a": "exterior", "room_b": "safehouse", "mat": "wood"},
	{"id": "d_safe_e", "x": -15.0, "z": 20.5, "width": 1.42, "ori": "v", "hinge": -1.0, "open_angle": 1.75, "room_a": "exterior", "room_b": "safehouse", "mat": "metal"},

	# Farmacia
	{"id": "d_pharm_w", "x": 20.0, "z": 1.0, "width": 1.48, "ori": "v", "hinge": -1.0, "open_angle": 1.75, "room_a": "exterior", "room_b": "pharmacy", "mat": "metal"},
	{"id": "d_pharm_s", "x": 26.0, "z": 5.0, "width": 1.44, "ori": "h", "hinge": 1.0, "open_angle": 1.75, "room_a": "exterior", "room_b": "pharmacy", "mat": "wood"},

	# Minimarket
	{"id": "d_mkt_s", "x": 26.0, "z": -15.0, "width": 1.52, "ori": "h", "hinge": -1.0, "open_angle": -1.75, "room_a": "exterior", "room_b": "market", "mat": "metal"},
	{"id": "d_mkt_w", "x": 20.0, "z": -20.5, "width": 1.44, "ori": "v", "hinge": -1.0, "open_angle": 1.75, "room_a": "exterior", "room_b": "market", "mat": "metal"},

	# Garaje Norte
	{"id": "d_ng_s", "x": -22.0, "z": -13.0, "width": 1.65, "ori": "h", "hinge": -1.0, "open_angle": -1.75, "room_a": "exterior", "room_b": "north_garage", "mat": "metal"},
	{"id": "d_ng_e", "x": -16.0, "z": -18.5, "width": 1.45, "ori": "v", "hinge": 1.0, "open_angle": -1.75, "room_a": "exterior", "room_b": "north_garage", "mat": "metal"}
]

const WINDOWS := [
	# Depósito
	{"id": "w_front_l", "x": -2.4, "z": 4.0, "width": 1.7, "ori": "h", "room_a": "exterior", "room_b": "lobby"},
	{"id": "w_front_r", "x": 2.4, "z": 4.0, "width": 1.7, "ori": "h", "room_a": "exterior", "room_b": "lobby"},
	{"id": "w_stor_s", "x": -8.0, "z": 4.0, "width": 2.15, "ori": "h", "room_a": "exterior", "room_b": "storage"},
	{"id": "w_stor_w", "x": -12.0, "z": 1.0, "width": 1.95, "ori": "v", "room_a": "exterior", "room_b": "storage"},
	{"id": "w_off_e", "x": 10.0, "z": -6.0, "width": 2.1, "ori": "v", "room_a": "exterior", "room_b": "office"},
	{"id": "w_off_n", "x": 7.0, "z": -10.0, "width": 1.95, "ori": "h", "room_a": "exterior", "room_b": "office"},
	{"id": "w_garage_e", "x": 10.0, "z": 1.0, "width": 1.9, "ori": "v", "room_a": "exterior", "room_b": "garage"},

	# Refugio
	{"id": "w_safe_n", "x": -23.5, "z": 16.0, "width": 2.0, "ori": "h", "room_a": "exterior", "room_b": "safehouse"},
	{"id": "w_safe_e", "x": -15.0, "z": 18.0, "width": 1.6, "ori": "v", "room_a": "exterior", "room_b": "safehouse"},

	# Farmacia
	{"id": "w_pharm_w", "x": 20.0, "z": -2.8, "width": 2.1, "ori": "v", "room_a": "exterior", "room_b": "pharmacy"},
	{"id": "w_pharm_s", "x": 29.0, "z": 5.0, "width": 2.0, "ori": "h", "room_a": "exterior", "room_b": "pharmacy"},

	# Minimarket
	{"id": "w_mkt_s1", "x": 22.8, "z": -15.0, "width": 2.2, "ori": "h", "room_a": "exterior", "room_b": "market"},
	{"id": "w_mkt_s2", "x": 29.2, "z": -15.0, "width": 2.2, "ori": "h", "room_a": "exterior", "room_b": "market"},

	# Garaje Norte
	{"id": "w_ng_s", "x": -18.8, "z": -13.0, "width": 1.9, "ori": "h", "room_a": "exterior", "room_b": "north_garage"},
	{"id": "w_ng_e", "x": -16.0, "z": -15.5, "width": 1.8, "ori": "v", "room_a": "exterior", "room_b": "north_garage"}
]

const PROPS := [
	# Exterior Depósito
	{"id": "p_ext_dump", "kind": "dumpster", "x": -7.8, "z": 5.5, "w": 1.9, "h": 1.15, "d": 1.05, "mass": 42.0, "dyn": false, "room": ""},
	{"id": "p_ext_c1", "kind": "crate", "x": -3.1, "z": 7.5, "w": 0.95, "h": 0.88, "d": 0.95, "mass": 18.0, "dyn": true, "room": ""},
	{"id": "p_ext_pal", "kind": "pallet", "x": 4.9, "z": 5.5, "w": 1.2, "h": 0.2, "d": 0.95, "mass": 12.0, "dyn": true, "room": ""},
	{"id": "p_ext_b1", "kind": "barrel", "x": 5.1, "z": 6.6, "w": 0.64, "h": 0.98, "d": 0.64, "mass": 20.0, "dyn": true, "room": ""},
	{"id": "p_ext_c2", "kind": "crate", "x": 6.0, "z": 7.0, "w": 0.88, "h": 0.82, "d": 0.88, "mass": 16.0, "dyn": true, "room": ""},
	{"id": "p_ext_bar1", "kind": "jersey", "x": -8.6, "z": 9.3, "w": 2.8, "h": 1.02, "d": 0.62, "mass": 200.0, "dyn": false, "room": ""},
	{"id": "p_ext_bar2", "kind": "jersey", "x": 11.4, "z": 8.7, "w": 2.6, "h": 1.02, "d": 0.62, "mass": 200.0, "dyn": false, "room": ""},
	{"id": "p_ext_bar3", "kind": "jersey", "x": 15.8, "z": -10.5, "w": 2.8, "h": 1.02, "d": 0.62, "mass": 200.0, "dyn": false, "room": ""},
	{"id": "p_ext_b_mid", "kind": "barrel", "x": -14.2, "z": -4.3, "w": 0.64, "h": 0.98, "d": 0.64, "mass": 22.0, "dyn": true, "room": ""},

	# Depósito interiors
	{"id": "p_lob_t1", "kind": "table", "x": -1.8, "z": 1.2, "w": 1.75, "h": 0.78, "d": 0.86, "mass": 16.0, "dyn": true, "room": "lobby"},
	{"id": "p_lob_c1", "kind": "crate", "x": 2.35, "z": 2.35, "w": 0.84, "h": 0.82, "d": 0.84, "mass": 15.0, "dyn": true, "room": "lobby"},
	{"id": "p_lob_c2", "kind": "crate", "x": 2.45, "z": -0.75, "w": 0.9, "h": 0.88, "d": 0.9, "mass": 17.0, "dyn": true, "room": "lobby"},
	{"id": "p_st_s1", "kind": "shelf", "x": -10.3, "z": -8.65, "w": 2.6, "h": 2.15, "d": 0.82, "mass": 999.0, "dyn": false, "room": "storage"},
	{"id": "p_st_s2", "kind": "shelf", "x": -7.1, "z": -5.3, "w": 0.82, "h": 2.1, "d": 3.1, "mass": 999.0, "dyn": false, "room": "storage"},
	{"id": "p_st_c1", "kind": "heavy_crate", "x": -9.8, "z": -0.75, "w": 1.15, "h": 0.96, "d": 1.15, "mass": 26.0, "dyn": true, "room": "storage"},
	{"id": "p_st_b1", "kind": "barrel", "x": -10.4, "z": 2.6, "w": 0.64, "h": 0.98, "d": 0.64, "mass": 22.0, "dyn": true, "room": "storage"},
	{"id": "p_of_t1", "kind": "table", "x": -1.5, "z": -6.4, "w": 2.15, "h": 0.78, "d": 0.96, "mass": 19.0, "dyn": true, "room": "office"},
	{"id": "p_of_t2", "kind": "table", "x": 5.2, "z": -5.3, "w": 1.95, "h": 0.78, "d": 0.9, "mass": 18.0, "dyn": true, "room": "office"},
	{"id": "p_of_s1", "kind": "shelf", "x": -1.2, "z": -9.2, "w": 2.65, "h": 2.1, "d": 0.7, "mass": 999.0, "dyn": false, "room": "office"},
	{"id": "p_ga_t1", "kind": "table", "x": 8.6, "z": 1.0, "w": 0.9, "h": 0.82, "d": 2.1, "mass": 20.0, "dyn": true, "room": "garage"},
	{"id": "p_ga_b1", "kind": "barrel", "x": 5.3, "z": 2.7, "w": 0.64, "h": 0.98, "d": 0.64, "mass": 22.0, "dyn": true, "room": "garage"},

	# Refugio (Base)
	{"id": "p_sh_t1", "kind": "table", "x": -23.5, "z": 22.8, "w": 2.2, "h": 0.80, "d": 0.9, "mass": 20.0, "dyn": false, "room": "safehouse"},
	{"id": "p_sh_s1", "kind": "shelf", "x": -25.8, "z": 18.5, "w": 0.8, "h": 2.0, "d": 2.6, "mass": 999.0, "dyn": false, "room": "safehouse"},
	{"id": "p_sh_c1", "kind": "crate", "x": -17.4, "z": 23.0, "w": 0.95, "h": 0.86, "d": 0.95, "mass": 16.0, "dyn": true, "room": "safehouse"},

	# Farmacia
	{"id": "p_ph_s1", "kind": "shelf", "x": 26.0, "z": -4.6, "w": 3.4, "h": 2.05, "d": 0.75, "mass": 999.0, "dyn": false, "room": "pharmacy"},
	{"id": "p_ph_t1", "kind": "table", "x": 29.0, "z": 0.2, "w": 1.1, "h": 0.80, "d": 2.4, "mass": 18.0, "dyn": true, "room": "pharmacy"},
	{"id": "p_ph_c1", "kind": "crate", "x": 23.2, "z": 2.8, "w": 0.85, "h": 0.82, "d": 0.85, "mass": 15.0, "dyn": true, "room": "pharmacy"},

	# Minimarket
	{"id": "p_mk_s1", "kind": "shelf", "x": 23.5, "z": -21.0, "w": 0.8, "h": 2.0, "d": 3.6, "mass": 999.0, "dyn": false, "room": "market"},
	{"id": "p_mk_s2", "kind": "shelf", "x": 27.8, "z": -21.0, "w": 0.8, "h": 2.0, "d": 3.6, "mass": 999.0, "dyn": false, "room": "market"},
	{"id": "p_mk_t1", "kind": "table", "x": 29.5, "z": -16.8, "w": 1.9, "h": 0.82, "d": 0.9, "mass": 18.0, "dyn": true, "room": "market"},

	# Garaje Norte
	{"id": "p_ng_b1", "kind": "barrel", "x": -25.8, "z": -21.8, "w": 0.64, "h": 0.98, "d": 0.64, "mass": 22.0, "dyn": true, "room": "north_garage"},
	{"id": "p_ng_b2", "kind": "barrel", "x": -24.5, "z": -21.6, "w": 0.64, "h": 0.98, "d": 0.64, "mass": 22.0, "dyn": true, "room": "north_garage"},
	{"id": "p_ng_c1", "kind": "heavy_crate", "x": -18.5, "z": -21.5, "w": 1.15, "h": 0.96, "d": 1.15, "mass": 26.0, "dyn": true, "room": "north_garage"},
	{"id": "p_ng_t1", "kind": "table", "x": -26.2, "z": -16.5, "w": 0.95, "h": 0.82, "d": 2.4, "mass": 20.0, "dyn": true, "room": "north_garage"}
]

const LOOT := [
	# Depósito
	{"id": "loot_case_1", "kind": "case", "x": -10.5, "z": -7.0, "amount": 1, "room": "storage", "label": "MALETIN DE SUMINISTROS"},
	{"id": "loot_case_2", "kind": "case", "x": 7.4, "z": -8.1, "amount": 1, "room": "office", "label": "MALETIN DE SUMINISTROS"},
	{"id": "loot_ammo_p1", "kind": "ammo_pistol", "x": 2.6, "z": 0.8, "amount": 12, "room": "lobby", "label": "MUNICION 9MM (+12)"},
	{"id": "loot_ammo_s1", "kind": "ammo_shotgun", "x": 8.3, "z": -0.6, "amount": 6, "room": "garage", "label": "CARTUCHOS 12G (+6)"},
	{"id": "loot_med_1", "kind": "medkit", "x": -1.8, "z": -7.8, "amount": 1, "room": "office", "label": "VENDA TACTICA (+1)"},
	{"id": "loot_scrap_1", "kind": "scrap", "x": -6.1, "z": -8.4, "amount": 25, "room": "storage", "label": "CHATARRA (+25)"},
	{"id": "loot_scrap_2", "kind": "scrap", "x": 5.5, "z": 0.2, "amount": 20, "room": "garage", "label": "CHATARRA (+20)"},

	# Refugio (starter stash)
	{"id": "loot_sh_scrap", "kind": "scrap", "x": -20.0, "z": 22.8, "amount": 30, "room": "safehouse", "label": "CHATARRA DE BASE (+30)"},
	{"id": "loot_sh_ammo", "kind": "ammo_pistol", "x": -24.2, "z": 21.0, "amount": 12, "room": "safehouse", "label": "MUNICION 9MM (+12)"},

	# Farmacia (medical hotspot!)
	{"id": "loot_ph_m1", "kind": "medkit", "x": 25.0, "z": -2.5, "amount": 2, "room": "pharmacy", "label": "BOTIQUIN (+2 VENDAS)"},
	{"id": "loot_ph_m2", "kind": "medkit", "x": 30.2, "z": 2.4, "amount": 1, "room": "pharmacy", "label": "VENDA TACTICA (+1)"},
	{"id": "loot_ph_sc", "kind": "scrap", "x": 22.2, "z": -3.8, "amount": 20, "room": "pharmacy", "label": "CHATARRA (+20)"},

	# Minimarket (supplies & ammo!)
	{"id": "loot_mk_c1", "kind": "case", "x": 26.0, "z": -23.5, "amount": 1, "room": "market", "label": "CAJA DE SUMINISTROS"},
	{"id": "loot_mk_s1", "kind": "ammo_shotgun", "x": 29.8, "z": -22.5, "amount": 8, "room": "market", "label": "CARTUCHOS 12G (+8)"},
	{"id": "loot_mk_a1", "kind": "ammo_pistol", "x": 21.8, "z": -17.5, "amount": 15, "room": "market", "label": "MUNICION 9MM (+15)"},
	{"id": "loot_mk_sc", "kind": "scrap", "x": 25.5, "z": -18.2, "amount": 25, "room": "market", "label": "CHATARRA (+25)"},

	# Garaje Norte (scrap & shells!)
	{"id": "loot_ng_sc1", "kind": "scrap", "x": -22.5, "z": -20.0, "amount": 40, "room": "north_garage", "label": "CHATARRA (+40)"},
	{"id": "loot_ng_s1", "kind": "ammo_shotgun", "x": -18.0, "z": -17.0, "amount": 6, "room": "north_garage", "label": "CARTUCHOS 12G (+6)"},
	{"id": "loot_ng_c1", "kind": "case", "x": -24.8, "z": -15.2, "amount": 1, "room": "north_garage", "label": "CAJA DE SUMINISTROS"},

	# Starter crafting materials scattered naturally across yards & buildings
	{"id": "loot_stick_1", "kind": "sticks", "x": -12.6, "z": 10.6, "amount": 2, "room": "exterior", "label": "PALOS (+2)"},
	{"id": "loot_stick_2", "kind": "sticks", "x": -16.8, "z": 14.5, "amount": 2, "room": "exterior", "label": "PALOS (+2)"},
	{"id": "loot_stick_3", "kind": "sticks", "x": 11.2, "z": 5.5, "amount": 2, "room": "exterior", "label": "PALOS (+2)"},
	{"id": "loot_cloth_1", "kind": "cloth", "x": -18.4, "z": 21.8, "amount": 2, "room": "safehouse", "label": "TELA (+2)"},
	{"id": "loot_cloth_2", "kind": "cloth", "x": 23.6, "z": -1.4, "amount": 2, "room": "pharmacy", "label": "TELA (+2)"},
	{"id": "loot_cloth_3", "kind": "cloth", "x": 24.4, "z": -16.4, "amount": 2, "room": "market", "label": "TELA (+2)"},
	{"id": "loot_stone_1", "kind": "stone", "x": -9.8, "z": 11.8, "amount": 2, "room": "exterior", "label": "PIEDRA (+2)"},
	{"id": "loot_scrap_ext", "kind": "scrap", "x": -5.8, "z": 10.5, "amount": 15, "room": "exterior", "label": "CHATARRA (+15)"}
]

const ENEMIES := [
	# Streets / Open District roamers
	{"id": "en_st_e", "x": 14.5, "z": -1.5, "room": "exterior", "hp": 95.0, "speed": 2.0, "patrol": [Vector2(14.5, -1.5), Vector2(14.2, -9.0), Vector2(14.8, 5.2)]},
	{"id": "en_st_w", "x": -15.6, "z": -1.5, "room": "exterior", "hp": 90.0, "speed": 2.0, "patrol": [Vector2(-15.6, -1.5), Vector2(-15.2, -9.2), Vector2(-14.0, 5.0)]},
	{"id": "en_st_n", "x": 5.5, "z": -14.0, "room": "exterior", "hp": 100.0, "speed": 2.1, "patrol": [Vector2(-6.0, -14.0), Vector2(12.0, -14.0)]},
	{"id": "en_st_ne", "x": 16.5, "z": -22.5, "room": "exterior", "hp": 95.0, "speed": 2.1, "patrol": [Vector2(16.5, -22.5), Vector2(16.5, -13.5)]},
	{"id": "en_st_se", "x": 18.0, "z": 10.5, "room": "exterior", "hp": 95.0, "speed": 2.05, "patrol": [Vector2(18.0, 10.5), Vector2(28.0, 10.5)]},

	# Depósito
	{"id": "en_lobby", "x": 0.8, "z": 0.4, "room": "lobby", "hp": 85.0, "speed": 2.15, "patrol": [Vector2(1.2, 0.5), Vector2(-2.1, 2.2), Vector2(0.4, -0.6)]},
	{"id": "en_storage", "x": -9.2, "z": -4.2, "room": "storage", "hp": 110.0, "speed": 2.2, "patrol": [Vector2(-9.5, -6.2), Vector2(-9.2, 0.8), Vector2(-5.6, -2.5)]},
	{"id": "en_office", "x": 2.4, "z": -6.4, "room": "office", "hp": 115.0, "speed": 2.25, "patrol": [Vector2(-1.0, -4.6), Vector2(5.8, -6.8), Vector2(2.6, -8.3)]},
	{"id": "en_garage", "x": 7.2, "z": 1.5, "room": "garage", "hp": 100.0, "speed": 2.3, "patrol": [Vector2(6.8, 2.0), Vector2(6.8, -0.4)]},

	# Farmacia
	{"id": "en_ph_1", "x": 24.5, "z": -1.2, "room": "pharmacy", "hp": 95.0, "speed": 2.15, "patrol": [Vector2(23.0, -1.8), Vector2(27.5, 2.5)]},
	{"id": "en_ph_2", "x": 29.0, "z": -3.2, "room": "pharmacy", "hp": 105.0, "speed": 2.2, "patrol": [Vector2(29.0, -3.2), Vector2(27.5, -1.0)]},

	# Minimarket
	{"id": "en_mk_1", "x": 25.5, "z": -22.5, "room": "market", "hp": 100.0, "speed": 2.2, "patrol": [Vector2(25.5, -22.5), Vector2(25.5, -17.0)]},
	{"id": "en_mk_2", "x": 29.8, "z": -20.5, "room": "market", "hp": 110.0, "speed": 2.3, "patrol": [Vector2(29.8, -23.5), Vector2(29.8, -18.5)]},

	# Garaje Norte
	{"id": "en_ng_1", "x": -22.0, "z": -17.5, "room": "north_garage", "hp": 120.0, "speed": 2.15, "patrol": [Vector2(-24.0, -17.0), Vector2(-19.5, -19.5)]}
]

static func build_walls() -> Array:
	var walls := []
	var h := Tuning.WALL_HEIGHT
	var t := Tuning.WALL_THICKNESS

	# --- DEPÓSITO INDUSTRIAL ---
	walls.append_array(_segment_wall("h", 4.0, -12.0, -4.0, "brick", [{"c": -8.0, "w": 2.15, "k": "window"}], "storage", true, h, t))
	walls.append_array(_segment_wall("h", 4.0, -4.0, 4.0, "brick", [{"c": -2.4, "w": 1.7, "k": "window"}, {"c": 0.0, "w": 1.48, "k": "door"}, {"c": 2.4, "w": 1.7, "k": "window"}], "lobby", true, h, t))
	walls.append_array(_segment_wall("h", 4.0, 4.0, 10.0, "concrete", [{"c": 7.0, "w": 1.52, "k": "door"}], "garage", true, h, t))
	walls.append_array(_segment_wall("h", -10.0, -12.0, -4.0, "concrete", [], "storage", true, h, t))
	walls.append_array(_segment_wall("h", -10.0, -4.0, 10.0, "concrete", [{"c": 3.0, "w": 1.48, "k": "door"}, {"c": 7.0, "w": 1.95, "k": "window"}], "office", true, h, t))
	walls.append_array(_segment_wall("v", -12.0, -10.0, 4.0, "brick", [{"c": -3.0, "w": 1.48, "k": "door"}, {"c": 1.0, "w": 1.95, "k": "window"}], "storage", true, h, t))
	walls.append_array(_segment_wall("v", 10.0, -10.0, -2.0, "concrete", [{"c": -6.0, "w": 2.1, "k": "window"}], "office", true, h, t))
	walls.append_array(_segment_wall("v", 10.0, -2.0, 4.0, "concrete", [{"c": 1.0, "w": 1.9, "k": "window"}], "garage", true, h, t))
	walls.append_array(_segment_wall("v", -4.0, -10.0, -2.0, "plaster", [{"c": -6.0, "w": 1.38, "k": "door"}], "storage", false, h, t))
	walls.append_array(_segment_wall("v", -4.0, -2.0, 4.0, "plaster", [{"c": 1.0, "w": 1.38, "k": "door"}], "lobby", false, h, t))
	walls.append_array(_segment_wall("v", 4.0, -2.0, 4.0, "metal", [{"c": 1.0, "w": 1.38, "k": "door"}], "garage", false, h, t))
	walls.append_array(_segment_wall("h", -2.0, -4.0, 4.0, "plaster", [{"c": 0.0, "w": 1.38, "k": "door"}], "lobby", false, h, t))
	walls.append_array(_segment_wall("h", -2.0, 4.0, 10.0, "metal", [{"c": 7.0, "w": 1.38, "k": "door"}], "garage", false, h, t))

	# --- REFUGIO (BASE) ---
	walls.append_array(_segment_wall("h", 16.0, -27.0, -15.0, "brick", [{"c": -23.5, "w": 2.0, "k": "window"}, {"c": -19.0, "w": 1.42, "k": "door"}], "safehouse", true, h, t))
	walls.append_array(_segment_wall("h", 25.0, -27.0, -15.0, "brick", [], "safehouse", true, h, t))
	walls.append_array(_segment_wall("v", -27.0, 16.0, 25.0, "brick", [], "safehouse", true, h, t))
	walls.append_array(_segment_wall("v", -15.0, 16.0, 25.0, "brick", [{"c": 18.0, "w": 1.6, "k": "window"}, {"c": 20.5, "w": 1.42, "k": "door"}], "safehouse", true, h, t))

	# --- FARMACIA ---
	walls.append_array(_segment_wall("h", -6.0, 20.0, 32.0, "concrete", [], "pharmacy", true, h, t))
	walls.append_array(_segment_wall("h", 5.0, 20.0, 32.0, "concrete", [{"c": 26.0, "w": 1.44, "k": "door"}, {"c": 29.0, "w": 2.0, "k": "window"}], "pharmacy", true, h, t))
	walls.append_array(_segment_wall("v", 20.0, -6.0, 5.0, "concrete", [{"c": -2.8, "w": 2.1, "k": "window"}, {"c": 1.0, "w": 1.48, "k": "door"}], "pharmacy", true, h, t))
	walls.append_array(_segment_wall("v", 32.0, -6.0, 5.0, "concrete", [], "pharmacy", true, h, t))

	# --- MINIMARKET ---
	walls.append_array(_segment_wall("h", -26.0, 20.0, 32.0, "brick", [], "market", true, h, t))
	walls.append_array(_segment_wall("h", -15.0, 20.0, 32.0, "brick", [{"c": 22.8, "w": 2.2, "k": "window"}, {"c": 26.0, "w": 1.52, "k": "door"}, {"c": 29.2, "w": 2.2, "k": "window"}], "market", true, h, t))
	walls.append_array(_segment_wall("v", 20.0, -26.0, -15.0, "brick", [{"c": -20.5, "w": 1.44, "k": "door"}], "market", true, h, t))
	walls.append_array(_segment_wall("v", 32.0, -26.0, -15.0, "brick", [], "market", true, h, t))

	# --- GARAJE NORTE ---
	walls.append_array(_segment_wall("h", -24.0, -28.0, -16.0, "metal", [], "north_garage", true, h, t))
	walls.append_array(_segment_wall("h", -13.0, -28.0, -16.0, "metal", [{"c": -22.0, "w": 1.65, "k": "door"}, {"c": -18.8, "w": 1.9, "k": "window"}], "north_garage", true, h, t))
	walls.append_array(_segment_wall("v", -28.0, -24.0, -13.0, "metal", [], "north_garage", true, h, t))
	walls.append_array(_segment_wall("v", -16.0, -24.0, -13.0, "metal", [{"c": -18.5, "w": 1.45, "k": "door"}, {"c": -15.5, "w": 1.8, "k": "window"}], "north_garage", true, h, t))

	# Distant district outer boundary (far out in the fog so the streets feel open!)
	walls.append({"x": 0.0, "z": 36.0, "len": 92.0, "t": 0.4, "h": 2.2, "ori": "h", "mat": "fence", "room": "", "ext": true})
	walls.append({"x": 0.0, "z": -36.0, "len": 92.0, "t": 0.4, "h": 2.2, "ori": "h", "mat": "fence", "room": "", "ext": true})
	walls.append({"x": -45.0, "z": 0.0, "len": 72.0, "t": 0.4, "h": 2.2, "ori": "v", "mat": "fence", "room": "", "ext": true})
	walls.append({"x": 45.0, "z": 0.0, "len": 72.0, "t": 0.4, "h": 2.2, "ori": "v", "mat": "fence", "room": "", "ext": true})
	return walls

static func _segment_wall(ori: String, fixed: float, s: float, e: float, mat: String, openings: Array, room: String, ext: bool, h: float, t: float) -> Array:
	var list := []
	var sorted := openings.duplicate()
	sorted.sort_custom(func(a, b): return a["c"] < b["c"])
	var cursor := s
	for op in sorted:
		var op_s: float = op["c"] - op["w"] * 0.5
		var op_e: float = op["c"] + op["w"] * 0.5
		_push_seg(list, ori, fixed, cursor, op_s, h, t, mat, room, ext)
		if op["k"] == "window":
			_push_seg(list, ori, fixed, op_s, op_e, Tuning.WINDOW_SILL_HEIGHT, t, mat, room, ext)
		cursor = op_e
	_push_seg(list, ori, fixed, cursor, e, h, t, mat, room, ext)
	return list

static func _push_seg(list: Array, ori: String, fixed: float, s: float, e: float, h: float, t: float, mat: String, room: String, ext: bool) -> void:
	var seg_len := e - s
	if seg_len <= 0.04:
		return
	var mid := (s + e) * 0.5
	list.append({
		"x": mid if ori == "h" else fixed,
		"z": fixed if ori == "h" else mid,
		"len": seg_len,
		"t": t,
		"h": h,
		"ori": ori,
		"mat": mat,
		"room": room,
		"ext": ext
	})
