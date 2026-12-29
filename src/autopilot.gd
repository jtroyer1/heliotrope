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
var only := 0                   # it only looks after the ball of this colour (0: after every one)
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
		if only == 0 or b.who == only: _consider(b)
	for i in 2:
		sim.flippers[i].pressed = hold[i] > 0.0


## Somebody else has a ball on this one just now. That is none of its business
func _taken(i: int) -> bool:
	if only == 0: return false
	var f := sim.flippers[i]
	for b in sim.balls:
		if b.who == only or b.mode != Sim.Mode.FREE or b.aloft: continue
		var d := b.p - f.pivot
		var along := d.dot(f.ax)
		var side := d.dot(Vector2(-f.ax.y, f.ax.x)) * f.side
		if along > -0.4 and along < Layout.FLIP_LEN + 0.7 and side > -0.4 and side < 1.3: return true
	return false


## on the island there is no time to imagine anything
func _up_there(b: Sim.Ball) -> void:
	for i in 2:
		var f := sim.flippers[3 + i]
		if hold[i] > 0.0 or not f.on: continue
		var d := b.p - f.pivot
		var along := d.dot(f.ax)
		var side := d.dot(Vector2(-f.ax.y, f.ax.x)) * f.side
		if along < 0.08 or along > f.len + 0.32 or side < -0.1 or side > 0.46 + clampf(-b.v.y, 0.0, 14.0) * 0.03: continue
		if _rng.randf() < 0.30 + 0.70 * skill: hold[i] = 0.14


func _consider(b: Sim.Ball) -> void:
	if b.aloft:
		if b.mode == Sim.Mode.FREE: _up_there(b)
		return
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
		if _taken(i):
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
