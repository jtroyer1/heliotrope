extends SceneTree
func _init() -> void:
	var lay := Layout.new()
	var tot := 0; var n := 0; var tt := 0.0
	var out := {"runs": [], "prims": [], "rails": []}
	for p in lay.prims:
		out.prims.append({"shape": p.shape, "a": [p.a.x, p.a.y], "b": [p.b.x, p.b.y], "r": p.r, "a0": p.a0, "a1": p.a1, "mat": p.mat})
	var exits := {}
	for k in 60:
		var sim := Sim.new(lay)
		sim.time = k * 0.37
		var b := sim.add_ball(Vector2(-1.0 + (k % 3) + (k * 0.618 - floorf(k * 0.618) - 0.5) * 0.3, 20.3), Vector2(0, -2.0 - (k % 7)))
		var hits := 0; var t := 0.0
		var path := []
		while t < 12.0:
			sim.step(1.0 / 120.0); t += 1.0 / 120.0
			path.append([b.p.x, b.p.y])
			for e in sim.events:
				if e[0] >= Layout.Sw.BUMPER_0 and e[0] <= Layout.Sw.BUMPER_2: hits += 1
			sim.events.clear()
			if absf(b.p.x) > 4.25 or b.p.y < 15.0:
				break
		var ex := "gateL" if b.p.x < -4.2 and b.p.y < 16.7 else ("gateR" if b.p.x > 4.2 and b.p.y < 16.7 else ("topL" if b.p.x < 0 else "topR"))
		exits[ex] = exits.get(ex, 0) + 1
		tot += hits; n += 1; tt += t
		if k < 24: out.runs.append({"feed": "b%d" % (k % 4), "delay": 0, "path": path, "hit": "", "vmax": hits})
	print("mean hits/visit %.2f  mean stay %.2fs  exits %s" % [float(tot) / n, tt / n, exits])
	var f := FileAccess.open("res://tests/out_b.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out)); f.close()
	quit()
