extends SceneTree
## Headless shot map: feeds each flipper in several ways, flips at every
## possible moment, and records which shot the ball makes.

func _init() -> void:
	var lay := Layout.new()
	var out := {"runs": [], "prims": [], "rails": []}
	for p in lay.prims:
		out.prims.append({"shape": p.shape, "a": [p.a.x, p.a.y], "b": [p.b.x, p.b.y], "r": p.r, "a0": p.a0, "a1": p.a1, "mat": p.mat})
	for r in lay.rails:
		var l := []
		for q in r.pts: l.append([q.x, q.y, q.z])
		out.rails.append(l)
	var t0 := Time.get_ticks_msec()
	# three feeds: ball released from a trapped (raised) flipper, inlane roll, drop from above
	for feed in ["trap", "inlane", "drop"]:
		for k in 56:
			out.runs.append(run(lay, feed, k * 0.0125))
	print("sim ms: ", Time.get_ticks_msec() - t0)
	var f := FileAccess.open("res://tests/out_shots.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit()

func run(lay: Layout, feed: String, delay: float) -> Dictionary:
	var sim := Sim.new(lay)
	var f := sim.flippers[0]
	var b: Sim.Ball
	var dt := 1.0 / 240.0
	if feed == "trap":
		f.pressed = true
		for i in 60: sim.step(dt)
		b = sim.add_ball(f.pivot + f.ax * 0.55 + Vector2(-f.ax.y, f.ax.x) * 0.60)
		for i in 240: sim.step(dt)
		f.pressed = false
	elif feed == "inlane":
		b = sim.add_ball(Vector2(-3.9, 5.9), Vector2(0, -5.0))
	else:
		b = sim.add_ball(Vector2(-1.1, 9.0), Vector2(0.2, -6.0))
	var t := 0.0
	# wait until the ball is near the flipper, then apply the delay
	var guard := 0
	if feed != "trap":
		while (b.p - f.pivot).length() > 1.0 + (0.9 if feed == "drop" else 0.0) and guard < 1200:
			sim.step(dt); guard += 1
	while t < delay:
		sim.step(dt); t += dt
	sim.events.clear()
	f.pressed = true
	var path := []
	var hit := ""
	var vmax := 0.0
	for i in 240:
		sim.step(dt)
		if i % 2 == 0: path.append([snappedf(b.p.x, 0.001), snappedf(b.p.y, 0.001)])
		if i < 40: vmax = maxf(vmax, b.v.length())
		for e in sim.events:
			if hit == "" and e[0] > 0:
				hit = Layout.Sw.keys()[e[0]]
			if e[0] in [Layout.Sw.RAMP_L_DONE, Layout.Sw.RAMP_R_DONE, Layout.Sw.ORBIT_TOP]:
				hit += "+" + Layout.Sw.keys()[e[0]]
		sim.events.clear()
	return {"feed": feed, "delay": delay, "path": path, "hit": hit, "vmax": vmax}
