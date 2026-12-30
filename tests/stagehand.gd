extends RefCounted
## Whoever stands beside the table and sets things up: for tests/hands.gd, which takes pictures,
## and tests/film.gd, which films. Every word is one thing that can happen in a game.
##
##   left+ left- right+ right- pull+ pull-   the hands (a word with + or - sets that variable of the game)
##   fill       lights the whole flower      won        ends the hour
##   grow2      a part of the machine grows (Growth)
##   eye        a perfect shot up the nose   lost       straight between the flippers
##   door       the small one between the flippers stands up
##   shoot:x/y/vx/vy   puts the first ball there, that fast      say:knock      it says this
##   call:_onward      any other thing the game can do
##   and what belongs to one hour:
##   hear tell  its mouth opens, and something goes in      give0 .. give7   HELLO YOU, a letter at a time (2)
##   man right  at the small man on the spring, and one mistake put right (3)
##   floor      somebody walks out of the tower (4)          cross     over the top, down to the third flipper (5)
##   hole       into one of the eyes (6)                     tide70    how bad the storm is, of 100 (9)
##   up         over the middle of the flower, slowly (7)    lie_ramp_l  that one is made up (8)
##   gun aim_hello fire   the eye that lets go again (10)    palm gifts12     the hand, and what it gave (11)
##   come gold  somebody sits down, and a shot for yourself (12)
##   see see4 sling ring ring-   one of the planets, and the rails round the flower (13)


## a ball on the wood, going that way
static func _throw(b: Sim.Ball, p: Vector2, v: Vector2) -> void:
	b.mode = Sim.Mode.FREE
	b.z = 0.0
	b.p = p
	b.v = v


static func act(g: Game, what: String) -> void:
	var b: Sim.Ball = g.sim.balls[0] if not g.sim.balls.is_empty() else null
	var was := b.p if b != null else Vector2.ZERO
	_do(g, b, what)
	# nobody has to see how it got there
	if b != null and b.p.distance_to(was) > 0.5: g.stage.view.trails.erase(b.id)


static func _do(g: Game, b: Sim.Ball, what: String) -> void:
	match what:
		"fill": g.light(999)
		"won": g.rise(true)
		"door": g.door_t = 14.0
		"hear": g.listen(60.0)
		"tell": _throw(b, Vector2(0.1, 10.6), Vector2(0.0, 14.0))
		"man": _throw(b, g.sim.mover.p - Vector2(0.0, 1.4), Vector2(0.0, 22.0))
		"right":
			var i: int = g.cue.bad.keys()[0]
			g.cue.fix(i, g.cue.place(i))
		"floor": g.cue.out(Vector2(0, 11))
		"cross":
			g._set_cross(true)
			g.sim.send(b, Layout.Way.CROSS)
		"hole": _throw(b, Vector2(-1.0, 13.0), Vector2(0.0, 16.0))
		"eye": _throw(b, Vector2(0.02, 12.4), Vector2(0.0, 40.0))
		"lost":
			for q: Sim.Ball in g.sim.balls: _throw(q, Vector2(0.0, 0.9), Vector2(0.0, -9.0))
		"up":
			for q in g.sim.balls:
				if q.mode == Sim.Mode.FREE and not q.aloft:
					_throw(q, Vector2(-1.8, 9.6), Vector2(9.0, 0.0))
					break
		"gun":
			if b.mode == Sim.Mode.RAIL: b.mode = Sim.Mode.FREE
			g.gun_cool = 0.0
			g.aim(b)
		"fire": g.fire()
		"palm":
			if not g.sim.palm_on: print("(the hand is not ready: up %.2f)" % g.stage.palm.up)
			b.p = Layout.PALM + Vector2(0.1, -1.3)
			b.z = 0.0
			g.sim.release(b, Vector2(0.0, 12.0))
		"ring", "ring-":                       # past the flower, and the rails take it along (- the other way round)
			var side := -1.0 if what.ends_with("-") else 1.0
			g.ring_cool = 0.0
			g._ring_look = 0.0
			g.sim.rings_on = true
			b.p = Layout.FIELD_C + Vector2(-2.6 * side, 3.4)
			b.z = 0.0
			g.sim.release(b, Vector2(0.5 * side, -6.0))
		"come":
			if g.cue == null: return            # that hour is over
			g.cue.met = true
			g.cue._love(Vector2(0, 8))
		"gold": if g.cue != null: g.cue._gold(Vector2(0, 8))
		"sling": if g.cue != null: g.cue._assist(0, g.cue.place(0))       # past the first one, to whichever is missing
		_:
			if what.begins_with("shoot:"):
				var f := what.substr(6).split_floats("/")
				if f.size() == 4: _throw(b, Vector2(f[0], f[1]), Vector2(f[2], f[3]))
			elif what.begins_with("say:"): g.speak(what.substr(4), 3.0, 9)
			elif what.begins_with("call:"): g.call(what.substr(5))
			elif what.begins_with("grow"): g.grow(int(what.substr(4)))
			elif what.begins_with("tide"): g.cue.tide = int(what.substr(4)) * 0.01
			elif what.begins_with("give"): g.cue.give(int(what.substr(4)), Vector2(-5, 10))
			elif what.begins_with("gifts"):
				(g.stage.around as Valley).so_far(int(what.substr(5)) / 21.0 + 0.05)
				g.stage.world.rise = int(what.substr(5)) / 21.0
			elif what.begins_with("see"):
				if g.cue == null: return
				var i := int(what.substr(3)) if what.length() > 3 else (g.cue.seen as Array).find(false)
				g.cue._see(i, g.cue.place(i))
			elif what.begins_with("aim_"):
				g.gun_k = Layout.AIMS.find(what.substr(4))
				g._look_on(30.0)
			elif what.begins_with("lie_"): _lie(g, b, what.substr(4))
			elif what.ends_with("+") or what.ends_with("-"): g.set(what.left(-1), what.ends_with("+"))
			else: push_error("nobody here knows how to do this: " + what)


## that one is made up, and here comes a ball
static func _lie(g: Game, b: Sim.Ball, q: String) -> void:
	g.cue.lie[0] = q
	g.cue.fresh[0] = 0.0
	if g.cue.real == q: g.cue.real = g.cue._other([q, g.cue.lie[1]])
	if g.cue.lie[1] == q: g.cue.lie[1] = ""
	_throw(b, {"orbit_l": Vector2(-4.6, 11.5), "orbit_r": Vector2(4.6, 11.5), "hello": Vector2(-2.0, 7.0), "you": Vector2(2.0, 7.4), "ramp_l": Vector2(-1.4, 5.0), "ramp_r": Vector2(1.4, 5.0)}[q],
		{"orbit_l": Vector2(-0.3, 18.0), "orbit_r": Vector2(0.3, 18.0), "hello": Vector2(-16.0, 16.0), "you": Vector2(16.0, 16.0), "ramp_l": Vector2(-4.4, 24.0), "ramp_r": Vector2(4.4, 24.0)}[q])
