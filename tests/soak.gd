extends SceneTree
## Hours of play in seconds: looks for stuck balls, escapes, dull tables.

func _init() -> void:
	var lay := Layout.new()
	var sim := Sim.new(lay)
	var ap := Autopilot.new(sim)
	var shots := [Layout.Sw.RAMP_L, Layout.Sw.RAMP_R, Layout.Sw.SPIN_L, Layout.Sw.SPIN_R, Layout.Sw.LID_L, Layout.Sw.LID_R, Layout.Sw.T_H, Layout.Sw.T_L1, Layout.Sw.T_O2]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var count := {}
	var balls := 0
	var total := 0.0
	var stuck := 0
	var times := []
	var t0 := Time.get_ticks_msec()
	var worst := 0
	while total < 3600.0:
		balls += 1
		sim.balls.clear()
		var b := sim.add_ball(Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y))
		sim.turn_disc()
		sim.strike(Game.launch_speed(rng.randf()))
		sim.set_tag("up_post", true)
		var t := 0.0
		var alive := true
		var still := 0.0
		var ref := b.p
		ap.want = [shots[rng.randi() % shots.size()]]
		var since := 0.0
		while alive and t < 300.0:
			var u0 := Time.get_ticks_usec()
			ap.think(1.0 / 60.0)
			sim.step(1.0 / 60.0)
			worst = maxi(worst, Time.get_ticks_usec() - u0)
			t += 1.0 / 60.0
			since += 1.0 / 60.0
			if t > 2.0: sim.set_tag("up_post", false)
			if since > 6.0:
				since = 0.0
				ap.want = [shots[rng.randi() % shots.size()]]
			for e in sim.events:
				var k: String
				if e[0] > 0: k = Layout.Sw.keys()[e[0]]
				else: k = "m%d" % e[0]
				count[k] = count.get(k, 0) + 1
				if e[0] == Layout.Sw.DRAIN: alive = false
				if e[0] == Layout.Sw.SHOOTER_EXIT: pass
			sim.events.clear()
			if b.p.distance_to(ref) > 0.6:
				ref = b.p; still = 0.0
			else:
				still += 1.0 / 60.0
				if still > 5.0:
					if stuck < 12: print("STUCK at ", b.p, " v ", b.v, " t ", snappedf(t, 0.1))
					stuck += 1
					alive = false
			if sim.waiting() == b and t > 3.0: sim.strike(Game.launch_speed(rng.randf()))
		total += t
		times.append(t)
	times.sort()
	print("simulated ", snappedf(total, 1), "s in ", Time.get_ticks_msec() - t0, " ms; balls ", balls, " stuck ", stuck, " median ball ", snappedf(times[times.size() / 2], 0.1), "s  mean ", snappedf(total / balls, 0.1), " worst frame us ", worst)
	var keys := count.keys()
	keys.sort_custom(func(a, c): return count[a] > count[c])
	var line := ""
	for k in keys: line += "%s=%.2f/min  " % [k, count[k] / (total / 60.0)]
	print(line)
	quit()
