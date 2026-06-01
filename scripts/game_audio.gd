extends Node

const SETTINGS_PATH := "user://settings.cfg"

var sfx_volume := 0.85
var bgm_volume := 0.35

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
const POOL_SIZE := 6


func _ready() -> void:
	load_settings()
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = &"Master"
		add_child(player)
		_players.append(player)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"Master"
	_bgm_player.stream = _make_bgm_loop()
	_bgm_player.volume_db = _volume_to_db(bgm_volume)
	add_child(_bgm_player)
	_bgm_player.play()

	_streams["place"] = _make_beep(520.0, 0.08, 0.35)
	_streams["flip"] = _make_beep(340.0, 0.12, 0.28)
	_streams["word"] = _make_beep(660.0, 0.18, 0.32)
	_streams["word2"] = _make_beep(880.0, 0.14, 0.25)
	_streams["ui"] = _make_beep(420.0, 0.05, 0.22)
	_streams["pass"] = _make_beep(280.0, 0.1, 0.2)
	_streams["win"] = _make_chord([523.0, 659.0, 784.0], 0.45, 0.3)
	_streams["lose"] = _make_beep(220.0, 0.35, 0.25)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	bgm_volume = float(cfg.get_value("audio", "bgm", bgm_volume))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "bgm", bgm_volume)
	cfg.save(SETTINGS_PATH)


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	save_settings()


func set_bgm_volume(value: float) -> void:
	bgm_volume = clampf(value, 0.0, 1.0)
	if _bgm_player:
		_bgm_player.volume_db = _volume_to_db(bgm_volume)
	save_settings()


func play(sound_name: StringName) -> void:
	if not _streams.has(sound_name):
		return
	var player := _get_player()
	player.stream = _streams[sound_name]
	player.volume_db = _volume_to_db(sfx_volume)
	player.play()


func play_word() -> void:
	play(&"word")
	await get_tree().create_timer(0.08).timeout
	play(&"word2")


func _volume_to_db(linear: float) -> float:
	if linear <= 0.001:
		return -80.0
	return linear_to_db(linear)


func _get_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	return _players[0]


func _make_bgm_loop() -> AudioStreamWAV:
	var mix_rate := 22050
	var duration := 8.0
	var sample_count := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in sample_count:
		var t := float(i) / float(mix_rate)
		var sample := sin(TAU * 220.0 * t) * 0.08
		sample += sin(TAU * 330.0 * t + 0.5) * 0.05
		sample += sin(TAU * 440.0 * t + 1.0) * 0.03
		var env := 0.85 + 0.15 * sin(TAU * 0.25 * t)
		sample *= env * 0.35
		data[i] = int(clamp((sample * 0.5 + 0.5) * 255.0, 0.0, 255.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.data = data
	return wav


func _make_beep(freq: float, duration: float, volume: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var sample_count := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in sample_count:
		var t := float(i) / float(mix_rate)
		var envelope := exp(-t * 4.5)
		var sample := sin(TAU * freq * t) * envelope * volume
		data[i] = int(clamp((sample * 0.5 + 0.5) * 255.0, 0.0, 255.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav


func _make_chord(freqs: Array, duration: float, volume: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var sample_count := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in sample_count:
		var t := float(i) / float(mix_rate)
		var envelope := exp(-t * 2.8)
		var sample := 0.0
		for f in freqs:
			sample += sin(TAU * float(f) * t)
		sample = sample / float(freqs.size()) * envelope * volume
		data[i] = int(clamp((sample * 0.5 + 0.5) * 255.0, 0.0, 255.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav
