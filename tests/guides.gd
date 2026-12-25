extends SceneTree
## The little guides at the foot of each orbit lane: what angle sends a falling
## ball to the far flipper rather than between them?
func _init() -> void:
	var a := {"side": "l"}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2: a[kv[0]] = kv[1]
	var sg := -1.0 if a.side == "l" else 1.0
	var foot := Vector2(5.02 * sg, 11.86 if sg < 0.0 else 11.4)
	for e: float in [-1.0, 0.2, 0.6]:
		for up in 9:
			var top := foot.y + 0.30 + up * 0.04
			var lay := Layout.new()
			for p in lay.prims:
				if p.shape == Layout.Shape.SEG and absf(p.b.x - foot.x) < 0.01 and absf(p.b.y - foot.y) < 0.01 and absf(p.a.x) > 5.2:
					p.a.y = top; p.e = e
			var good := 0; var mid := 0; var other := 0
			var xs := ""
			for k in 24:
				var sim := Sim.new(lay)
				var b: Sim.Ball
				if sg < 0.0 and k < 10:
					b = sim.add_ball(Vector2.ZERO)
					sim.send(b, Layout.Way.EARS, lay.rails[Layout.Way.EARS].length - 0.3)
					b.sv = 5.0 + k * 0.7
				else:
					b = sim.add_ball(Vector2((4.5 + fposmod(k * 0.618, 1.0) * 0.5) * sg, 17.5), Vector2(-3.0 + fposmod(k * 0.755, 1.0) * 6.0, -2.0 - fposmod(k * 0.57, 1.0) * 14.0))
				var t := 0.0
				while t < 5.0 and not (b.p.y < 4.6 and b.mode == Sim.Mode.FREE):
					sim.step(1.0 / 60.0); t += 1.0 / 60.0
				var x := b.p.x * -sg
				if x > 0.5 and x < 2.0: good += 1
				elif absf(b.p.x) <= 0.5: mid += 1
				else: other += 1
				xs += "%.1f " % x
			print("e %.1f top +%.2f  far flipper %d  middle %d  elsewhere %d   %s" % [e, top - foot.y, good, mid, other, xs])
	quit()
