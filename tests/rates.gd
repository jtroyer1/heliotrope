extends SceneTree
## How often does a beginner (or the autopilot with nothing to aim at) hit each thing?
func _initialize() -> void:
	var a := {"seed": "1", "novice": "0.06", "minutes": "30"}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2: a[kv[0]] = kv[1]
	var lay := Layout.new()
	var sim := Sim.new(lay)
	var p: Autopilot = load("res://tests/novice.gd").new(sim)
	p.slip = float(a.novice)
	p._rng.seed = int(a.seed)
	seed(int(a.seed))
	var n := {}
	var t := 0.0
	var balls := 0
	while t < float(a.minutes) * 60.0:
		if sim.balls.is_empty():
			sim.set_tag("up_post", true)
			sim.add_ball(Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y))
			sim.turn_disc()
			sim.strike(Game.launch_speed(randf()))
			balls += 1
		p.think(1.0 / 60.0)
		sim.step(1.0 / 60.0)
		t += 1.0 / 60.0
		for e: Array in sim.events.duplicate():
			if e[0] > 0: n[e[0]] = n.get(e[0], 0) + 1
			if e[0] == Layout.Sw.LANE_S or e[0] == Layout.Sw.LANE_U or e[0] == Layout.Sw.LANE_N: sim.set_tag("up_post", false)
			if e[0] == Layout.Sw.DRAIN: sim.remove_ball(e[1])
		sim.events.clear()
	var names := Layout.Sw.keys()
	var out := ""
	for k: int in names.size():
		if n.has(k): out += "%s %.1f  " % [names[k], n[k] / t * 60.0]
	print("per minute, ball time %.0f s: %s" % [t / balls, out])
	quit()
