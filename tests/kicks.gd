extends SceneTree
## A ball falls down an outlane while the piston is up: does it come back into play,
## and does it stay there?
func _init() -> void:
	var lay := Layout.new()
	for side in 2:
		var sg := -1.0 if side == 0 else 1.0
		var ok := 0; var back := 0; var fired := 0
		var where := ""
		for k in 24:
			var sim := Sim.new(lay)
			sim.set_tag("kick%d" % side, true)
			var b := sim.add_ball(Vector2((4.80 + fposmod(k * 0.618, 1.0) * 0.22) * sg, 7.0), Vector2(-1.0 + fposmod(k * 0.755, 1.0) * 2.0, -4.0 - fposmod(k * 0.57, 1.0) * 12.0))
			var t := 0.0
			var f := false
			var top := 0.0
			var gone := false
			while t < 5.0:
				sim.step(1.0 / 60.0); t += 1.0 / 60.0
				for e: Array in sim.events:
					if e[0] == Layout.Sw.KICK_L + side:
						f = true
						sim.set_tag("kick%d" % side, false)
				sim.events.clear()
				if f: top = maxf(top, b.p.y)
				if f and top > 7.0 and b.p.y < 4.6:
					break
				if b.p.y < 2.0: break
			if f: fired += 1
			if absf(b.p.x) < 4.3 and b.p.y > 2.0: ok += 1
			else: back += 1
			where += "%.1f " % b.p.x
		print("side %d: fired %d of 24, returned to the flippers %d, lost anyway %d   x: %s" % [side, fired, ok, back, where])
	quit()
