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
		0: c = Bulbs.new()
		1: c = Hello.new()
		2: c = Follow.new()
		3: c = Eyes.new()
		4: c = Moons.new()
		5: c = Tide.new()
		_: c = Wake.new()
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
	var finished := false

	func begin() -> void: pass
	func sw(_s: int, _b: Sim.Ball, _hit: float, _at: Vector2) -> void: pass
	func tick(_dt: float) -> void: pass
	func lights() -> void: pass
	func spots() -> Array: return []        # where the columns of light stand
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

	func aim(k: String) -> Array:
		match k:
			"ramp_l": return [S.RAMP_L]
			"ramp_r": return [S.RAMP_R]
		return SHOTS[k][2]


# ------------------------------------------------------------------ 1  SEED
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


# ------------------------------------------------------------------ 2  WORD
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


# --------------------------------------------------------------- 3  PATTERN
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
		per = 30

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


# ---------------------------------------------------------------- 4  MEMORY
## Give it two balls to keep. Then get everybody back at once.
class Eyes extends Cue:
	var kept: Array = [null, null]
	var many := false
	var jack := 0

	func begin() -> void:
		title = "FILL MY EYES"
		ask = "FILL MY EYES"
		how = "Both eyes are open. Leave a ball in each, then shoot the ramps."
		steps = 5
		per = 30
		owns_face = true
		_open()

	func _open() -> void:
		many = false
		for i in 2: g.open_eye(i, kept[i] == null)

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
			if full() >= mini(2, 2 if done <= 2 else 1):
				g.after(1.1, everybody)
			else:
				g.after(0.9, func() -> void: g.auto_ball("ANOTHER ONE"))
		elif many and (s == S.RAMP_L_DONE or s == S.RAMP_R_DONE):
			jack += 1
			g.jackpot(at, done == steps - 1)
			if done < steps: step(at)

	func everybody() -> void:
		if finished or g.st != Game.St.PLAY: return
		many = true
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
		if g.sim.balls.size() < 3: g.after(1.5, func() -> void: g.auto_ball(""))

	func ball_lost() -> void:
		if many and g.in_play() <= 1:
			many = false
			g.snd.play(Sound.HOURS[level], 1.2)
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


# ----------------------------------------------------------------- 5  DREAM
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


# ----------------------------------------------------------------- 6  STORM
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


# ------------------------------------------------------------------ 7  DAWN
## Light every shot. Then look it in the eye.
class Wake extends Cue:
	var need := {"orbit_l": true, "ramp_l": true, "ramp_r": true, "orbit_r": true, "hello": true, "you": true}
	var ready := false

	func begin() -> void:
		title = "OPEN MY EYES"
		ask = "OPEN MY EYES"
		how = "Light all six shots. Then look it in the eye."
		steps = 7
		per = 16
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
