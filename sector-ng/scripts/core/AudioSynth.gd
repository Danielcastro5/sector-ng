class_name AudioSynth
extends Node

const SAMPLE_RATE := 22050

var rain_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []

var s_step_soft: AudioStreamWAV
var s_step_hard: AudioStreamWAV
var s_pistol: AudioStreamWAV
var s_shotgun: AudioStreamWAV
var s_click: AudioStreamWAV
var s_jam: AudioStreamWAV
var s_reload: AudioStreamWAV
var s_door_slow: AudioStreamWAV
var s_door_slam: AudioStreamWAV
var s_bump: AudioStreamWAV
var s_clink: AudioStreamWAV
var s_alert: AudioStreamWAV
var s_hit: AudioStreamWAV
var s_pickup: AudioStreamWAV
var s_heartbeat: AudioStreamWAV
var s_glass_hit: AudioStreamWAV
var s_glass_break: AudioStreamWAV

func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.volume_db = -3.0
		add_child(p)
		sfx_players.append(p)

	s_step_soft = _make_noise_burst(0.085, 0.25, 0.35)
	s_step_hard = _make_noise_burst(0.11, 0.55, 0.55)
	s_pistol = _make_gunshot(0.28, 175.0, 42.0, 0.82)
	s_shotgun = _make_gunshot(0.52, 128.0, 28.0, 1.0)
	s_click = _make_tone(1280.0, 420.0, 0.04, 0.25)
	s_jam = _make_tone(420.0, 130.0, 0.14, 0.45)
	s_reload = _make_reload()
	s_door_slow = _make_tone(250.0, 340.0, 0.24, 0.22)
	s_door_slam = _make_gunshot(0.22, 110.0, 32.0, 0.65)
	s_bump = _make_tone(145.0, 48.0, 0.12, 0.42)
	s_clink = _make_clink()
	s_alert = _make_tone(155.0, 295.0, 0.26, 0.36)
	s_hit = _make_tone(120.0, 42.0, 0.13, 0.55)
	s_pickup = _make_tone(440.0, 740.0, 0.14, 0.34)
	s_heartbeat = _make_heartbeat()
	s_glass_hit = _make_glass_sound(false)
	s_glass_break = _make_glass_sound(true)

	rain_player = AudioStreamPlayer.new()
	rain_player.stream = _make_rain_loop()
	rain_player.volume_db = -17.0
	add_child(rain_player)
	rain_player.play()

var sfx_gain_db := 0.0
var rain_base_db := -16.5
var rain_gain := 0.65

func set_interior(inside: bool) -> void:
	rain_base_db = -25.0 if inside else -16.5
	var target: float = -72.0 if rain_gain <= 0.01 else rain_base_db + linear_to_db(rain_gain)
	rain_player.volume_db = lerpf(rain_player.volume_db, target, 0.08)

func apply_audio_settings(master_vol: float, sfx_vol: float, rain_vol: float, muted: bool) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, muted)
		AudioServer.set_bus_volume_db(bus, -72.0 if master_vol <= 0.01 else linear_to_db(clampf(master_vol, 0.01, 1.0)))
	sfx_gain_db = -60.0 if sfx_vol <= 0.01 else linear_to_db(clampf(sfx_vol, 0.01, 1.0))
	rain_gain = clampf(rain_vol, 0.0, 1.0)
	if rain_player:
		rain_player.volume_db = -72.0 if rain_gain <= 0.01 else rain_base_db + linear_to_db(rain_gain)

func stop_all() -> void:
	if rain_player:
		rain_player.stop()
	for p in sfx_players:
		if p:
			p.stop()
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, true)

func play_step(mode: String) -> void:
	if mode == "crouch":
		_play(s_step_soft, -16.0, randf_range(0.92, 1.08))
	elif mode == "sprint":
		_play(s_step_hard, -5.0, randf_range(0.9, 1.12))
	else:
		_play(s_step_soft, -10.5, randf_range(0.92, 1.08))

func play_gunshot(is_shotgun: bool) -> void:
	if is_shotgun:
		_play(s_shotgun, 0.5, randf_range(0.94, 1.04))
	else:
		_play(s_pistol, -2.5, randf_range(0.95, 1.06))

func play_click() -> void: _play(s_click, -8.0, 1.0)
func play_jam() -> void: _play(s_jam, -4.0, 1.0)
func play_reload() -> void: _play(s_reload, -5.5, 1.0)
func play_door(slam: bool) -> void: _play(s_door_slam if slam else s_door_slow, -3.5 if slam else -11.0, randf_range(0.92, 1.08))
func play_bump() -> void: _play(s_bump, -7.0, randf_range(0.88, 1.1))
func play_clink() -> void: _play(s_clink, -4.5, 1.0)
func play_alert() -> void: _play(s_alert, -5.5, randf_range(0.92, 1.06))
func play_hit() -> void: _play(s_hit, -2.5, randf_range(0.9, 1.08))
func play_pickup() -> void: _play(s_pickup, -7.0, 1.0)
func play_heartbeat() -> void: _play(s_heartbeat, -6.0, 1.0)
func play_glass_hit() -> void: _play(s_glass_hit, -6.0, randf_range(0.92, 1.12))
func play_glass_break() -> void: _play(s_glass_break, -2.5, randf_range(0.94, 1.06))

func _play(stream: AudioStreamWAV, vol_db: float, pitch: float) -> void:
	for p in sfx_players:
		if not p.playing:
			p.stream = stream
			p.volume_db = vol_db + sfx_gain_db
			p.pitch_scale = pitch
			p.play()
			return
	sfx_players[0].stream = stream
	sfx_players[0].volume_db = vol_db
	sfx_players[0].play()

func _pack_pcm(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	return wav

func _make_rain_loop() -> AudioStreamWAV:
	var count := SAMPLE_RATE * 2
	var samples := PackedFloat32Array()
	samples.resize(count)
	var lp := 0.0
	for i in count:
		var n := randf_range(-1.0, 1.0)
		lp = lp * 0.72 + n * 0.28
		samples[i] = lp * 0.55
	return _pack_pcm(samples, true)

func _make_noise_burst(dur: float, amp: float, lp_mix: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var lp := 0.0
	for i in count:
		var env := pow(1.0 - float(i) / float(count), 2.2)
		lp = lp * (1.0 - lp_mix) + randf_range(-1.0, 1.0) * lp_mix
		samples[i] = lp * env * amp
	return _pack_pcm(samples)

func _make_gunshot(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	var lp := 0.0
	for i in count:
		var t := float(i) / float(count)
		var env_n := pow(1.0 - t, 2.7)
		var env_b := pow(1.0 - t, 4.2)
		var freq := lerpf(f0, f1, minf(1.0, t * 2.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		lp = lp * 0.45 + randf_range(-1.0, 1.0) * 0.55
		samples[i] = clampf((lp * env_n * 0.85 + sin(phase) * env_b * 0.65) * amp, -1.0, 1.0)
	return _pack_pcm(samples)

func _make_tone(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		phase += TAU * lerpf(f0, f1, t) / float(SAMPLE_RATE)
		samples[i] = sin(phase) * pow(1.0 - t, 1.6) * amp
	return _pack_pcm(samples)

func _make_reload() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.36)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var s := 0.0
		if t < 0.08:
			s = sin(TAU * 620.0 * t) * (1.0 - t / 0.08) * 0.35
		elif t > 0.20 and t < 0.32:
			s = sin(TAU * 420.0 * t) * (1.0 - (t - 0.20) / 0.12) * 0.4
		samples[i] = s
	return _pack_pcm(samples)

func _make_clink() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.24)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 18.0)
		samples[i] = (sin(TAU * 2140.0 * t) * 0.5 + sin(TAU * 2890.0 * t) * 0.35) * env * 0.5
	return _pack_pcm(samples)

func _make_heartbeat() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.42)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var s := 0.0
		if t < 0.14:
			s = sin(TAU * 58.0 * t) * sin(PI * t / 0.14) * 0.72
		elif t > 0.20 and t < 0.36:
			s = sin(TAU * 52.0 * (t - 0.20)) * sin(PI * (t - 0.20) / 0.16) * 0.52
		samples[i] = s
	return _pack_pcm(samples)

func _make_glass_sound(shatter: bool) -> AudioStreamWAV:
	var dur := 0.42 if shatter else 0.11
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / float(count)
		var env := pow(1.0 - t, 1.8 if shatter else 2.5)
		var high_ring := sin(TAU * 3650.0 * t) * 0.25 + sin(TAU * 4920.0 * t) * 0.18 + sin(TAU * 6200.0 * t) * 0.12
		var crack := randf_range(-1.0, 1.0) * (0.65 if shatter else 0.45)
		if shatter:
			# Secondary falling tinkles after initial shatter
			var tinkle := sin(TAU * 5240.0 * t) * maxf(0.0, sin(t * 28.0)) * 0.24
			samples[i] = clampf((crack * env * 0.72 + (high_ring + tinkle) * env * 0.55), -1.0, 1.0)
		else:
			samples[i] = clampf((crack * 0.45 + high_ring * 0.55) * env * 0.75, -1.0, 1.0)
	return _pack_pcm(samples)
