extends SceneTree
## Six things on this table can hold a ball: the hand, the rings, the eye that fires, the island, the
## mouth and the glass. Does every one of them let go again, if nobody does anything, and if somebody
## tilts the table? And does the glass hand back what it keeps when the last ball is lost?
##   godot --headless --path . --audio-driver Dummy --script tests/let_go.gd -- [log=1]

const DT := 1.0 / 60.0
const HOLDERS := {"hand": Levels.ABUNDANCE, "rings": Levels.WANDER, "eye": Levels.DAWN, "island": Levels.DREAM, "mouth": Levels.WORD, "glass": Levels.MEMORY}
const PATIENCE := 30.0               # nobody may hold on for longer than this

var stage: Stage
var snd: Sound
var glass: Display
var g: Game
var bad := 0


func _initialize() -> void: _go()


func _step() -> void:
	g.update(DT)
	stage.update(DT, g.focus(), true)
	glass.update(DT)
	snd._t += DT
	snd.talking = maxf(snd.talking - DT, 0.0)


## a new ball on the table, with nobody at the flippers
func _begin(who: String) -> bool:
	g.start(HOLDERS[who])
	g.auto = false
	for i in 60 * 20:
		if g.st == Game.St.PLUNGE and not g.sim.balls.is_empty(): g.pull = i % 100 < 60
		_step()
		if _held(who): return true
		if g.st == Game.St.PLAY and g.sim.balls.any(func(b: Sim.Ball) -> bool: return b.mode == Sim.Mode.FREE and b.p.y > 6.0):
			g.pull = false
			return true
	return false


func _held(who: String) -> bool:
	match who:
		"hand": return g.giving != null
		"rings": return g.ring != null
		"eye": return g.gun != null
		"island": return g._riser != null or g.sim.aloft() != null
		"mouth": return g.sim.balls.any(func(b: Sim.Ball) -> bool: return b.mode == Sim.Mode.HELD and b.held_by == Layout.Sw.SAY)
	return g.kept > 0


## puts the ball where that one can take it
func _offer(who: String) -> void:
	var b: Sim.Ball = g.sim.balls[0]
	if b.mode == Sim.Mode.RAIL: b.mode = Sim.Mode.FREE
	b.z = 0.0
	match who:
		"hand":
			if not g.sim.palm_on: return
			b.p = Layout.PALM + Vector2(0.1, -1.3)
			g.sim.release(b, Vector2(0.0, 12.0))
		"rings":
			g.ring_cool = 0.0
			g._ring_look = 0.0
			g.sim.rings_on = true
			b.p = Layout.FIELD_C + Vector2(-2.6, 3.4)
			g.sim.release(b, Vector2(0.5, -6.0))
		"eye":
			g.gun_cool = 0.0
			g.aim(b)
		"island":
			b.p = Vector2(-1.8, 9.6)
			b.v = Vector2(9.0, 0.0)
		"mouth":
			g.listen(60.0)
			b.p = Vector2(0.1, 10.6)
			b.v = Vector2(0.0, 14.0)
		"glass":
			b.p = Vector2(-1.0, 13.0)
			b.v = Vector2(0.0, 16.0)


func _hold(who: String) -> bool:
	if not _begin(who): return false
	for i in 60 * 20:
		if _held(who): return true
		if i % 90 == 0 and not g.sim.balls.is_empty(): _offer(who)
		_step()
	return false


func _go() -> void:
	await process_frame
	stage = Stage.new()
	root.add_child(stage)
	stage.setup()
	for l in Levels.DATA.size(): stage.build(l)
	stage.props = stage._sets[0]
	stage.around = stage._rounds[0]
	stage.show_level(0)
	snd = Sound.new()
	root.add_child(snd)
	snd.setup()
	glass = Display.new()
	root.add_child(glass)
	glass.place(Rect2(0, 0, 600, 120))
	var store := Store.new()
	store.temporary = true
	store.open()
	g = Game.new()
	g.setup(stage, snd, glass, store)

	for who: String in HOLDERS:
		for tilts: bool in [false, true]:
			seed(5)
			g.rng.seed = 5
			var what := "%-7s %-13s" % [who, "tilted" if tilts else "left alone"]
			if not _hold(who):
				bad += 1
				print("!! ", what, " never got hold of a ball")
				continue
			for i in 24: _step()
			if tilts:
				for k in 6: g.nudge(1.0 if k % 2 else -1.0)
				if not g.tilted:
					bad += 1
					print("!! ", what, " that was not enough to tilt it")
			var t := 0.0
			var ball: int = g.ball_no
			var free := -1.0                   # (the glass keeps things until they are missed)
			while t < PATIENCE:
				_step()
				t += DT
				if free < 0.0 and (g.kept == 0 or g.ball_no != ball if who == "glass" else not _held(who)):
					free = t
					break
			# and then the game has to go on: another ball, or this one
			var on := -1.0
			var u := 0.0
			while u < 40.0 and on < 0.0:
				if g.st == Game.St.PLAY and not g.tilted and g.playing(): on = u
				if g.st == Game.St.PLUNGE and not g.sim.balls.is_empty(): on = u
				_step()
				u += DT
			var ok := free >= 0.0 and on >= 0.0
			if not ok: bad += 1
			print("%s %s let go after %5.1f s, and on it goes after %4.1f s" % ["ok" if ok else "!!", what, free, on])
			if not ok:
				for b in g.sim.balls: print("     a ball at ", b.p, " z ", b.z, " mode ", b.mode, " held by ", b.held_by)
	print("let_go: %d wrong" % bad)
	quit(1 if bad > 0 else 0)
