extends SceneTree
## Plays the real game with hands you write down, and takes pictures on the way.
##   godot --path . --resolution 1600x900 --script tests/hands.gd -- --test hour=1 seed=1 \
##         do=1.5:pull+,2.6:pull-,6:left+,6.1:left- at=2.5,3,4 out=/tmp/x
## `do` presses (+) and lets go (-) of left, right and pull at game times (`6:fill` lights the whole flower, `6:won` ends the hour,
## in the last hour `6:come` brings somebody to the table and `6:gold` is a shot for yourself, and
## `6:eye` is a perfect shot up the nose and `6:lost` one straight between the flippers);
## `6:grow2` starts a part of the machine growing, `6:hear` opens its mouth, `6:tell` puts a ball in there,
## and in the second hour `6:give0` .. `6:give7` spell HELLO YOU;
## `log=1` lists what happened;
## `save=T` keeps lost balls coming back until T; `cam=low|face` sits somewhere else, and
## `near=x,y,distance,down` goes right up to one part of the table (`bare` takes the words away,
## and with `follow` x and y count from the ball).

var a := {"hour": "1", "seed": "1", "at": "3", "out": "", "do": "", "log": "0", "save": "0"}
var main: Node
const DT := 1.0 / 60.0


func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2 and not s.begins_with("--"): a[kv[0]] = kv[1]
	_go()


func _go() -> void:
	await process_frame
	seed(int(a.seed))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.up: await process_frame
	main.set_process(false)
	var g: Game = main.game
	g.auto = a.has("auto")
	g.start(int(a.hour) - 1)
	g.rng.seed = int(a.seed)
	g.pilot._rng.seed = int(a.seed)
	var todo := []
	for e in (a.do as String).split(",", false): todo.append([float(e.get_slice(":", 0)), e.get_slice(":", 1)])
	var t := 0.0
	var k := 0
	for w in (a.at as String).split(","):
		while t < float(w):
			for e: Array in todo:
				if e[0] >= 0.0 and t >= e[0]:
					e[0] = -1.0
					var what: String = e[1]
					if what == "fill": g.light(999)
					elif what == "won": g.rise(true)
					elif not g.cue and what in ["come", "gold", "sling"]: pass      # that hour is over
					elif what == "come":
						g.cue.met = true
						g.cue._love(Vector2(0, 8))
					elif what == "gold": g.cue._gold(Vector2(0, 8))
					elif what == "sling": g.cue._assist(0, g.cue.place(0))       # past the first one, to whichever is missing
					elif what.begins_with("see"):                # go and see that one, or the next one
						var i := int(what.substr(3)) if what.length() > 3 else (g.cue.seen as Array).find(false)
						g.cue._see(i, g.cue.place(i))
					elif what.begins_with("grow"): g.grow(int(what.substr(4)))       # a part of the machine (Growth)
					elif what == "up":                                               # over the middle of the flower, slowly
						for b in g.sim.balls:
							if b.mode == Sim.Mode.FREE and not b.aloft:
								b.p = Vector2(-1.8, 9.6)
								b.v = Vector2(9.0, 0.0)
								b.z = 0.0
								break
					elif what.begins_with("lie_"):                                   # lie_hello: that one is made up, and here comes a ball
						var q := what.substr(4)
						g.cue.lie[0] = q
						g.cue.fresh[0] = 0.0
						if g.cue.real == q: g.cue.real = g.cue._other([q, g.cue.lie[1]])
						if g.cue.lie[1] == q: g.cue.lie[1] = ""
						var b: Sim.Ball = g.sim.balls[0]
						b.mode = Sim.Mode.FREE
						b.z = 0.0
						b.p = {"orbit_l": Vector2(-4.6, 11.5), "orbit_r": Vector2(4.6, 11.5), "hello": Vector2(-2.0, 7.0), "you": Vector2(2.0, 7.4), "ramp_l": Vector2(-1.4, 5.0), "ramp_r": Vector2(1.4, 5.0)}[q]
						b.v = {"orbit_l": Vector2(-0.3, 18.0), "orbit_r": Vector2(0.3, 18.0), "hello": Vector2(-16.0, 16.0), "you": Vector2(16.0, 16.0), "ramp_l": Vector2(-4.4, 24.0), "ramp_r": Vector2(4.4, 24.0)}[q]
					elif what.begins_with("gifts"): (g.stage.around as Valley).so_far(int(what.substr(5)) / 21.0 + 0.05); g.stage.world.rise = int(what.substr(5)) / 21.0
					elif what == "palm":                      # into the hand
						if not g.sim.palm_on: print("(the hand is not ready: up %.2f)" % g.stage.palm.up)
						var b: Sim.Ball = g.sim.balls[0]
						b.p = Layout.PALM + Vector2(0.1, -1.3)
						b.z = 0.0
						g.sim.release(b, Vector2(0.0, 12.0))
					elif what.begins_with("ring"):            # past the flower, and the rails take it along (ring- the other way round)
						var b: Sim.Ball = g.sim.balls[0]
						var side := -1.0 if what.ends_with("-") else 1.0
						g.ring_cool = 0.0
						g._ring_look = 0.0
						g.sim.rings_on = true
						b.p = Layout.FIELD_C + Vector2(-2.6 * side, 3.4); b.z = 0.0
						g.sim.release(b, Vector2(0.5 * side, -6.0))
					elif what == "gun":                       # into the right eye, and it takes aim
						var b: Sim.Ball = g.sim.balls[0]
						if b.mode == Sim.Mode.RAIL: b.mode = Sim.Mode.FREE
						g.gun_cool = 0.0
						g.aim(b)
					elif what.begins_with("aim_"):            # and looks at this. (fire: and lets go)
						g.gun_k = Layout.AIMS.find(what.substr(4))
						g._look_on(30.0)
					elif what == "fire": g.fire()
					elif what == "door": g.door_t = 14.0                             # the small one between the flippers
					elif what == "hear": g.listen(60.0)                              # its mouth opens
					elif what == "tell":                                             # and something goes in
						var b: Sim.Ball = g.sim.balls[0]
						b.p = Vector2(0.1, 10.6); b.v = Vector2(0.0, 14.0); b.z = 0.0; b.mode = Sim.Mode.FREE
					elif what.begins_with("give"): g.cue.give(int(what.substr(4)), Vector2(-5, 10))     # a letter
					elif what == "right":                     # one mistake is put right
						var i: int = g.cue.bad.keys()[0]
						g.cue.fix(i, g.cue.place(i))
					elif what == "man":                       # straight at the small man on the spring
						var b: Sim.Ball = g.sim.balls[0]
						b.p = g.sim.mover.p - Vector2(0.0, 1.4); b.v = Vector2(0.0, 22.0); b.z = 0.0; b.mode = Sim.Mode.FREE
					elif what == "floor": g.cue.out(Vector2(0, 11))                  # and one of them goes to do what they like
					elif what == "hole":                      # into one of the eyes
						var b: Sim.Ball = g.sim.balls[0]
						b.p = Vector2(-1.0, 13.0); b.v = Vector2(0.0, 16.0); b.z = 0.0; b.mode = Sim.Mode.FREE
					elif what == "lost":                      # straight between the flippers
						for b: Sim.Ball in g.sim.balls:
							b.p = Vector2(0.0, 0.9); b.v = Vector2(0.0, -9.0); b.z = 0.0; b.mode = Sim.Mode.FREE
					elif what == "eye":                       # a perfect shot up the nose
						var b: Sim.Ball = g.sim.balls[0]
						b.p = Vector2(0.02, 12.4); b.v = Vector2(0.0, 40.0); b.z = 0.0; b.mode = Sim.Mode.FREE
					else: g.set(what.left(-1), what.ends_with("+"))
			if t < float(a.save): g.save_for(2.0)
			main._process(DT)
			t += DT
		if a.has("bare"):
			for n: CanvasItem in [main.hud, main.glass, main.title]: n.visible = false
			main.hud.shade.visible = false
		if a.has("near"):              # near=x,y,distance,degrees down[,degrees round]: a closer look at one place
			var q: PackedFloat64Array = (a.near as String).split_floats(",")
			if a.has("follow") and not g.sim.balls.is_empty():
				q[0] += g.sim.balls[0].p.x; q[1] += g.sim.balls[0].p.y
			var bs := Basis(Vector3.UP, deg_to_rad(q[4] if q.size() > 4 else 0.0)) * Basis(Vector3.RIGHT, deg_to_rad(-q[3]))
			main.stage.rig.override = Transform3D(bs, Geo.w3(Vector2(q[0], q[1]), 0.3) + bs.z * q[2])
			main.stage.rig.override_w = 1.0
		if a.has("cam"): main.stage.rig.sit({"low": CameraRig.Seat.LOW, "face": CameraRig.Seat.FACE}[a.cam])
		if a.out != "":
			main._process(0.0)
			for i in 2:
				await process_frame
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s_%d.png" % [a.out, k])
		if a.log != "0":
			print("%.2f st=%s power=%.2f balls=%s" % [t, Game.St.keys()[g.st], g.power, g.sim.balls.map(func(b: Sim.Ball) -> String: return "%.2f,%.2f z%.1f m%d" % [b.p.x, b.p.y, b.z, b.mode])])
		k += 1
	if a.log != "0":
		for e: Array in g.log_: print(e)
	quit()
