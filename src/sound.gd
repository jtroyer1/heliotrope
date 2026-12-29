class_name Sound
extends Node
## Everything you hear.
##
## One interface, two bodies. On the desktop Godot's own mixer plays the stems.
## In a browser without threads that mixer would share the main thread with the
## game and crackle, so there the page's own audio clock does the playing
## (web/audio.js) and this class only sends it notes.

# bpm, beats in the loop, stems
const SONGS := {
	"attract": [76.0, 32.0, ["all"]],
	"seed": [92.0, 64.0, ["bed", "body", "voice"]],
	"word": [112.0, 64.0, ["bed", "body", "voice"]],
	"pattern": [120.0, 64.0, ["bed", "body", "voice"]],
	"memory": [104.0, 64.0, ["bed", "body", "voice"]],
	"dream": [84.0, 48.0, ["bed", "body", "voice"]],
	"storm": [140.0, 64.0, ["bed", "body", "voice"]],
	"dawn": [126.0, 128.0, ["bed", "body", "voice"]],
	"unify": [104.0, 64.0, ["bed", "body", "voice"]],
	"mirage": [96.0, 60.0, ["bed", "body", "voice"]],
	"flattery": [118.0, 64.0, ["bed", "body", "voice"]],
	"plenty": [128.0, 64.0, ["bed", "body", "voice"]],
	"vanity": [92.0, 64.0, ["bed", "body", "voice"]],
	"wander": [112.0, 128.0, ["bed", "body", "voice"]],
	"together": [132.0, 64.0, ["bed"]],
	"over": [72.0, 28.0, ["all"]],
}
const LONG: Array[String] = ["applause", "bank", "bloom", "cannon", "coin", "collapse", "comet", "cue", "cue_done", "dot", "drain", "everyone", "extra", "fade", "fanfare", "faraway", "feather", "flare", "floor", "flyby", "founded", "hole", "hoop", "jackpot", "lanes", "levelup", "lid", "lock", "logo", "magnet", "moon", "omen", "push", "rain", "ramp_done", "ratchet", "sand", "save", "settle", "skill", "start", "static", "super", "swirl", "think", "thunder", "tilt", "total", "unroll", "unwind", "welcome"]
const SHORT: Array[String] = ["barrel", "belt", "boing", "bowl", "bump0", "bump1", "bump2", "clink", "combo", "creak", "drop", "flap", "fling", "flip_dn", "flip_up", "give", "glitch", "gold", "gulp", "heart", "home", "honest", "iris", "kickout", "knock", "knocker", "lane", "latch", "launch", "letter0", "letter1", "letter2", "letter3", "letter4", "lift", "look", "metal0", "metal1", "move", "nose", "ok", "orbit", "palm", "petal", "plank", "points", "pop", "pull", "rail", "ramp", "reset", "roll", "rubber", "signal", "slap", "sling", "slip", "spin", "spit", "spring", "sprout", "squeak", "stack", "stamp", "stone", "stool", "target", "throw", "thud", "tick", "trap", "twang", "warn", "waver", "whirl", "whoosh"]
const LOOPS: Array[String] = ["roll", "rail", "rain", "lift", "belt", "whirl", "bowl"]
const PANS := 5

var key := 2                        # semitones above C the current level sits
var scale: Array = [0, 3, 5, 7, 10]
var song := ""
var muted := false
var volume := 1.0
var talking := 0.0                  # seconds of speech left
var ready_ := false

var _js: JavaScriptObject = null
var _sfx := {}
var _voices := {}
var _songs := {}
var _pool: Array[AudioStreamPlayer] = []
var _born: Array[float] = []
var _dying: Array[float] = []        # decibels a second, while a sound is being let go
var _loops := {}
var _loop_goal := {}
var _mouth: AudioStreamPlayer
var _hushed: AudioStreamPlayer       # what it was saying when it had to say something else
var _decks: Array[AudioStreamPlayer] = []
var _deck_gain := [0.0, 0.0]
var _deck_goal := [0.0, 0.0]
var _deck_song := ["", ""]
var _deck_fade := [1.0, 1.0]
var _on := 0
var _stem := PackedFloat32Array([1.0, 0.0, 0.0])
var _stem_goal := PackedFloat32Array([1.0, 0.0, 0.0])
var _duck := 0.0
var _ducked := 0.0
var _ill := 0.0                      # how seasick the music is, 0 .. 1
var _ill_goal := 0.0
var _fx: Array[int] = []
var _clock := 0.0
var _t := 0.0
var _last := {}
var _queue: Array = []


func setup() -> void:
	if OS.has_feature("web"):
		_js = JavaScriptBridge.get_interface("HelioAudio")
		ready_ = true
		return
	_bus("Music", "Master")
	_bus("Voice", "Master")
	for side: Array in [["VoiceL", -0.6], ["VoiceR", 0.6]]:
		var lean := AudioEffectPanner.new()
		lean.pan = side[1]
		AudioServer.add_bus_effect(_bus(side[0], "Master"), lean)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.8
	lim.pre_gain_db = 0.0
	AudioServer.add_bus_effect(0, lim)
	for i in PANS:
		var n := _bus("Fx%d" % i, "Master")
		_fx.append(n)
		var p := AudioEffectPanner.new()
		p.pan = lerpf(-0.62, 0.62, i / float(PANS - 1))
		AudioServer.add_bus_effect(n, p)
	_fx.append(_bus("Loops", "Master"))
	for n in LONG: _sfx[n] = load("res://assets/audio/sfx/%s.ogg" % n)
	for n in SHORT: _sfx[n] = load("res://assets/audio/sfx/%s.wav" % n)
	for i in 26:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
		_born.append(-1.0)
		_dying.append(0.0)
	for n in LOOPS:
		if _sfx.get(n) == null: continue
		var p := AudioStreamPlayer.new()
		var s: AudioStream = _sfx[n]
		if s is AudioStreamWAV:
			s = s.duplicate()
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
		else:
			s.loop = true
		p.stream = s
		p.volume_db = -80.0
		p.bus = "Loops"
		add_child(p)
		_loops[n] = p
		_loop_goal[n] = [0.0, 1.0]
	for i in 2:
		_hushed = _mouth
		_mouth = AudioStreamPlayer.new()
		_mouth.bus = "Voice"
		add_child(_mouth)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_decks.append(p)
	ready_ = true


func _bus(n: String, to: String) -> int:
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, n)
	AudioServer.set_bus_send(i, to)
	return i


# ------------------------------------------------------------------------- notes
func tune(root: int, sc: Array) -> void:
	key = root % 12
	if key > 6: key -= 12
	scale = sc


## a plain sound. `x` is a place on the table, used for panning; `from` skips that much of the beginning
func hit(n: String, gain := 1.0, rate := 1.0, x := 0.0, from := 0.0) -> void:
	if muted or gain < 0.01 or not ready_:
		return
	# the same sound twice in one breath is one sound
	var now := _t
	if _last.has(n) and now - float(_last[n]) < 0.028:
		return
	_last[n] = now
	var pan := clampf(x / 6.0, -1.0, 1.0)
	if _js != null:
		_js.sfx(n, gain, rate, pan, from)
		return
	var s: AudioStream = _sfx.get(n)
	if s == null:
		return
	var best := 0
	for i in _pool.size():
		if not _pool[i].playing:
			best = i
			break
		if _born[i] < _born[best]: best = i
	var p := _pool[best]
	_born[best] = now
	_dying[best] = 0.0
	p.stream = s
	p.pitch_scale = clampf(rate, 0.25, 4.0)
	p.volume_db = linear_to_db(gain)
	p.bus = "Fx%d" % int(round((pan + 1.0) * 0.5 * (PANS - 1)))
	p.play(from)


## a sound that belongs to the music: moved into the key of the hour
func ring(n: String, semis := 0.0, gain := 1.0, x := 0.0, from := 0.0) -> void:
	hit(n, gain, pow(2.0, (key + semis) / 12.0), x, from)


## A high key plays a sound faster and a low one slower. For a sound with one great moment,
## `peak` seconds in: how long to wait and how much to skip, so that it still lands on time.
func lead(peak: float) -> Vector2:
	var r := pow(2.0, key / 12.0)
	return Vector2(maxf(peak - peak / r, 0.0), maxf(peak - peak * r, 0.0))


## the d-th note of the current scale, any octave
func degree(d: int) -> float:
	var n := scale.size()
	var o := floori(d / float(n))
	return float(scale[d - o * n]) + 12.0 * o


## whatever is still ringing dies away in one breath, so the next thing can be heard
func still(secs := 0.35) -> void:
	if _js != null:
		_js.still(secs)
		return
	for i in _pool.size():
		if _pool[i].playing: _dying[i] = 60.0 / secs


func loop(n: String, gain: float, rate := 1.0) -> void:
	if muted: gain = 0.0
	if _js != null:
		_js.loop(n, gain, rate)
		return
	if _loop_goal.has(n):
		_loop_goal[n] = [gain, rate]


# ------------------------------------------------------------------------- speech
## returns how long it will talk. `side` is who is talking: -1 the left of the table, 1 the right
func say(n: String, urgent := false, side := 0) -> float:
	if not ready_:
		return 0.0
	if talking > 0.15 and not urgent:
		if _queue.size() < 2: _queue.append(n)
		return 0.0
	_queue.clear()
	var d := 1.6
	if _js != null:
		d = float(_js.say(n, 0.0 if muted else 1.0, side * 0.6))
	else:
		if not _voices.has(n):
			_voices[n] = load("res://assets/audio/voice/%s.ogg" % n)
		if _voices[n] == null:
			return 0.0
		var other := _hushed
		_hushed = _mouth
		_mouth = other
		_mouth.stream = _voices[n]
		_mouth.bus = ["VoiceL", "Voice", "VoiceR"][side + 1]
		_mouth.volume_db = -80.0 if muted else 3.0
		_mouth.play()
		d = _voices[n].get_length()
	talking = maxf(d - 0.55, 0.4)
	return d


# -------------------------------------------------------------------------- music
func _stream(n: String) -> AudioStream:
	if _songs.has(n):
		return _songs[n]
	var st: Array = SONGS[n][2]
	var out: AudioStream
	if st.size() == 1:
		out = load("res://assets/audio/music/%s_%s.ogg" % [n, st[0]])
		out.set("loop", n != "over")
	else:
		# by name, because the engine in the browser is built without it
		out = ClassDB.instantiate("AudioStreamSynchronized")
		out.set("stream_count", st.size())
		for i in st.size():
			var o: AudioStream = load("res://assets/audio/music/%s_%s.ogg" % [n, st[i]])
			o.set("loop", true)
			out.call("set_sync_stream", i, o)
			out.call("set_sync_stream_volume", i, -60.0)
	_songs[n] = out
	return out


func play(n: String, fade := 0.8) -> void:
	if n == song:
		return
	song = n
	_clock = 0.0
	if _js != null:
		_js.music(n, fade)
		return
	_deck_goal[_on] = 0.0
	_deck_fade[_on] = fade
	_on = 1 - _on
	_deck_song[_on] = n
	_deck_goal[_on] = 1.0 if n != "" else 0.0
	_deck_gain[_on] = 0.0 if fade > 0.05 else 1.0
	_deck_fade[_on] = maxf(fade, 0.01)
	if n == "":
		_decks[_on].stop()
		return
	_decks[_on].stream = _stream(n)
	_apply_stems(true)
	_decks[_on].play()


## fetch the next hour's music before it is wanted
func expect(n: String) -> void:
	if _js != null:
		_js.expect(n)


## how much of the band is playing: bed, body, voice
func stems(bed: float, body: float, voice: float) -> void:
	_stem_goal = PackedFloat32Array([bed, body, voice])
	if _js != null:
		_js.stems(bed, body, voice)


## the music goes slowly in and out of tune, because something underneath it is wrong
func bend(amount: float) -> void:
	if is_equal_approx(amount, _ill_goal): return
	_ill_goal = amount
	if _js != null:
		_js.bend(amount)


func _apply_stems(snap := false) -> void:
	var s := _decks[_on].stream
	if s != null and s.has_method("set_sync_stream_volume"):
		for i in 3:
			if snap: _stem[i] = _stem_goal[i]
			s.call("set_sync_stream_volume", i, linear_to_db(maxf(_stem[i], 0.0011)))


func set_muted(m: bool) -> void:
	muted = m
	if _js != null:
		_js.mute(m)
	else:
		AudioServer.set_bus_mute(0, m)


func pause(p: bool) -> void:
	if _js != null:
		_js.pause(p)
	else:
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), p)


## beats since the song began, counted from the sound itself
func beat() -> float:
	if song == "":
		return _t * 1.2
	return _clock * float(SONGS[song][0]) / 60.0


func pulse() -> float:
	var b := beat()
	return pow(1.0 - (b - floorf(b)), 2.6)


func update(delta: float) -> void:
	_t += delta
	if not ready_:
		return
	if talking > 0.0:
		talking -= delta
		if talking <= 0.0 and not _queue.is_empty():
			say(_queue.pop_front())
	# keep our idea of the beat glued to what the speakers are doing
	_clock += delta
	var pos := -1.0
	if song != "":
		if _js != null:
			pos = float(_js.pos())
		elif _decks[_on].playing:
			pos = _decks[_on].get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	if pos >= 0.0:
		var L := float(SONGS[song][1]) * 60.0 / float(SONGS[song][0])
		var err := fposmod(pos - _clock + L * 0.5, L) - L * 0.5
		_clock += err if absf(err) > 0.12 else err * minf(delta * 4.0, 1.0)
	if _js != null:
		return
	_duck = lerpf(_duck, 1.0 if talking > 0.0 else 0.0, 1.0 - exp(-delta * (14.0 if talking > 0.0 else 3.0)))
	if _hushed.playing:
		_hushed.volume_db -= delta * 500.0
		if _hushed.volume_db < -50.0: _hushed.stop()
	# when it speaks, everything else steps back
	if absf(_duck - _ducked) > 0.002:
		_ducked = _duck
		for b in _fx: AudioServer.set_bus_volume_db(b, linear_to_db(1.0 - 0.45 * _duck))
	for i in 3:
		_stem[i] = move_toward(_stem[i], _stem_goal[i], delta * 0.8)
	_apply_stems()
	if _ill > 0.0 or _ill_goal > 0.0:
		_ill = move_toward(_ill, _ill_goal, delta * 0.7)
		for i in 2: _decks[i].pitch_scale = 1.0 + 0.036 * _ill * sin(_t * 3.4)
	for i in 2:
		_deck_gain[i] = move_toward(_deck_gain[i], _deck_goal[i], delta / _deck_fade[i])
		_decks[i].volume_db = linear_to_db(maxf(_deck_gain[i] * (1.0 - 0.52 * _duck), 0.0011)) - 1.0
		if _deck_goal[i] == 0.0 and _deck_gain[i] == 0.0 and _decks[i].playing:
			_decks[i].stop()
	for i in _pool.size():
		if _dying[i] <= 0.0: continue
		_pool[i].volume_db -= _dying[i] * delta
		if _pool[i].volume_db < -60.0 or not _pool[i].playing:
			_pool[i].stop()
			_dying[i] = 0.0
	for n: String in _loops:
		var p: AudioStreamPlayer = _loops[n]
		var g: Array = _loop_goal[n]
		var cur := db_to_linear(p.volume_db)
		cur = lerpf(cur, g[0], 1.0 - exp(-delta * 18.0))
		p.volume_db = linear_to_db(maxf(cur, 0.0001))
		p.pitch_scale = clampf(lerpf(p.pitch_scale, g[1], 0.3), 0.3, 3.0)
		if cur > 0.002 and not p.playing: p.play()
		elif cur <= 0.002 and p.playing: p.stop()
