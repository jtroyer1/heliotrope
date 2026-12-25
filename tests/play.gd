extends SceneTree
## Whole games, played by the autopilot as fast as the machine can go.
##   godot --headless --path . --script tests/play.gd -- seed=1 level=0 minutes=20 skill=1 log=1
## `stop=1` ends each game where its first level ends
## `trace=50,60,0.1 game=1` writes down where the balls were, between two times of one game

var a := {"seed": "1", "level": "0", "minutes": "20", "skill": "0.8", "log": "0", "games": "1"}

func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2: a[kv[0]] = kv[1]
	_go()

func _go() -> void:
	await process_frame
	var stage := Stage.new()
	root.add_child(stage)
	stage.setup()
	for l in Levels.DATA.size(): stage.build(l)
	stage.props = stage._sets[0]
	stage.around = stage._rounds[0]
	stage.show_level(0)
	var snd := Sound.new()
	root.add_child(snd)
	snd.setup()
	var glass := Display.new()
	root.add_child(glass)
	glass.place(Rect2(0, 0, 600, 120))
	var store := Store.new()
	store.temporary = true
	store.open()
	var g := Game.new()
	g.setup(stage, snd, glass, store)
	g.rng.seed = int(a.seed)
	seed(int(a.seed))
	g.auto = true
	if a.has("novice"):
		g.pilot = load("res://tests/novice.gd").new(stage.sim)
		g.pilot.slip = float(a.novice)
		g.pilot.aim = float(a.get("aim", "0"))
	g.pilot.skill = float(a.skill)
	g.pilot._rng.seed = int(a.seed)
	g.attract(true)
	var DT := 1.0 / 60.0
	for n in int(a.games):
		g.start(int(a.level))
		var t := 0.0
		var t0 := Time.get_ticks_msec()
		var last := 0
		var up_at := 0.0
		var ups := []
		while t < float(a.minutes) * 60.0 and g.st != Game.St.ATTRACT and not (a.has("stop") and ups.size() > 0):
			g.update(DT)
			stage.beat = 0.0
			stage.update(DT, g.focus(), true)
			glass.update(DT)
			snd.talking = maxf(snd.talking - DT, 0.0)
			snd._t += DT
			t += DT
			if a.has("trace") and n == int(a.get("game", "0")):
				var w := (a.trace as String).split_floats(",")
				if t >= w[0] and t <= w[1] and fposmod(t, w[2]) < DT:
					print("    %.2f %s down %s" % [t, g.sim.balls.map(func(b: Sim.Ball) -> String: return "%.2f,%.2f v %.1f,%.1f m%d" % [b.p.x, b.p.y, b.v.x, b.v.y, b.mode]), g.down])
			while last < g.log_.size():
				var e: Array = g.log_[last]
				if a.log == "1": print("  %6.1f  %s   field %d  score %s" % [e[0], e[1], int(g.field), Display.commas(g.score)])
				if (e[1] as String).contains(" up") or (e[1] as String).begins_with("night"):
					ups.append("%s @%.0f(+%.0f)" % [e[1], e[0], e[0] - up_at])
					up_at = e[0]
				last += 1
			if g.sim.balls.size() > 4: print("!! too many balls ", g.sim.balls.size(), " at ", t)
			for b in g.sim.balls:
				if is_nan(b.p.x) or absf(b.p.x) > 9.0 or absf(b.p.y) > 26.0: print("!! ball lost in space ", b.p, " ", t)
		var saves := 0
		var kicks := 0
		var stuck := 0
		for e: Array in g.log_:
			if e[1] == "saved": saves += 1
			if e[1] == "kickback": kicks += 1
			if (e[1] as String).begins_with("unstuck"): stuck += 1
		var bt := []
		var b0 := 0.0
		for e: Array in g.log_:
			if (e[1] as String).begins_with("ball ") and e[1] != "ball over": b0 = e[0]
			if e[1] == "ball over": bt.append(int(e[0] - b0))
		var dr := {"all": 0, "outlane": 0}
		for e: Array in g.log_:
			if e[1] == "drain": dr.all += 1
			if e[1] == "out": dr.outlane += 1
			if e[1] == "kickback": dr.outlane += 1
		print("   balls lasted ", bt, "  drains ", dr)
		print("seed %s game %d: %.0f s, ball %d, night %d level %d, score %s, saves %d kicks %d unstuck %d, xball %s, cpu %.2f ms/frame | %s" % [a.seed, n, t, g.ball_no, g.lap, g.level + 1, Display.commas(g.score), saves, kicks, stuck, g.gave_extra, (Time.get_ticks_msec() - t0) / (t * 60.0), ", ".join(ups)])
	quit()
