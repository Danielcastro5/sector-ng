class_name Weapons
extends RefCounted

const DEFS := {
	"pistol": {
		"id": "pistol",
		"name": "Pistola 9mm",
		"slot_label": "1 · PISTOLA 9MM",
		"mag_size": 12,
		"reserve_start": 36,
		"fire_interval": 0.22,
		"reload_time": 1.42,
		"damage": 35.0,
		"pellets": 1,
		"spread_rad": 0.032,
		"range": 25.0,
		"sound_radius": 14.5,
		"knockback_impulse": 10.5,
		"jam_chance": 0.035,
		"clear_jam_time": 1.15,
		"recoil_kick": 0.14,
		"muzzle_color": Color(1.0, 0.76, 0.42),
	},
	"shotgun": {
		"id": "shotgun",
		"name": "Escopeta 12G",
		"slot_label": "2 · ESCOPETA 12G",
		"mag_size": 6,
		"reserve_start": 18,
		"fire_interval": 0.78,
		"reload_time": 2.35,
		"damage": 24.0,
		"pellets": 6,
		"spread_rad": 0.14,
		"range": 14.5,
		"sound_radius": 23.0,
		"knockback_impulse": 24.0,
		"jam_chance": 0.05,
		"clear_jam_time": 1.45,
		"recoil_kick": 0.34,
		"muzzle_color": Color(1.0, 0.63, 0.28),
	}
}
