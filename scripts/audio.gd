extends Node
## Sons et musique fabriqués par le code (aucun fichier audio) :
## un petit jazz de gramophone en boucle, et des bruitages (verres, caisse,
## sirène, crissement de pneus, rafales de Thompson, vitres brisées, klaxon).

const RATE := 11025                 # qualité « gramophone », génération rapide

var music: AudioStreamPlayer
var players: Array = []
var streams := {}
var music_on := true
var sfx_on := true
var _next := 0
var _last := {}
var music_base := -15.0
var crowd: AudioStreamPlayer
var street: AudioStreamPlayer
var radio_on := true
var _voice := ""
var sfx_db := 0.0


func _ready() -> void:
	music = AudioStreamPlayer.new()
	music.volume_db = -15.0
	add_child(music)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	streams["clink"] = _wav(_clink())
	streams["cash"] = _wav(_cash())
	streams["siren"] = _wav(_siren())
	streams["brake"] = _wav(_brake())
	streams["burst"] = _wav(_burst())
	streams["glass"] = _wav(_glass())
	streams["horn"] = _wav(_horn())
	streams["engine"] = _wav(_engine())
	streams["chime"] = _wav(_chime())
	crowd = AudioStreamPlayer.new()
	crowd.stream = _wav(_crowd(), true)
	crowd.volume_db = -60.0
	add_child(crowd)
	crowd.play()
	street = AudioStreamPlayer.new()
	street.stream = _wav(_street(), true)
	street.volume_db = -60.0
	add_child(street)
	street.play()
	_gen_tracks()
	music.finished.connect(_on_music_end)
	next_track()


func play(id: String, vol_db := 0.0) -> void:
	if not sfx_on or not streams.has(id):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, 0)) < 60:
		return
	_last[id] = now
	var p: AudioStreamPlayer = players[_next]
	_next = (_next + 1) % players.size()
	p.stream = streams[id]
	p.volume_db = vol_db + sfx_db
	p.play()


func set_music(on: bool) -> void:
	if on == music_on and (music.playing or not on):
		return
	music_on = on
	if on:
		music.play()
	else:
		music.stop()


func music_level(louder: bool) -> void:
	music.volume_db = lerpf(music.volume_db, music_base + (5.0 if louder else 0.0), 0.02)


func set_volumes(mv: float, sv: float) -> void:
	music_base = -15.0 + linear_to_db(maxf(mv, 0.001))
	sfx_db = linear_to_db(maxf(sv, 0.001))
	sfx_on = sv > 0.01
	set_music(mv > 0.01)


# ------------------------------------------------------------------ outils de synthèse

func _wav(s: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w


func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	b.fill(0.0)
	return b


func _tone(b: PackedFloat32Array, start: float, dur: float, freq: float, amp: float, decay: float, harm := [1.0]) -> void:
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	for i in n:
		var j := i0 + i
		if j < 0 or j >= b.size():
			continue
		var t := float(i) / RATE
		var env := exp(-t * decay) * minf(1.0, t * 300.0)
		if t > 0.05 and env < 0.003:
			break
		var v := 0.0
		for h in harm.size():
			v += sin(TAU * freq * (h + 1) * t) * float(harm[h])
		b[j] += v * amp * env


func _noise(b: PackedFloat32Array, start: float, dur: float, amp: float, decay: float, bright := 0.8) -> void:
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	var prev := 0.0
	for i in n:
		var j := i0 + i
		if j < 0 or j >= b.size():
			continue
		var t := float(i) / RATE
		var x := randf_range(-1.0, 1.0)
		var hp := x - prev * bright          # filtre passe-haut grossier
		prev = x
		b[j] += hp * amp * exp(-t * decay)


func _midi(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)


# ------------------------------------------------------------------ bruitages

func _clink() -> PackedFloat32Array:
	var b := _buf(0.35)
	_tone(b, 0.0, 0.35, 2600.0, 0.25, 14.0, [1.0, 0.0, 0.3])
	_tone(b, 0.005, 0.3, 3900.0, 0.15, 18.0)
	return b


func _cash() -> PackedFloat32Array:
	var b := _buf(0.7)
	_noise(b, 0.0, 0.05, 0.4, 60.0)
	_tone(b, 0.04, 0.65, 1320.0, 0.25, 5.0, [1.0, 0.4, 0.2])
	_tone(b, 0.04, 0.65, 1980.0, 0.18, 6.0)
	return b


func _siren() -> PackedFloat32Array:
	var b := _buf(2.4)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := 650.0 + 280.0 * sin(TAU * t / 1.2 - PI / 2.0)
		ph += TAU * f / RATE
		var v := sin(ph) + 0.3 * sin(ph * 2.0)
		b[i] = v * 0.22 * minf(1.0, t * 8.0) * minf(1.0, (2.4 - t) * 4.0)
	return b


func _brake() -> PackedFloat32Array:
	var b := _buf(0.9)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := 1750.0 + 120.0 * sin(TAU * 31.0 * t) + randf_range(-60.0, 60.0)
		ph += TAU * f / RATE
		b[i] = (sin(ph) * 0.18 + randf_range(-0.08, 0.08)) * minf(1.0, t * 20.0) * (1.0 - t / 0.9)
	return b


func _burst() -> PackedFloat32Array:
	# rafale de Thompson : 11 coups
	var b := _buf(0.95)
	for k in 11:
		var st := k * 0.075 + randf_range(0.0, 0.01)
		_noise(b, st, 0.07, 0.55, 55.0, 0.3)
		_tone(b, st, 0.06, 95.0, 0.5, 45.0)
	return b


func _glass() -> PackedFloat32Array:
	var b := _buf(0.8)
	_noise(b, 0.0, 0.5, 0.35, 9.0, 0.95)
	for k in 9:
		_tone(b, randf_range(0.0, 0.4), 0.25, randf_range(2500.0, 5200.0), 0.08, 16.0)
	return b


func _horn() -> PackedFloat32Array:
	# « a-ouuu-ga » des klaxons à manivelle
	var b := _buf(0.7)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := 220.0 + 180.0 * clampf(t / 0.25, 0.0, 1.0) - 60.0 * clampf((t - 0.45) / 0.25, 0.0, 1.0)
		ph += TAU * f / RATE
		var sq := 1.0 if sin(ph) > 0.0 else -1.0
		b[i] = (sq * 0.12 + sin(ph * 2.0) * 0.08) * minf(1.0, t * 30.0) * minf(1.0, (0.7 - t) * 10.0)
	return b


# ------------------------------------------------------------------ la musique : jazz swing de gramophone

func _jazz() -> PackedFloat32Array:
	var bpm := 132.0
	var beat := 60.0 / bpm
	# 16 mesures : ii-V-I en do, puis un pont en fa
	var chords := [
		[50, [53, 57, 60, 64]], [55, [53, 57, 59, 64]], [48, [52, 55, 59, 62]], [57, [55, 61, 64, 67]],
		[50, [53, 57, 60, 64]], [55, [53, 57, 59, 64]], [48, [52, 55, 57, 60]], [48, [52, 55, 57, 60]],
		[53, [57, 60, 64, 65]], [53, [56, 60, 62, 65]], [52, [55, 59, 62, 64]], [57, [55, 61, 64, 67]],
		[50, [53, 57, 60, 64]], [55, [53, 57, 59, 65]], [48, [52, 55, 57, 60]], [55, [53, 57, 59, 62]],
	]
	var total := chords.size() * 4 * beat
	var b := _buf(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1930
	var swing := beat * 0.66
	for bar in chords.size():
		var root: int = chords[bar][0]
		var tones: Array = chords[bar][1]
		var next_root: int = chords[(bar + 1) % chords.size()][0]
		var t0 := bar * 4 * beat
		# contrebasse qui « marche »
		var walk := [root, root + 4 if tones[1] - root == 4 or tones[1] - root == 16 else root + 3, root + 7, next_root + (1 if rng.randf() < 0.5 else -1)]
		for q in 4:
			_tone(b, t0 + q * beat, beat * 0.95, _midi(float(walk[q]) - 12.0), 0.28, 4.5, [1.0, 0.45, 0.15])
		# piano : accords sur le 2 et le « et » du 4 (charleston)
		for hit in [beat, 3 * beat + swing]:
			for n in tones:
				_tone(b, t0 + hit, beat * 1.2, _midi(float(n)), 0.055, 5.5, [1.0, 0.35, 0.12])
		# mélodie improvisée sur les notes de l'accord
		for e in 8:
			if rng.randf() < 0.42:
				var at := t0 + int(e / 2) * beat + (swing if e % 2 == 1 else 0.0)
				var pitch: int = int(tones[rng.randi() % tones.size()]) + 12 + (12 if rng.randf() < 0.25 else 0)
				_tone(b, at, beat * 0.7, _midi(float(pitch)), 0.07, 6.0, [1.0, 0.3, 0.1])
		# batterie aux balais : ride « ding, ding-da ding », caisse claire sur 2 et 4, grosse caisse feutrée
		for q2 in 4:
			_noise(b, t0 + q2 * beat, 0.25, 0.05, 14.0, 0.95)
			if q2 % 2 == 1:
				_noise(b, t0 + q2 * beat + swing, 0.12, 0.035, 20.0, 0.95)
				_noise(b, t0 + q2 * beat, 0.2, 0.06, 12.0, 0.5)
			_tone(b, t0 + q2 * beat, 0.15, 58.0, 0.12, 25.0)
	# souffle et craquements du disque
	for i in b.size():
		b[i] += randf_range(-0.006, 0.006)
		if randf() < 0.0004:
			b[i] += randf_range(-0.25, 0.25)
	var peak := 0.001
	for v in b:
		peak = maxf(peak, absf(v))
	var g := 0.8 / peak
	for i2 in b.size():
		b[i2] *= g
	return b


# ------------------------------------------------------------------ ambiance : brouhaha du bar et bruit de la rue

func set_ambience(crowd_level: float, street_level: float, delta: float) -> void:
	# niveaux de 0 à 1, lissés ; coupés avec les bruitages
	var k := minf(1.0, delta * 2.0)
	var cdb := -60.0 if crowd_level <= 0.01 or not sfx_on else linear_to_db(crowd_level) - 10.0 + sfx_db
	var sdb := -60.0 if street_level <= 0.01 or not sfx_on else linear_to_db(street_level) - 16.0 + sfx_db
	crowd.volume_db = lerpf(crowd.volume_db, cdb, k)
	street.volume_db = lerpf(street.volume_db, sdb, k)


func _crowd() -> PackedFloat32Array:
	# brouhaha : plusieurs « voix » faites de formants modulés au rythme des syllabes, et des rires
	var dur := 4.0
	var b := _buf(dur)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for v in 7:
		var f1 := rng.randf_range(260.0, 700.0)
		var f2 := f1 * rng.randf_range(1.6, 2.6)
		var syl := rng.randf_range(3.5, 6.0)
		var ph := rng.randf() * TAU
		var amp := rng.randf_range(0.04, 0.08)
		var talk_start := rng.randf_range(0.0, 2.0)
		for i in b.size():
			var t := float(i) / RATE
			var tt := fmod(t + talk_start, dur)
			var phrase := 1.0 if fmod(tt, 3.0) < 2.2 else 0.0
			var env := maxf(0.0, sin(TAU * syl * t + ph)) * phrase
			var pitch := 1.0 + 0.08 * sin(TAU * 0.7 * t + ph)
			b[i] += (sin(TAU * f1 * pitch * t) + 0.5 * sin(TAU * f2 * pitch * t)) * env * amp
	for i2 in b.size():
		b[i2] += randf_range(-0.03, 0.03)
	for k in 3:
		_tone(b, rng.randf_range(0.2, 3.5), 0.3, rng.randf_range(2400.0, 3600.0), 0.05, 14.0)
	_normalize(b, 0.6)
	return b


func _street() -> PackedFloat32Array:
	# rumeur de la ville : grondement grave et lointain, filtré
	var b := _buf(5.0)
	var lp := 0.0
	var lp2 := 0.0
	for i in b.size():
		lp += (randf_range(-1.0, 1.0) - lp) * 0.02
		lp2 += (lp - lp2) * 0.05
		var t := float(i) / RATE
		b[i] = lp2 * 6.0 + sin(TAU * 48.0 * t) * 0.02 * (0.6 + 0.4 * sin(TAU * 0.3 * t))
	_normalize(b, 0.5)
	return b


func _engine() -> PackedFloat32Array:
	# une voiture qui passe : moteur qui monte puis s'éloigne
	var b := _buf(2.4)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := 55.0 + 30.0 * sin(PI * t / 2.4)
		ph += TAU * f / RATE
		var saw := fmod(ph / TAU, 1.0) * 2.0 - 1.0
		var env := sin(PI * t / 2.4)
		b[i] = (saw * 0.25 + sin(ph * 2.0) * 0.15 + randf_range(-0.08, 0.08)) * env * env
	return b


func _chime() -> PackedFloat32Array:
	# indicatif de la radio : trois notes de carillon
	var b := _buf(1.6)
	var notes := [392.0, 659.25, 523.25]
	for i in notes.size():
		_tone(b, i * 0.32, 1.0, notes[i], 0.22, 3.5, [1.0, 0.5, 0.25, 0.12])
	return b


func _normalize(b: PackedFloat32Array, target: float) -> void:
	var peak := 0.001
	for v in b:
		peak = maxf(peak, absf(v))
	var g := target / peak
	for i in b.size():
		b[i] *= g


# ------------------------------------------------------------------ la radio : le journal du matin lu à l'antenne (synthèse vocale)

func radio(text: String) -> void:
	if not radio_on or not sfx_on:
		return
	play("chime", -4.0)
	if _voice == "":
		var voices := DisplayServer.tts_get_voices_for_language("fr")
		if voices.is_empty():
			return
		_voice = voices[0]
	var t := get_tree().create_timer(1.4)
	t.timeout.connect(func(): DisplayServer.tts_speak(text, _voice, int(clampf(db_to_linear(sfx_db), 0.0, 1.0) * 80.0), 0.9, 0.95))


func radio_stop() -> void:
	if DisplayServer.tts_is_speaking():
		DisplayServer.tts_stop()


# ------------------------------------------------------------------ musique d'époque : plusieurs disques selon les années, juke-box

const TRACKS := {
	"stomp":  {"nom": "« Maxwell Street Stomp » — hot jazz", "de": 1930, "a": 1938},
	"blues":  {"nom": "« Lake Shore Blues » — blues lent", "de": 1930, "a": 1970},
	"swing":  {"nom": "« State Street Swing » — big band", "de": 1936, "a": 1970},
	"boogie": {"nom": "« Rationing Boogie » — boogie-woogie", "de": 1940, "a": 1970},
	"twist":  {"nom": "« West Side Twist » — twist", "de": 1960, "a": 1970},
}
var tracks := {}
var current := ""
var year := 1930


func _gen_tracks() -> void:
	tracks["stomp"] = _wav(_jazz())
	tracks["blues"] = _wav(_blues())
	tracks["swing"] = _wav(_swing())
	tracks["boogie"] = _wav(_boogie())
	tracks["twist"] = _wav(_twist())


func set_year(y: int) -> void:
	if y == year and current != "":
		return
	year = y
	if current == "" or not _in_era(current):
		next_track()


func _in_era(id: String) -> bool:
	return year >= int(TRACKS[id]["de"]) and year <= int(TRACKS[id]["a"])


func next_track() -> void:
	var pool := []
	for id in TRACKS:
		if _in_era(id) and id != current:
			pool.append(id)
	if pool.is_empty():
		pool = ["stomp"]
	current = pool[randi() % pool.size()]
	music.stream = tracks[current]
	if music_on:
		music.play()


func play_track(id: String) -> void:
	if not TRACKS.has(id) or not tracks.has(id):
		return
	current = id
	music.stream = tracks[current]
	if music_on:
		music.play()


func track_name() -> String:
	return String(TRACKS[current]["nom"]) if TRACKS.has(current) else ""


func _on_music_end() -> void:
	if music_on:
		# deux fois sur trois on rejoue le même disque, sinon on change
		if randf() < 0.35:
			next_track()
		else:
			music.play()


func _blues() -> PackedFloat32Array:
	var beat := 60.0 / 74.0
	var trip := beat / 3.0
	var prog := [53, 58, 53, 53, 58, 58, 53, 53, 60, 58, 53, 60]       # fa, si bémol, do : blues en douze mesures
	var b := _buf(prog.size() * 4 * beat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	var scale := [0, 3, 5, 6, 7, 10, 12]
	for bar in prog.size():
		var root: int = prog[bar]
		var t0 := bar * 4 * beat
		for q in 4:
			var bass: int = root + [0, 4, 7, 9][q] - 24
			_tone(b, t0 + q * beat, beat * 0.66, _midi(float(bass)), 0.26, 3.5, [1.0, 0.5, 0.2])
			_tone(b, t0 + q * beat + 2 * trip, trip, _midi(float(bass)), 0.12, 6.0, [1.0, 0.5, 0.2])
		for n in [4, 7, 10]:
			_tone(b, t0 + beat, beat * 1.6, _midi(float(root + n)), 0.05, 2.5, [1.0, 0.4, 0.15])
			_tone(b, t0 + 3 * beat, beat * 1.6, _midi(float(root + n)), 0.045, 2.5, [1.0, 0.4, 0.15])
		for e in 6:
			if rng.randf() < 0.45:
				var p: int = 53 + 12 + int(scale[rng.randi() % scale.size()])
				_tone(b, t0 + e * 2 * trip + (trip if e % 2 == 1 else 0.0), beat * 0.9, _midi(float(p)), 0.08, 3.0, [1.0, 0.6, 0.3, 0.15])
		for q2 in 4:
			_noise(b, t0 + q2 * beat, 0.3, 0.035, 10.0, 0.95)
			if q2 % 2 == 1:
				_noise(b, t0 + q2 * beat, 0.2, 0.05, 12.0, 0.5)
	_crackle(b)
	_normalize(b, 0.8)
	return b


func _swing() -> PackedFloat32Array:
	var beat := 60.0 / 168.0
	var swing := beat * 0.66
	var chords := [[48, [52, 55, 57, 62]], [45, [48, 52, 55, 60]], [50, [53, 57, 60, 64]], [55, [53, 57, 59, 62]]]
	var bars := 16
	var b := _buf(bars * 4 * beat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1938
	var riff := [0, -1, 2, -1, 3, 2, 0, -1]       # la phrase des cuivres (indices dans l'accord, −1 = silence)
	for bar in bars:
		var ch: Array = chords[bar % chords.size()]
		var root: int = ch[0]
		var tones: Array = ch[1]
		var t0 := bar * 4 * beat
		for q in 4:
			_tone(b, t0 + q * beat, beat * 0.9, _midi(float(root - 12 + [0, 4, 7, 9][q])), 0.25, 4.0, [1.0, 0.45, 0.15])
			_tone(b, t0 + q * beat, 0.12, 60.0, 0.1, 25.0)
			_noise(b, t0 + q * beat, 0.25, 0.045, 12.0, 0.95)
			if q % 2 == 1:
				_noise(b, t0 + q * beat, 0.18, 0.055, 14.0, 0.55)
		# section de cuivres : riff à l'unisson, sur les temps et les contretemps « swingués »
		if bar % 4 != 3:
			for e in 8:
				var idx: int = riff[e]
				if idx < 0:
					continue
				var at := t0 + int(e / 2) * beat + (swing if e % 2 == 1 else 0.0)
				var n: int = int(tones[idx % tones.size()]) + 12
				_tone(b, at, beat * 0.55, _midi(float(n)), 0.09, 5.0, [1.0, 0.7, 0.5, 0.35, 0.2])
				_tone(b, at, beat * 0.55, _midi(float(n - 12)), 0.05, 5.0, [1.0, 0.7, 0.5, 0.3])
		else:
			for n2 in tones:
				_tone(b, t0 + swing, beat * 2.5, _midi(float(n2) + 12.0), 0.05, 1.8, [1.0, 0.7, 0.5, 0.3])
		# clarinette qui improvise par-dessus
		for e2 in 8:
			if rng.randf() < 0.3:
				var at2 := t0 + int(e2 / 2) * beat + (swing if e2 % 2 == 1 else 0.0)
				_tone(b, at2, beat * 0.5, _midi(float(int(tones[rng.randi() % tones.size()]) + 24)), 0.045, 6.0, [1.0, 0.1, 0.4, 0.05])
	_crackle(b)
	_normalize(b, 0.8)
	return b


func _boogie() -> PackedFloat32Array:
	var beat := 60.0 / 150.0
	var prog := [43, 43, 43, 43, 48, 48, 43, 43, 50, 48, 43, 50]        # sol, do, ré
	var walk := [0, 4, 7, 9, 10, 9, 7, 4]
	var b := _buf(prog.size() * 4 * beat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1942
	for bar in prog.size():
		var root: int = prog[bar]
		var t0 := bar * 4 * beat
		for e in 8:
			var at := t0 + int(e / 2) * beat + (beat * 0.62 if e % 2 == 1 else 0.0)
			_tone(b, at, beat * 0.45, _midi(float(root + walk[e])), 0.2, 5.0, [1.0, 0.5, 0.25, 0.1])
		for hit in 4:
			if rng.randf() < 0.7:
				for n in [4, 7, 10]:
					_tone(b, t0 + hit * beat + beat * 0.62, beat * 0.3, _midi(float(root + 24 + n)), 0.04, 7.0, [1.0, 0.4, 0.2])
			_noise(b, t0 + hit * beat, 0.15, 0.03, 18.0, 0.9)
		if rng.randf() < 0.5:
			for tr in 6:
				_tone(b, t0 + 2 * beat + tr * beat / 6.0, beat / 6.0, _midi(float(root + 24 + (7 if tr % 2 == 0 else 10))), 0.05, 8.0, [1.0, 0.3])
	_crackle(b)
	_normalize(b, 0.8)
	return b


func _twist() -> PackedFloat32Array:
	# twist des années 60 : batterie appuyée, basse sautillante, guitare en accords et orgue
	var beat := 60.0 / 160.0
	var prog := [48, 48, 53, 53, 55, 53, 48, 55, 48, 48, 53, 53, 55, 53, 48, 48]     # do, fa, sol
	var b := _buf(prog.size() * 4 * beat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1961
	for bar in prog.size():
		var root: int = prog[bar]
		var t0 := bar * 4 * beat
		for e in 8:
			var at := t0 + e * beat * 0.5
			var n: int = root - 12 + [0, 0, 7, 7, 9, 9, 7, 4][e]
			_tone(b, at, beat * 0.4, _midi(float(n)), 0.22, 6.0, [1.0, 0.6, 0.2])
		for hit in 4:
			_noise(b, t0 + hit * beat, 0.08, 0.05 if hit % 2 == 1 else 0.03, 25.0, 0.9)
			for k in 2:
				_noise(b, t0 + hit * beat + k * beat * 0.5, 0.03, 0.015, 60.0, 1.0)
			for nn in [0, 4, 7]:
				_tone(b, t0 + hit * beat + beat * 0.5, beat * 0.22, _midi(float(root + 12 + nn)), 0.035, 9.0, [1.0, 0.5, 0.3, 0.2])
		if rng.randf() < 0.6:
			for o in 4:
				_tone(b, t0 + o * beat, beat * 0.9, _midi(float(root + 24 + [0, 4, 7, 12][o])), 0.03, 1.5, [1.0, 0.0, 0.5, 0.0, 0.3])
	_crackle(b)
	_normalize(b, 0.8)
	return b


func _crackle(b: PackedFloat32Array) -> void:
	for i in b.size():
		b[i] += randf_range(-0.006, 0.006)
		if randf() < 0.0004:
			b[i] += randf_range(-0.25, 0.25)
