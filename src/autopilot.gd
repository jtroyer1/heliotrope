class_name Autopilot
extends RefCounted
## Plays the table by imagining: when a ball reaches a flipper it asks a ghost
## of the machine "what if I flipped now?" and only flips when it likes the
## answer (or when there is no time left to be choosy).

var sim: Sim
var ghost: Sim
var want: Array = []            # switches worth hitting right now
var hold := [0.0, 0.0]          # seconds left holding each flipper up
var skill := 1.0                # 1 = patient and precise, 0 = flails
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _init(s: Sim) -> void:
	sim = s
	ghost = s.ghost()
	_rng.seed = 7


func think(delta: float) -> void:
	_t += delta
	for i in 2:
		hold[i] = maxf(hold[i] - delta, 0.0)
	for b in sim.balls:
		_consider(b)
	for i in 2:
		sim.flippers[i].pressed = hold[i] > 0.0


func _consider(b: Sim.Ball) -> void:
	if b.mode != Sim.Mode.FREE or b.p.y > 5.0 or b.p.y < 1.2 or b.p.x > 5.0:
		return
	for i in 2:
		var f := sim.flippers[i]
		if hold[i] > 0.0:
			continue
		var d := b.p - f.pivot
		var along := d.dot(f.ax)
		var side := d.dot(Vector2(-f.ax.y, f.ax.x)) * f.side
		if along < 0.15 or along > Layout.FLIP_LEN + 0.35 or side < -0.1:
			continue
		# near enough that a stroke will meet it
		var reach := 0.62 + clampf(-b.v.y, 0.0, 30.0) * 0.028
		if side > reach:
			continue
		var last := along > Layout.FLIP_LEN * 0.93 or (b.v.dot(f.ax) > 4.0 and along > Layout.FLIP_LEN * 0.72)
		if last or _good(b, i):
			hold[i] = 0.16


func _good(b: Sim.Ball, i: int) -> bool:
	if want.is_empty():
		return _rng.randf() < 0.05
	if _rng.randf() > 0.35 + 0.65 * skill:
		return false
	ghost.copy_dynamic(sim, b)
	ghost.flippers[i].pressed = true
	var g := ghost.balls[0]
	for k in 26:
		ghost.step(1.0 / 60.0)
		for e: Array in ghost.events:
			if e[0] > 0:
				return e[0] in want
		ghost.events.clear()
		if g.mode != Sim.Mode.FREE:
			break
		if k > 6 and g.v.y < 0.0:
			break
	return false
