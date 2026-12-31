class_name Cues
extends RefCounted
## One thing to do per level. Each cue says what it wants on the glass, points at
## it with light, and knows when it has been given.

const L := Layout.Lamp
const S := Layout.Sw
const M := Lamps.M

## the five shots and two banks: arrow lamp, gem lamp, switches that count, where the light stands
const SHOTS := {
	"orbit_l": [L.ARROW_ORBIT_L, L.GEM_ORBIT_L, [S.ORBIT_L], Vector2(-4.72, 12.7)],
	"ramp_l": [L.ARROW_RAMP_L, L.GEM_RAMP_L, [S.RAMP_L_DONE], Vector2(-2.9, 12.75)],
	"face": [L.ARROW_FACE, -1, [S.LID_L, S.LID_R, S.MOUTH, S.EYE_L, S.EYE_R, S.THIRD, S.TOWER, S.PALM], Vector2(0.0, 13.2)],
	"ramp_r": [L.ARROW_RAMP_R, L.GEM_RAMP_R, [S.RAMP_R_DONE], Vector2(2.9, 12.75)],
	"orbit_r": [L.ARROW_ORBIT_R, L.GEM_ORBIT_R, [S.ORBIT_R], Vector2(4.72, 12.7)],
	"hello": [L.ARROW_HELLO, -1, [S.T_H, S.T_E, S.T_L1, S.T_L2, S.T_O], Vector2(-4.55, 10.0)],
	"you": [L.ARROW_YOU, -1, [S.T_Y, S.T_O2, S.T_U], Vector2(4.55, 10.2)],
}


static func make(level: int, g: Game) -> Cue:
	var c: Cue
	match level:
		Levels.SEED: c = Bulbs.new()
		Levels.WORD: c = Hello.new()
		Levels.BABEL: c = Babel.new()
		Levels.PATTERN: c = Follow.new()
		Levels.MEMORY: c = Eyes.new()
		Levels.DREAM: c = Moons.new()
		Levels.HALLUCINATION: c = Mirage.new()
		Levels.STORM: c = Tide.new()
		Levels.SYCOPHANCY: c = Praise.new()
		Levels.DAWN: c = Wake.new()
		Levels.ABUNDANCE: c = Give.new()
		Levels.VANITY: c = Preacher.new()
		_: c = Wander.new()
	c.g = g
	c.level = level
	return c


static func shot_of(sw: int) -> String:
	for k: String in SHOTS:
		if sw in SHOTS[k][2]: return k
	return ""


class Cue:
	var g: Game
	var level := 0
	var title := ""              # what the glass says, 12 characters or fewer
	var ask := ""                # the same thing as a sentence
	var how := ""                # and how, for the side of the screen
	var steps := 5
	var done := 0
	var per := 30                # lamps for each step
	var t := 0.0
	var owns_face := false       # the lids belong to the cue while it runs
	var fires := false           # though the right one may go on throwing what it catches
	var gives := false           # there is a hand, and it stays up
	var fills := true            # a full flower ends it too
	var flattery := 0            # points on the glass that are not true
	var finished := false

	func begin() -> void: pass
	## who it is for, and how long it takes to get there
	func whom() -> Vector3: return Vector3.ZERO
	func gave(_at: Vector2, _secs: float) -> void: pass
	func sw(_s: int, _b: Sim.Ball, _hit: float, _at: Vector2) -> void: pass
	func tick(_dt: float) -> void: pass
	func lights() -> void: pass
	func rise() -> float: return g.field / Game.FIELD       # how far the world outside has got
	func marks() -> Array: return [done, steps]             # and how far this has, in dots
	func mark(i: int) -> Array: return [i < marks()[0]]     # is that dot filled, and its colour if it has one
	func spots() -> Array: return []        # where the columns of light stand; INF for one that stays dark
	func lies() -> Array: return []         # and how untrue each of them is
	func glass() -> Array: return []        # both rows of the glass, if it wants them
	func band() -> Array: return []         # how much of the music is playing, if that is up to the cue
	func wants() -> Array: return []        # switches worth aiming for
	func greets(_s: int) -> bool: return false     # does it count here before you have flipped it (Game._by_luck)
	func ball_lost() -> void: pass          # one ball of several went down
	func denies() -> bool: return false     # the only one went down, and it will not hear of it
	func fed(_at: Vector2) -> bool: return false   # somebody has told it something. True if it knows what to do with that
	func throws() -> bool: return false            # and so are the points in the ramps
	func tint(_s: int) -> Color: return g.lamps.pal_c       # the light on the rings for that
	func apart() -> float: return 26.0             # and how long they rest, once they have let go
	func keeps_letters() -> bool: return false     # what happens to HELLO and YOU is its business
	func new_ball() -> void: pass
	func catches() -> bool: return false    # does whatever comes round the side stop at the top, and fall in there
	func end() -> void: pass
	func status() -> String:
		return Display.spread(title, "%d/%d" % [done, steps])

	func step(at: Vector2, words := "") -> void:
		done += 1
		finished = done >= steps
		g.cue_step(self, at, words)
		if finished: g.cue_done(self)

	func point(k: String, mode := M.CUE) -> void:
		var s: Array = SHOTS[k]
		g.lamps.set_lamp(s[0], mode, g.lamps.pal_c)
		if s[1] >= 0: g.lamps.set_lamp(s[1], mode, g.lamps.pal_c)

	## this shot, and everything that belongs to it
	func shine(k: String, mode := M.CUE, cast := 1.0) -> void:
		point(k, mode)
		var also := []
		match k:
			"hello": also = range(L.H, L.O + 1)
			"you": also = range(L.Y, L.U + 1)
			"face": also = range(L.KNOCK_1, L.KNOCK_3 + 1)
		for i: int in also: g.lamps.set_lamp(i, mode, g.lamps.pal_c)
		if cast < 1.0:
			for i: int in also + [SHOTS[k][0], SHOTS[k][1]]:
				if i >= 0: g.lamps.cast[i] = cast

	## by day the eyes are open, and look back; but there is glass in front of them
	func watch() -> void:
		owns_face = true
		for i in 2:
			g.open_eye(i, false)
			g.stage.face.open_goal[i] = 0.82

	func unwatch() -> void:
		for i in 2: g.stage.face.open_goal[i] = 0.0

	func aim(k: String) -> Array:
		match k:
			"ramp_l": return [S.RAMP_L]
			"ramp_r": return [S.RAMP_R]
		return SHOTS[k][2]


# --------------------------------------------------------------------- 1  SEED
## Three dark bulbs in the head of the machine. Every touch warms one, and something it did
## not know it had comes up through the wood. The last one opens its ears.
class Bulbs extends Cue:
	var heat := [0, 0, 0]
	const FULL := 3
	var rest := 0.0                # one thing at a time: whatever comes up wants to be looked at
	var bare := true               # it has none of its letters yet: this is the first night
	const TRIP := 4                # as many as one trip up is good for
	var trip := Vector2i(-1, 0)    # which ball was up there last, how often it had been sent
	var woke := 0                  # .. and how much it has woken since
	var hello := 0                 # the ball that has said good evening

	func begin() -> void:
		bare = g.stage.growth.letters < Growth.LETTERS
		title = "WAKE BULBS"
		ask = "WAKE THE BULBS"
		how = "Three bulbs at the top. Flip the ball up to them: each hit wakes one a little, and pushes a letter up through the wood." if bare else "Three bulbs at the top. Flip the ball up to them until each one lights."
		steps = 9
		per = 22

	func keeps_letters() -> bool: return bare

	func greets(s: int) -> bool: return s >= S.BUMPER_0 and s <= S.BUMPER_2

	func sw(s: int, b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s >= S.BUMPER_0 and s <= S.BUMPER_2:
			var i := s - S.BUMPER_0
			if rest > 0.0: return
			if b.sent == 0:
				# on its way in it may touch one, to show what they are for. The others are waiting for you
				if hello == g.ball_no:
					g._your_turn()
					return
				hello = g.ball_no
			if trip != Vector2i(b.id, b.sent):
				trip = Vector2i(b.id, b.sent)
				woke = 0
			if woke >= TRIP: return
			woke += 1
			# one that is on already hands it on to the coldest
			if bare and heat[i] >= FULL: i = heat.find(heat.min())
			if heat[i] < FULL and rest <= 0.0:
				rest = 0.30 if bare else 0.0
				heat[i] += 1
				var lit: bool = heat[i] == FULL
				if lit:
					g.lamps.ripple(Layout.BUMPERS[i], Color(1.6, 1.1, 0.6), 1.6, 11.0, 0.9, 1.6)
					g.snd.hit("lid", 0.5, 1.4, at.x)
				if bare:
					if done < Growth.LETTERS: g.push_letter()
					else: g.grow(Growth.EARS)
				step(at, "-" if bare else ("A BULB IS ON" if lit else "WARMER"))
				if bare and not finished: g.out.say("A BULB IS ON" if lit else "WARMER", _so_far(), 1.7, 2)

	func tick(dt: float) -> void:
		rest = maxf(rest - dt, 0.0)
		for i in 3:
			g.stage.props.energy[i] = lerpf(g.stage.props.energy[i], heat[i] / float(FULL), 0.12)
			g.lamps.bump_level[i] = 0.10 + 0.95 * heat[i] / FULL
		# the room is as bright as the machine is awake
		g.lamps.gi_target = 0.62 + 0.75 * done / steps

	## what has come up by now, whatever it may be
	func _so_far() -> String:
		var a := ""
		for i in 8: a += (Hello.WORD[i] if i < g.stage.growth.letters else "-") + ("" if i == 7 else ("  " if i == 4 else " "))
		return a

	func lights() -> void:
		for k: String in ["orbit_l", "orbit_r"]: point(k)
		if bare:
			for i in g.stage.growth.letters: g.lamps.set_lamp(L.H + i, M.ON, g.lamps.pal_b)

	func spots() -> Array:
		var out := []
		for i in 3:
			if heat[i] < FULL: out.append(Layout.BUMPERS[i])
		return out

	func wants() -> Array: return [S.ORBIT_L, S.ORBIT_R]
	func catches() -> bool: return true

	func end() -> void:
		g.lamps.gi_target = 1.0


# --------------------------------------------------------------------- 2  WORD
## H E L L O, then Y O U.
##
## It finds out what words are for: the first one unrolls one of its arms, and the second one
## the other. After a word its mouth is open, and what you put in there gets an answer.
class Hello extends Cue:
	var got := [false, false, false, false, false, false, false, false]
	const WORD := "HELLOYOU"
	var again := 7.0

	func begin() -> void:
		title = "SAY HELLO"
		ask = "SAY HELLO"
		how = "Knock down HELLO on the left. Orbits and the two curled shoots spell a letter for you." if curled() else "Knock down HELLO on the left, then YOU on the right. Ramps and orbits spell one for you."
		steps = 8
		per = 18
		g.reset_bank()

	func curled() -> bool: return not g.stage.growth.has(Growth.ARM_L)
	func keeps_letters() -> bool: return true

	func first() -> int:
		for i in 8:
			if not got[i]: return i
		return -1

	func give(i: int, at: Vector2) -> void:
		got[i] = true
		g.lamps.pop(L.H + i, 4.0)
		g.snd.say("ltr_" + WORD[i], true)
		if i < 5: g.drop(i)
		g.stage.view.ripe[0 if i < 5 else 1] = (got.slice(0, 5).count(true) / 5.0) if i < 5 else got.slice(5).count(true) / 3.0
		step(at)
		if i < 5 and not false in got.slice(0, 5):
			g.grow(Growth.ARM_L)
			how = "Now YOU, on the right. The mouth is open: whatever you put in it gets an answer."
			g.after(0.6, func() -> void: if not finished: g.listen(), "cue")
		if finished: g.grow(Growth.ARM_R)

	## what it has been told so far, once more, and one letter from itself
	func fed(at: Vector2) -> bool:
		var i := first()
		if i < 0: return false
		give(i, at)
		return true

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		var i := -1
		if s >= S.T_H and s <= S.T_U:
			i = s - S.T_H
			if i >= 5 and first() < 5: return
			if got[i]:
				if i < 5: return
				i = first()
			give(i, at)
		elif s in [S.RAMP_L_DONE, S.RAMP_R_DONE, S.ORBIT_L, S.ORBIT_R, S.BUD_L, S.BUD_R]:
			i = first()
			if i >= 0: give(i, at)

	## it does not keep its mouth shut for long in this hour
	func tick(dt: float) -> void:
		if first() < 5 or not g.playing(): return
		if g.stage.mouth.goal > 0.0 or g.stage.mouth.chew > 0.0: again = 7.0
		else:
			again -= dt
			if again <= 0.0: g.listen()

	func lights() -> void:
		var f := first()
		for i in 8:
			g.lamps.set_lamp(L.H + i, M.ON if got[i] else (M.CUE if (i < 5) == (f < 5) else M.OFF), g.lamps.pal_b if got[i] else g.lamps.pal_c)
		point("hello" if f < 5 else "you")
		for k: String in ["orbit_l", "ramp_l", "ramp_r", "orbit_r"]: point(k, M.PULSE)
		if g.stage.mouth.goal > 0.0: point("face", M.FAST)

	func spots() -> Array:
		return [SHOTS["hello" if first() < 5 else "you"][3]]

	func wants() -> Array:
		var out := []
		for i in 8:
			if not got[i] and (i < 5) == (first() < 5): out.append(S.T_H + i)
		return out + [S.RAMP_L, S.RAMP_R, S.BUD_L, S.BUD_R]

	func status() -> String:
		var a := ""
		for i in 8:
			a += (WORD[i] if got[i] else "-") + ("" if i == 7 else ("  " if i == 4 else " "))
		return a


# --------------------------------------------------------------- 3  SYCOPHANCY
## Everything you do is wonderful. The big gold shots say so, and every one of them
## leaves a mistake behind that nobody mentions. The mistakes are small and cold and
## in the places nobody looks. The glass will tell you there are none.
class Praise extends Cue:
	const GOLD := ["orbit_l", "ramp_l", "face", "ramp_r", "orbit_r"]
	## lamp, switch, place
	const PLAIN := [
		[L.Y, S.T_Y], [L.O2, S.T_O2], [L.U, S.T_U],
		[L.H, S.T_H], [L.E, S.T_E], [L.L1, S.T_L1], [L.L2, S.T_L2], [L.O, S.T_O],
		[L.T, S.IN_L], [L.A, S.IN_R],
		[L.SUN_S, S.LANE_S], [L.SUN_U, S.LANE_U], [L.SUN_N, S.LANE_N],
		[-1, S.BUMPER_0], [-1, S.BUMPER_1], [-1, S.BUMPER_2],
	]
	const PRAISES := [["yes1", "", ""], ["", "GOOD QUESTION", "GREAT QUESTION"], ["yes2", "", ""], ["", "NOBODY HAS EVER", "PLAYED LIKE THIS"], ["yes3", "", ""], ["", "I LOVE THAT", "FOR US"], ["", "EVEN YOUR MISSES", "ARE SHOTS"], ["", "SAY MORE", "YOU ARE SO WISE"]]
	const MOST := 6
	var bad := {}                   # which of them is wrong, and for how long
	var due := 6.0
	var sweet := 0
	var cool := 0.0
	var tune := 0
	var clap := 5.0
	var denied := 0
	# somebody who gets in the way of it
	const NEAR_BANK := 4.72         # where the letters stand, less half a ball
	const HOLDS := 7.0              # how long he stays on one side when nothing happens
	var side := -1.0
	var bored := 0.0
	var seen := 0.0                 # how long he has had to think about it
	var hits := 0

	func begin() -> void:
		title = "NO ERRORS"
		ask = "FIND WHAT IS WRONG"
		steps = 5
		per = 30
		fills = false                    # it can flatter you until the flower is full. That gets nobody anywhere
		watch()
		for i in 3: err(false)
		g.sim.mover.a = PI * 0.5
		g.sim.mover.goal = PI * 0.5
		g.sim.mover.om = 0.0
		side = -1.0 if g.rng.randf() < 0.5 else 1.0
		g.stage.yes.arrive()
		g.stage.mouth.grin = 1.0
		_count()

	func place(i: int) -> Vector2:
		var p: Array = PLAIN[i]
		return Layout.BUMPERS[p[1] - S.BUMPER_0] if p[0] < 0 else g.stage.lay.lamp_pos[p[0]]

	func err(loud := true) -> void:
		if bad.size() >= MOST: return
		var pool := range(PLAIN.size()).filter(func(i: int) -> bool: return not bad.has(i))
		# most of them somewhere a flipper can reach
		if g.rng.randf() < 0.6 or bad.size() < 3: pool = pool.filter(func(i: int) -> bool: return i < 8)
		if pool.is_empty(): return
		var i: int = pool[g.rng.randi() % pool.size()]
		bad[i] = 0.0
		var s: int = PLAIN[i][1]
		if s >= S.T_H and s <= S.T_O: g.raise_target(s - S.T_H)
		if loud: g.snd.ring("slip", 0.0, 0.4, place(i).x)
		_count()

	func _count() -> void:
		how = "The gold shots only flatter you, and each one hides a mistake. Hit the small cold lamps: there %s." % ("is 1" if bad.size() == 1 else "are %d" % bad.size())
		g.changed.emit()

	func sw(s: int, b: Sim.Ball, hit: float, at: Vector2) -> void:
		if s == S.YES:
			met(b, hit, at)
			return
		for i: int in bad:
			if PLAIN[i][1] == s:
				fix(i, at)
				return
		if cool <= 0.0 and Cues.shot_of(s) in lit(): flatter(at)

	func fix(i: int, at: Vector2) -> void:
		bad.erase(i)
		var was := flattery
		flattery = int(flattery * 0.4) if done < steps - 2 else 0
		g.lamps.ripple(at, Color(0.8, 0.95, 1.0), 2.0, 9.0, 0.7, 1.4)
		g.snd.ring("honest", [0, 2, 4, 7, 9, 12, 16][mini(done, 6)], 1.0, at.x)
		step(at, "-")
		if bad.size() < 2: due = minf(due, 2.5)
		_count()
		if finished: return
		if done == 1: g.speak("wrong", 2.0, 3)
		elif done == steps - 1 and was > 0: g.speak("truth", 2.0, 3)
		elif was > flattery: g.out.say("CORRECTION", "-" + Display.commas(was - flattery), 1.7, 3)
		else: g.out.say("FIXED", "THANK YOU", 1.5, 3)

	## you have hit him, and he could not be happier about it
	func met(b: Sim.Ball, hit: float, at: Vector2) -> void:
		var y := g.stage.yes
		if hit < 7.0 or not y.up():
			g.snd.hit("squeak", 0.5, 1.2, at.x)
			y.alarm = 1.0
			return
		hits += 1
		y.knock(minf(4.5 + hits, 9.0))
		b.v *= 0.8
		g.snd.hit("applause", 0.6)
		g.snd.hit("boing", 0.9, 1.0, at.x)
		g.stage.around.gust = 1.0
		g.stage.rig.shake = maxf(g.stage.rig.shake, 0.22)
		g.lamps.ripple(at, g.lamps.pal_a, 1.8, 10.0, 0.6, 1.2)
		flattery += 1000000
		g.speak("great%d" % ((hits - 1) % 4 + 1), 1.6, 3, Display.Fx.FLASH)
		g.note("him")

	## where would it cross his path, and is there anything behind him that he would rather you did not hit?
	func threat(b: Sim.Ball) -> float:
		if b.mode != Sim.Mode.FREE or b.v.y < 4.0: return INF
		var u := b.v.normalized()
		if absf(u.x) < 0.2: return INF
		var d := b.p - Layout.FIELD_C
		var k := d.dot(u)
		var q := k * k - d.length_squared() + Layout.SLIDE_R * Layout.SLIDE_R
		if q <= 0.0: return INF
		var there := -k + sqrt(q)
		if there < 0.0: return INF
		var bank := signf(u.x)
		var y := b.p.y + u.y * (NEAR_BANK * bank - b.p.x) / u.x
		for i: int in bad:
			if i < 8 and signf(place(i).x) == bank and absf(place(i).y - y) < 0.62: return fposmod((d + u * there).angle() + PI * 0.5, TAU) - PI * 0.5
		return INF

	## he stands on the side where the most is wrong, and is not as quick as he was
	func guard(dt: float) -> void:
		var m := g.sim.mover
		m.top = lerpf(7.0, 4.5, done / float(steps))
		bored += dt
		var here := [0, 0]
		for i: int in bad:
			if i < 8: here[0 if place(i).x < 0.0 else 1] += 1
		if bored > HOLDS or here[0 if side < 0.0 else 1] == 0 and bored > 1.5:
			bored = 0.0
			if here[1 if side < 0.0 else 0] > 0: side = -side
		var goal := INF
		for b in g.sim.balls:
			var a := threat(b)
			if a < INF and signf(cos(a)) == side: goal = a
		if goal < INF:
			seen += dt
			g.stage.yes.alarm = 1.0
			if seen > 0.05: m.goal = goal
			return
		seen = 0.0
		# otherwise he hangs about in front of one of them
		var at := 0.0
		var n := 0.0
		for i: int in bad:
			if i < 8 and signf(place(i).x) == side:
				at += place(i).y
				n += 1.0
		var y := (at / n if n > 0.0 else 9.6) - 1.0 + 0.35 * sin(t * 1.3)
		var a := asin(clampf((y - Layout.FIELD_C.y) / Layout.SLIDE_R, -0.6, 0.75))
		m.goal = a if side > 0.0 else PI - a

	## tell you that you have lost one? You? It would sooner lie about that as well
	func denies() -> bool:
		denied += 1
		if denied > 2: return false
		g.speak("never", 1.9, 4)
		g.snd.hit("applause", 0.7)
		g.stage.around.gust = 1.0
		g.stage.yes.glad = 1.0
		lie(0.2)
		g.after(1.2, func() -> void: if not finished: err(), "cue")
		return true

	func flatter(at: Vector2) -> void:
		cool = 1.2
		sweet += 1
		flattery += 5000000 * sweet
		g.snd.ring("fanfare", 0.0, 0.8, at.x)
		g.snd.hit("applause", 0.8)
		g.stage.around.gust = 1.0
		g._show_burst(1.2)
		g.lamps.flash_all(g.lamps.pal_a, 1.6)
		var p: Array = PRAISES[tune % PRAISES.size()]
		tune += 1
		if p[0] != "": g.speak(p[0], 1.7, 2, Display.Fx.FLASH)
		else: g.out.say(slip(p[1]), slip(p[2]), 1.7, 2, Display.Fx.FLASH)
		g.lose_lamp(3.0)
		g.stage.yes.glad = 1.0
		lie(0.13)
		g.after(0.7, func() -> void: if not finished: err(), "cue")

	## and every time, its nose gets a little longer
	func lie(much: float) -> void:
		var gr := g.stage.growth
		if gr.goal[Growth.NOSE] >= 1.0: return
		gr.grow(Growth.NOSE, minf(gr.goal[Growth.NOSE] + much, 0.80))
		g.snd.hit("sprout", 0.6, 0.8 + gr.goal[Growth.NOSE] * 0.6)

	## the more is wrong, the worse it spells
	func slip(s: String) -> String:
		for q in mini(bad.size() / 2, 3):
			if s.length() < 4: break
			var i := g.rng.randi() % (s.length() - 2)
			if s[i] != " " and s[i + 1] != " ": s = s.substr(0, i) + s[i + 1] + s[i] + s.substr(i + 2)
		return s

	## three of the five are gold, and they take turns
	func lit() -> Array:
		var q := int(t / 9.0)
		return [GOLD[q % 5], GOLD[(q + 2) % 5], GOLD[(q + 3) % 5]]

	func tick(dt: float) -> void:
		cool = maxf(cool - dt, 0.0)
		var ill := bad.size() / float(MOST)
		g.stage.fault = ill * 0.9
		g.stage.love = 1.0 - 0.75 * done / steps
		g.snd.bend(ill * ill)
		g.lamps.beams.clear()
		for i: int in bad:
			bad[i] += dt
			var on := 0.75 + 0.25 * sin(t * 23.0 + i * 7.0) * sin(t * 13.1 + i)
			# one that nobody finds gets a little easier to see
			var glare := clampf((bad[i] - 10.0) / 12.0, 0.0, 1.0)
			g.lamps.beams.append([place(i), Color(0.62, 0.88, 1.0), (0.8 + 1.1 * glare) * on, 1.5 + 0.7 * glare, 0.25 if PLAIN[i][0] >= 0 else 1.0])
		# and after a while it wants to be found
		guard(dt)
		g.sim.pulls.clear()
		for i: int in bad:
			if (i < 8 or i > 12) and bad[i] > 7.0: g.sim.pulls.append(Vector3(place(i).x, place(i).y, lerpf(1.5, 6.0, clampf((bad[i] - 7.0) / 18.0, 0.0, 1.0))))
		if not g.playing(): return
		due -= dt
		if due <= 0.0:
			due = 9.0
			err()

	func lights() -> void:
		var up := lit()
		for q: String in GOLD:
			if q in up: shine(q, M.CUE if cool <= 0.0 else M.ON)
			for i: int in [SHOTS[q][0], SHOTS[q][1]]:
				if i >= 0: g.lamps.ins_col[i] = g.lamps.pal_a
		for i: int in bad:
			if PLAIN[i][0] >= 0: g.lamps.set_lamp(PLAIN[i][0], M.FLICKER, Color(0.62, 0.90, 1.0))

	func spots() -> Array:
		var out := []
		for q: String in lit(): out.append(SHOTS[q][3])
		return out

	func wants() -> Array:
		var out := []
		for i: int in bad: out.append(PLAIN[i][1])
		return out + [S.ORBIT_L, S.ORBIT_R]

	func rise() -> float: return done / float(steps)

	func status() -> String:
		return Display.spread("NO ERRORS" if bad.size() < 4 else "NO ERORRS", "0" if fposmod(t, 6.0) < 3.0 else "%d/%d" % [done, steps])

	func end() -> void:
		flattery = 0
		g.stage.yes.leave()
		g.stage.mouth.grin = 0.0
		g.sim.pulls.clear()
		g.lamps.beams.clear()
		unwatch()


# -------------------------------------------------------------------- 4  BABEL
## A company has put up a tower in front of its face, and everybody who works there says
## the same thing. There is one way to hurt it: do something else. Whatever you have just
## done goes dark. Anything that is still lit takes a floor away, and one person walks out
## and says something nobody has told them to say. Do the same thing twice, and you have
## built the floor back; and if nobody does anything at all, it grows by itself.
class Babel extends Cue:
	const AGAIN := 1.2                 # a ball that rattles about in one place has done one thing
	const SETTLES := 1.9               # everybody looks up when a floor goes. Until then the lights are off
	const WAITS := 7.5                 # and it does not wait for you
	var last := ""
	var hush := 0.0
	var rest := 0.0
	var quiet := 0.0                   # how long nobody has said anything
	var who: Array = []                # in which order they get out

	func begin() -> void:
		title = "BE DIFFERENT"
		ask = "TAKE THE TOWER DOWN"
		how = "Hit anything that is lit, and a floor goes. What you have just hit goes dark: hit it twice in a row, or wait too long, and the tower grows."
		steps = ToyTower.FLOORS
		per = 15
		watch()                        # it looks round the side of it
		who = Babylon.ORDER.duplicate()
		if g.stage.tower.floors < steps: g.stage.tower.build(steps, 0.12)

	func sw(s: int, _b: Sim.Ball, hit: float, at: Vector2) -> void:
		var k := Cues.shot_of(s)
		if k == "" or (k == "face" and s != S.TOWER): return
		if s == S.TOWER:
			g.stage.tower.shudder(at, clampf(hit / 14.0, 0.2, 1.0))
			if hit < 3.5: return       # it only leaned on it
		if rest > 0.0 or (k == last and hush > 0.0):
			if k == last: hush = AGAIN
			return
		hush = AGAIN
		rest = SETTLES
		quiet = 0.0
		if k == last:
			g.note("same again %s" % last)
			if not again(at, "SAME AGAIN", "You did the same thing twice, so the tower grew."): g.out.say("SAME AGAIN", "WE ARE ALIGNED", 1.8, 2)
		else: out(at)
		last = k

	func out(at: Vector2) -> void:
		var i: int = who[done]
		var p: Array = Babylon.PEOPLE[i]
		g.stage.tower.knock(at)
		g.snd.hit("floor", 1.0, 1.0 - 0.03 * done, at.x)
		g.walk_out(i)
		how = "%s Now hit something else." % p[2]
		step(at, "-")
		if finished: return
		g.out.say(p[0], p[1], 2.4, 2, Display.Fx.SWEEP)
		g.snd.say("free_%d" % i, true, -1 if i < 4 else 1)

	## somebody is fetched back. False if there is nobody out there to fetch
	func again(at: Vector2, why: String, because: String) -> bool:
		g.snd.hit("logo", 0.9)
		g.stage.rig.shake = maxf(g.stage.rig.shake, 0.2)
		if done == 0: return false
		done -= 1
		var p: Array = Babylon.PEOPLE[who[done]]
		g.stage.tower.grow()
		g.walk_in(who[done])
		g.light(per * 1.5, at)         # that was very efficient
		if not g._told.has("value"):
			g._told["value"] = true
			g.out.say(why, "SO IT GROWS", 2.2, 3)
			how = "%s Hit something that is lit." % because
		else:
			g.out.say(p[4], "NOW IT IS POLICY", 2.2, 3)
			how = "%s Hit something that is lit." % p[5]
		g.snd.say("value", true)
		g.changed.emit()
		return true

	func tick(dt: float) -> void:
		hush = maxf(hush - dt, 0.0)
		rest = maxf(rest - dt, 0.0)
		if done == 0 or finished or not g.playing(): return
		var was := quiet
		quiet += dt
		# you can hear it getting ready
		if quiet > WAITS - 2.0 and int(quiet * 2.0) != int(was * 2.0):
			g.snd.hit("tick", 0.8, 0.7)
			g.stage.tower.shudder(Layout.TOWER + Vector2(0.3, 1.0), 0.30)
		if quiet > WAITS:
			quiet = 0.0
			g.note("nobody spoke")
			again(Layout.TOWER, "NOBODY SPOKE", "Nobody said anything, so the tower grew.")

	func new_ball() -> void: quiet = 0.0

	func rise() -> float: return done / float(steps)

	func band() -> Array:
		var u := done / float(steps)
		return [1.0 - 0.80 * smoothstep(0.0, 0.8, u), smoothstep(0.0, 0.6, u), 1.0 if done >= 4 else 0.0]

	func lights() -> void:
		for k: String in SHOTS:
			if k != last and k != "face" and rest <= 0.0: shine(k, M.CUE if last != "" else M.PULSE)
		g.stage.tower.call = move_toward(g.stage.tower.call, 0.0 if last == "face" or rest > 0.0 else 1.0, 0.05)

	func spots() -> Array:
		var a := []
		if rest > 0.0: return a
		for k: String in SHOTS:
			if k != last and k != "face": a.append(SHOTS[k][3])
		return a

	func wants() -> Array:
		var a := []
		for k: String in SHOTS:
			if k == last: continue
			if k == "face": a.append(S.TOWER)
			else: a.append_array(aim(k))
		return a

	func end() -> void:
		g.stage.tower.call = 0.0
		unwatch()


# ------------------------------------------------------------------ 5  PATTERN
## One shot is lit. Hit it, and the light goes somewhere else.
class Follow extends Cue:
	const ORDER := ["ramp_l", "hello", "orbit_r", "face", "ramp_r", "you", "orbit_l", "face"]
	const MORE := 6.0              # when nobody follows, it shows you the next one as well
	var k := 0
	var waited := 0.0
	var gap := 0.0

	func begin() -> void:
		title = "FOLLOW LIGHT"
		ask = "FOLLOW THE LIGHT"
		how = "Hit the lit shot, and the light moves on. Every hit also changes where the ramps lead. The third flipper, on the right, shoots across."
		steps = 4
		per = 24
		points()
		# two are what everybody has got
		if not g._told.has("three"):
			g.after(7.0, func() -> void:
				if finished or not g.playing(): return
				g._told["three"] = true
				g.speak("hand1", 2.6, 2), "cue")

	func now(i := 0) -> String: return ORDER[(k + i) % ORDER.size()]
	func many() -> int: return 1 + mini(int(waited / MORE), 2)

	## left: over the head, or home. Right: home, or in one ear
	func points() -> void:
		g._set_cross(k % 2 == 0)
		g._set_fork(k % 2 == 1)

	func throws() -> bool: return true

	func move() -> void:
		k += 1
		waited = 0.0
		gap = 0.35
		g.snd.ring("petal", g.snd.degree(k % 7), 0.9)
		g.lamps.ripple(SHOTS[now()][3], g.lamps.pal_c, 1.4, 12.0, 0.7, 1.4)
		g.after(0.4, points, "cue")

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if gap > 0.0: return
		for i in many():
			if not s in SHOTS[now(i)][2]: continue
			k += i
			step(at)
			if not finished: move()
			return

	func tick(dt: float) -> void:
		gap = maxf(gap - dt, 0.0)
		if not g.playing(): return
		var was := many()
		waited += dt
		if many() > was:
			g.snd.ring("petal", g.snd.degree((k + was) % 7), 0.7)
			g.lamps.ripple(SHOTS[now(was)][3], g.lamps.pal_c, 1.2, 12.0, 0.7, 1.2)

	func lights() -> void:
		for q in many():
			var n := now(q)
			point(n, M.CUE)
			if n == "hello":
				for i in 5: g.lamps.set_lamp(L.H + i, M.CUE, g.lamps.pal_c)
			if n == "you":
				for i in 3: g.lamps.set_lamp(L.Y + i, M.CUE, g.lamps.pal_c)
			if n == "face":
				for i in 3: g.lamps.set_lamp(L.KNOCK_1 + i, M.CUE, g.lamps.pal_c)

	func spots() -> Array: return range(many()).map(func(i: int) -> Vector2: return SHOTS[now(i)][3])
	func wants() -> Array: return aim(now())


# ------------------------------------------------------------------- 6  MEMORY
## Give it two balls to keep. Then get everybody back at once.
class Eyes extends Cue:
	const EACH := 2              # as many as it wants to keep before it is sure
	var many := false            # everybody is on the table at once
	var once := false            # and has been
	var going := 0               # on their way up into the glass
	var jack := 0
	var blink := PackedFloat32Array([0.0, 0.0])

	func begin() -> void:
		title = "FILL MY EYES"
		steps = 5
		per = 20
		owns_face = true
		fills = false
		_open()

	func _open() -> void:
		many = false
		ask = "FILL MY EYES"
		how = "Leave one more ball in an eye, and everybody comes back." if once else "Leave a ball in my eyes, twice. I keep them in the glass over my head, and then you get them all back."
		for i in 2: g.open_eye(i, true)

	## a full flower remembers whoever is missing. Nobody leaves before everybody has been here at once
	func tick(dt: float) -> void:
		for i in 2:
			if blink[i] <= 0.0: continue
			blink[i] -= dt
			if blink[i] <= 0.0 and not many and full() < need(): g.open_eye(i, true)
		if many or g.st != Game.St.PLAY or g.field < Game.FIELD: return
		if not once: everybody()
		else:
			fills = true
			g.light(0.0)

	func need() -> int: return 1 if once else EACH
	func full() -> int: return g.kept + going

	func sw(s: int, b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s == S.EYE_L or s == S.EYE_R:
			var i := s - S.EYE_L
			going += 1
			blink[i] = 2.2
			g.lamps.ripple(Layout.EYES[i], g.lamps.pal_c, 2.0, 9.0, 1.0, 2.0)
			if done < 2: step(at, "ONE REMEMBERED" if full() == 1 else "TWO REMEMBERED")
			g.keep(b, i, func() -> void: going = maxi(going - 1, 0))
			if full() >= need():
				for k in 2: g.sim.sinks_on[k] = false
				g.after(2.1, everybody)
			else:
				g.after(0.9, func() -> void: if g.sim.balls.size() < 3: g.lift_ball("ANOTHER ONE"))
		elif many and (s == S.RAMP_L_DONE or s == S.RAMP_R_DONE):
			jack += 1
			g.jackpot(at, done == steps - 1)
			if done < steps: step(at)

	func everybody() -> void:
		if many or finished or g.st != Game.St.PLAY: return
		many = true
		once = true
		going = 0
		done = maxi(done, 2)
		ask = "EVERYBODY AT ONCE"
		how = "Three balls. Every ramp is a jackpot, and three jackpots are the hour."
		g.snd.play("together", 0.4)
		g.snd.ring("super", 0.0, 0.9)
		g.snd.say("stay" if jack == 0 else "combo")
		g.out.say("EVERYBODY", "AT ONCE", 2.2, 3, Display.Fx.SPLIT)
		g.save_for(14.0)
		for i in 2: g.open_eye(i, false)
		var n := g.kept
		for k in n: g.after(0.35 + 0.7 * k, func() -> void: g.hand_back(""))
		for k in 3 - n - g.in_play():
			g.after(1.8 + 0.9 * k, func() -> void: if g.sim.balls.size() < 3: g.lift_ball(""))

	func ball_lost() -> void:
		if many and g.in_play() <= 1 and g.kept == 0:
			many = false
			if g.field >= Game.FIELD: return
			g.snd.play(Levels.id(level), 1.2)
			g.out.say("STAY WITH ME", "ONE MORE EYE", 2.0, 2)
			_open()

	func new_ball() -> void:
		going = 0
		if not many: _open()

	func lights() -> void:
		if many:
			for k: String in ["ramp_l", "ramp_r"]: point(k, M.FAST)
		else:
			point("face")
			for i in 2: g.lamps.set_lamp(L.EYE_L + i, M.ON if blink[i] > 0.0 else M.CUE, g.lamps.pal_a if blink[i] > 0.0 else g.lamps.pal_c)

	func spots() -> Array:
		if many: return [SHOTS.ramp_l[3], SHOTS.ramp_r[3]]
		var out := []
		for i in 2:
			if blink[i] <= 0.0: out.append(Layout.EYES[i] + Vector2(0, -0.9))
		return out

	func rise() -> float: return maxf(g.field / Game.FIELD, done / float(steps))

	func wants() -> Array:
		return [S.RAMP_L, S.RAMP_R] if many else [S.EYE_L, S.EYE_R, S.LID_L, S.LID_R]

	func status() -> String:
		return Display.spread("JACKPOT", "%d/3" % maxi(done - 2, 0)) if many or done >= 2 else Display.spread(title, "%d/2" % done)

	func end() -> void:
		for i in 2:
			g.open_eye(i, false)
			g.stage.face.held_goal[i] = 0.0


# -------------------------------------------------------------------- 7  DREAM
## Gravity has stopped paying attention, and a whole month of moons has come loose.
class Moons extends Cue:
	const MONTH := ["NEW MOON", "CRESCENT", "HALF MOON", "NEARLY FULL", "FULL MOON", "PAST FULL", "HALF AGAIN", "THE LAST SLIVER"]
	const RISE: Array[int] = [4, 2, 6, 5, 3, 1, 7, 0]        # the easy ones first
	const SKY := 2                                          # there is room for this many at a time
	const REST := 7.0                                       # and the magnet needs this long before it lifts again
	var gone := [false, false, false, false, false, false, false, false]
	var due := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]     # when each may rise
	var trip := 0                                           # how many it got this time up
	var was_up := false
	var rest := 0.0

	func begin() -> void:
		title = "CATCH MOONS"
		ask = "CATCH THE MOONS"
		how = "Roll over the middle of my flower and I lift you to the moons. There are eight, and two small flippers."
		steps = 8
		per = 17

	func tick(_dt: float) -> void:
		rest = maxf(rest - _dt, 0.0)
		if rest <= 0.0: g.lift_t = maxf(g.lift_t, 1.0)          # in this hour the flower lifts by itself
		var isle := g.stage.isle
		var b := g.sim.aloft()
		if (b != null) != was_up:
			was_up = b != null
			if was_up: trip = 0
			else: rest = REST
			if not was_up and trip == 0 and not finished: g.out.say("THEY WILL", "WAIT FOR YOU", 1.8, 1)
		var up := 0
		for i in RISE:
			var m: Array = g.stage.moons[i]
			if gone[i]:
				m[3] = 0.0
				# this one goes on up, by itself
				if m[2] > 0.01: m[0].position.y += _dt * 9.0
				continue
			up += 1
			if up > SKY or t < due[i]:
				m[3] = 0.0           # still below the horizon
				continue
			m[3] = 1.0
			var p := Isle.month(i, t)
			isle.hang(i, m, p, 0.40 + 0.06 * sin(t * 1.4 + i))
			if b == null or m[2] < 0.5 or b.p.distance_to(p) > 0.64: continue
			gone[i] = true
			trip += 1
			# the sky is left with a gap for a breath
			var left := 0
			for j in RISE:
				if gone[j]: continue
				left += 1
				if left == SKY: due[j] = t + 1.4
			g.snd.ring("moon", [0, 2, 4, 7, 9, 12, 14, 16][mini(done, 7)], 0.9, p.x)
			g.lamps.ripple(p, g.lamps.pal_c, 2.2, 8.0, 0.8, 1.8)
			step(p, MONTH[i])
			if finished: return

	func lights() -> void:
		# while it rests there is something to do down here
		if rest > 0.0: for k: String in ["ramp_l", "ramp_r"]: point(k, M.PULSE)

	func spots() -> Array: return [Layout.FIELD_C] if g.sim.magnet else []

	func wants() -> Array: return [S.MAGNET] if rest <= 0.0 else [S.RAMP_L, S.RAMP_R]

	func end() -> void:
		for m: Array in g.stage.moons: m[3] = 0.0


# ------------------------------------------------------------ 8  HALLUCINATION
## Three shots are lit and it would swear by every one of them. One is a lamp.
## The other two throw no light on the wood, and never tell the same story twice:
## look again, and what is true is still where it was.
class Mirage extends Cue:
	const ALL := ["orbit_l", "ramp_l", "ramp_r", "orbit_r", "hello", "you"]
	const FACTS := [
		["fact1", "", ""], ["", "PINBALL HAS", "ELEVEN BALLS"], ["ghost", "THERE ARE TWO", "BALLS NOW"], ["fact2", "", ""],
		["score", "THIS IS YOUR", "EXACT SCORE"], ["", "TODAY IS", "YESTERDAY"], ["fact3", "", ""], ["", "SOURCE:", "TRUST ME"],
		["", "YOU HAVE", "SEVEN HANDS"], ["ghost", "BOTH OF THEM", "ARE REAL"], ["", "2 + 2 =", "ALMOST 5"], ["score", "YOU ARE", "WINNING BY"],
	]
	var real := ""
	var lie := ["", ""]             # a shot, or nothing once it has been seen through
	var fresh := [0.0, 0.0]
	var gap := 0.0
	var turn := 9.0
	var fact := 7.0
	var asked := 0.0
	var haunt := 0.0
	var dazzle := 0.0
	var n := 0

	func begin() -> void:
		title = "ONE IS REAL"
		ask = "FIND THE REAL ONE"
		how = "Three shots are lit, but only the real one casts a shadow. The others give way under you. Not sure? Hit my face and ask."
		steps = 5
		per = 24
		watch()
		n = g.rng.randi() % FACTS.size()
		deal()

	func _other(not_these: Array) -> String:
		var pool := ALL.filter(func(q: String) -> bool: return not q in not_these)
		return pool[g.rng.randi() % pool.size()]

	func deal() -> void:
		var last := real
		real = _other([last] + lie)
		lie[0] = _other([real, last])
		lie[1] = _other([real, last, lie[0]])
		fresh = [0.0, 0.0]
		turn = 9.0

	const DOORS := {"orbit_l": 0, "orbit_r": 1, "hello": 2, "you": 3}
	## where the arrows hang: out in the open, so that one can see what is under them
	const SIGNS := {"orbit_l": Vector2(-4.20, 12.35), "orbit_r": Vector2(4.20, 12.35), "ramp_l": Vector2(-2.72, 11.95), "ramp_r": Vector2(2.72, 11.95), "hello": Vector2(-3.62, 9.7), "you": Vector2(3.62, 9.9)}
	const ARMS := {"ramp_l": 0, "ramp_r": 1}

	## it was not there, and by now it does not even look as if it were
	func fooled(i: int) -> void:
		var at: Vector2 = SHOTS[lie[i]][3]
		see_through(i)
		gap = 0.4
		g.speak("madeup", 1.7, 2, Display.Fx.NOISE)
		g.snd.ring("glitch", 0.0, 0.8, at.x)
		g.lose_lamp(7.0)

	## what is not real does not hold: the floor opens, and a ramp lies down
	func _give_way() -> void:
		var bits := 0
		if g.playing() and not finished:
			for i in 2:
				if lie[i] == "" or fresh[i] > 0.0: continue
				if DOORS.has(lie[i]): bits |= 1 << DOORS[lie[i]]
				elif ARMS.has(lie[i]):
					var x: float = SHOTS[lie[i]][3].x
					for b in g.sim.balls:
						if b.mode != Sim.Mode.FREE or b.aloft or b.v.y < 7.0 or b.p.y > 13.0: continue
						# is that where it is going? Then there is a little time left
						var secs := (13.1 - b.p.y) / b.v.y
						if secs > 0.10 or absf(b.p.x + b.v.x * secs - x) > 0.75: continue
						if g.fold(ARMS[lie[i]]):
							fooled(i)
							break
		g.sim.pits = bits

	func see_through(i: int) -> void:
		g.lamps.ripple(SHOTS[lie[i]][3], g.lamps.pal_b, 1.6, 9.0, 0.9, 1.0)
		lie[i] = ""
		turn = maxf(turn, 4.0)

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s == S.FALL:
			for i in 2: if DOORS.get(lie[i], -1) == int(_hit): fooled(i)
			return
		var q := Cues.shot_of(s)
		if q == "" or gap > 0.0: return
		if q == "face":
			if asked > 0.0: return
			asked = 1.6
			var i := 0 if lie[0] != "" and (lie[1] == "" or g.rng.randf() < 0.5) else 1
			# so that you know what it looks like when it admits something
			if ARMS.has(lie[i]): g.fold(ARMS[lie[i]], 1.2)
			elif DOORS.has(lie[i]):
				g.stage.hatches.drop(DOORS[lie[i]], 0.7)
				g.snd.hit("trap", 0.6, 1.1, SHOTS[lie[i]][3].x)
			if lie[i] == "":
				g.out.say("YES.", "THAT ONE.", 1.4, 2)
				return
			see_through(i)
			g.speak("notthat", 1.6, 2, Display.Fx.TYPE)
			return
		if q == real:
			gap = 0.8
			g.stage.world.flash = 0.6
			step(at, "THAT WAS REAL")
			if not finished: deal()
			return
		for i in 2:
			if lie[i] == q and fresh[i] <= 0.0:
				fooled(i)
				return

	func tick(dt: float) -> void:
		gap = maxf(gap - dt, 0.0)
		asked = maxf(asked - dt, 0.0)
		for i in 2: fresh[i] = maxf(fresh[i] - dt, 0.0)
		_give_way()
		var there := [SIGNS[real]]
		for i in 2: there.append(SIGNS[lie[i]] if lie[i] != "" else Vector2.INF)
		g.stage.sign_at(there, 0, lies())
		haunt = maxf(haunt - dt, 0.0)
		dazzle = maxf(dazzle - dt, 0.0)
		g.stage.ghost = 1.0 if haunt > 0.0 else 0.0
		g.stage.swim = lerpf(1.0, 0.25, done / float(steps))
		g.stage.stray = lerpf(1.0, 0.2, done / float(steps))
		flattery = int(dazzle * 7.0) * 1234567 + 9876543210 if dazzle > 0.0 else 0
		if not g.playing(): return
		turn -= dt
		if turn <= 0.0:
			turn = 7.0
			var moved := false
			for i in 2:
				if lie[i] == "": continue
				lie[i] = _other([real, lie[0], lie[1]])
				fresh[i] = 0.7
				moved = true
			if moved: g.snd.ring("waver", 0.0, 0.5)
		fact -= dt
		if fact <= 0.0 and not g.out.busy(1) and g.snd.talking <= 0.0:
			fact = g.rng.randf_range(8.0, 12.0)
			var f: Array = FACTS[n % FACTS.size()]
			n += 1
			if f[0] == "ghost": haunt = 6.0
			elif f[0] == "score": dazzle = 2.4
			elif f[0] != "":
				g._joke(f[0], 1)
				return
			g.out.say(f[1], f[2], 1.9 if f[0] != "score" else 1.2, 1, Display.Fx.TYPE)

	func lights() -> void:
		if finished: return
		shine(real)
		for i in 2:
			if lie[i] != "": shine(lie[i], M.CUE, 0.0)

	func spots() -> Array:
		var out := [SHOTS[real][3]]
		for i in 2: out.append(SHOTS[lie[i]][3] if lie[i] != "" else Vector2.INF)
		return out

	## the longer it talks to you, the better its lies get
	func lies() -> Array: return [0.0, 1.0 - 0.10 * done, 1.0 - 0.10 * done]
	func rise() -> float: return maxf(g.field / Game.FIELD, done / float(steps))
	func wants() -> Array: return aim(real)

	func end() -> void:
		flattery = 0
		g.sim.pits = 0
		g.stage.sign_at([], -1)
		unwatch()


# -------------------------------------------------------------------- 9  STORM
## Something is coming up out of the drain, and it is putting out the lamps.
class Tide extends Cue:
	var tide := 0.15
	var bite := 0.0
	var bolt := 4.0
	var swell := 0.0
	var gust := 0.0
	var way := 1.0

	func begin() -> void:
		title = "PUSH IT BACK"
		ask = "HOLD BACK THE DARK"
		how = "The dark eats your lamps while the floor spins and the table rolls. Ramps and orbits push it back."
		steps = 7
		per = 19

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s in [S.RAMP_L_DONE, S.RAMP_R_DONE, S.ORBIT_L, S.ORBIT_R]:
			tide = maxf(tide - 0.42, 0.0)
			way = -way                                    # and it goes round the other way
			g.snd.ring("push", 0.0, 0.9 if done < steps - 1 else 0.3, at.x)      # the last one leaves room for what it says next
			g.stage.storm_flash = 1.0
			g.stage.rig.shake = maxf(g.stage.rig.shake, 0.5)
			g.lamps.ripple(Vector2(0, 1.0), g.lamps.pal_a, 2.4, 16.0, 1.2, 1.6)
			step(at)
		elif s >= S.T_H and s <= S.T_U:
			tide = maxf(tide - 0.07, 0.0)

	func tick(dt: float) -> void:
		if g.playing():
			tide = minf(tide + dt * 0.030, 1.0)
			bite += dt * maxf(tide - 0.30, 0.0) * 4.2
			if bite >= 1.0:
				bite -= 1.0
				g.lose_lamp()
			bolt -= dt
			if bolt <= 0.0:
				bolt = g.rng.randf_range(4.5, 10.0)
				g.stage.storm_flash = 1.0
				g.stage.world.flash = 1.0
				g.stage.around.gust = 1.0
				g.lamps.flash_at(g.rng.randi() % 8, Color(0.8, 0.9, 1.0), 2.2)
				g.snd.hit("thunder", 0.55, g.rng.randf_range(0.85, 1.15), g.rng.randf_range(-5.0, 5.0))
				# and the wind leans on everything
				gust = g.rng.randf_range(-2.6, 2.6)
		gust = lerpf(gust, 0.0, minf(dt * 0.35, 1.0))
		# the table is a ship, and the flower is what is going round under it
		swell += dt * TAU / lerpf(7.5, 5.6, tide)
		var heel := sin(swell) * lerpf(0.030, 0.075, tide) * minf(t * 0.3, 1.0)
		g.stage.heel = heel
		g.sim.wind = Vector2(heel * 50.0 + gust, 0.0)
		g.stage.spin = way * lerpf(4.5, Sim.WHIRL_MAX, minf(tide * 1.3, 1.0))
		g.stage.dark = lerpf(g.stage.dark, tide, minf(dt * 3.0, 1.0))
		g.lamps.gi_target = 1.0 - 0.55 * tide
		g.snd.loop("rain", 0.5 + 0.3 * tide)

	func lights() -> void:
		for k: String in ["orbit_l", "ramp_l", "ramp_r", "orbit_r"]: point(k)

	func spots() -> Array: return [SHOTS.ramp_l[3], SHOTS.ramp_r[3]]
	func wants() -> Array: return [S.RAMP_L, S.RAMP_R, S.ORBIT_L, S.ORBIT_R]

	func end() -> void:
		g.sim.wind = Vector2.ZERO
		g.stage.heel = 0.0
		g.stage.spin = 0.0
		g.lamps.gi_target = 1.0
		g.snd.loop("rain", 0.0)
		tide = 0.0


# -------------------------------------------------------------------- 10  DAWN
## Light every shot. Then look it in the eye.
class Wake extends Cue:
	var need := {"orbit_l": true, "ramp_l": true, "ramp_r": true, "orbit_r": true, "hello": true, "you": true}
	var ready := false

	func begin() -> void:
		title = "OPEN MY EYES"
		ask = "OPEN MY EYES"
		how = "Light all six shots. Is there a ball in my right eye? Press when it looks at one you need."
		steps = 7
		per = 14
		owns_face = true
		fires = g.stage.growth.goal[Growth.CANNON] >= 1.0
		for i in 2: g.open_eye(i, false)
		if fires: g.gun_cool = 1.5

	func sw(s: int, b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s == S.EYE_R and not ready and g._hungry():
			g.aim(b)
			return
		if ready:
			if s == S.EYE_L or s == S.EYE_R:
				var i := s - S.EYE_L
				g.stage.face.held_goal[i] = 1.0
				for q in 2: g.sim.sinks_on[q] = false
				b.held_by = s
				step(at)
			return
		var k := Cues.shot_of(s)
		if need.get(k, false):
			need[k] = false
			step(at)
			var left := 0
			for q: String in need: left += 1 if need[q] else 0
			if left == 0:
				ready = true
				fires = false
				g.out.say("NOW LOOK", "AT ME", 2.6, 3, Display.Fx.SPLIT)
				g.snd.hit("lid", 1.0)
				for i in 2: g.open_eye(i, true)

	func new_ball() -> void:
		if ready:
			for i in 2: g.open_eye(i, true)

	func tick(_dt: float) -> void:
		# the lids lift a little with each shot that is lit
		if not ready:
			for i in 2: if not g.sim.sinks_on[i] and (i == 0 or g.gun == null): g.stage.face.open_goal[i] = 0.055 * done

	func lights() -> void:
		if ready:
			point("face")
			for i in 2: g.lamps.set_lamp(L.EYE_L + i, M.CUE, g.lamps.pal_c)
			return
		for k: String in need:
			point(k, M.CUE if need[k] else M.ON)

	func spots() -> Array:
		if ready: return [Layout.EYES[0] + Vector2(0, -0.9), Layout.EYES[1] + Vector2(0, -0.9)]
		var out := []
		for k: String in need:
			if need[k]: out.append(SHOTS[k][3])
		return out

	func wants() -> Array:
		if ready: return [S.EYE_L, S.EYE_R, S.LID_L, S.LID_R]
		var out := []
		for k: String in need:
			if need[k]: out += aim(k)
		if g.sim.sinks_on[1]: out += [S.EYE_R, S.LID_R]
		return out

	func status() -> String:
		return "LOOK AT ME" if ready else Display.spread(title, "%d/6" % done)

	func end() -> void:
		pass


# --------------------------------------------------------------- 11  ABUNDANCE
## It is full before you begin. So this time it goes the other way: every shot takes
## thirty-three lamps out of the flower and sends them to somebody's window. Seven
## times thirty-three is two hundred and thirty-one. Look how many are left.
##
## It goes round three times: light, then bread, then time. Whoever has enough
## passes it on, so the second round goes twice as fast as the first, and the
## third twice as fast as that.
class Give extends Cue:
	const COMPANY := 13.0                 # if nobody has put anything into its hand by then
	const EACH := 33
	const HOMES := ["hello", "orbit_l", "ramp_l", "face", "ramp_r", "orbit_r", "you"]
	const GIFTS := ["LIGHT", "BREAD", "TIME"]
	const WHOM := [["FOR THEM", "FOR THESE TWO", "FOR THE KIDS", "NEXT DOOR", "FOR A STRANGER", "FOR WHOEVER IT IS"], ["AND SEED", "AND SALT", "AND SOME TO SPARE"], ["TO DO NOTHING", "TO GO AND SEE HER"]]
	var round_ := 0
	var has := {}
	var cool := {}
	var back := false
	var low := false
	var open := false
	var shots := 0

	func begin() -> void:
		title = "GIVE IT AWAY"
		ask = "GIVE IT AWAY"
		steps = 13
		per = 0
		fills = false
		gives = true
		watch()
		g.gave = 0
		g.field = Game.FIELD
		g.lamps.progress = Game.FIELD
		g.stage.around.begin()
		_say_how()

	func _say_how() -> void:
		how = ["Every shot sends 33 lamps to a house that has none. Put the ball in my hand and I give that away too.", "Everybody has light. Now bread, and every shot reaches two of them.", "Everybody has bread. The last thing to give away is time."][round_]
		g.changed.emit()

	func rise() -> float: return (round_ * HOMES.size() + has.size()) / 21.0
	func marks() -> Array: return [has.size(), HOMES.size()]

	func new_ball() -> void: open = false

	## and nobody has to do it with only one ball. The hand sees to that; if nobody has found it
	## after a while, it was not looking for thanks anyway
	func _company() -> void:
		open = true
		g.save_for(45.0 if done == 0 else 20.0)
		g.after(COMPANY if done == 0 else 1.2, func() -> void: if g.sim.balls.size() < 2 and g.owed == 0 and g.giving == null: g.lift_ball("HERE", 0.12), "cue")

	## the nearest of them that still has none
	func _next(q: String) -> String:
		var to := ""
		var near := 99
		for h: String in HOMES:
			var far := absi(HOMES.find(h) - HOMES.find(q))
			if not has.has(h) and far < near:
				near = far
				to = h
		return to

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		var q := Cues.shot_of(s)
		if q == "" or cool.get(q, 0.0) > 0.0 or s == S.PALM: return
		_hand_out(q, 1 << round_, at, false)

	func whom() -> Vector3:
		var to := _next("face")
		return g.stage.around.window(HOMES.find(to) if to != "" else 3)

	## what was in the hand goes to one of them, and the flower sends the rest
	func gave(at: Vector2, _secs: float) -> void:
		_hand_out("face", (1 << round_) + 1, at, true)

	func _hand_out(q: String, many: int, at: Vector2, ball: bool) -> void:
		cool[q] = 0.9
		var what := round_
		for n in many:
			var to := _next(q)
			if to == "": break
			has[to] = true
			var i := HOMES.find(to)
			g.gave += EACH
			g.field = maxf(g.field - EACH, 0.0)
			if not (ball and n == 0): g.stage.flights.seeds(g.stage.lay.field_pos, EACH, g.stage.around.window(i), g.lamps.pal_a, g.lamps.pal_b)
			g.after(1.15 + 0.12 * n, func() -> void:
				g.stage.around.arrive(i, what)
				g.snd.ring("home", g.snd.degree(i + what * 2), 0.8, -5.0 + 10.0 * i / 6.0), "gift")
		g.lamps.progress = g.field
		low = true
		shots += 1
		g.snd.ring("give", g.snd.degree(done), 0.8, at.x)
		var names: Array = WHOM[what]
		var words := [GIFTS[what], names[(shots - 1) % names.size()]]
		if has.size() == HOMES.size() and round_ < 2:
			round_ += 1
			shots = 0
			has.clear()
			words = [GIFTS[what], "FOR EVERYONE"]
			g._show_burst(1.6)
			_say_how()
		step(at, "-")
		if not finished: g.out.say(words[0], words[1], 1.6, 2, Display.Fx.SWEEP)

	func tick(dt: float) -> void:
		if not open and g.playing(): _company()
		for q: String in cool: cool[q] = maxf(cool[q] - dt, 0.0)
		if g.field < Game.FIELD:
			g.field = minf(g.field + dt * (24.0 + 22.0 * round_), Game.FIELD)
			g.lamps.progress = g.field
			if g.field >= Game.FIELD and low:
				low = false
				if not back:
					back = true
					g.speak("back", 1.6, 2, Display.Fx.TYPE, false)
				g.snd.ring("petal", g.snd.degree(7), 0.8)
				g.lamps.ripple(Layout.FIELD_C, g.lamps.pal_c, 1.6, 7.0, 0.7, 1.4)

	func lights() -> void:
		for q: String in HOMES: shine(q, M.ON if has.has(q) else M.CUE)

	func spots() -> Array:
		var out := []
		for q: String in HOMES:
			if not has.has(q) and out.size() < 6: out.append(SHOTS[q][3])
		return out

	func wants() -> Array:
		var out := []
		for q: String in HOMES:
			if not has.has(q): out += aim(q)
		return out

	func status() -> String:
		return Display.spread(GIFTS[round_], "%d/7" % has.size())

	func end() -> void:
		unwatch()


# ------------------------------------------------------------------ 12  VANITY
## It has everything. The flower is full before you begin and a gold shot is worth
## three million; the next one a tenth of that, and so on down to nothing, because
## that is how it goes with gold.
##
## Nobody is needed for that. The machine is solid gold by now, and plays the gold ball by
## itself, until it cannot see why. The blue ball is somebody else's. That one it leaves to
## you, and what you do with it never gets old. If one of them falls, whatever the other one
## touches lifts it up again: that is in the same book, a little further on.
class Preacher extends Cue:
	const MINE := 1
	const THEIRS := 2
	const WORTH := [3000000, 300000, 30000, 3000, 300, 30, 3, 0]
	const SAID := ["GOLD", "MORE GOLD", "", "GOLD, I SUPPOSE", "GOLD AGAIN", "WHAT PROFIT", "THREE", "NOTHING"]
	const FOR_THEM := [["SIT DOWN", "YOU WALKED FAR"], ["WATER", "DRINK SLOWLY"], ["BREAD", "THE BIGGER HALF"], ["HOW ARE YOU?", "NO, REALLY"], ["TELL ME", "I HAVE ALL NIGHT"], ["A BLANKET", "IT GETS COLD"], ["ONE MORE", "WE WILL WAIT"]]
	const PATIENCE := 45.0           # seconds of looking after nobody until it has seen it all
	var dull := 0                    # how many zeros have come off the gold
	var bored := 0.0
	var here := false                # somebody else has come
	var met := false
	var raised := false
	var fallen := 0                  # which of them is down
	var wait := 0.0
	var away := 0.0
	var alone := 0.0                 # seconds since anything was done for anybody
	var golds := 0
	var cool := {}
	var given_up := false            # it has put its hands in its lap
	var _heard := -1.0
	var _leak := 0.0

	func begin() -> void:
		steps = 8
		per = 0
		fills = false
		watch()
		g.field = Game.FIELD
		g.lamps.progress = Game.FIELD
		g.stage.around.begin()
		g.stage.late = 0.0
		_say_how()

	func _say_how() -> void:
		title = "AT THE TABLE"
		ask = "HELP SOMEBODY ELSE" if met else "SIT BACK"
		if fallen == THEIRS: how = "They fell. Whatever the gold ball touches lifts them up."
		elif fallen == MINE: how = "I fell. Whatever the blue ball touches lifts me up."
		elif not met: how = "It is all gold now, and it plays by itself. Every shot is worth three million, and nobody needs you."
		elif given_up: how = "I have stopped playing. I cannot see what for. Make a shot with the blue ball."
		else: how = "The gold ball plays by itself, and gold gets boring. The blue one is somebody else's, and needs you: make shots with it."
		g.changed.emit()

	func rise() -> float: return done / float(steps)

	## when it is bored it stops playing, one hand at a time
	func band() -> Array:
		return [1.0, 1.0 - smoothstep(0.40, 0.85, bored), 1.0 - smoothstep(0.12, 0.50, bored)]

	func new_ball() -> void:
		here = false
		fallen = 0
		wait = 0.0
		away = 0.0

	func _meet() -> void:
		here = true
		wait = 0.0
		g.save_for(16.0)
		g.lift_ball("", 1.0, THEIRS)
		g.lamps.flash_all(g.lamps.pal_b, 1.2)
		if not met:
			met = true
			g.speak("someone", 2.0, 3)
			g.after(2.3, func() -> void: g.speak("needs", 2.2, 3), "cue")
		else: g.out.say("HERE THEY COME", "", 1.4, 2)
		_say_how()

	## who should be here and is not
	func _missing() -> int:
		var up := {}
		for b in g.sim.balls:
			if not g._gone.has(b.id): up[b.who] = true
		return 0 if up.has(MINE) and up.has(THEIRS) else (MINE if up.has(THEIRS) else THEIRS)

	func ball_lost() -> void:
		if not here: return
		fallen = _missing()
		if fallen == 0: return
		g.out.say("THEY FELL" if fallen == THEIRS else "I FELL", "HIT ANYTHING", 2.0, 2)
		g.note("fell %d" % fallen)
		_say_how()

	func _lift() -> void:
		var who := fallen
		fallen = 0
		away = 0.0
		g.lift_ball("", 1.0 if who == THEIRS else 0.0, who)
		g.snd.ring("save", 0.0, 0.7)
		g.lamps.flash_all(g.lamps.pal_b if who == THEIRS else g.lamps.pal_a, 1.3)
		if not raised:
			raised = true
			g.speak("two", 2.4, 3)
		else: g.out.say("UP YOU COME", "", 1.2, 2)
		g.note("lifted %d" % who)
		_say_how()

	func sw(s: int, b: Sim.Ball, _hit: float, at: Vector2) -> void:
		var q := Cues.shot_of(s)
		if fallen != 0 and b.who != fallen and (q != "" or (s >= S.BUMPER_0 and s <= S.BUMPER_2) or s in [S.SLING_L, S.SLING_R, S.SPIN_L, S.SPIN_R]): _lift()
		if q == "": return
		q += str(b.who)
		if cool.get(q, 0.0) > 0.0: return
		cool[q] = 0.9
		if b.who == THEIRS: _love(at)
		else: _gold(at)

	func _gold(at: Vector2) -> void:
		var n := dull
		var k := 1.0 - n / 7.0
		var pts: int = WORTH[n] * g.lap
		dull = mini(dull + 1, WORTH.size() - 1)
		golds += 1
		bored = minf(bored + 0.12, 1.0)
		g._points(pts)
		g.snd.ring("gold", -1.0 * n, 0.25 + 0.75 * k, at.x)
		if n < 3:
			g._show_burst(0.5 + 1.2 * k)
			g.lamps.flash_all(g.lamps.pal_a, 1.8 * k)
		# and off it goes: a few lamps, and one of the lions
		g.stage.around.crumble()
		g.after(0.25, func() -> void: g.snd.ring("sand", 0.0, 0.5 + 0.3 * k, at.x), "cue")
		_blow(24)
		if n == 2: g.speak("nothing", 2.4, 3)
		elif n == 7 and not g._told.has("wind"):
			g._told["wind"] = true
			g.speak("wind", 2.2, 3)
		else: g.out.say(SAID[n], Display.commas(pts) if n < 7 else "", 1.5, 2, Display.Fx.FLASH if n < 2 else Display.Fx.TYPE)
		g.note("gold %d" % pts)

	func _love(at: Vector2) -> void:
		var i := done
		dull = maxi(dull - 2, 0)
		bored = maxf(bored - 0.55, 0.0)
		given_up = false
		alone = 0.0
		g.field = minf(g.field + 40.0, Game.FIELD)
		g.lamps.progress = g.field
		# a light goes out to meet them, so that they can see where to walk
		g.stage.flights.seeds(g.stage.lay.field_pos, 14, g.stage.around.window(i), g.lamps.pal_a, g.lamps.pal_b)
		g.after(1.05, func() -> void:
			g.stage.around.arrive(i)
			g.snd.ring("welcome", g.snd.degree(i), 0.9, -5.0 if i % 2 == 0 else 5.0), "gift")
		step(at, "-")
		_say_how()
		if finished: return
		g.out.say(FOR_THEM[i][0], FOR_THEM[i][1], 1.9, 3, Display.Fx.SWEEP)
		if i == 0: g.after(2.0, func() -> void: g.out.say(Display.commas(50000 * (level + 1) * g.lap), "NEVER GETS OLD", 1.7, 2), "cue")

	## some of the lamps go with the wind
	func _blow(n: int) -> void:
		n = mini(n, int(g.field))
		if n <= 0: return
		g.stage.flights.sand(g.stage.lay.field_pos, n, g.lamps.pal_a)
		g.field -= n
		g.lamps.progress = g.field

	func tick(dt: float) -> void:
		for q: String in cool: cool[q] = maxf(cool[q] - dt, 0.0)
		g.stage.late = done / float(steps)
		g.stage.bored = bored
		# it goeth toward the south, and turneth about unto the north
		g.sim.wind = Vector2(sin(t * 0.83), 0.30 * cos(t * 0.83)) * 2.3 * smoothstep(0.35, 1.0, bored)
		if absf(bored - _heard) > 0.04:
			_heard = bored
			g._mix()
		if not g.playing(): return
		bored = minf(bored + dt / PATIENCE, 1.0)
		_leak += dt * 3.0 * maxf(bored - 0.45, 0.0)
		if _leak >= 1.0:
			_leak -= 1.0
			_blow(1)
		if not here:
			wait += dt
			if wait > (7.0 if not met else 1.8) or (not met and golds >= 2): _meet()
			return
		alone += dt
		# there comes a moment when it lets its hands sink
		if bored >= 0.98 and not given_up:
			given_up = true
			if not g._told.has("bother"):
				g._told["bother"] = true
				g.speak("bother", 2.2, 3)
			else: g.out.say("WHY BOTHER", "", 1.6, 2)
			g.note("stopped playing")
			_say_how()
		# nobody gets lost, not even in a corner
		away = away + dt if fallen == 0 and _missing() != 0 else 0.0
		if away > 2.5:
			away = 0.0
			ball_lost()

	func lights() -> void:
		g.lamps.beams.clear()
		for w: Array in g.stage.around.lights():
			var p: Vector2 = w[0]
			g.lamps.beams.append([p + (Vector2(p.x * 0.80, clampf(p.y, 2.5, 22.0)) - p), Color("ffa544"), (0.10 + 0.75 * smoothstep(0.35, 0.8, g.stage.late)) * float(w[1]), 3.4, -3.0])
		for q: String in SHOTS:
			var s: Array = SHOTS[q]
			g.lamps.set_lamp(s[0], M.CUE if here or not met else M.ON, g.lamps.pal_b if met else g.lamps.pal_a)
			if s[1] >= 0: g.lamps.set_lamp(s[1], M.ON if dull < 2 else (M.PULSE if dull < 5 else M.OFF), g.lamps.pal_a)
		if fallen != 0:
			g.lamps.set_lamp(L.NOT_YET, M.FAST, g.lamps.pal_b if fallen == THEIRS else g.lamps.pal_a)
			for i in 3: g.lamps.bump_level[i] = 0.7 + 0.6 * sin(t * 11.0 + i)

	func spots() -> Array:
		if fallen != 0: return [Layout.BUMPERS[0], Layout.BUMPERS[1], Layout.BUMPERS[2]]
		return [SHOTS.orbit_l[3], SHOTS.ramp_l[3], SHOTS.face[3], SHOTS.ramp_r[3], SHOTS.orbit_r[3]]

	func wants() -> Array:
		var out := []
		for q: String in SHOTS: out += aim(q)
		return out

	func status() -> String:
		if fallen != 0: return "LIFT THEM UP" if fallen == THEIRS else "LIFT ME UP"
		if not met: return "SIT BACK"
		return Display.spread(title, "%d/%d" % [done, steps])

	func end() -> void:
		g.sim.wind = Vector2.ZERO
		g.lamps.beams.clear()
		unwatch()


# ------------------------------------------------------------------ 13  WANDER
## There are twelve hours on a clock, and this is none of them. Everything on the table is
## something out there: eight planets, four suns, two comets, two small machines a very long
## way from home, and a hole. Go and see all of it, once.
##
## The ball is the light, and mass bends light: whatever you have not been to yet turns the
## ball its way, and the longer you are lost, the more it does. What the glass says about
## each of them is true. It has stopped making things up.
class Wander extends Cue:
	const B := Cosmos.B
	## what stands for what, in the order of Cosmos.BODIES: lamps, where the light stands, and what to aim at
	const AT := [
		[[L.H], S.T_H], [[L.E], S.T_E], [[L.L1], S.T_L1], [[L.L2], S.T_L2], [[L.O], S.T_O],
		[[L.Y], S.T_Y], [[L.O2], S.T_O2], [[L.U], S.T_U],
		[[], S.BUMPER_0], [[], S.BUMPER_1], [[], S.BUMPER_2], [[L.SUN_S, L.SUN_U, L.SUN_N], S.LANE_U],
		[[L.ARROW_RAMP_L, L.GEM_RAMP_L], S.RAMP_L], [[L.ARROW_RAMP_R, L.GEM_RAMP_R], S.RAMP_R],
		[[L.ARROW_ORBIT_L, L.GEM_ORBIT_L], S.ORBIT_L], [[L.ARROW_ORBIT_R, L.GEM_ORBIT_R], S.ORBIT_R],
		[[L.ARROW_FACE, L.KNOCK_1, L.KNOCK_2, L.KNOCK_3], S.EYE_L],
	]
	const DONE := {S.RAMP_L_DONE: B.HALLEY, S.RAMP_R_DONE: B.HALE_BOPP, S.ORBIT_L: B.VOYAGER_1, S.ORBIT_R: B.VOYAGER_2, S.LANE_S: B.SUN, S.LANE_U: B.SUN, S.LANE_N: B.SUN}
	var seen: Array[bool] = []
	var pluto := false
	var alone := 0.0                 # seconds since there was anything new
	var told := false
	const SLING := 8.0

	func begin() -> void:
		title = "GO AND SEE"
		ask = "HIT EVERYTHING ONCE"
		steps = AT.size()
		per = 0
		fills = false
		seen.resize(steps)
		seen.fill(false)
		g.reset_bank(false)
		owns_face = true
		for i in 2: g.open_eye(i, true)
		g.stage.face.hole_goal = 1.0
		_left()

	## a dot for each of them, in the colour of its lamp: so you can see which one is missing
	func mark(i: int) -> Array: return [seen[i], Cosmos.BODIES[i][2]]

	func place(i: int) -> Vector2:
		match i:
			B.PROXIMA, B.SIRIUS, B.BETELGEUSE: return Layout.BUMPERS[i - B.PROXIMA]
			B.SUN: return Vector2(0.0, 19.72)
			B.HALLEY: return SHOTS.ramp_l[3]
			B.HALE_BOPP: return SHOTS.ramp_r[3]
			B.VOYAGER_1: return SHOTS.orbit_l[3]
			B.VOYAGER_2: return SHOTS.orbit_r[3]
			B.HOLE: return SHOTS.face[3]
		return Vector2(Layout.HELLO_X, Layout.HELLO_Y[i]) if i < 5 else Vector2(Layout.YOU_X, Layout.YOU_Y[i - 5])

	## what is still out there; and once that is a short list, which ones
	func _left() -> void:
		var out := []
		g.sim.pulls.clear()
		for i in steps:
			if seen[i]: continue
			out.append((Cosmos.BODIES[i][0] as String).capitalize().replace("The ", "the ").replace("Black Hole", "the black hole").replace("Hale Bopp", "Hale-Bopp"))
			if i != B.SUN and i != B.HOLE: _tug(i)
		# the suns are up behind the face, and the only way there is round the outside
		if catches():
			for i in [B.VOYAGER_1, B.VOYAGER_2]:
				if seen[i]: _tug(i)
		g.mind_the_post()
		if out.size() > 4 or out.is_empty(): how = "Planets, suns, comets, two old spacecraft and a black hole. The rings carry the ball: press as it passes a light."
		elif out.size() == 1: how = "There is only %s left to see." % out[0]
		else: how = "Still to see: %s and %s." % [", ".join(out.slice(0, -1)), out[-1]]
		if out.size() <= 4 and catches(): how += " The way up is round the outside."
		elif out.size() <= 4 and seen.find(false) in range(8): how += " Another planet can sling you there."
		g.changed.emit()

	func _tug(i: int) -> void:
		var p := place(i)
		g.sim.pulls.append(Vector3(p.x, p.y, _pull()))

	func catches() -> bool: return not (seen[B.PROXIMA] and seen[B.SIRIUS] and seen[B.BETELGEUSE] and seen[B.SUN])

	func _pull() -> float: return lerpf(2.6, 9.0, clampf((alone - 7.0) / 21.0, 0.0, 1.0))

	func sw(s: int, b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s == S.EYE_L or s == S.EYE_R: _fall_in(s - S.EYE_L, b)
		elif s >= S.T_H and s <= S.T_U:
			if seen[s - S.T_H] and _slings(): _assist(s - S.T_H, at)
			else: _see(s - S.T_H, at)
		elif s >= S.BUMPER_0 and s <= S.BUMPER_2: _see(B.PROXIMA + s - S.BUMPER_0, at)
		elif DONE.has(s): _see(DONE[s], at)

	func _see(i: int, at: Vector2) -> void:
		if seen[i]: return
		seen[i] = true
		alone = 0.0
		g.ring_cool = maxf(g.ring_cool - 3.0, 0.0)
		var it: Array = Cosmos.BODIES[i]
		g.stage.around.arrive(i)
		g.stage.props.leave(i)
		g.stage.world.whirl = maxf(g.stage.world.whirl, 2.4)          # every one of them gives it a push
		g.lamps.spin = 3.2
		g.lamps.ripple(at, it[2], 2.4, 10.0, 1.1, 1.8)
		g.note("saw %s" % it[0])
		g.snd.ring(Cosmos.HUM[i][0], Cosmos.HUM[i][1], 0.8, at.x)
		step(at, "-")
		_left()
		if finished: return
		if i == B.HOLE: return                              # that one takes a moment
		g.out.say(it[0], it[1], 2.3, 3, Display.Fx.SWEEP)
		if i == B.HALLEY or i == B.HALE_BOPP:
			g.after(1.5, func() -> void:
				if g.sim.balls.size() > 2 or not g.playing(): return
				g.save_for(8.0)
				g.lift_ball()
				g.out.say("IT BROUGHT", "ANOTHER BALL", 1.6, 2), "cue")

	## the light on the rings has the colour of what is there
	func tint(s: int) -> Color:
		for i in steps:
			if not seen[i] and (AT[i][1] == s or (i == B.HOLE and s == S.EYE_R)): return Cosmos.BODIES[i][2]
		for i in [B.PROXIMA, B.SIRIUS, B.BETELGEUSE, B.SUN]:
			if not seen[i]: return Cosmos.BODIES[i][2]
		return g.lamps.pal_c
	func apart() -> float: return 9.0

	## what is missing is a planet, and there has been nothing new for a while
	func _slings() -> bool: return alone > SLING and seen.find(false) in range(8)

	## it was done in 1979, and it is still the only way to get that far on so little: fall past
	## one planet, and let it throw you to another
	func _assist(from: int, at: Vector2) -> void:
		var to := -1
		for i in 8:
			if not seen[i] and (to < 0 or absi(i - from) < absi(to - from)): to = i
		var end := place(to)
		var c: Color = Cosmos.BODIES[to][2]
		g.lamps.ripple(at, c, 1.8, 13.0, 0.8, 1.2)
		g.snd.ring("swirl", 0.0, 0.8, at.x)
		_see(to, end)
		if finished: return
		g.out.say("GRAVITY ASSIST", "TO %s" % Cosmos.BODIES[to][0], 1.5, 3, Display.Fx.FLASH)
		g.after(1.6, func() -> void: if not g.out.busy(3): g.out.say(Cosmos.BODIES[to][0], Cosmos.BODIES[to][1], 2.3, 3, Display.Fx.SWEEP), "cue")

	## in at one eye. There is only one way out of a black hole, and it is a joke
	func _fall_in(i: int, b: Sim.Ball) -> void:
		var new := not seen[B.HOLE]
		g.stage.face.held_goal[i] = 1.0
		for q in 2: g.sim.sinks_on[q] = false
		g.lamps.ripple(Layout.EYES[i], Cosmos.BODIES[B.HOLE][2], 1.8, -7.0, 1.0, 2.0)
		if new:
			g.out.say("BLACK HOLE", "NOTHING GETS OUT", 2.0, 3, Display.Fx.TYPE)
			_see(B.HOLE, Layout.EYES[i])
		if finished: return
		g.after(1.75 if new else 0.8, func() -> void:
			g.stage.face.held_goal[i] = 0.0
			g.spit(b, 1 - i)
			if new: g.out.say("EXCEPT YOU", "", 1.6, 3, Display.Fx.FLASH)
			owns_face = false
			g.stage.face.hole_goal = 0.0
			for q in 2: g.after(0.5, func() -> void: if g.eyes_open <= 0.0: g.open_eye(q, false), "cue"), "gift")

	func new_ball() -> void:
		if not seen[B.HOLE]:
			for i in 2: g.open_eye(i, true)

	func tick(dt: float) -> void:
		g.field = lerpf(g.field, 13.0 + 220.0 * done / steps, 1.0 - exp(-dt * 2.2))
		g.lamps.progress = g.field
		if not g.playing(): return
		var was := alone
		alone += dt
		var o := g.stage.props.orrery
		if o != null: o.call = smoothstep(9.0, 16.0, alone)
		if int(was) != int(alone):
			for k in g.sim.pulls.size(): g.sim.pulls[k].z = _pull()
		if not told and t > 9.0 and not g.out.busy(1) and g.snd.talking <= 0.0:
			told = true
			g.out.say("IF I STILL LIED", "WE WOULD BE LOST", 2.6, 2, Display.Fx.TYPE)

	func rise() -> float: return done / float(steps)
	func band() -> Array: return [1.0, smoothstep(1.0, 5.0, done), smoothstep(6.0, 11.0, done)]

	func lights() -> void:
		for i in steps:
			var c: Color = Cosmos.BODIES[i][2]
			for k: int in AT[i][0]: g.lamps.set_lamp(k, M.ON if seen[i] else M.PULSE, c.darkened(0.45) if seen[i] else c)
			if i >= B.PROXIMA and i <= B.BETELGEUSE:
				g.stage.props.energy[i - B.PROXIMA] = 0.25 if seen[i] else 0.9
				g.lamps.bump_level[i - B.PROXIMA] = 0.3 if seen[i] else 0.8 + 0.3 * sin(t * 3.0 + i)
		if catches():
			var up := [B.PROXIMA, B.SIRIUS, B.BETELGEUSE, B.SUN].filter(func(i: int) -> bool: return not seen[i])
			var c: Color = Cosmos.BODIES[up[int(t * 0.8) % up.size()]][2]
			for i in [B.VOYAGER_1, B.VOYAGER_2]:
				if seen[i]:
					for k: int in AT[i][0]: g.lamps.set_lamp(k, M.PULSE, c)
		if _slings():
			var c: Color = Cosmos.BODIES[seen.find(false)][2]
			for i in 8:
				if seen[i]: g.lamps.set_lamp(AT[i][0][0], M.PULSE, c.darkened(0.35))
		# there is no clock out here
		for i in 12: g.lamps.set_lamp(L.HOUR_1 + i, M.ON if posmod(i - int(t * 7.0), 12) < 3 else M.OFF, Color.from_hsv(fposmod(i / 12.0 - t * 0.05, 1.0), 0.65, 1.0))

	## the last few are pointed out
	func spots() -> Array:
		var out := []
		if steps - done <= 5:
			for i in steps:
				if not seen[i]: out.append(place(i))
		return out

	func wants() -> Array:
		var out := []
		for i in steps:
			if seen[i]: continue
			if i == B.HOLE: out += [S.LID_L, S.LID_R, S.EYE_L, S.EYE_R]
			elif i >= B.PROXIMA and i <= B.SUN: out += [S.ORBIT_L, S.ORBIT_R]
			else: out.append(AT[i][1])
		if _slings(): out += range(S.T_H, S.T_U + 1)
		return out

	func end() -> void:
		g.sim.pulls.clear()
		g.stage.face.hole_goal = 0.0
		if not seen[B.HOLE] or owns_face:
			for i in 2: g.open_eye(i, false)
