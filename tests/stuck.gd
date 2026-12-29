extends SceneTree
## A beginner plays for an hour or two; says where a ball ever sat still, and how it got there.
## level=0..12: with as much of the machine as there is in that hour (and whoever stands in it)
func _initialize() -> void:
	var a := {"seed": "1", "novice": "0.055", "minutes": "60", "level": "12"}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2: a[kv[0]] = kv[1]
	var lay := Layout.new()
	var sim := Sim.new(lay)
	var p: Autopilot = load("res://tests/novice.gd").new(sim)
	p.slip = float(a.novice)
	p._rng.seed = int(a.seed)
	seed(int(a.seed))
	var l := int(a.level)
	var gr := Growth.new(sim)
	gr.be(l, 1, true)
	sim.mover.on = l == Levels.SYCOPHANCY
	sim.belt = 1.0 if l == Levels.BABEL else 0.0
	for k in range(1, 8): sim.set_tag("tower%d" % k, l == Levels.BABEL and k == 7)
	var throws := 0.0
	var shots := 0
	var gun: Sim.Ball = null
	var gun_t := 0.0
	var stormy := gr.has(Growth.DISCS)
	var given: Sim.Ball = null
	var give_t := 0.0
	var gifts := 0
	var ring: Sim.Ball = null
	var ring_a := 0.0
	var ring_way := 1.0
	var ring_t := 0.0
	var rounds := 0
	var hand := false
	var aloft := 0.0
	var longest := 0.0
	var trips := 0
	var falls := 0
	var fallen: Array = []
	var lying := [false, false]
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
		sim.flippers[2].pressed = sim.flippers[1].pressed
		for i in 2: sim.flippers[3 + i].pressed = sim.flippers[i].pressed and sim.flippers[3 + i].on
		# the flower lifts, and after twenty seconds the island tips up
		sim.magnet = gr.has(Growth.ISLAND) and sim.aloft() == null
		aloft = aloft + 1.0 / 60.0 if sim.aloft() != null else 0.0
		longest = maxf(longest, aloft)
		sim.isle_tip = deg_to_rad(15.0) * clampf((aloft - 20.0) * 1.5, 0.0, 1.0)
		if aloft > 20.0: for i in 2: sim.flippers[3 + i].on = false
		# doors in the floor, and arms that lie down for a moment
		if gr.has(Growth.TRAPS):
			if fmod(t, 9.0) < 1.0 / 60.0:
				sim.pits = randi() % 16
				for i in 2: lying[i] = randf() < 0.4
			for i in 2: sim.fold(i, lying[i] and fmod(t + i, 4.0) < 1.6)
		for f: Array in fallen.duplicate():
			if t < f[1]: continue
			fallen.erase(f)
			if not f[0] in sim.balls: continue
			var k := 3 if f[0].hold.x < 0.0 else 2
			var side := signf(Layout.DOOR_AT[k].x)
			f[0].p = Layout.DOOR_AT[k] + Vector2(-0.10 * side, -0.2)
			f[0].z = 0.0
			sim.release(f[0], Vector2(-side * randf_range(2.6, 3.6), randf_range(2.0, 3.4)))
			f[0].vz = 15.0
		# and the eye that fires, at whatever
		if gun != null:
			gun_t -= 1.0 / 60.0
			if not gun in sim.balls: gun = null
			elif gun_t <= 0.0:
				lay.rails[Layout.Way.SHOT] = lay.flight(randi() % 6, Layout.HELLO_Y.pick_random())
				sim.send(gun, Layout.Way.SHOT)
				gun = null
				shots += 1
		# the hand comes up, takes one, and gives it back somewhere else
		if gr.has(Growth.GIVER):
			if fmod(t, 11.0) < 1.0 / 60.0: hand = randf() < 0.75
			var clear := true
			for b in sim.balls:
				if b.mode == Sim.Mode.FREE and absf(b.p.x) < 1.05 and b.p.y > 10.9 and b.p.y < 13.5 or b.mode == Sim.Mode.RAIL and b.rail == Layout.Way.NOSE: clear = false
			var is_up := sim.tag_on("palm")
			if hand and not is_up and clear and given == null: sim.set_tag("palm", true)
			elif not hand and is_up: sim.set_tag("palm", false)
			sim.palm_on = sim.tag_on("palm") and given == null and fmod(t, 11.0) > 3.0
			if given != null:
				give_t -= 1.0 / 60.0
				if give_t <= 0.0:
					hand = false
					sim.set_tag("palm", false)
					if randf() < 0.7: sim.send(given, Layout.Way.LIFT)
					else:
						given.p = Layout.PALM + Vector2(0.0, -0.75)
						given.z = 0.0
						sim.release(given, Vector2(randf_range(-1.5, 1.5), -5.0))
					given = null
		# the rails round the flower take one along, and let go of it wherever it is
		if gr.has(Growth.RINGS):
			if ring != null and not ring in sim.balls: ring = null
			sim.rings_on = ring == null and given == null and not sim.tag_on("palm") and sim.aloft() == null and fmod(t, 14.0) > 5.0
			if sim.rings_on: sim.magnet = false
			if ring != null:
				ring_t -= 1.0 / 60.0
				ring_a += ring_way * 1.85 / 60.0
				var u := Vector2.from_angle(ring_a)
				ring.p = Layout.FIELD_C + u * Layout.RING_R
				ring.z = 0.47
				ring.hold = Vector3(ring.p.x, ring.p.y, ring.z)
				if ring_t <= 0.0:
					var go := Vector2(-u.y, u.x) * ring_way
					if randf() < 0.6:
						lay.rails[Layout.Way.SLING] = lay.sling(ring.hold, go, [Layout.Sw.T_H, Layout.Sw.T_E, Layout.Sw.T_L1, Layout.Sw.T_L2, Layout.Sw.T_O, Layout.Sw.T_Y, Layout.Sw.T_O2, Layout.Sw.T_U, Layout.Sw.ORBIT_L, Layout.Sw.ORBIT_R, Layout.Sw.RAMP_L, Layout.Sw.RAMP_R, Layout.Sw.EYE_L, Layout.Sw.EYE_R].pick_random())
						sim.send(ring, Layout.Way.SLING)
					else:
						sim.release(ring, go * 21.0)
						ring.vz = 4.0
					ring = null
		throws += 1.0 / 60.0
		if throws > 7.0:
			throws = 0.0
			sim.fork_on = randf() < 0.5
			sim.cross_on = randf() < 0.5 and gr.has(Growth.POINTS)
			sim.mover.goal = randf_range(-0.6, PI + 0.6)
			# the discs, one way or the other, and the ship they are on
			if stormy: sim.whirl = [0.0, 1.0, -1.0].pick_random() * randf_range(4.0, Sim.WHIRL_MAX)
		if l == Levels.STORM: sim.wind.x = 3.75 * sin(t * 1.1)
		sim.step(1.0 / 60.0)
		t += 1.0 / 60.0
		for e: Array in sim.events.duplicate():
			if e[0] > 0: hist.append("%s@%.1f" % [Layout.Sw.keys()[e[0]], t - born])
			if e[0] == Layout.Sw.LANE_S or e[0] == Layout.Sw.LANE_U or e[0] == Layout.Sw.LANE_N: sim.set_tag("up_post", false)
			if e[0] == Layout.Sw.DRAIN: sim.remove_ball(e[1])
			if e[0] == Layout.Sw.FALL:
				fallen.append([e[1], t + 0.92])
				falls += 1
			if e[0] == Layout.Sw.THOUGHT and gr.has(Growth.CANNON) and gun == null and randf() < 0.7:
				gun = e[1]
				gun_t = randf_range(0.8, 2.5)
				sim.hold_ball(gun, Vector3(Layout.EYES[1].x, Layout.EYES[1].y, 0.8), Layout.Sw.EYE_R)
			if e[0] == Layout.Sw.RING:
				ring = e[1]
				ring_way = e[2]
				ring_a = (e[3] - Layout.FIELD_C).angle()
				ring_t = randf_range(0.6, 6.0)
				rounds += 1
			if e[0] == Layout.Sw.PALM:
				given = e[1]
				give_t = 1.05
				gifts += 1
			if e[0] == Layout.Sw.MAGNET:
				sim.board(e[1], Vector2(randf_range(-2.6, 2.6), randf_range(0.5, 2.5)))
				trips += 1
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
		if still > 1.0 and b.p.x > 5.4 and b.p.y < Layout.PLUNGER_Y + 0.6:
			# too weak for the only way there is. Again
			sim.strike(Game.launch_speed(randf()))
			still = 0.0
		if still > 6.0:
			var k := "(%.1f, %.1f)" % [b.p.x, b.p.y]
			found[k] = found.get(k, 0) + 1
			if found[k] == 1: print("still at (%.3f, %.3f) z %.2f mode %d v %s after %s" % [b.p.x, b.p.y, b.z, b.mode, b.v, " ".join(hist.slice(-9))])
			sim.remove_ball(b)
	print("seed %s: %d balls, sat still: %s; %d trips to the island, the longest %.1f s; %d falls; fired %d times; %d gifts; %d times in orbit" % [a.seed, balls, found, trips, longest, falls, shots, gifts, rounds])
	quit()
