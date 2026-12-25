extends SceneTree
## A beginner plays for an hour or two; says where a ball ever sat still, and how it got there.
func _initialize() -> void:
	var a := {"seed": "1", "novice": "0.055", "minutes": "60"}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2: a[kv[0]] = kv[1]
	var lay := Layout.new()
	var sim := Sim.new(lay)
	var p: Autopilot = load("res://tests/novice.gd").new(sim)
	p.slip = float(a.novice)
	p._rng.seed = int(a.seed)
	seed(int(a.seed))
	var t := 0.0
	var ref := Vector2.ZERO
	var still := 0.0
	var hist: Array = []
	var born := 0.0
	var found := {}
	var balls := 0
	var up := 2.0
	while t < float(a.minutes) * 60.0:
		if sim.balls.is_empty():
			sim.set_tag("up_post", true)
			sim.add_ball(Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y))
			sim.turn_disc()
			sim.strike(Game.launch_speed(randf()))
			born = t; still = 0.0; hist.clear(); balls += 1
		p.think(1.0 / 60.0)
		sim.step(1.0 / 60.0)
		t += 1.0 / 60.0
		for e: Array in sim.events.duplicate():
			if e[0] > 0: hist.append("%s@%.1f" % [Layout.Sw.keys()[e[0]], t - born])
			if e[0] == Layout.Sw.LANE_S or e[0] == Layout.Sw.LANE_U or e[0] == Layout.Sw.LANE_N: sim.set_tag("up_post", false)
			if e[0] == Layout.Sw.DRAIN: sim.remove_ball(e[1])
			# the five letters of HELLO go down when they are hit, and come up again some time after the last
			if e[0] >= Layout.Sw.T_H and e[0] <= Layout.Sw.T_O: sim.set_tag("hello%d" % (e[0] - Layout.Sw.T_H), false)
		if range(5).all(func(i: int) -> bool: return not sim.tag_on("hello%d" % i)):
			up -= 1.0 / 60.0
			if up <= 0.0:
				up = 2.0
				for i in 5: sim.set_tag("hello%d" % i, true)
		sim.events.clear()
		if sim.balls.is_empty(): continue
		var b: Sim.Ball = sim.balls[0]
		if b.p.distance_to(ref) > 0.6:
			ref = b.p; still = 0.0
		still += 1.0 / 60.0
		if still > 6.0:
			var k := "(%.1f, %.1f)" % [b.p.x, b.p.y]
			found[k] = found.get(k, 0) + 1
			if found[k] == 1: print("still at (%.3f, %.3f) z %.2f mode %d v %s after %s" % [b.p.x, b.p.y, b.z, b.mode, b.v, " ".join(hist.slice(-9))])
			sim.remove_ball(b)
	print("seed %s: %d balls, sat still: %s" % [a.seed, balls, found])
	quit()
