extends SceneTree
## Films a stretch of a real game played by the autopilot.
##
##   godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1920x1080 --script tests/film.gd -- \
##         --test hour=3 seed=4 from=12 to=20        (hour=0 is the title)
##
## The game up to `from` is stepped without drawing, so only the shot is slow.
## With scout=1 nothing is drawn at all: it plays to `to` and lists what happened when.
##   cam=game|low|face|sky|ball   where to look from      hud=0  hide the lettering
##   still=x.png  draw one picture at `to` instead of filming
##   still=x at=3,4.5,6  several: x_0.png, x_1.png ...
##   pick=N  on the title, browse to hour N              touch=1  as if held in the hands
##   rise=T  fill the flower at T      call=T:method      act=T:what   do something at T

var a := {"hour": "0", "seed": "1", "from": "0", "to": "8", "cam": "game", "hud": "1", "scout": "0", "voice": "1"}
var main: Node
var t := 0.0
var t0 := 0.0
const DT := 1.0 / 60.0


func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2 and not s.begins_with("--"): a[kv[0]] = kv[1]
	_go()


func _step() -> void:
	main._process(DT)
	t += DT
	var g: Game = main.game
	if a.has("rise") and t >= float(a.rise):
		a.erase("rise")
		g.field = 233.0
		g._full = true
	for what: String in ["call", "act"]:
		if a.has(what) and t >= float((a[what] as String).get_slice(":", 0)):
			var m := (a[what] as String).get_slice(":", 1)
			a.erase(what)
			if what == "call": g.call(m)
			else: main._act(m)


func _go() -> void:
	await process_frame
	seed(int(a.seed))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.up: await process_frame
	main.set_process(false)
	var g: Game = main.game
	if int(a.hour) > 0:
		g.auto = true
		g.start(int(a.hour) - 1)
	elif a.has("pick"):                 # the title, browsing the hours
		for i in int(a.pick) - 1: g.title_pick(1)
	g.rng.seed = int(a.seed)
	g.pilot._rng.seed = int(a.seed)
	if a.scout != "0":
		_scout(g)
		return
	main.hud.help = 0.0
	main.hud.touch = a.has("touch")
	while t < float(a.from): _step()
	# whatever was struck while nobody was filming is not heard
	for p in main.snd._pool: p.stop()
	main.snd._mouth.stop()
	main.snd.talking = 0.0
	if a.voice != "1": g.speak(a.voice, 3.4, 9)
	if a.hud == "0":
		main.hud.visible = false
		main.glass.visible = false
	match a.cam:
		"low": main.stage.rig.sit(CameraRig.Seat.LOW)
		"face": main.stage.rig.sit(CameraRig.Seat.FACE)
	t0 = t
	var n := roundi((float(a.to) - float(a.from)) * 60.0)
	if a.has("still") and a.has("at"):
		var k := 0
		for when: String in (a["at"] as String).split(","):
			while t < float(when):
				_step()
				_camera(clampf((t - t0) / maxf(float(a.to) - t0, 0.1), 0.0, 1.0))
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s_%d.png" % [a.still, k])
			k += 1
		quit()
		return
	if a.has("still"):
		for i in n:
			_step()
			_camera(float(i) / n)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a.still)
		quit()
		return
	print("CLIP boot=%d frames=%d" % [Engine.get_process_frames(), n])
	for i in n:
		_step()
		_camera(float(i) / n)
		await process_frame
	quit()


func _camera(k: float) -> void:
	if a.cam in ["game", "low", "face"]: return
	var rig: CameraRig = main.stage.rig
	var g: Game = main.game
	var from := Vector3.ZERO
	var at := Vector3.ZERO
	var e := smoothstep(0.0, 1.0, k)
	match a.cam:
		"sky":      # down from above
			from = Geo.w3(Vector2(0.4, 9.0 + 3.0 * e), 21.0 - 5.0 * e)
			at = Geo.w3(Vector2(0.4, 11.6 + 2.0 * e), 0.0)
		"ball":
			var f := g.focus()
			from = Geo.w3(Vector2(f.x * 0.5, f.y - 7.0), 6.4)
			at = Geo.w3(f, 0.2)
			if t - t0 < DT * 1.5: rig.override = Transform3D(Basis.IDENTITY, from).looking_at(at, Vector3.UP)
			var goal := Transform3D(Basis.IDENTITY, from).looking_at(at, Vector3.UP)
			rig.override = rig.override.interpolate_with(goal, 1.0 - exp(-DT * 5.0))
			rig.override_w = 1.0
			rig.cam.transform = rig.override
			return
	rig.override = Transform3D(Basis.IDENTITY, from).looking_at(at, Vector3.UP)
	rig.override_w = 1.0
	rig.cam.transform = rig.override


func _scout(g: Game) -> void:
	var was := [-1, -1, -1, -1, 0]
	while t < float(a.to):
		_step()
		var done := g.cue.done if g.cue else -1
		var now := [g.st, g.level, done, g.sim.balls.size(), 0]
		if now != was:
			print("%6.2f  st=%s hour=%d cue=%d balls=%d field=%d combo=%d" % [t, Game.St.keys()[g.st], g.level + 1, done, g.sim.balls.size(), int(g.field), g.combo])
			was = now
	for e in g.log_: print("LOG ", e)
	quit()
