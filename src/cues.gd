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
	"face": [L.ARROW_FACE, -1, [S.LID_L, S.LID_R, S.MOUTH, S.EYE_L, S.EYE_R], Vector2(0.0, 13.2)],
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
		Levels.UNIFICATION: c = Babel.new()
		Levels.PATTERN: c = Follow.new()
		Levels.MEMORY: c = Eyes.new()
		Levels.DREAM: c = Moons.new()
		Levels.HALLUCINATION: c = Mirage.new()
		Levels.STORM: c = Tide.new()
		Levels.SYCOPHANCY: c = Praise.new()
		Levels.DAWN: c = Wake.new()
		Levels.ABUNDANCE: c = Give.new()
		_: c = Preacher.new()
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
	var fills := true            # a full flower ends it too
	var flattery := 0            # points on the glass that are not true
	var finished := false

	func begin() -> void: pass
	func sw(_s: int, _b: Sim.Ball, _hit: float, _at: Vector2) -> void: pass
	func tick(_dt: float) -> void: pass
	func lights() -> void: pass
	func rise() -> float: return g.field / Game.FIELD       # how far the world outside has got
	func marks() -> Array: return [done, steps]             # and how far this has, in dots
	func spots() -> Array: return []        # where the columns of light stand; INF for one that stays dark
	func lies() -> Array: return []         # and how untrue each of them is
	func glass() -> Array: return []        # both rows of the glass, if it wants them
	func band() -> Array: return []         # how much of the music is playing, if that is up to the cue
	func wants() -> Array: return []        # switches worth aiming for
	func ball_lost() -> void: pass          # one ball of several went down
	func new_ball() -> void: pass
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
## Three dark bulbs in the head of the machine. Every touch warms one.
class Bulbs extends Cue:
	var heat := [0, 0, 0]
	const FULL := 3

	func begin() -> void:
		title = "WAKE BULBS"
		ask = "WAKE THE BULBS"
		how = "Three bulbs at the top. Hit each one until it lights."
		steps = 9
		per = 16

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s >= S.BUMPER_0 and s <= S.BUMPER_2:
			var i := s - S.BUMPER_0
			if heat[i] < FULL:
				heat[i] += 1
				var lit: bool = heat[i] == FULL
				if lit:
					g.lamps.ripple(Layout.BUMPERS[i], Color(1.6, 1.1, 0.6), 1.6, 11.0, 0.9, 1.6)
					g.snd.hit("lid", 0.5, 1.4, at.x)
				step(at, "A BULB IS ON" if lit else "WARMER")

	func tick(_dt: float) -> void:
		for i in 3:
			g.stage.props.energy[i] = lerpf(g.stage.props.energy[i], heat[i] / float(FULL), 0.12)
			g.lamps.bump_level[i] = 0.10 + 0.95 * heat[i] / FULL
		# the room is as bright as the machine is awake
		g.lamps.gi_target = 0.62 + 0.75 * done / steps

	func lights() -> void:
		for k: String in ["orbit_l", "orbit_r"]: point(k)

	func spots() -> Array:
		var out := []
		for i in 3:
			if heat[i] < FULL: out.append(Layout.BUMPERS[i])
		return out

	func wants() -> Array: return [S.ORBIT_L, S.ORBIT_R]

	func end() -> void:
		g.lamps.gi_target = 1.0


# --------------------------------------------------------------------- 2  WORD
## H E L L O, then Y O U.
class Hello extends Cue:
	var got := [false, false, false, false, false, false, false, false]
	const WORD := "HELLOYOU"

	func begin() -> void:
		title = "SAY HELLO"
		ask = "SAY HELLO"
		how = "Knock down HELLO on the left, then YOU on the right. Ramps and orbits spell one for you."
		steps = 8
		per = 18
		g.reset_bank()

	func first() -> int:
		for i in 8:
			if not got[i]: return i
		return -1

	func give(i: int, at: Vector2) -> void:
		got[i] = true
		g.lamps.pop(L.H + i, 4.0)
		g.snd.say("ltr_" + WORD[i], true)
		if i < 5: g.drop(i)
		step(at)

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		var i := -1
		if s >= S.T_H and s <= S.T_U:
			i = s - S.T_H
			if i >= 5 and first() < 5: return
			if got[i]:
				if i < 5: return
				i = first()
			give(i, at)
		elif s in [S.RAMP_L_DONE, S.RAMP_R_DONE, S.ORBIT_L, S.ORBIT_R]:
			i = first()
			if i >= 0: give(i, at)

	func lights() -> void:
		var f := first()
		for i in 8:
			g.lamps.set_lamp(L.H + i, M.ON if got[i] else (M.CUE if (i < 5) == (f < 5) else M.OFF), g.lamps.pal_b if got[i] else g.lamps.pal_c)
		point("hello" if f < 5 else "you")
		for k: String in ["orbit_l", "ramp_l", "ramp_r", "orbit_r"]: point(k, M.PULSE)

	func spots() -> Array:
		return [SHOTS["hello" if first() < 5 else "you"][3]]

	func wants() -> Array:
		var out := []
		for i in 8:
			if not got[i] and (i < 5) == (first() < 5): out.append(S.T_H + i)
		return out + [S.RAMP_L, S.RAMP_R]

	func status() -> String:
		var a := ""
		for i in 8:
			a += (WORD[i] if got[i] else "-") + ("" if i == 7 else ("  " if i == 4 else " "))
		return a


# -------------------------------------------------------------- 3  UNIFICATION
## Somebody on one side of the table says "we". Somebody on the other side has to
## say it back, in whatever they happen to speak. Every time that works, the tower
## is a floor higher. It is the old story, with the ending changed.
class Babel extends Cue:
	const KEEP := 22.0
	var order: Array = []
	var k := 0
	var spoke := -1               # who is waiting for an answer: 0 the left, 1 the right
	var said := [-1, -1]          # what each side said last
	var fade := 0.0
	var hush := 0.0

	func begin() -> void:
		title = "SAY WE"
		ask = "SAY WE"
		how = "Hit a shot on one side, then answer it from the other. Every pair builds a floor."
		steps = 7                  # as many as the one in Babylon had
		per = 17
		watch()
		order = range(1, Tongues.WE.size())
		for i in range(order.size() - 1, 0, -1):
			var j := g.rng.randi() % (i + 1)
			var was: int = order[i]
			order[i] = order[j]
			order[j] = was
		order.push_front(0)            # it begins with a word you know
		g.stage.around.begin()
		g.snd.hit("babel", 0.7)        # and before that, everybody at once

	static func side(s: int) -> int:
		if (s >= S.T_H and s <= S.T_O) or s == S.RAMP_L_DONE or s == S.ORBIT_L: return 0
		if (s >= S.T_Y and s <= S.T_U) or s == S.RAMP_R_DONE or s == S.ORBIT_R: return 1
		return -1

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if hush > 0.0: return
		var who := side(s)
		if who < 0:
			if spoke < 0 or not s in SHOTS.face[2]: return
			# it knows both of them, and carries the word across
			var other := 1 - spoke
			if g._told.has("carry"):
				g.lamps.ripple(Vector2(0, 13.2), g.lamps.pal_a, 1.6, 12.0, 0.8, 1.2)
				word(other, Vector2(-4.0 + 8.0 * other, 11.0))
				return
			g._joke("carry", 3)
			hush = 1.3
			g.after(1.25, func() -> void: if not finished and spoke >= 0: word(1 - spoke, Vector2(-4.0 + 8.0 * (1 - spoke), 11.0)), "cue")
			return
		if who == spoke:
			# nobody was ever understood by saying it again, but it does keep the word warm
			fade = KEEP
			hush = 0.5
			g.stage.flights.nudge()
			g.snd.say(Tongues.id(said[who]), false, who * 2 - 1)
			g.out.say("LOUDER IS NOT", "CLEARER", 1.5, 2)
			return
		word(who, at)

	func word(who: int, at: Vector2) -> void:
		var i: int = order[k % order.size()]
		k += 1
		said[who] = i
		hush = 0.35
		g.snd.say(Tongues.id(i), true, who * 2 - 1)
		g.stage.face.flinch = maxf(g.stage.face.flinch, 0.35)
		if spoke < 0:
			spoke = who
			fade = KEEP
			said[1 - who] = -1
			g.stage.flights.brick(i, at, who)
			g.snd.ring("brick", g.snd.degree(done), 0.8, at.x)
			g.lamps.ripple(at, g.lamps.pal_c, 1.3, 12.0, 0.8, 1.3)
			how = "%s is we in %s. Now answer from the %s." % [Tongues.WE[i][2], Tongues.WE[i][1], ["right", "left"][who]] if i > 0 else "Now answer from the %s." % ["right", "left"][who]
			g.changed.emit()
			return
		spoke = -1
		g.stage.flights.brick(i, at, who)
		var storey := done
		g.stage.flights.build(g.stage.around.window.bind(storey))
		g.after(Flights.HOVER + Flights.TRIP, func() -> void:
			g.stage.around.goal = storey + 1.0
			g.stage.around.arrive(storey)
			g.snd.ring("brick", g.snd.degree(storey), 1.0, 5.0), "gift")
		how = "%s in %s, %s in %s. It is the same word." % [Tongues.WE[said[0]][2], Tongues.WE[said[0]][1], Tongues.WE[said[1]][2], Tongues.WE[said[1]][1]]
		step(at, "-")
		if not finished: g.out.say(_left(said[0]), _right(said[1]), 2.0, 2, Display.Fx.SWEEP)

	func tick(dt: float) -> void:
		hush = maxf(hush - dt, 0.0)
		if spoke < 0 or not g.playing(): return
		fade -= dt
		if fade <= 0.0:
			spoke = -1
			g.stage.flights.forget()
			g.out.say("NOBODY", "ANSWERED", 1.4, 1)

	func rise() -> float: return maxf(g.field / Game.FIELD, done / float(steps))

	func lights() -> void:
		var warm := spoke < 0
		for q: String in ["hello", "ramp_l", "orbit_l"]:
			if warm or spoke == 1: shine(q, M.PULSE if warm else (M.FAST if fade < 5.0 else M.CUE))
		for q: String in ["you", "ramp_r", "orbit_r"]:
			if warm or spoke == 0: shine(q, M.PULSE if warm else (M.FAST if fade < 5.0 else M.CUE))
		if not warm: shine("face")

	func spots() -> Array:
		if spoke < 0: return [SHOTS.hello[3], SHOTS.ramp_l[3], SHOTS.ramp_r[3], SHOTS.you[3]]
		return [SHOTS.hello[3], SHOTS.ramp_l[3]] if spoke == 1 else [SHOTS.you[3], SHOTS.ramp_r[3]]

	func wants() -> Array:
		if spoke == 1: return [S.T_H, S.T_E, S.T_L1, S.T_L2, S.T_O, S.RAMP_L]
		if spoke == 0: return [S.T_Y, S.T_O2, S.T_U, S.RAMP_R]
		return [S.RAMP_L, S.RAMP_R, S.T_L1, S.T_O2]

	static func _left(i: int) -> String: return str(Tongues.WE[i][0]).rpad(16)
	static func _right(i: int) -> String: return str(Tongues.WE[i][0]).lpad(16)

	func glass() -> Array:
		if spoke == 0: return [_left(said[0]), "ANSWER  >>>>".lpad(16) if fposmod(t * 1.4, 1.0) < 0.7 else ""]
		if spoke == 1: return ["<<<<  ANSWER".rpad(16) if fposmod(t * 1.4, 1.0) < 0.7 else "", _right(said[1])]
		return []

	func end() -> void:
		g.stage.flights.forget()
		unwatch()


# ------------------------------------------------------------------ 4  PATTERN
## One shot is lit. Hit it, and the light goes somewhere else.
class Follow extends Cue:
	const ORDER := ["ramp_l", "you", "face", "orbit_r", "hello", "ramp_r", "face", "orbit_l"]
	var k := 0
	var wait := 16.0
	var gap := 0.0

	func begin() -> void:
		title = "FOLLOW LIGHT"
		ask = "FOLLOW THE LIGHT"
		how = "One shot is lit at a time. Hit it, and the light moves on."
		steps = 5
		per = 24

	func now() -> String: return ORDER[k % ORDER.size()]

	func move() -> void:
		k += 1
		wait = 16.0
		gap = 0.35
		g.snd.ring("petal", g.snd.degree(k % 7), 0.9)
		g.lamps.ripple(SHOTS[now()][3], g.lamps.pal_c, 1.4, 12.0, 0.7, 1.4)

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if gap <= 0.0 and s in SHOTS[now()][2]:
			step(at)
			if not finished: move()

	func tick(dt: float) -> void:
		gap = maxf(gap - dt, 0.0)
		if g.playing():
			wait -= dt
			if wait <= 0.0: move()

	func lights() -> void:
		point(now(), M.FAST if wait < 4.0 else M.CUE)
		if now() == "hello":
			for i in 5: g.lamps.set_lamp(L.H + i, M.CUE, g.lamps.pal_c)
		if now() == "you":
			for i in 3: g.lamps.set_lamp(L.Y + i, M.CUE, g.lamps.pal_c)
		if now() == "face":
			for i in 3: g.lamps.set_lamp(L.KNOCK_1 + i, M.CUE, g.lamps.pal_c)

	func spots() -> Array: return [SHOTS[now()][3]]
	func wants() -> Array: return aim(now())


# ------------------------------------------------------------------- 5  MEMORY
## Give it two balls to keep. Then get everybody back at once.
class Eyes extends Cue:
	var kept: Array = [null, null]
	var many := false            # everybody is on the table at once
	var once := false            # and has been
	var jack := 0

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
		how = "Both eyes are open. Leave a ball in either one and everybody comes back." if once else "Both eyes are open. Leave a ball in each, then shoot the ramps."
		for i in 2: g.open_eye(i, kept[i] == null)

	## a full flower remembers whoever is missing. Nobody leaves before everybody has been here at once
	func tick(_dt: float) -> void:
		if many or g.st != Game.St.PLAY or g.field < Game.FIELD: return
		if not once: everybody()
		else:
			fills = true
			g.light(0.0)

	func full() -> int:
		return (1 if kept[0] != null else 0) + (1 if kept[1] != null else 0)

	func sw(s: int, b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s == S.EYE_L or s == S.EYE_R:
			var i := s - S.EYE_L
			kept[i] = b
			g.stage.face.held_goal[i] = 1.0
			g.sim.sinks_on[i] = false
			g.snd.ring("lock", 0.0, 1.0, at.x)
			g.lamps.ripple(Layout.EYES[i], g.lamps.pal_c, 2.0, 9.0, 1.0, 2.0)
			if done < 2: step(at, "ONE REMEMBERED" if full() == 1 else "TWO REMEMBERED")
			if full() >= (1 if once else 2):
				g.after(1.1, everybody)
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
		done = maxi(done, 2)
		ask = "EVERYBODY AT ONCE"
		how = "Three balls. Every ramp is a jackpot, and three jackpots are the hour."
		g.snd.play("together", 0.4)
		g.snd.ring("super", 0.0, 0.9)
		g.snd.say("stay" if jack == 0 else "combo")
		g.out.say("EVERYBODY", "AT ONCE", 2.2, 3, Display.Fx.SPLIT)
		g.save_for(14.0)
		for i in 2:
			g.open_eye(i, false)
			var b: Sim.Ball = kept[i]
			kept[i] = null
			g.stage.face.held_goal[i] = 0.0
			if b != null and b in g.sim.balls:
				g.after(0.35 + i * 0.5, func() -> void: g.spit(b, i))
		for k in 3 - g.sim.balls.size():
			g.after(1.5 + 0.9 * k, func() -> void: if g.sim.balls.size() < 3: g.lift_ball(""))

	func ball_lost() -> void:
		if many and g.in_play() <= 1:
			many = false
			if g.field >= Game.FIELD: return
			g.snd.play(Levels.id(level), 1.2)
			g.out.say("STAY WITH ME", "ONE MORE EYE", 2.0, 2)
			_open()

	func new_ball() -> void:
		if not many: _open()

	func lights() -> void:
		if many:
			for k: String in ["ramp_l", "ramp_r"]: point(k, M.FAST)
		else:
			point("face")
			for i in 2:
				g.lamps.set_lamp(L.EYE_L + i, M.ON if kept[i] != null else M.CUE, g.lamps.pal_a if kept[i] != null else g.lamps.pal_c)

	func spots() -> Array:
		if many: return [SHOTS.ramp_l[3], SHOTS.ramp_r[3]]
		var out := []
		for i in 2:
			if kept[i] == null: out.append(Layout.EYES[i] + Vector2(0, -0.9))
		return out

	func wants() -> Array:
		return [S.RAMP_L, S.RAMP_R] if many else [S.EYE_L, S.EYE_R, S.LID_L, S.LID_R]

	func status() -> String:
		return Display.spread("JACKPOT", "%d/3" % maxi(done - 2, 0)) if many or done >= 2 else Display.spread(title, "%d/2" % done)

	func end() -> void:
		for i in 2:
			g.open_eye(i, false)
			g.stage.face.held_goal[i] = 0.0


# -------------------------------------------------------------------- 6  DREAM
## Gravity has stopped paying attention, and a whole month of moons has come loose.
class Moons extends Cue:
	const MONTH := ["NEW MOON", "CRESCENT", "HALF MOON", "NEARLY FULL", "FULL MOON", "PAST FULL", "HALF AGAIN", "THE LAST SLIVER"]
	var gone := [false, false, false, false, false, false, false, false]
	var due := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]     # when each may rise

	func begin() -> void:
		title = "CATCH MOONS"
		ask = "CATCH THE MOONS"
		how = "The ball is light, and moons are rising. Touch all eight."
		steps = 8
		per = 17
		due[1] = 3.0

	func tick(dt: float) -> void:
		g.lamps.beams.clear()
		var up := 0
		for i in 8:
			# slow, wide, and never the same way round twice
			var a := t * (0.19 + i * 0.017) * (1.0 if i % 2 == 0 else -1.0) + i * 2.4 + (PI if i % 2 else 0.0)
			var p := Vector2(sin(a) * (2.6 + 1.2 * sin(t * 0.17 + i)), 10.0 + cos(a) * (2.0 + 0.9 * cos(t * 0.13 + i * 2.0)))
			# a moon is curious: it leans a little toward a ball that comes near
			for b in g.sim.balls:
				var d := b.p - p
				if b.mode == Sim.Mode.FREE and d.length() < 1.4: p += d * 0.14
			var m: Array = g.stage.moons[i]
			if gone[i]:
				m[3] = 0.0
				m[0].position.y += dt * 9.0
				continue
			up += 1
			if up > 2 or t < due[i]:
				m[3] = 0.0           # still below the horizon
				continue
			if m[3] < 0.5: g.lamps.ripple(p, g.lamps.pal_b, 0.8, 5.0, 0.5, 1.0)
			m[3] = 1.0
			var h := 0.55 + 0.12 * sin(t * 1.4 + i)
			m[0].position = Geo.w3(p, h)
			g.lamps.beams.append([p, g.lamps.pal_c, 0.9 + 0.35 * sin(t * 3.0 + i), 2.0, h])
			if m[2] < 0.5: continue          # not risen yet
			for b in g.sim.balls:
				if b.mode == Sim.Mode.FREE and b.z < 0.6 and b.p.distance_to(p) < 0.62:
					gone[i] = true
					# the sky is left with one moon for a breath
					for j in 8:
						if not gone[j] and g.stage.moons[j][3] < 0.5 and due[j] <= t: due[j] = t + 2.6
					g.snd.ring("moon", [0, 2, 4, 7, 9, 12, 14, 16][mini(done, 7)], 0.9, p.x)
					g.lamps.ripple(p, g.lamps.pal_c, 2.2, 8.0, 0.8, 1.8)
					step(p, MONTH[i])
					break
			if finished: return

	func wants() -> Array:
		return [S.LID_L, S.LID_R, S.MOUTH, S.T_H, S.T_E, S.T_L1, S.T_Y, S.T_O2, S.RAMP_L, S.RAMP_R]

	func end() -> void:
		g.lamps.beams.clear()
		for m: Array in g.stage.moons: m[3] = 0.0


# ------------------------------------------------------------ 7  HALLUCINATION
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
		how = "Three shots are lit. Only one of them lights the wood, and stays put. Not sure? Hit my face and ask."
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

	func see_through(i: int) -> void:
		g.lamps.ripple(SHOTS[lie[i]][3], g.lamps.pal_b, 1.6, 9.0, 0.9, 1.0)
		lie[i] = ""
		turn = maxf(turn, 4.0)

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		var q := Cues.shot_of(s)
		if q == "" or gap > 0.0: return
		if q == "face":
			if asked > 0.0: return
			asked = 1.6
			var i := 0 if lie[0] != "" and (lie[1] == "" or g.rng.randf() < 0.5) else 1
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
				see_through(i)
				gap = 0.4
				g.speak("madeup", 1.7, 2, Display.Fx.NOISE)
				g.snd.ring("glitch", 0.0, 0.8, at.x)
				g.lose_lamp(7.0)
				return

	func tick(dt: float) -> void:
		gap = maxf(gap - dt, 0.0)
		asked = maxf(asked - dt, 0.0)
		for i in 2: fresh[i] = maxf(fresh[i] - dt, 0.0)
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
		unwatch()


# -------------------------------------------------------------------- 8  STORM
## Something is coming up out of the drain, and it is putting out the lamps.
class Tide extends Cue:
	var tide := 0.15
	var bite := 0.0
	var bolt := 4.0

	func begin() -> void:
		title = "PUSH IT BACK"
		ask = "HOLD BACK THE DARK"
		how = "The dark is rising and eats the lamps. Ramps and orbits push it back."
		steps = 7
		per = 19

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
		if s in [S.RAMP_L_DONE, S.RAMP_R_DONE, S.ORBIT_L, S.ORBIT_R]:
			tide = maxf(tide - 0.42, 0.0)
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
				g.sim.wind = Vector2(g.rng.randf_range(-2.6, 2.6), 0.0)
		g.sim.wind = g.sim.wind.lerp(Vector2.ZERO, minf(dt * 0.35, 1.0))
		g.stage.dark = lerpf(g.stage.dark, tide, minf(dt * 3.0, 1.0))
		g.lamps.gi_target = 1.0 - 0.55 * tide
		g.snd.loop("rain", 0.5 + 0.3 * tide)

	func lights() -> void:
		for k: String in ["orbit_l", "ramp_l", "ramp_r", "orbit_r"]: point(k)

	func spots() -> Array: return [SHOTS.ramp_l[3], SHOTS.ramp_r[3]]
	func wants() -> Array: return [S.RAMP_L, S.RAMP_R, S.ORBIT_L, S.ORBIT_R]

	func end() -> void:
		g.sim.wind = Vector2.ZERO
		g.lamps.gi_target = 1.0
		g.snd.loop("rain", 0.0)
		tide = 0.0


# --------------------------------------------------------------- 9  SYCOPHANCY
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

	func begin() -> void:
		title = "NO ERRORS"
		ask = "FIND WHAT IS WRONG"
		steps = 7
		per = 22
		watch()
		for i in 3: err(false)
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

	func sw(s: int, _b: Sim.Ball, _hit: float, at: Vector2) -> void:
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
		if done == 1 or done == 4: g.speak("wrong", 2.0, 3)
		elif done == steps - 1 and was > 0: g.speak("truth", 2.0, 3)
		elif was > flattery: g.out.say("CORRECTION", "-" + Display.commas(was - flattery), 1.7, 3)
		else: g.out.say("FIXED", "THANK YOU", 1.5, 3)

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
		g.after(0.7, func() -> void: if not finished: err(), "cue")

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
		g.lamps.beams.clear()
		unwatch()


# -------------------------------------------------------------------- 10  DAWN
## Light every shot. Then look it in the eye.
class Wake extends Cue:
	var need := {"orbit_l": true, "ramp_l": true, "ramp_r": true, "orbit_r": true, "hello": true, "you": true}
	var ready := false

	func begin() -> void:
		title = "OPEN MY EYES"
		ask = "OPEN MY EYES"
		how = "Light all six shots. Then look it in the eye."
		steps = 7
		per = 14
		owns_face = true
		for i in 2: g.open_eye(i, false)

	func sw(s: int, b: Sim.Ball, _hit: float, at: Vector2) -> void:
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
				g.out.say("NOW LOOK", "AT ME", 2.6, 3, Display.Fx.SPLIT)
				g.snd.hit("lid", 1.0)
				for i in 2: g.open_eye(i, true)

	func new_ball() -> void:
		if ready:
			for i in 2: g.open_eye(i, true)

	func tick(_dt: float) -> void:
		# the lids lift a little with each shot that is lit
		if not ready:
			for i in 2: g.stage.face.open_goal[i] = 0.055 * done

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
		watch()
		g.gave = 0
		g.field = Game.FIELD
		g.lamps.progress = Game.FIELD
		g.stage.around.begin()
		_say_how()

	func _say_how() -> void:
		how = ["The flower is full. Every shot sends 33 lamps to a house that has none.", "Everybody has light. Now bread, and every shot reaches two of them.", "Everybody has bread. The last thing to give away is time."][round_]
		g.changed.emit()

	func rise() -> float: return (round_ * HOMES.size() + has.size()) / 21.0
	func marks() -> Array: return [has.size(), HOMES.size()]

	func new_ball() -> void: open = false

	## and nobody has to do it with only one ball
	func _company() -> void:
		open = true
		g.save_for(45.0 if done == 0 else 20.0)
		g.after(1.2, func() -> void: if g.sim.balls.size() < 2: g.lift_ball("HERE", 0.12), "cue")
		if done == 0: g.after(3.6, func() -> void: if g.sim.balls.size() < 3: g.lift_ball("AND ANOTHER", 0.30), "cue")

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
		if q == "" or cool.get(q, 0.0) > 0.0: return
		cool[q] = 0.9
		var what := round_
		for n in 1 << round_:
			var to := _next(q)
			if to == "": break
			has[to] = true
			var i := HOMES.find(to)
			g.gave += EACH
			g.field = maxf(g.field - EACH, 0.0)
			g.stage.flights.seeds(g.stage.lay.field_pos, EACH, g.stage.around.window(i), g.lamps.pal_a, g.lamps.pal_b)
			g.after(1.15 + 0.12 * n, func() -> void:
				g.stage.around.arrive(i, what)
				g.snd.ring("home", g.snd.degree(i + what * 2), 0.8, -5.0 + 10.0 * i / 6.0), "gift")
		g.lamps.progress = g.field
		low = true
		shots += 1
		g.snd.ring("give", g.snd.degree(done), 0.8, at.x)
		var whom: Array = WHOM[what]
		var words := [GIFTS[what], whom[(shots - 1) % whom.size()]]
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
## The gold ball is yours. The blue one is somebody else's, and what it does never
## gets old. If one of them falls, whatever the other one touches lifts it up again:
## that is in the same book, a little further on.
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
		ask = "HELP SOMEBODY ELSE" if met else "HELP YOURSELF"
		if fallen == THEIRS: how = "They fell. Hit anything with the gold ball to lift them up."
		elif fallen == MINE: how = "You fell. Whatever the blue ball touches will lift you up."
		elif not met: how = "You have everything. Every shot is worth three million."
		elif alone > 24.0: how = "Put the gold ball down on a raised flipper, and play the blue one."
		else: how = "The gold ball is yours, and gold gets boring. The blue one is somebody else's: make shots with it."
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
			g.speak("someone", 2.4, 3)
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
		g.out.say("THEY FELL" if fallen == THEIRS else "YOU FELL", "HIT ANYTHING", 2.0, 2)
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
		bored = minf(bored + 0.17, 1.0)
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
		var was := alone
		alone += dt
		if was <= 24.0 and alone > 24.0: _say_how()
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
		if not met: return "HELP YOURSELF"
		return Display.spread(title, "%d/%d" % [done, steps])

	func end() -> void:
		g.sim.wind = Vector2.ZERO
		g.lamps.beams.clear()
		unwatch()
