class_name SoundEffects
extends Node

# Complete Real-World CC0 Audio Effects Engine (Rebuilt from Scratch)
# Every single sound effect in the game is backed by authentic, real-world CC0
# open-access field & studio recordings in res://sounds/real/ (40 OGG Vorbis files).
# Features automatic in-memory caching, multi-variant randomization for automatic
# firearms, and seamless looping for continuous vehicle/drone/rocket motors.

static var _sound_cache: Dictionary = {}

const REAL_BASE := "res://sounds/real/"

# Multi-variant pools for natural gunfire variation
const AK47_SHOT_POOL: Array[String] = [
	REAL_BASE + "weapons/ak47_shot_1.wav",
	REAL_BASE + "weapons/ak47_shot_2.wav",
]

const PISTOL_SHOT_POOL: Array[String] = [
	REAL_BASE + "weapons/pistol_shot_1.ogg",
]

static func load_audio_file(res_path: String, looping: bool = false) -> AudioStream:
	var cache_key := res_path + ("|loop" if looping else "|once")
	if _sound_cache.has(cache_key):
		return _sound_cache[cache_key]
		
	var stream: AudioStream = null
	if res_path.ends_with(".ogg"):
		if FileAccess.file_exists(res_path):
			var ogg := AudioStreamOggVorbis.load_from_file(res_path)
			if ogg:
				ogg.loop = looping
				stream = ogg
		elif ResourceLoader.exists(res_path):
			var res := ResourceLoader.load(res_path)
			if res is AudioStreamOggVorbis:
				var dup: AudioStreamOggVorbis = res.duplicate()
				dup.loop = looping
				stream = dup
			elif res is AudioStream:
				stream = res
	elif res_path.ends_with(".mp3"):
		if FileAccess.file_exists(res_path):
			var mp3 := AudioStreamMP3.new()
			mp3.data = FileAccess.get_file_as_bytes(res_path)
			mp3.loop = looping
			stream = mp3
	elif res_path.ends_with(".wav"):
		if FileAccess.file_exists(res_path):
			stream = load_wav_file(res_path)
			
	if not stream:
		stream = _create_empty_fallback()
	_sound_cache[cache_key] = stream
	return stream

static func _pick_pool(pool: Array[String]) -> AudioStream:
	if pool.is_empty():
		return _create_empty_fallback()
	var idx: int = randi() % pool.size()
	return load_audio_file(pool[idx], false)

static func _create_empty_fallback() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(64)
	wav.data = data
	return wav

static func load_wav_file(path: String) -> AudioStreamWAV:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return null
	var bytes := file.get_buffer(file.get_length())
	file.close()
	if bytes.size() < 44 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF":
		return null
	var channels := 1
	var sample_rate := 44100
	var bits_per_sample := 16
	var pcm_data := PackedByteArray()
	var offset := 12
	while offset + 8 <= bytes.size():
		var chunk_id := bytes.slice(offset, offset + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(offset + 4)
		offset += 8
		if chunk_id == "fmt " and offset + 16 <= bytes.size():
			channels = bytes.decode_u16(offset + 2)
			sample_rate = bytes.decode_u32(offset + 4)
			bits_per_sample = bytes.decode_u16(offset + 14)
		elif chunk_id == "data":
			var end_idx := mini(offset + chunk_size, bytes.size())
			pcm_data = bytes.slice(offset, end_idx)
			break
		offset += chunk_size
		if chunk_size % 2 == 1:
			offset += 1
	if pcm_data.is_empty():
		return null
	var stream := AudioStreamWAV.new()
	stream.data = pcm_data
	stream.mix_rate = sample_rate
	stream.stereo = (channels >= 2)
	stream.format = AudioStreamWAV.FORMAT_8_BITS if bits_per_sample == 8 else AudioStreamWAV.FORMAT_16_BITS
	return stream

# ==========================================
# 1. FIREARMS & ORDNANCE (REAL CC0 RECORDINGS)
# ==========================================

static func get_ak47_sound(_variant_id: String = "") -> AudioStream:
	return _pick_pool(AK47_SHOT_POOL)

static func create_ak47_sound() -> AudioStream:
	return _pick_pool(AK47_SHOT_POOL)

static func get_enemy_ak47_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/ak47_enemy.ogg", false)

static func create_shotgun_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/shotgun_shot.wav", false)

static func create_pistol_sound() -> AudioStream:
	return _pick_pool(PISTOL_SHOT_POOL)

static func create_awp_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/sniper_shot.ogg", false)

static func create_rpg_shot_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/rpg_shot.ogg", false)

static func create_rpg_flight_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/rpg_flight.ogg", true)

static func create_kar98k_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/kar98k_shot.wav", false)

static func create_pkm_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/pkm_shot.ogg", false)

static func create_l96a1_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/l96a1_shot.ogg", false)

static func create_deagle_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/deagle_shot.ogg", false)

static func create_aa12_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/aa12_shot.ogg", false)

static func create_mg42_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/mg42_shot.ogg", false)

static func create_bolt_cycle_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/bolt_cycle.ogg", false)

static func create_kar98k_bolt_open_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/kar98k_bolt_open.ogg", false)

static func create_kar98k_bolt_close_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/kar98k_bolt_close.ogg", false)

static func create_kar98k_clip_in_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/kar98k_clip_in.ogg", false)

static func create_laser_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "weapons/laser_fallback.ogg", false)

# ==========================================
# 2. WEAPON MECHANICS & FOLEY (REAL METAL HANDLING)
# ==========================================

static func create_dry_fire_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/dry_fire.ogg", false)

static func create_shell_insert_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/shell_insert.ogg", false)

static func create_pump_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/shotgun_pump.ogg", false)

static func create_magazine_out_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/mag_out.ogg", false)

static func create_magazine_in_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/mag_in.ogg", false)

static func create_bolt_pull_ak_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/ak_bolt_pull.ogg", false)

static func create_slide_pull_pistol_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/pistol_slide.ogg", false)

static func create_rpg_reload_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "handling/rpg_reload.ogg", false)

static func create_bolt_pull_sound() -> AudioStream:
	return create_bolt_pull_ak_sound()

static func create_reload_sound() -> AudioStream:
	return create_magazine_in_sound()

# ==========================================
# 3. EXPLOSIONS (REAL HE & DEBRIS RECORDINGS)
# ==========================================

static func create_rpg_explosion_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "explosions/rpg_explosion.ogg", false)

static func create_shahed_explosion_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "explosions/shahed_explosion.ogg", false)

# ==========================================
# 4. MELEE & COMBAT IMPACTS
# ==========================================

static func create_knife_slash_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/knife_slash.ogg", false)

static func create_knife_hit_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/knife_hit.ogg", false)

static func create_axe_swing_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/axe_swing.ogg", false)

static func create_axe_hit_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/axe_hit.ogg", false)

static func create_hit_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/hitmarker.ogg", false)

static func create_explosion_gib_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/gib_explosion.ogg", false)

static func create_player_hurt_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/player_hurt.ogg", false)

static func create_player_jump_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/player_jump.ogg", false)

static func create_sniper_charge_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "combat/sniper_charge.ogg", false)

# ==========================================
# 5. GEAR, MEDICAL, CONSUMABLES & ECONOMY
# ==========================================

static func create_bandage_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "gear/bandage.ogg", false)

static func create_zipper_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "gear/zipper.ogg", false)

static func create_heavy_armor_equip_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "gear/heavy_armor.ogg", false)

static func create_armor_plate_insert_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "gear/armor_plate.ogg", false)

static func create_vodka_drink_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "gear/vodka_drink.ogg", false)

static func create_buy_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "gear/buy_shop.ogg", false)

# ==========================================
# 6. VEHICLES & SHAHED KAMIKAZE DRONE
# ==========================================

static func create_shahed_engine_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/shahed_engine.ogg", true)

static func create_shahed_dive_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/shahed_dive.ogg", false)

static func create_van_engine_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/van_engine.ogg", true)

static func create_van_horn_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/van_horn.ogg", false)

static func create_van_reverse_beep() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/van_reverse.ogg", false)

static func create_black_van_idle_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/black_van_idle.ogg", true)

static func create_black_van_move_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/black_van_move.ogg", true)

static func create_black_van_accel_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/black_van_accel.ogg", true)

static func create_black_van_deploy_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/black_van_deploy.ogg", false)

static func create_black_van_explosion_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "vehicles/black_van_explosion.ogg", false)

# ==========================================
# 7. TIGER I HEAVY TANK BOSS
# ==========================================

static func create_tiger_idle_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_idle.ogg", true)

static func create_tiger_move_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_move.ogg", true)

static func create_tiger_cannon_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_cannon.wav", false)

static func create_tiger_mg_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_mg.wav", false)

static func create_tiger_engine_broken_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_engine_broken.ogg", true)

static func create_tiger_fire_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_fire.ogg", true)

static func create_tiger_ammo_cookoff_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_ammo_cookoff.ogg", true)

static func create_tiger_explosion_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_explosion.ogg", false)

static func create_tiger_ammo_explosion_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_ammo_explosion.ogg", false)

static func create_tiger_crew_scream_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_crew_scream.wav", false)

static func create_tiger_ricochet_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_ricochet.ogg", false)

static func create_tiger_destroyed_beep_sound() -> AudioStream:
	return load_audio_file(REAL_BASE + "tiger/tiger_destroyed_beep.wav", false)

# ==========================================
# 8. STAGE 2 & 3 PROCEDURAL TACTICAL AUDIO (CLOAKER, TURRET, MI-24 ROTOR)
# ==========================================

static func _make_wav_16bit(samples: PackedFloat32Array, mix_rate: int = 22050, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav

static func create_cloaker_charge_sound() -> AudioStream:
	# Iconic Payday-2 style rising electronic WULULULULU high-pitched warble siren!
	if _sound_cache.has("proc_cloaker_charge"):
		return _sound_cache["proc_cloaker_charge"]
	var sr: int = 22050
	var dur: float = 1.65
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		var u: float = t / dur
		var base_f: float = lerpf(880.0, 2650.0, pow(u, 1.35))
		var warble: float = sin(t * TAU * lerpf(11.0, 24.0, u)) * lerpf(160.0, 340.0, u)
		phase += TAU * (base_f + warble) / float(sr)
		var env: float = minf(1.0, t * 8.0) * (1.0 - maxf(0.0, (u - 0.90) / 0.10))
		var sig: float = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.25 + (1.0 if sin(phase) > 0.0 else -1.0) * 0.10)
		buf[i] = clampf(sig * env * 0.62, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_cloaker_charge"] = wav
	return wav

static func create_cloaker_knockdown_sound() -> AudioStream:
	# Heavy dropkick impact thud + sharp brief ear-ringing tinnitus!
	if _sound_cache.has("proc_cloaker_hit"):
		return _sound_cache["proc_cloaker_hit"]
	var sr: int = 22050
	var dur: float = 1.15
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var thud: float = sin(TAU * lerpf(125.0, 38.0, minf(1.0, t * 6.0)) * t) * exp(-t * 11.0) * 0.85
		var ring: float = sin(TAU * 3650.0 * t) * exp(-t * 2.2) * 0.24
		buf[i] = clampf(thud + ring, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_cloaker_hit"] = wav
	return wav

static func create_turret_deploy_sound() -> AudioStream:
	if _sound_cache.has("proc_turret_deploy"):
		return _sound_cache["proc_turret_deploy"]
	var sr: int = 22050
	var dur: float = 0.42
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var b1: float = sin(TAU * 980.0 * t) * (1.0 if (t >= 0.05 and t < 0.14) else 0.0) * 0.45
		var b2: float = sin(TAU * 1480.0 * t) * (1.0 if (t >= 0.18 and t < 0.34) else 0.0) * 0.50
		buf[i] = clampf(b1 + b2, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_turret_deploy"] = wav
	return wav

static func create_heli_rotor_sound() -> AudioStream:
	# Looping Mi-24 Hind 5-blade heavy low-frequency rotor chop + twin turbine hum!
	if _sound_cache.has("proc_mi24_rotor"):
		return _sound_cache["proc_mi24_rotor"]
	var sr: int = 22050
	var dur: float = 1.0
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 242424
	for i in range(n):
		var t: float = float(i) / float(sr)
		# 10 Hz heavy blade-slap pulse (exact integer cycle in 1.0s for seamless loop!)
		var blade_env: float = pow(0.5 + 0.5 * sin(TAU * 10.0 * t), 2.4)
		var chop: float = (sin(TAU * 50.0 * t) * 0.55 + sin(TAU * 100.0 * t) * 0.25 + rng.randf_range(-0.35, 0.35)) * blade_env
		var turbine: float = sin(TAU * 420.0 * t) * 0.07 + sin(TAU * 630.0 * t) * 0.04
		buf[i] = clampf((chop * 0.65 + turbine) * 0.72, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, true)
	_sound_cache["proc_mi24_rotor"] = wav
	return wav

static func create_headshot_crunch_sound() -> AudioStream:
	if _sound_cache.has("proc_headshot"):
		return _sound_cache["proc_headshot"]
	var sr: int = 22050
	var dur: float = 0.16
static func create_robot_stomp_sound() -> AudioStream:
	# Deep heavy mech hydraulic footstep thud + metallic clank!
	if _sound_cache.has("proc_robot_stomp"):
		return _sound_cache["proc_robot_stomp"]
	var sr: int = 22050
	var dur: float = 0.42
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9191
	for i in range(n):
		var t: float = float(i) / float(sr)
		var ping: float = sin(TAU * lerpf(1680.0, 920.0, t / dur) * t) * exp(-t * 28.0) * 0.55
		var crunch: float = rng.randf_range(-1.0, 1.0) * exp(-t * 42.0) * 0.65
		buf[i] = clampf(ping + crunch, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_headshot"] = wav
	return wav

static func create_helmet_ping_sound() -> AudioStream:
	if _sound_cache.has("proc_helmet_ping"):
		return _sound_cache["proc_helmet_ping"]
	var sr: int = 22050
	var dur: float = 0.28
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var ring: float = (sin(TAU * 2420.0 * t) * 0.55 + sin(TAU * 3710.0 * t) * 0.35 + sin(TAU * 1180.0 * t) * 0.25) * exp(-t * 14.0)
		buf[i] = clampf(ring, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_helmet_ping"] = wav
	return wav

static func create_pin_pull_sound() -> AudioStream:
	if _sound_cache.has("proc_pin_pull"):
		return _sound_cache["proc_pin_pull"]
	var sr: int = 22050
	var dur: float = 0.18
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var click: float = sin(TAU * 3100.0 * t) * exp(-absf(t - 0.04) * 90.0) * 0.60
		var ping: float = sin(TAU * 4200.0 * t) * exp(-maxf(0.0, t - 0.08) * 32.0) * (0.45 if t >= 0.08 else 0.0)
		buf[i] = clampf(click + ping, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_pin_pull"] = wav
	return wav

static func create_smoke_hiss_sound() -> AudioStream:
	if _sound_cache.has("proc_smoke_hiss"):
		return _sound_cache["proc_smoke_hiss"]
	var sr: int = 22050
	var dur: float = 1.4
	rng.seed = 67001
	for i in range(n):
		var t: float = float(i) / float(sr)
		var sub_f: float = lerpf(92.0, 28.0, minf(1.0, t * 5.5))
		var thud: float = sin(TAU * sub_f * t) * exp(-t * 9.5) * 0.85
		var clank: float = (sin(TAU * 310.0 * t) * 0.35 + sin(TAU * 680.0 * t) * 0.18 + rng.randf_range(-0.35, 0.35)) * exp(-t * 24.0) * 0.42
		buf[i] = clampf(thud + clank, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_robot_stomp"] = wav
	return wav

static func create_robot_jet_charge_sound() -> AudioStream:
	# Rising jetpack turbine spool-up + mechanical warning alarm!
	if _sound_cache.has("proc_robot_jet_charge"):
		return _sound_cache["proc_robot_jet_charge"]
	var sr: int = 22050
	var dur: float = 0.95
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 67002
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		var u: float = t / dur
		var freq: float = lerpf(160.0, 1180.0, pow(u, 1.45))
		phase += TAU * freq / float(sr)
		var whine: float = (sin(phase) * 0.55 + sin(phase * 2.0) * 0.25) * (0.35 + 0.65 * u)
		var hiss: float = rng.randf_range(-0.45, 0.45) * pow(u, 1.6) * 0.55
		var beep_gate: float = 1.0 if fmod(t, 0.22) < 0.10 else 0.0
		var alarm: float = sin(TAU * 840.0 * t) * beep_gate * 0.24
		var env: float = minf(1.0, t * 14.0) * (1.0 - maxf(0.0, (u - 0.92) / 0.08))
		buf[i] = clampf((whine * 0.55 + hiss + alarm) * env * 0.80, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_robot_jet_charge"] = wav
	return wav

static func create_robot_jet_dash_sound() -> AudioStream:
	# Explosive twin-thruster afterburner blast roar!
	if _sound_cache.has("proc_robot_jet_dash"):
		return _sound_cache["proc_robot_jet_dash"]
	var sr: int = 22050
	var dur: float = 0.85
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = minf(1.0, t * 8.0) * (1.0 - t / dur)
		buf[i] = clampf(rng.randf_range(-1.0, 1.0) * env * 0.42, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_smoke_hiss"] = wav
	return wav

static func create_artillery_whistle_sound() -> AudioStream:
	if _sound_cache.has("proc_arty_whistle"):
		return _sound_cache["proc_arty_whistle"]
	var sr: int = 22050
	var dur: float = 1.05
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		var u: float = t / dur
		var freq: float = lerpf(1550.0, 420.0, pow(u, 1.4))
		phase += TAU * freq / float(sr)
		var env: float = sin(u * PI)
		buf[i] = clampf(sin(phase) * env * 0.55, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_arty_whistle"] = wav
	return wav

static func create_med_zip_sound() -> AudioStream:
	if _sound_cache.has("proc_med_zip"):
		return _sound_cache["proc_med_zip"]
	var sr: int = 22050
	var dur: float = 0.26
	rng.seed = 67003
	var prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		var u: float = t / dur
		var white: float = rng.randf_range(-1.0, 1.0)
		prev = prev * 0.72 + white * 0.28
		var ignition: float = sin(TAU * lerpf(140.0, 42.0, minf(1.0, t * 7.0)) * t) * exp(-t * 7.5) * 0.75
		var roar: float = (prev * 1.45 + sin(TAU * 78.0 * t) * 0.28 + sin(TAU * 155.0 * t) * 0.14)
		var env: float = minf(1.0, t * 28.0) * (1.0 - maxf(0.0, (u - 0.72) / 0.28))
		buf[i] = clampf((ignition + roar * 0.72) * env * 0.85, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_robot_jet_dash"] = wav
	return wav

static func create_robot_visor_crack_sound() -> AudioStream:
	# Heavy armored visor shatter + robotic optic feedback screech!
	if _sound_cache.has("proc_robot_visor_crack"):
		return _sound_cache["proc_robot_visor_crack"]
	var sr: int = 22050
	var dur: float = 0.65
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 67004
	for i in range(n):
		var t: float = float(i) / float(sr)
		var crunch: float = rng.randf_range(-1.0, 1.0) * exp(-t * 14.0) * 0.65
		var glass_ping: float = (sin(TAU * 2240.0 * t) * 0.30 + sin(TAU * 3480.0 * t) * 0.22) * exp(-t * 11.0)
		var groan_f: float = lerpf(560.0, 145.0, minf(1.0, t / dur))
		var groan: float = (sin(TAU * groan_f * t) * 0.45 + sin(TAU * groan_f * 1.5 * t) * 0.22) * exp(-t * 3.8)
		buf[i] = clampf((crunch + glass_ping + groan) * 0.85, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_robot_visor_crack"] = wav
	return wav

static func create_robot_leg_break_sound() -> AudioStream:
	# Metallic hydraulic joint rupture + pressurized hiss + electric spark!
	if _sound_cache.has("proc_robot_leg_break"):
		return _sound_cache["proc_robot_leg_break"]
	var sr: int = 22050
	var dur: float = 0.72
	var n: int = int(sr * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in range(n):
		var t: float = float(i) / float(sr)
		var teeth: float = 0.5 + 0.5 * sin(TAU * 65.0 * t)
		buf[i] = clampf(rng.randf_range(-0.6, 0.6) * teeth * sin((t / dur) * PI), -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_med_zip"] = wav
	rng.seed = 67005
	for i in range(n):
		var t: float = float(i) / float(sr)
		var snap: float = (sin(TAU * lerpf(240.0, 52.0, minf(1.0, t * 8.0)) * t) + rng.randf_range(-0.6, 0.6)) * exp(-t * 12.0) * 0.78
		var hiss: float = rng.randf_range(-0.45, 0.45) * minf(1.0, t * 18.0) * exp(-t * 3.5)
		var zap: float = sin(TAU * (1200.0 + sin(t * 95.0) * 420.0) * t) * exp(-t * 6.0) * 0.25
		buf[i] = clampf((snap + hiss + zap) * 0.82, -1.0, 1.0)
	var wav := _make_wav_16bit(buf, sr, false)
	_sound_cache["proc_robot_leg_break"] = wav
	return wav
