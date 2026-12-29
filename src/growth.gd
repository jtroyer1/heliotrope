class_name Growth
extends RefCounted
## How much of a body the machine has got so far.
##
## It starts out as two flippers, three bulbs and a pair of eyes that are shut. The rest
## of it grows while you play: letters come up through the wood, two buds at the side
## turn out to be ears, two curled shoots become arms. Most of it stays.

signal came(part: int)                   # it is all there now, and a ball can use it

enum { EARS, MOUTH, ARM_L, ARM_R, NOSE, HAND, POINTS, TUBE, ISLAND, TRAPS, DISCS, CANNON, GIVER, GOLD, RINGS, COUNT }

## from which hour on each of them is there before you are
const SINCE: Array[int] = [Levels.WORD, Levels.WORD, Levels.SYCOPHANCY, Levels.SYCOPHANCY, Levels.BABEL, Levels.PATTERN, Levels.PATTERN,
	Levels.MEMORY, Levels.DREAM, Levels.HALLUCINATION, Levels.STORM, Levels.DAWN, Levels.ABUNDANCE, Levels.VANITY, Levels.WANDER]
const SECS: Array[float] = [1.5, 1.0, 2.8, 2.8, 1.5, 1.4, 1.2, 2.4, 1.6, 0.8, 1.6, 1.4, 1.6, 3.0, 2.2]
## and how much of it one can see already in the hour before
const BUD: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.38, 0.26, 0.34, 0.15, 0.30, 0.30, 0.30, 0.22, 0.22, 0.36]
const LETTERS := 8

var at := PackedFloat32Array()           # how much there is of each, 0 .. 1
var goal := PackedFloat32Array()
var letters := 0                         # this many of HELLO YOU have come up
var _had := PackedByteArray()
var _sim: Sim


func _init(s: Sim) -> void:
	_sim = s
	at.resize(COUNT)
	goal.resize(COUNT)
	_had.resize(COUNT)
	for k in COUNT: _connect(k, false)


## it is all there, and does what it is for
func has(part: int) -> bool: return at[part] >= 1.0


## everything it ought to have by this hour. In the second night it has kept all of it
func be(l: int, lap := 1, now := false) -> void:
	for k in COUNT: goal[k] = 1.0 if lap > 1 or l >= SINCE[k] else (BUD[k] if l == SINCE[k] - 1 else 0.0)
	# all but the gold. That is gone the morning after
	if l != Levels.VANITY: goal[GOLD] = BUD[GOLD] if l == Levels.VANITY - 1 else 0.0
	letters = LETTERS if lap > 1 or l >= Levels.WORD else 0
	if now:
		at = goal.duplicate()
		update(0.0)


func grow(part: int, to := 1.0) -> void: goal[part] = maxf(goal[part], to)


## is any of it on the way up just now
func busy() -> bool:
	for k in COUNT: if at[k] < goal[k]: return true
	return false


func update(dt: float) -> void:
	for k in COUNT:
		at[k] = move_toward(at[k], goal[k], dt / SECS[k] * (1.0 if goal[k] > at[k] else 2.0))
		var on := has(k)
		if on == (_had[k] == 1): continue
		_had[k] = 1 if on else 0
		_connect(k, on)
		if on: came.emit(k)
	for i in 2: _sim.set_tag("bud%d" % i, at[ARM_L + i] <= 0.0)
	_sim.set_tag("stub", at[HAND] > 0.05 and at[HAND] < 1.0)
	# half a nose is a nose: it only ends sooner
	_sim.nose_to = at[NOSE]
	_sim.ways[Layout.Way.NOSE] = 1 if at[NOSE] > 0.12 else 0


func _connect(part: int, on: bool) -> void:
	var y := 1 if on else 0
	match part:
		EARS: _sim.ways[Layout.Way.EARS] = y
		ARM_L:
			_sim.ways[Layout.Way.RAMP_L] = y
			_sim.set_tag("arm0", on)
		ARM_R:
			_sim.ways[Layout.Way.RAMP_R] = y
			_sim.ways[Layout.Way.DOOR] = y         # the side door lets out onto the wire of that arm
			_sim.set_tag("arm1", on)
		HAND: _sim.hand.on = on
		POINTS:
			_sim.ways[Layout.Way.CROSS] = y
			if not on: _sim.cross_on = false
