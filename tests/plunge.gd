extends SceneTree
func _init() -> void:
	var lay := Layout.new()
	var line := ""
	var v := 23.5
	while v <= 29.0:
		var sim := Sim.new(lay)
		sim.set_tag("up_post", true)
		var b := sim.add_ball(Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y), Vector2(0, v))
		var hit := ""
		var t := 0.0
		while t < 5.0 and hit == "":
			sim.step(1.0 / 60.0); t += 1.0 / 60.0
			for e in sim.events:
				if e[0] > 0 and e[0] != Layout.Sw.ORBIT_TOP and hit == "":
					hit = Layout.Sw.keys()[e[0]]
			sim.events.clear()
			if b.p.x > 5.4 and b.p.y < 3.0 and t > 1.0: hit = "back"
		line += "%.1f:%s@%.1f  " % [v, hit, t]
		v += 0.125
	print(line)
	quit()
