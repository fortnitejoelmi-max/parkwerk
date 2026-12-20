class_name ParkwerkSoundBank
extends Node
## Prozedural erzeugte Sounds (eigene Synthese, keine Fremd-Assets, keine
## Lizenzfragen): UI-Klick, Kassen-"Ka-Ching", Bau-Geraeusch, Fehler-Ton,
## Erfolgs-Jingle, dezente Musik-Schleife (Akkord-Pad) und Publikums-
## Grundrauschen. Erzeugung beim Start in WAV-Streams (16-bit PCM).

const RATE: int = 22050

var sfx_click: AudioStream
var sfx_coin: AudioStream
var sfx_build: AudioStream
var sfx_error: AudioStream
var sfx_jingle: AudioStream
var sfx_pop: AudioStream
var music_loop: AudioStream
var crowd_loop: AudioStream

var _players: Array = []
var _music_player: AudioStreamPlayer
var _crowd_player: AudioStreamPlayer
var _birds_player: AudioStreamPlayer


func _try_load_audio(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is AudioStream:
			return r
	return null


func _ready() -> void:
	_generate_all()
	# Echte CC0-Sounds (Kenney) bevorzugen, Synthese bleibt Fallback
	var real_click := _try_load_audio("res://Assets/Audio/Kenney/UI_SFX_Set/click1.wav")
	if real_click != null:
		sfx_click = real_click
	var real_coin := _try_load_audio("res://Assets/Audio/Kenney/RPGsounds_Kenney/OGG/handleCoins.ogg")
	if real_coin != null:
		sfx_coin = real_coin
	# Vogel-Ambiente (CC0) als zusaetzliche Tages-Atmosphaere
	var birds := _try_load_audio("res://Assets/Audio/Ambience/birds-isaiah658.ogg")
	if birds != null:
		if birds is AudioStreamOggVorbis:
			(birds as AudioStreamOggVorbis).loop = true
		_birds_player = AudioStreamPlayer.new()
		_birds_player.stream = birds
		_birds_player.volume_db = -32.0
		add_child(_birds_player)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -26.0
	add_child(_music_player)
	_crowd_player = AudioStreamPlayer.new()
	_crowd_player.volume_db = -34.0
	add_child(_crowd_player)


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		if v < 0:
			v += 65536
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _tone(freq: float, dur: float, vol: float, wave: int = 0, slide_to: float = 0.0) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := freq if slide_to <= 0.0 else lerpf(freq, slide_to, t / dur)
		phase += TAU * f / RATE
		var env: float = 1.0 - (t / dur)
		env = env * env
		var s: float
		match wave:
			0:
				s = sin(phase)
			1:
				s = sign(sin(phase)) * 0.6
			_:
				s = sin(phase) + 0.3 * sin(phase * 2.0)
		out[i] = s * vol * env
	return out


func _mix_into(dst: PackedFloat32Array, src: PackedFloat32Array, offset: int) -> void:
	for i in src.size():
		if offset + i < dst.size():
			dst[offset + i] += src[i]


func _generate_all() -> void:
	# Klick
	sfx_click = _make_wav(_tone(900.0, 0.06, 0.35, 1))
	# Pop (Gast kauft / steigt ein)
	sfx_pop = _make_wav(_tone(520.0, 0.09, 0.4, 0, 880.0))
	# Kasse: zwei helle Toene
	var coin := PackedFloat32Array()
	coin.resize(int(0.28 * RATE))
	_mix_into(coin, _tone(988.0, 0.1, 0.4), 0)
	_mix_into(coin, _tone(1319.0, 0.2, 0.4), int(0.07 * RATE))
	sfx_coin = _make_wav(coin)
	# Bauen: tiefer Schlag + Rauschen
	var build := _tone(110.0, 0.22, 0.7, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in build.size():
		var t := float(i) / build.size()
		build[i] += rng.randf_range(-1.0, 1.0) * 0.18 * (1.0 - t)
	sfx_build = _make_wav(build)
	# Fehler
	sfx_error = _make_wav(_tone(150.0, 0.18, 0.45, 1))
	# Jingle: C-E-G-C Arpeggio
	var jingle := PackedFloat32Array()
	jingle.resize(int(0.7 * RATE))
	var notes: Array = [523.25, 659.25, 783.99, 1046.5]
	for i in notes.size():
		_mix_into(jingle, _tone(notes[i], 0.3, 0.32, 2), int(i * 0.11 * RATE))
	sfx_jingle = _make_wav(jingle)
	# Musik: ruhiges Akkord-Pad (Am - F - C - G), 24 s Schleife
	music_loop = _make_wav(_make_music(), true)
	# Publikum: gefiltertes Rauschen, 6 s Schleife
	crowd_loop = _make_wav(_make_crowd(), true)


func _make_music() -> PackedFloat32Array:
	var dur := 24.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# Akkorde (Frequenzen der Grundtoene + Terz + Quinte)
	var chords: Array = [
		[110.0, 130.81, 164.81],   # Am
		[87.31, 110.0, 130.81],    # F
		[130.81, 164.81, 196.0],   # C
		[98.0, 123.47, 146.83],    # G
	]
	var chord_dur := dur / chords.size()
	for ci in chords.size():
		var start := int(ci * chord_dur * RATE)
		var len_n := int(chord_dur * RATE)
		for f in chords[ci]:
			for i in len_n:
				var t := float(i) / RATE
				var env := sin(PI * float(i) / float(len_n))
				var s := sin(TAU * f * t) + 0.4 * sin(TAU * f * 2.0 * t) + 0.15 * sin(TAU * f * 3.0 * t)
				out[start + i] += s * 0.11 * env
	# sanft normalisieren
	var peak := 0.0
	for v in out:
		peak = maxf(peak, absf(v))
	if peak > 0.9:
		for i in out.size():
			out[i] *= 0.9 / peak
	return out


func _make_crowd() -> PackedFloat32Array:
	var n := int(6.0 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lp := 0.0
	for i in n:
		var w := rng.randf_range(-1.0, 1.0)
		lp += 0.08 * (w - lp)
		# langsame Lautstaerke-Wellen wie Gespraechs-Gemurmel
		var swell := 0.75 + 0.25 * sin(TAU * float(i) / RATE / 2.7)
		out[i] = lp * 1.4 * swell
	# Schleifen-Enden angleichen (Ueberblendung 200 ms)
	var fade := int(0.2 * RATE)
	for i in fade:
		var a := float(i) / fade
		out[i] = out[i] * a + out[n - fade + i] * (1.0 - a)
	return out


func play(stream: AudioStream, vol_db: float = 0.0) -> void:
	if stream == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.volume_db = vol_db
			p.pitch_scale = randf_range(0.94, 1.06)
			p.play()
			return


func play_at(stream: AudioStream, pos: Vector3, vol_db: float = -6.0) -> void:
	if stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = vol_db
	p.max_distance = 40.0
	p.pitch_scale = randf_range(0.92, 1.08)
	add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)


func start_ambience() -> void:
	if music_loop != null and not _music_player.playing:
		_music_player.stream = music_loop
		_music_player.play()
	if crowd_loop != null and not _crowd_player.playing:
		_crowd_player.stream = crowd_loop
		_crowd_player.play()
	if _birds_player != null and not _birds_player.playing:
		_birds_player.play()


func set_crowd_level(guest_count: int) -> void:
	if _crowd_player == null:
		return
	var target := -40.0 + clampf(float(guest_count) / 120.0, 0.0, 1.0) * 14.0
	_crowd_player.volume_db = target
