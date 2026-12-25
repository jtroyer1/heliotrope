extends SceneTree
## Every way into play, by how far the plunger is pulled: which door it takes,
## how long it takes to get there and where it ends up.

func _init() -> void:
	var lay := Layout.new()
	var bad := 0
	for k in 25:
		var pw := k / 24.0
		var sim := Sim.new(lay)
		sim.set_tag("up_post", true)
		sim.disc_v = 0.8
		var b := sim.add_ball(Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y + 0.4))
		for i in 60: sim.step(1.0 / 60.0)
		var rest := b.p.y
		# pull it down, slowly, the way a hand does
		for i in 90:
			sim.tip = -Layout.PULL * pw * (i + 1) / 90.0
			sim.step(1.0 / 60.0)
		var low := b.p.y
		sim.events.clear()
		sim.strike(Game.launch_speed(pw))
		var t := 0.0
		var top := 0.0
		var log_ := ""
		var where := ""
		while t < 9.0:
			sim.step(1.0 / 60.0)
			t += 1.0 / 60.0
			top = maxf(top, b.p.y)
			for e: Array in sim.events:
				if e[0] > 0:
					var n: String = Layout.Sw.keys()[e[0]]
					if where == "": where = {"DOOR": "door", "EAR_IN": "ear", "LANE_S": "lanes S", "LANE_U": "lanes U", "LANE_N": "lanes N"}.get(n, "")
					if log_.length() < 150: log_ += "%s@%.1f " % [n, t]
			sim.events.clear()
			if b.p.x < 5.2 and b.p.y < 4.6 and b.mode == Sim.Mode.FREE: break
		var want: String = ["door", "ear", "lanes"][Game.zone(pw)]
		if not where.begins_with(want): bad += 1
		print("%.2f  rest %.2f low %.2f  top %.1f  %s%s  flippers at %.1fs x %.1f   %s" % [pw, rest, low, top, where, "" if where.begins_with(want) else "  <-- WANTED " + want, t, b.p.x, log_])
	print("ways: %d wrong" % bad)
	quit(1 if bad else 0)
