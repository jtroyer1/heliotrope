extends SceneTree
## The ramp up the nose: how fine does the timing have to be, next to the others?
## Feeds each flipper in several ways, flips at every possible moment, and says
## how many milliseconds of the stroke lead where. feed=trap,drop: only those, so that
## several can run side by side.
func _init() -> void:
	var lay := Layout.new()
	var tot := {}
	var sp := []
	var feeds := PackedStringArray(["trap", "inlane", "drop", "roll"])
	for s in OS.get_cmdline_user_args(): if s.begins_with("feed="): feeds = s.substr(5).split(",")
	for feed in feeds:
		for side in 2:
			var n := {}
			for k in 280: run(lay, feed, side, (0.45 if feed == "trap" else 0.0) + k * 0.0025, n, sp)
			var out := ""
			for key: String in ["RAMP_L", "RAMP_L_DONE", "RAMP_R", "RAMP_R_DONE", "FACE", "THIRD", "THIRD_BACK", "THIRD_EYE"]:
				out += "%s %.0f  " % [key, n.get(key, 0) * 2.5]
				tot[key] = tot.get(key, 0) + n.get(key, 0) * 2.5
			print("%-7s %s   ms: %s" % [feed, "left " if side == 0 else "right", out])
	print("all: ", tot)
	sp.sort()
	print("speed at the nose: ", sp)
	quit()

func run(lay: Layout, feed: String, side: int, delay: float, n: Dictionary, sp: Array) -> void:
	var sim := Sim.new(lay)
	var f := sim.flippers[side]
	var m := 1.0 if side == 0 else -1.0
	var b: Sim.Ball
	var dt := 1.0 / 240.0
	if feed == "trap":
		f.pressed = true
		for i in 60: sim.step(dt)
		b = sim.add_ball(f.pivot + f.ax * 0.55 + Vector2(-f.ax.y, f.ax.x) * f.side * 0.60)
		for i in 240: sim.step(dt)
		f.pressed = false
	elif feed == "inlane": b = sim.add_ball(Vector2(-3.9 * m, 5.9), Vector2(0, -5.0))
	elif feed == "roll": b = sim.add_ball(Vector2(-3.9 * m, 5.9), Vector2(0, -1.0))
	else: b = sim.add_ball(Vector2(-1.1 * m, 9.0), Vector2(0.2 * m, -6.0))
	var guard := 0
	if feed != "trap":
		while (b.p - f.pivot).length() > 1.0 + (0.9 if feed == "drop" else 0.0) and guard < 1200:
			sim.step(dt); guard += 1
	var t := 0.0
	while t < delay:
		sim.step(minf(dt, delay - t)); t += dt
	sim.events.clear()
	f.pressed = true
	var hit := ""
	for i in 300:
		sim.step(dt)
		for e in sim.events:
			if e[0] <= 0: continue
			var s: String = Layout.Sw.keys()[e[0]]
			if hit == "":
				hit = s
				if s in ["LID_L", "LID_R", "MOUTH"]: s = "FACE"
				n[s] = n.get(s, 0) + 1
				if s == "THIRD": sp.append(snappedf(e[2], 0.1))
			elif hit == s.substr(0, hit.length()) and s != hit and not (s == "THIRD_BACK" and n.has("x")): n[s] = n.get(s, 0) + 1
		sim.events.clear()
		if hit != "" and hit not in ["RAMP_L", "RAMP_R", "THIRD"]: return
