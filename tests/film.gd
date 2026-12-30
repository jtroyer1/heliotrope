extends SceneTree
## Films a stretch of a real game: one that plays by itself, or one that is set up for the camera.
##
##   godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1920x1080 --script tests/film.gd -- \
##         --test hour=3 seed=4 from=12 to=20                    (hour=0 is the title)
##
## The game up to `from` is stepped without drawing, so only the shot is slow. The film has a few
## frames in front, from before the camera ran; the line CLIP says how many.
##   to=T or secs=S             how long. S counts seconds of film, which are longer when it is slow
##   auto=0                     nobody plays
##   do=8:hear,9.2:tell         what happens at which time of the game (tests/stagehand.gd)
##   slow=0:1,1.2:0.25,2:1      from that second of the film on, the game runs at this speed
##   lead=S tail=S              that much more sound at both ends, with nothing to see
##   music=0 voice=off          leaves them out (somebody else will put them underneath). Then the lamps
##   beat=16 or 16/-1           beat as if the song were just there (and the next song there)
## Where to look from:
##   cam=game|low|face          one of the game's own seats
##   near=x,y,away,down,round,z,roll   a place on the table, from that far, looking down by so many degrees.
##   "near=…>…"                 from the first to the second while it films (ease=0: at an even pace)
##   follow=1                   x and y count from the ball        lens=40>30   how wide it sees
## What is written over it:
##   words=all|both|card|glass|none   (both: the name of the hour and the display, but no small print)
##   logo=1                     the name of the game, without the buttons
##   pick=N  on the title, browse to hour N              touch=1  as if held in the hands
##   voice=NAME                 it says this at the beginning
## And before any of that:
##   scout=1                    draws nothing, plays to `to` and lists what happened when
##   log=1                      lists what happened, in seconds of film, every sound and every word
##   still=x at=3,4.5           pictures instead of a film, at these times of the game: x_0.png, x_1.png
##   every=4                    only every fourth picture (with --fixed-fps 15)

const Stagehand = preload("res://tests/stagehand.gd")
const DT := 1.0 / 60.0

var a := {"hour": "0", "seed": "1", "from": "0", "auto": "1", "cam": "game", "words": "all", "do": "", "every": "1", "lead": "0", "tail": "0"}
var main: Node
var g: Game
var t := 0.0                          # in the game
var film := 0.0                       # on the film
var secs := 8.0
var todo := []
var slow := []
var path := []                        # where the camera is, from the first place to the last
var lens := PackedFloat64Array()
var _at := Vector3.INF                # the ball, for somebody who follows it with their eyes
var _heard := {}
var _read := 0
var _said: Array = [null, 0.0]
var _song := ""


## the words, without anything to press
class Quiet extends Hud:
	func _pause_button() -> void: pass


## the name, and nothing else
class Logo extends Title:
	func _draw() -> void:
		var al := smoothstep(0.0, 1.0, show_) * (1.0 - veil)
		if al <= 0.0: return
		var px := minf(200.0 * size.x * 0.66 / _width(hud.deco, 200.0), size.y * 0.24)
		var at := Vector2((size.x - _width(hud.deco, px)) * 0.5, size.y * 0.80)
		_logo(hud.deco, at, px, al)
		_mid(hud.text, Vector2(size.x * 0.5, at.y + size.y * 0.075), "A pinball machine that is waking up.", size.y * 0.031, Color(1.0, 0.97, 0.92, 0.95 * al))


func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var at := s.find("=")
		if at > 0 and not s.begins_with("--"): a[s.left(at)] = s.substr(at + 1)
	_go()


func _pairs(s: String) -> Array:
	return Array(s.split(",", false)).map(func(e: String) -> Array: return [float(e.get_slice(":", 0)), e.substr(e.find(":") + 1)])


# ----------------------------------------------------------------------- the game
func _step(dt := DT) -> void:
	for e: Array in todo:
		if e[0] >= 0.0 and t >= e[0]:
			e[0] = -1.0
			Stagehand.act(g, e[1])
	if t < float(a.get("save", "0")): g.save_for(2.0)
	if a.get("music", "1") == "0" and main.snd.song != "":
		# the song is somewhere else, and only the lamps go on hearing it
		for d: AudioStreamPlayer in main.snd._decks: d.stop()
		if _song == "": _song = main.snd.song
		var at := (a.get("beat", "0") as String).split_floats("/")
		main.snd._clock = film + at[0 if main.snd.song == _song else -1] * 60.0 / float(Sound.SONGS[main.snd.song][0]) - dt
	main._process(dt)
	if a.get("voice", "") == "off":
		for b in main.snd._fx: AudioServer.set_bus_volume_db(b, 0.0)          # nor does anybody step back for it
	t += dt


func _speed() -> float:
	var v := 1.0
	for s: Array in slow:
		if film < s[0]: break
		v = lerpf(v, float(s[1]), 1.0 if s[0] <= 0.0 else smoothstep(0.0, 0.16, film - s[0]))
	return v


func _go() -> void:
	await process_frame
	seed(int(a.seed))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_quiet()
	while not main.up: await process_frame
	main.set_process(false)
	g = main.game
	todo = _pairs(a.do)
	slow = _pairs(a.get("slow", ""))
	for p: String in (a.get("near", "") as String).split(">", false): path.append(p.split_floats(","))
	lens = (a.get("lens", "") as String).split_floats(">", false)
	secs = float(a.secs) if a.has("secs") else float(a.get("to", "8")) - float(a.from)
	if int(a.hour) > 0:
		g.auto = a.auto != "0"
		g.start(int(a.hour) - 1)
	elif a.has("pick"):                 # the title, browsing the hours
		g.title_pick(int(a.pick) - 1)
	g.rng.seed = int(a.seed)
	g.pilot._rng.seed = int(a.seed)
	if a.has("scout"):
		_scout()
		return
	main.hud.help = 0.0
	main.hud.touch = a.has("touch")
	var lead := float(a.lead)
	while t < float(a.from) - lead * _speed(): _step()
	# whatever was struck while nobody was filming is not heard
	for p in main.snd._pool: p.stop()
	main.snd._mouth.stop()
	main.snd.talking = 0.0
	_said = [main.snd._mouth.stream, 0.0]
	if a.get("voice", "off") != "off": g.speak(a.voice, 3.4, 9)
	elif a.has("voice"):
		for b in ["Voice", "VoiceL", "VoiceR"]: AudioServer.set_bus_mute(AudioServer.get_bus_index(b), true)
	match a.cam:
		"low": main.stage.rig.sit(CameraRig.Seat.LOW)
		"face": main.stage.rig.sit(CameraRig.Seat.FACE)
	if not path.is_empty(): main.stage.rig.sit(CameraRig.Seat.LOW)
	# nor does it begin before the photographs of this hour and the next one have been hung up
	var w: World = main.stage.world
	while w.near().any(func(l: int) -> bool: return Plates.OF.has(l) and not Plates.have(l, w.tall)):
		Plates.keep(w.near(), w.tall)
		await process_frame
	if a.has("still"):
		await _stills()
		return
	var each := int(a.every)
	var n := [roundi(lead * 60.0 / each), roundi(secs * 60.0 / each), roundi(float(a.tail) * 60.0 / each)]
	film = -n[0] * each * DT
	print("CLIP boot=%d lead=%d frames=%d tail=%d" % [Engine.get_process_frames(), n[0], n[1], n[2]])
	var duck: FileAccess = FileAccess.open(a.duck, FileAccess.WRITE) if a.has("duck") else null
	for part in 3:
		root.disable_3d = part != 1
		for i in n[part]:
			for j in each: _frame()
			if duck != null: duck.store_line("%.4f %.3f" % [film, main.snd._duck])
			await process_frame
	if duck != null: duck.close()
	quit()


func _frame() -> void:
	_camera(clampf(film / maxf(secs, 0.01), 0.0, 1.0))
	_step(DT * _speed())
	_look()
	film += DT
	if a.has("log"): _tell()


# --------------------------------------------------------------------- the camera
func _place(e: float) -> PackedFloat64Array:
	if path.size() == 1: return path[0]
	var u := e * (path.size() - 1)
	var i := mini(int(u), path.size() - 2)
	var p: PackedFloat64Array = path[i].duplicate()
	for k in p.size(): p[k] = lerpf(p[k], path[i + 1][k], u - i)
	return p


func _camera(k: float) -> void:
	var rig: CameraRig = main.stage.rig
	var e := k if a.get("ease", "1") == "0" else smoothstep(0.0, 1.0, k)
	if not lens.is_empty(): rig.cam.fov = lerpf(lens[0], lens[-1], e)
	if path.is_empty(): return
	var q := _place(e)
	var z: float = q[5] if q.size() > 5 else 0.3
	if a.has("follow") and not g.sim.balls.is_empty():
		var b: Sim.Ball = g.sim.balls[mini(int(a.get("ball", "0")), g.sim.balls.size() - 1)]
		var now := Vector3(b.p.x, b.p.y, b.z)
		_at = now if _at == Vector3.INF else _at.lerp(now, 1.0 - exp(-DT * float(a.follow) * 9.0))
		q[0] += _at.x
		q[1] += _at.y
		z += _at.z
	var turn := Basis(Vector3.UP, deg_to_rad(q[4] if q.size() > 4 else 0.0)) * Basis(Vector3.RIGHT, deg_to_rad(-q[3]))
	var tr := Transform3D(turn, Geo.w3(Vector2(q[0], q[1]), z) + turn.z * q[2])
	# somebody is holding it, and the floor shakes for them too
	var s := rig.shake * rig.shake * 0.35 * clampf(q[2] / 22.0, 0.25, 1.0)
	tr.origin += turn.x * (sin(film * 0.83) * 0.010 * q[2] + sin(t * 71.0) * s) + turn.y * (sin(film * 0.61 + 1.0) * 0.007 * q[2] + sin(t * 83.0 + 1.0) * s)
	var tip := deg_to_rad(q[6]) if q.size() > 6 else 0.0
	if rig.roll != tip: tr.basis = tr.basis.rotated(-tr.basis.z, tip - rig.roll)
	rig.override = tr
	rig.override_w = 1.0


## what is in the picture besides the machine
func _look() -> void:
	var rig: CameraRig = main.stage.rig
	var how: String = a.words
	main.glass.visible = how in ["all", "both", "glass"]
	main.hud.visible = how in ["all", "both", "card"]
	if how in ["both", "card"]:
		rig.away = 1.0
		main.hud.shade.visible = false
	main.title.visible = main.title.visible and (how == "all" or a.has("logo"))
	# from another seat, something of what is behind the table can be seen in other places
	if rig.seat == CameraRig.Seat.PLAY and path.is_empty(): return
	var w: World = main.stage.world
	for r: World.Wall in w.rects: r.leave_out(PackedVector2Array())
	# and the ring that nobody has thrown yet may lie so far outside that the wall cannot count that high
	var ring: Vector4 = w.quad_mat.get_shader_parameter("ring")
	if ring.z <= 0.0: w.quad_mat.set_shader_parameter("ring", Vector4(0.5, 0.5, -1.0, 0.0))


## (before it has been put together, so that nobody has to be told twice)
func _quiet() -> void:
	var h := Quiet.new()
	h.visible = false
	main.hud.add_sibling(h)
	main.hud.free()
	main.hud = h
	main.title.hud = h
	if not a.has("logo"): return
	var l := Logo.new()
	l.hud = h
	l.boot = 0.0
	main.title.add_sibling(l)
	main.title.free()
	main.title = l


# ------------------------------------------------------------------ without a film
func _tell() -> void:
	while _read < g.log_.size():
		print("AT %6.2f  game %6.2f  %s" % [film, t, g.log_[_read][1]])
		_read += 1
	for n: String in main.snd._last:
		if _heard.get(n, -1.0) != main.snd._last[n]:
			_heard[n] = main.snd._last[n]
			print("SND %6.2f  %s" % [film, n])
	var m: AudioStreamPlayer = main.snd._mouth
	var says: Array = [m.stream, main.snd.talking]
	if m.stream != null and (says[0] != _said[0] or says[1] > _said[1]):
		print("SAY %6.2f  %s" % [film, m.stream.resource_path.get_file().get_basename()])
	_said = says


func _stills() -> void:
	var k := 0
	for when: String in (a.get("at", str(float(a.from) + secs)) as String).split(","):
		while t < float(when): _frame()
		for i in 2:
			await process_frame
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%d.png" % [a.still, k])
		k += 1
	quit()


func _scout() -> void:
	var was := [-1, -1, -1, -1]
	while t < float(a.get("to", "60")):
		_step()
		var done := g.cue.done if g.cue else -1
		var now := [g.st, g.level, done, g.sim.balls.size()]
		if now != was:
			print("%6.2f  st=%s hour=%d cue=%d balls=%d field=%d combo=%d" % [t, Game.St.keys()[g.st], g.level + 1, done, g.sim.balls.size(), int(g.field), g.combo])
			was = now
	for e in g.log_: print("LOG ", e)
	quit()
