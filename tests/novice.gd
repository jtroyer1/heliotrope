class_name Novice
extends Autopilot
## Somebody who has not played pinball in twenty years: flips when the ball
## gets close, a bit early or a bit late, and does not aim.

var slip := 0.055          # seconds of timing error (one sigma)
var miss := 0.06           # how often they simply do not react
var plan := {}             # ball id -> [flipper, when]
var cool := {}
var aim := 0.0             # how often they do manage to aim
var aiming := {}

func think(delta: float) -> void:
	_t += delta
	for i in 2: hold[i] = maxf(hold[i] - delta, 0.0)
	for b in sim.balls:
		if b.mode != Sim.Mode.FREE or b.p.x > 5.3: continue
		var low := 4.3 if b.aloft else 0.0           # there are two more flippers up there
		if b.p.y > 5.6 + low or b.p.y < 1.0 + low:
			plan.erase(b.id)
			aiming.erase(b.id)
			continue
		if not aiming.has(b.id): aiming[b.id] = _rng.randf() < aim
		if aiming[b.id]:
			_consider(b)                        # (which knows about those as well)
			continue
		if plan.has(b.id): continue
		if cool.get(b.id, 0.0) > _t: continue
		# where will it be when it gets down to the flippers?
		var i := 0 if b.p.x < 0.0 else 1
		var t := maxf((b.p.y - 3.0 - low) / maxf(-b.v.y, 2.5), 0.0)
		if t > 0.35: continue
		if _rng.randf() < miss:
			cool[b.id] = _t + 0.5
			continue
		plan[b.id] = [i, _t + maxf(t + _rng.randfn(0.0, slip), 0.0)]
	for id: int in plan.keys():
		var p: Array = plan[id]
		if _t >= p[1]:
			hold[p[0]] = _rng.randf_range(0.12, 0.30)
			if _rng.randf() < 0.18: hold[1 - p[0]] = hold[p[0]]
			cool[id] = _t + 0.25
			plan.erase(id)
	for i in 2: sim.flippers[i].pressed = hold[i] > 0.0
