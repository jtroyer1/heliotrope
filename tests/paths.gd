extends SceneTree
## Writes the paths of balls sent up the lane at various speeds, for looking at.
##   out=file.json from=24 to=27.2 n=9 spin=0.8 y0=15 secs=6
func _init() -> void:
	var a := {"out": "res://tests/out_paths.json", "from": "24", "to": "27.2", "n": "9", "spin": "0.8", "secs": "6", "shot": ""}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2: a[kv[0]] = kv[1]
	var lay := Layout.new()
	var out := {"prims": [], "rails": [], "runs": []}
	for p in lay.prims: out.prims.append({"shape": p.shape, "a": [p.a.x, p.a.y], "b": [p.b.x, p.b.y], "r": p.r, "a0": p.a0, "a1": p.a1, "mat": p.mat, "tag": p.tag})
	for r in lay.rails:
		var l := []
		for q in r.pts: l.append([q.x, q.y, q.z])
		out.rails.append(l)
	for k in int(a.n):
		var v := lerpf(float(a.from), float(a.to), k / maxf(float(a.n) - 1.0, 1.0))
		var sim := Sim.new(lay)
		sim.disc_v = float(a.spin)
		var b: Sim.Ball
		if a.shot == "orbit_l": b = sim.add_ball(Vector2(-4.75, 12.6), Vector2(0, v))
		elif a.shot == "orbit_r": b = sim.add_ball(Vector2(4.75, 12.6), Vector2(0, v))
		else:
			sim.set_tag("up_post", true)
			b = sim.add_ball(Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y))
			for i in 4: sim.step(1.0 / 60.0)
			sim.tip = -2.0
			sim.strike(v)
		var path := []
		var t := 0.0
		var sw := []
		while t < float(a.secs):
			sim.step(1.0 / 240.0)
			t += 1.0 / 240.0
			path.append([b.p.x, b.p.y, b.z])
			for e: Array in sim.events:
				if e[0] > 0: sw.append([Layout.Sw.keys()[e[0]], snappedf(t, 0.01)])
			sim.events.clear()
			if b.p.y < 15.0 and t > 1.2 and b.mode == Sim.Mode.FREE and b.p.x < 5.3: break
		out.runs.append({"v": v, "path": path, "sw": sw})
	var f := FileAccess.open(a.out, FileAccess.WRITE)
	f.store_string(JSON.stringify(out)); f.close()
	quit()
