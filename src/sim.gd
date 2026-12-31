class_name Sim
extends RefCounted
## Pinball physics, written for pinball.
##
## The ball lives on a 2D plane and is integrated in steps short enough that it
## can never cross its own radius in one go. Flippers are tapered, rotating,
## rubber-covered bodies with a real stroke: where the ball sits on the rubber
## decides where it goes, so aiming works the way your hands expect it to.
## Ramps are splines with height; a weak shot rolls back down.

const R := Layout.BALL_R

enum Mode { FREE, RAIL, HELD }

class Ball:
	var id := 0
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var w := 0.0             # spin about the vertical axis
	var z := 0.0             # height above the playfield
	var vz := 0.0
	var mode := Mode.FREE
	var rail := -1
	var s := 0.0
	var sv := 0.0
	var off := Vector2.ZERO
	var hold := Vector3.ZERO  # where a held ball is being drawn to (x, y, height)
	var held_by := 0
	var stuck := 0.0
	var hue := 0.0
	var who := 0             # 0 nobody asks, 1 yours, 2 somebody else's
	var aloft := false       # it is on the island
	var sent := 0            # how often a flipper has sent it off since it came
	var sent_t := -1.0       # .. and when it last did


class Flipper:
	var pivot := Vector2.ZERO
	var side := 1.0          # +1 left flipper, -1 right flipper
	var th := 0.0            # angle in the left flipper's frame
	var om := 0.0
	var pressed := false
	var ax := Vector2.RIGHT
	var on := true
	var quick := 1.0         # next to the big ones
	# its shape, and how far it swings
	var rest := deg_to_rad(Layout.FLIP_REST)
	var up := deg_to_rad(Layout.FLIP_UP)
	var len := Layout.FLIP_LEN
	var r0 := Layout.FLIP_R0
	var r1 := Layout.FLIP_R1
	var bb := (Layout.FLIP_R0 - Layout.FLIP_R1) / Layout.FLIP_LEN      # how much it tapers
	var aa := sqrt(1.0 - pow((Layout.FLIP_R0 - Layout.FLIP_R1) / Layout.FLIP_LEN, 2.0))
	var reach := 5.3

	func refresh() -> void:
		ax = Vector2(cos(th) * side, sin(th))

	func shape(length: float, big: float, small: float) -> void:
		len = length; r0 = big; r1 = small
		bb = (r0 - r1) / len
		aa = sqrt(1.0 - bb * bb)
		reach = pow(len + r1 + R + 0.06, 2.0)


## Somebody on a slide round the flower, who gets in the way. He leans into it like a goalkeeper
class Mover:
	const PUSH := 95.0       # how hard he can set off
	var on := false
	var a := PI              # where he is, as an angle round the flower
	var goal := PI           # and where he would like to be
	var om := 0.0
	var top := 9.0           # as fast as he can go
	var r := Layout.YES_R
	var p := Vector2.INF
	var v := Vector2.ZERO

	func move(dt: float) -> void:
		var far := goal - a
		var want := clampf(far * 14.0, -top / Layout.SLIDE_R, top / Layout.SLIDE_R)
		om = move_toward(om, want, PUSH / Layout.SLIDE_R * dt)
		a += om * dt
		var u := Vector2.from_angle(a)
		p = Layout.FIELD_C + u * Layout.SLIDE_R
		v = Vector2(-u.y, u.x) * om * Layout.SLIDE_R


# --- tuning
var gravity := 14.8
var wind := Vector2.ZERO
var pulls: Array[Vector3] = []          # places that bend the way of a ball towards them: where, and how much
var up_speed := 23.5        # flipper, rad/s
var up_accel := 2200.0
const DOWN_SPEED := 15.0
const DOWN_ACCEL := 900.0
const MAX_SPEED := 50.0
const BUMPER_KICK := 16.0
const SLING_KICK := 17.0
const RAIL_G := 66.0 * 1.66 / Layout.RAMP_TOP     # the ramps grew; what it takes to climb them did not
const GRIP := 8.0           # how hard the disc in the attic holds on to a ball
const REST: Array[float] =    [0.52, 0.42, 0.78, 0.34, 0.70, 0.55, 0.52, 0.30, 0.30]   # by material
const REST_K: Array[float] =  [0.045, 0.05, 0.040, 0.03, 0.05, 0.02, 0.03, 0.05, 0.05]
const FRIC: Array[float] =    [0.03, 0.06, 0.28, 0.12, 0.20, 0.10, 0.15, 0.02, 0.05]

var layout: Layout
var balls: Array[Ball] = []
var flippers: Array[Flipper] = []       # left, right, the hand, and the two small ones on the island
var hand: Flipper
var events: Array = []       # [switch, ball, impact, position]; negative switch = -(material + 1)
var sinks_on: Array[bool] = [false, false]
var nose_to := 1.0                    # as far up as there is a nose
var mouth_on := false        # it is open, and swallows what rolls over it
var palm_on := false         # there is a hand in front of it, and nothing in it yet
var rings_on := false        # the rails round the flower take along what falls past
var ways := PackedByteArray()        # which of the ways have been built yet
var time := 0.0
var next_id := 1
var tip := 0.0               # how far down the plunger has been pulled, 0 .. -PULL
var tip_v := 0.0             # and how fast it is coming back
var disc_v := 0.0            # the disc in the attic, rad/s
var fork_on := false         # the next ball up the right ramp goes to the ear
var cross_on := false        # and whatever comes up the left one goes over the head, to the hand
var mover := Mover.new()
var whirl := 0.0             # how fast the three discs in the flower turn, and which way round
var belt := 0.0              # how fast the floor runs towards the tower, 0 .. 1
const BELT_SPEED := 7.5
const WHIRL_MAX := 13.0      # the discs in the flower turn about twice a second when it is bad
const WHIRL_PULL := 46.0
const BELT_PULL := 62.0      # and how hard it can pull
var _yes_cool := 0.0
var pits := 0                      # which of the doors in the floor are not to be trusted (one bit each)
var folded := [false, false]       # an arm that was only pretending
var magnet := false          # there is something in the middle of the flower that lifts
var isle_z := Layout.ISLE_Z  # how high the wood of the island is just now
var isle_tip := 0.0          # and how far it leans towards you
var _stool_cool := 0.0
const ISLE_G := 0.80         # things are lighter up there
const STOOL_KICK := 8.5
var turn := false            # and which side of the head the next one over the forehead comes down
## what each outlane piston does to a ball: up the lane, leaning in, and down onto its own flipper
var dead := false                   # somebody shook it too hard: nothing that needs a coil works
var kick_v: Array[Vector2] = [Vector2(1.5, 17.5), Vector2(-1.5, 17.5)]

# static geometry, flattened for speed
var _n := 0
var _shape := PackedInt32Array()
var _mat := PackedInt32Array()
var _sw := PackedInt32Array()
var _on := PackedByteArray()
var _a := PackedVector2Array()
var _ab := PackedVector2Array()
var _il2 := PackedFloat32Array()
var _r := PackedFloat32Array()
var _a0 := PackedFloat32Array()
var _a1 := PackedFloat32Array()
var _block := PackedVector2Array()
var _cool := PackedFloat32Array()
var _e := PackedFloat32Array()
var _cells: Array[PackedInt32Array] = []
var _scells: Array[PackedInt32Array] = []
var _rcells: Array[PackedInt32Array] = []
const GX0 := -7.0
const GY0 := -2.0
const GW := 15
const GH := 29


func _init(lay: Layout) -> void:
	if lay != null:
		layout = lay
		_bake()
		ways.resize(lay.rails.size())
		ways.fill(1)
		set_tag("palm", false)
	for side: float in [1.0, -1.0]:
		var f := Flipper.new()
		f.side = side
		f.pivot = Vector2(-Layout.FLIP_PIVOT.x * side, Layout.FLIP_PIVOT.y)
		f.th = f.rest
		f.refresh()
		flippers.append(f)
	# and a third, half way up on the right, that swings with the right one. It grows later
	hand = Flipper.new()
	hand.side = -1.0
	hand.pivot = Layout.HAND
	hand.rest = deg_to_rad(Layout.HAND_REST)
	hand.up = deg_to_rad(Layout.HAND_UP)
	hand.shape(Layout.HAND_LEN, Layout.HAND_R0, Layout.HAND_R1)
	hand.th = hand.rest
	hand.on = false
	hand.refresh()
	flippers.append(hand)
	for side: float in [1.0, -1.0]:
		var f := Flipper.new()
		f.side = side
		f.pivot = Vector2(-Layout.ISLE_FLIP.x * side, Layout.ISLE_FLIP.y)
		f.rest = deg_to_rad(Layout.ISLE_REST)
		f.up = deg_to_rad(Layout.ISLE_UP)
		f.shape(Layout.ISLE_LEN, Layout.ISLE_R0, Layout.ISLE_R1)
		f.quick = 0.72
		f.th = f.rest
		f.on = false
		f.refresh()
		flippers.append(f)


## A cheap copy that shares the static geometry; used to imagine the future.
func ghost() -> Sim:
	var g := Sim.new(null)
	g.layout = layout
	g._n = _n; g._shape = _shape; g._mat = _mat; g._sw = _sw; g._on = _on
	g._a = _a; g._ab = _ab; g._il2 = _il2; g._r = _r; g._a0 = _a0; g._a1 = _a1
	g._block = _block; g._e = _e; g._cool = _cool.duplicate(); g._cells = _cells; g._scells = _scells; g._rcells = _rcells
	return g


func copy_dynamic(from: Sim, only: Ball) -> void:
	_on = from._on
	gravity = from.gravity
	wind = from.wind
	pulls = from.pulls
	time = from.time
	disc_v = from.disc_v
	sinks_on = from.sinks_on.duplicate()
	mouth_on = from.mouth_on
	palm_on = from.palm_on
	rings_on = from.rings_on
	belt = from.belt
	whirl = from.whirl
	magnet = from.magnet
	pits = from.pits
	isle_z = from.isle_z; isle_tip = from.isle_tip
	cross_on = from.cross_on
	fork_on = from.fork_on
	mover.on = from.mover.on; mover.a = from.mover.a; mover.goal = from.mover.goal; mover.om = from.mover.om
	mover.top = from.mover.top; mover.r = from.mover.r; mover.p = from.mover.p; mover.v = from.mover.v
	nose_to = from.nose_to
	ways = from.ways
	events.clear()
	for i in flippers.size():
		var f := flippers[i]
		var o := from.flippers[i]
		f.th = o.th; f.om = o.om; f.pressed = o.pressed; f.on = o.on
		f.refresh()
	balls.clear()
	var b := Ball.new()
	b.p = only.p; b.v = only.v; b.w = only.w; b.z = only.z; b.vz = only.vz; b.id = only.id; b.aloft = only.aloft
	balls.append(b)


func _bake() -> void:
	_n = layout.prims.size()
	for i in _n:
		var p := layout.prims[i]
		_shape.append(p.shape); _mat.append(p.mat); _sw.append(p.sw); _on.append(1 if p.on else 0)
		_a.append(p.a)
		var ab := p.b - p.a
		_ab.append(ab)
		_il2.append(1.0 / maxf(ab.length_squared(), 1e-9))
		_r.append(p.r); _a0.append(p.a0); _a1.append(p.a1); _block.append(p.block); _cool.append(0.0); _e.append(p.e)
	_cells.resize(GW * GH)
	_scells.resize(GW * GH)
	_rcells.resize(GW * GH)
	for gy in GH:
		for gx in GW:
			var cell := Rect2(GX0 + gx, GY0 + gy, 1, 1)
			var list := PackedInt32Array()
			for i in _n:
				if _touches(i, cell):
					list.append(i)
			_cells[gy * GW + gx] = list
			var sl := PackedInt32Array()
			for i in layout.sensors.size():
				var s := layout.sensors[i]
				var box := Rect2(s.a, Vector2.ZERO).expand(s.b).grow(0.35)
				if box.intersects(cell):
					sl.append(i)
			_scells[gy * GW + gx] = sl
			var rl := PackedInt32Array()
			for i in layout.rails.size():
				var r := layout.rails[i]
				if r.entry_a != Vector2.INF and Rect2(r.entry_a, Vector2.ZERO).expand(r.entry_b).grow(0.35).intersects(cell):
					rl.append(i)
			_rcells[gy * GW + gx] = rl


func _touches(i: int, cell: Rect2) -> bool:
	var g := R + 0.12
	match _shape[i]:
		Layout.Shape.SEG:
			var r := g + _r[i]
			var big := cell.grow(r)
			var a := _a[i]
			var b := a + _ab[i]
			for k in 33:
				if big.has_point(a.lerp(b, k / 32.0)):
					return true
			return false
		Layout.Shape.CIRCLE:
			return cell.grow(g + _r[i]).has_point(_a[i])
		_:
			var big := cell.grow(g)
			for k in 65:
				var t := lerpf(_a0[i], _a1[i], k / 64.0)
				if big.has_point(_a[i] + Vector2(cos(t), sin(t)) * _r[i]):
					return true
			return false


func set_tag(tag: String, on: bool) -> void:
	for i: int in layout.tags.get(tag, []):
		_on[i] = 1 if on else 0


func tag_on(tag: String) -> bool:
	return _on[layout.tags[tag][0]] == 1


func add_ball(p: Vector2, v := Vector2.ZERO) -> Ball:
	var b := Ball.new()
	b.id = next_id
	next_id += 1
	b.p = p
	b.v = v
	balls.append(b)
	return b


## put a ball on one of the ways, `at` this far along it
func send(b: Ball, way: int, at := 0.0) -> void:
	var rl := layout.rails[way]
	var q := rl.pts[clampi(int(at / rl.step), 0, rl.pts.size() - 1)]
	b.mode = Mode.RAIL
	b.held_by = 0
	b.aloft = false
	b.rail = way
	b.s = at
	b.sv = rl.push
	b.off = Vector2.ZERO
	b.p = Vector2(q.x, q.y)
	b.z = q.z


## let the plunger go: it comes back up at this speed and takes the ball with it
func strike(v: float) -> void:
	tip = minf(tip, -0.02)
	tip_v = v


## the ball that is waiting on the plunger, if there is one
func waiting() -> Ball:
	for b in balls:
		# (it may still be on its way down after a plunger that was pulled quickly)
		if b.mode == Mode.FREE and b.p.x > 5.4 and b.p.y < Layout.PLUNGER_Y + tip + 0.35 and b.v.y < 3.0 and b.v.y > -6.0: return b
	return null


## the disc in the attic turns just slowly enough that nothing can live on it
func turn_disc(dir := 1.0) -> void:
	disc_v = dir * 0.65 * gravity / GRIP / Layout.DISC_R


func remove_ball(b: Ball) -> void:
	balls.erase(b)


func hold_ball(b: Ball, at: Vector3, by: int) -> void:
	b.aloft = false
	b.mode = Mode.HELD
	b.hold = at
	b.held_by = by
	b.v = Vector2.ZERO


func release(b: Ball, v: Vector2) -> void:
	b.mode = Mode.FREE
	b.held_by = 0
	b.v = v
	b.w = 0.0


## An arm that folds flat. It cannot while somebody is on it, or under it
func fold(i: int, on: bool) -> bool:
	if folded[i] == on: return true
	var x := -2.9 if i == 0 else 2.9
	for b in balls:
		if on and b.mode == Mode.RAIL and (b.rail == i or (i == 1 and b.rail == Layout.Way.DOOR)): return false
		if not on and b.mode == Mode.FREE and absf(b.p.x - x) < 1.6 and b.p.y > 12.4 and b.p.y < 16.4: return false
	folded[i] = on
	ways[Layout.Way.RAMP_L + i] = 0 if on else 1
	if i == 1: ways[Layout.Way.DOOR] = 0 if on else 1
	set_tag("arm%d" % i, not on)
	return true


## up it goes, and it is somebody else's table now
func board(b: Ball, v: Vector2) -> void:
	release(b, v)
	b.aloft = true
	b.vz = -2.0
	for i in 2: flippers[3 + i].on = true


## nobody up there any more, or nothing that would hold them
func unboard() -> void:
	for i in 2:
		flippers[3 + i].on = false
		flippers[3 + i].pressed = false
		flippers[3 + i].th = flippers[3 + i].rest
		flippers[3 + i].om = 0.0
		flippers[3 + i].refresh()


func aloft() -> Ball:
	for b in balls: if b.aloft: return b
	return null


func nudge(v: Vector2) -> void:
	for b in balls:
		if b.mode == Mode.FREE:
			b.v += v


func fast_enough() -> float:
	var top := 4.0
	for b in balls:
		if b.mode == Mode.FREE:
			top = maxf(top, b.v.length())
	return top


func step(delta: float) -> void:
	var left := minf(delta, 0.05)
	while left > 1e-6:
		var moving := false
		for f in flippers:
			if f.on and (f.om != 0.0 or (f.pressed and f.th < f.up) or (not f.pressed and f.th > f.rest)):
				moving = true
		var dt := clampf(0.05 / fast_enough(), 0.0009, 0.0035)
		if moving:
			dt = minf(dt, 0.0010)
		if tip_v > 0.0:
			dt = minf(dt, 0.0020)
		dt = minf(dt, left)
		left -= dt
		time += dt
		_substep(dt)


func _substep(dt: float) -> void:
	for f in flippers:
		if f.on: _move_flipper(f, dt)
	if tip_v > 0.0: tip = minf(tip + tip_v * dt, 0.0)
	if mover.on: mover.move(dt)
	var k := 0
	while k < balls.size():
		var b := balls[k]
		match b.mode:
			Mode.FREE:
				_free(b, dt)
			Mode.RAIL:
				_rail(b, dt)
			Mode.HELD:
				var t := 1.0 - exp(-dt * 9.0)
				b.p = b.p.lerp(Vector2(b.hold.x, b.hold.y), t)
				b.z = lerpf(b.z, b.hold.z, t)
		k += 1
	if tip >= 0.0: tip_v = 0.0
	if balls.size() > 1:
		_pairs()


func _move_flipper(f: Flipper, dt: float) -> void:
	if f.pressed:
		if f.th < f.up:
			f.om = minf(f.om + up_accel * dt, up_speed * f.quick)
			f.th += f.om * dt
			if f.th >= f.up:
				f.th = f.up
				f.om = 0.0
			f.refresh()
		else:
			f.om = 0.0
	elif f.th > f.rest:
		f.om = maxf(f.om - DOWN_ACCEL * dt, -DOWN_SPEED)
		f.th += f.om * dt
		if f.th <= f.rest:
			f.th = f.rest
			f.om = 0.0
		f.refresh()
	else:
		f.om = 0.0


func _free(b: Ball, dt: float) -> void:
	if b.aloft:
		_up_there(b, dt)
		return
	var v := b.v
	v.y -= gravity * dt
	v += wind * dt
	if not pulls.is_empty(): v = _bend(b.p, v, dt)
	if belt > 0.0 and b.z < 0.1: v = _carried(b.p, v, dt)
	if whirl != 0.0 and b.z < 0.1: v = _whirled(b.p, v, dt)
	v *= 1.0 - 0.045 * dt
	var sp := v.length()
	if sp > MAX_SPEED:
		v *= MAX_SPEED / sp
	var prev := b.p
	var p := prev + v * dt
	b.w *= 1.0 - 0.6 * dt

	# a ball that hops off a ramp end
	if b.z > 0.0 or b.vz != 0.0:
		b.vz -= 95.0 * dt
		b.z += b.vz * dt
		if b.z <= 0.0:
			if b.vz < -2.5:
				events.append([-100, b, -b.vz, p])
			b.z = 0.0
			b.vz = -b.vz * 0.25 if b.vz < -4.0 else 0.0

	# open eyes draw the ball in
	for i in 2:
		if sinks_on[i]:
			var to := Layout.EYES[i] - p
			var d2 := to.length_squared()
			if d2 < 1.1:
				v += to * 95.0 * dt
				v *= 1.0 - 4.5 * dt
				if d2 < 0.10 and v.length_squared() < 700.0:
					b.v = Vector2.ZERO
					b.p = p
					hold_ball(b, Vector3(Layout.EYES[i].x, Layout.EYES[i].y, 0.05), Layout.Sw.EYE_L + i)
					events.append([Layout.Sw.EYE_L + i, b, 1.0, p])
					return

	if magnet and b.z < 0.2:
		var to := Layout.FIELD_C - p
		var d2 := to.length_squared()
		if d2 < Layout.MAGNET_R * Layout.MAGNET_R:
			v += to * 120.0 * dt
			v *= 1.0 - 7.5 * dt
			if d2 < 0.18 and v.length_squared() < 560.0:
				b.v = Vector2.ZERO
				b.p = p
				magnet = false
				hold_ball(b, Vector3(Layout.FIELD_C.x, Layout.FIELD_C.y, 0.0), 95)
				events.append([Layout.Sw.MAGNET, b, 1.0, p])
				return

	if pits != 0 and b.z < 0.2 and absf(p.x) > 3.7:
		for i in 4:
			if pits & (1 << i) == 0: continue
			var d := (p - Layout.DOOR_AT[i]).abs()
			var h := Layout.DOOR_HALF[i]
			# only for somebody who was on the way there
			if d.x > h.x or d.y > h.y or (v.y < 2.0 if i < 2 else v.x * signf(p.x) < 2.0): continue
			b.p = p
			hold_ball(b, Vector3(lerpf(p.x, Layout.DOOR_AT[i].x, 0.7), clampf(p.y + v.y * 0.03, Layout.DOOR_AT[i].y - h.y + 0.35, Layout.DOOR_AT[i].y + h.y - 0.35), -1.25), 94)
			events.append([Layout.Sw.FALL, b, i, p])
			return

	if mouth_on:
		var to := Layout.MOUTH - p
		var q := to / Layout.MOUTH_HALF
		if q.length_squared() < 1.0 and v.length_squared() < 1100.0:
			b.v = Vector2.ZERO
			b.p = p
			hold_ball(b, Vector3(Layout.MOUTH.x - to.x * 0.25, Layout.MOUTH.y, -0.62), Layout.Sw.SAY)
			events.append([Layout.Sw.SAY, b, v.length(), p])
			return

	if palm_on:
		var to := (p - Layout.PALM + Vector2(0.0, 0.06)) / Vector2(0.62, 0.40)
		if to.length_squared() < 1.0:
			b.v = Vector2.ZERO
			b.p = p
			hold_ball(b, Vector3(Layout.PALM.x, Layout.PALM.y + 0.2, 0.3), Layout.Sw.PALM)
			events.append([Layout.Sw.PALM, b, v.length(), p])
			return

	if rings_on and b.z < 0.2 and v.y < 1.0:
		var d := p - Layout.FIELD_C
		var far := d.length()
		if absf(far - Layout.RING_R) < 0.24 and v.length_squared() < 360.0:
			b.v = Vector2.ZERO
			b.p = p
			rings_on = false
			hold_ball(b, Vector3(p.x, p.y, 0.0), Layout.Sw.RING)
			# it goes on round the way it was going
			events.append([Layout.Sw.RING, b, 1.0 if d.x * v.y - d.y * v.x >= 0.0 else -1.0, p])
			return

	if p.x > 5.4:
		# the plunger: a ball rests on it, rides down with it, and leaves with it
		var ty := Layout.PLUNGER_Y + tip
		if p.y < ty:
			p.y = ty
			if v.y < tip_v: v.y = tip_v
			elif v.y < 0.0:
				if v.y < -2.5: events.append([-(Layout.Mat.RUBBER + 1), b, -v.y, p])
				v.y = -v.y * 0.24 if v.y < -1.6 else 0.0
	elif p.y > 20.6 and b.z < 0.1:
		# the disc: whatever lands on it goes round with it for a while
		var d := p - Layout.DISC_C
		if d.length_squared() < Layout.DISC_R * Layout.DISC_R:
			v += (Vector2(-d.y, d.x) * disc_v - v) * minf(GRIP * dt, 1.0)

	var gx := int(p.x - GX0)
	var gy := int(p.y - GY0)
	if p.x < GX0 or p.y < GY0 or gx >= GW or gy >= GH:
		b.p = p
		b.v = v
		if p.y < -1.5 or p.y > 26.5 or p.x < -7.0 or p.x > 8.0:
			events.append([Layout.Sw.DRAIN, b, 0.0, p])
			b.mode = Mode.HELD
			b.hold = Vector3(p.x, p.y, -2)
		return
	var ci := gy * GW + gx

	for i: int in _cells[ci]:
		if _on[i] == 0:
			continue
		var n: Vector2
		var pen: float
		match _shape[i]:
			0: # segment
				var a := _a[i]
				var ab := _ab[i]
				var d := p - (a + ab * clampf((p - a).dot(ab) * _il2[i], 0.0, 1.0))
				var rr := R + _r[i]
				var d2 := d.length_squared()
				if d2 >= rr * rr:
					continue
				var dist := sqrt(d2)
				n = d / dist if dist > 1e-5 else Vector2(-ab.y, ab.x).normalized()
				pen = rr - dist
				var bl := _block[i]
				if bl != Vector2.ZERO:
					if (p - a).dot(bl) < 0.0 or v.dot(bl) > 0.0:
						continue
					pen = minf(pen, 0.02)
			3: # circle
				var d := p - _a[i]
				var rr := R + _r[i]
				var d2 := d.length_squared()
				if d2 >= rr * rr:
					continue
				var dist := maxf(sqrt(d2), 1e-5)
				n = d / dist
				pen = rr - dist
			1: # inside of an arc
				var d := p - _a[i]
				var dist := d.length()
				var rad := _r[i]
				if dist + R <= rad or dist > rad + 0.02:
					continue
				var ang := fposmod(atan2(d.y, d.x), TAU)
				if ang < _a0[i] - 0.001 or ang > _a1[i] + 0.001:
					continue
				n = -d / dist
				if v.dot(n) > 0.0:
					continue
				pen = minf(dist + R - rad, 0.03)
			_: # outside of an arc
				var d := p - _a[i]
				var dist := d.length()
				var rad := _r[i]
				if dist - R >= rad or dist < rad - 0.2:
					continue
				var ang := fposmod(atan2(d.y, d.x), TAU)
				if ang < _a0[i] or ang > _a1[i]:
					continue
				n = d / maxf(dist, 1e-5)
				pen = rad + R - dist
		p += n * pen
		var vn := v.dot(n)
		if vn >= 0.0:
			continue
		var m := _mat[i]
		var hit := -vn
		if dead and (m == Layout.Mat.BUMPER or m == Layout.Mat.SLING or m == Layout.Mat.KICK):
			pass
		elif m == Layout.Mat.BUMPER:
			if time > _cool[i]:
				_cool[i] = time + 0.07
				v += n * (hit + maxf(BUMPER_KICK, hit * 0.7))
				# a thought never comes back exactly the same way
				v = v.rotated(sin(time * 71.0 + b.id * 2.3) * 0.10)
				events.append([_sw[i], b, hit, p - n * R])
				continue
		elif m == Layout.Mat.SLING:
			if hit > 2.0 and time > _cool[i]:
				_cool[i] = time + 0.09
				v += n * (hit + SLING_KICK)
				v = v.rotated(sin(time * 53.0) * 0.07)
				events.append([_sw[i], b, hit, p - n * R])
				continue
		elif belt > 0.0 and _sw[i] == Layout.Sw.TOWER and hit < 9.0 and not dead:
			# whatever the belts bring is taken on, stamped, and sent down to work
			var side := signf(n.x) if absf(n.x) > 0.05 else (1.0 if sin(time * 53.0) > 0.0 else -1.0)
			v = Vector2(side * (2.6 + 1.2 * sin(time * 31.0)), -11.5)
			b.w = 0.0
			if time > _cool[i]:
				_cool[i] = time + 0.3
				events.append([Layout.Sw.HIRED, b, hit, p - n * R])
			continue
		elif m == Layout.Mat.KICK:
			# the piston fires, and the ball goes back the way it came
			if v.y < 0.0:
				var i2 := 0 if p.x < 0.0 else 1
				p.x = signf(p.x) * 4.92
				v = kick_v[i2] * sqrt(gravity / 14.8)
				b.w = 0.0
				events.append([_sw[i], b, hit, p])
			continue
		elif _sw[i] != 0 and not dead and hit > 1.2 and time > _cool[i]:
			_cool[i] = time + 0.10
			events.append([_sw[i], b, hit, p - n * R])
		if hit > 2.5:
			events.append([-(m + 1), b, hit, p - n * R])
		_bounce(b, n, v, Vector2.ZERO, (REST[m] if _e[i] < 0.0 else _e[i]) / (1.0 + REST_K[m] * hit), FRIC[m])
		v = b.v

	if mover.on and b.z < 0.7:
		var d := p - mover.p
		var rr := R + mover.r
		if d.length_squared() < rr * rr:
			var n := d.normalized()
			p = mover.p + n * rr
			var hit := (mover.v - v).dot(n)
			if hit > 0.0:
				if hit > 1.5 and time > _yes_cool:
					_yes_cool = time + 0.12
					events.append([Layout.Sw.YES, b, hit, p - n * R])
				_bounce(b, n, v, mover.v, 0.62 / (1.0 + 0.03 * hit), 0.10)
				v = b.v

	if p.y < 5.2:
		b.v = v
		b.p = p
		for i in 2:
			_flip_contact(b, flippers[i])
		v = b.v
		p = b.p
	elif hand.on and p.x > 2.0 and p.y < 10.6:
		b.v = v
		b.p = p
		_flip_contact(b, hand)
		v = b.v
		p = b.p

	b.p = p
	b.v = v

	# the ways in and out that are not wood: ramps, doors, an ear
	for i: int in _rcells[ci]:
		if ways[i] == 0: continue
		var rl := layout.rails[i]
		var on := v.dot(rl.entry_dir)
		if on > rl.entry_v and _crosses(prev, p, rl.entry_a, rl.entry_b) and (rl.entry_lean == 0.0 or absf(v.cross(rl.entry_dir)) < on * rl.entry_lean):
			b.mode = Mode.RAIL
			b.rail = i
			b.s = 0.0
			b.sv = maxf(v.length() * 0.96, rl.push)
			b.off = p - Vector2(rl.pts[0].x, rl.pts[0].y)
			events.append([rl.sw_in, b, b.sv, p])
			return

	for si: int in _scells[ci]:
		var s := layout.sensors[si]
		if s.dir != Vector2.ZERO and v.dot(s.dir) <= 0.0:
			continue
		if _crosses(prev, p, s.a, s.b):
			events.append([s.sw, b, v.length(), p])


## The island: a wire all the way round but for the front, two guides, two small flippers, a
## toadstool, and nothing underneath
func _up_there(b: Ball, dt: float) -> void:
	var v := b.v
	v.y -= gravity * (ISLE_G + 6.0 * isle_tip) * dt
	v *= 1.0 - 0.06 * dt
	v = v.limit_length(22.0)
	var p := b.p + v * dt
	b.w *= 1.0 - 0.6 * dt
	var d := p - Layout.ISLE_C
	var far := d.length()
	if far + R > Layout.ISLE_R:
		var a := atan2(d.y, d.x)
		if a > -Layout.ISLE_OPEN or a < -PI + Layout.ISLE_OPEN:
			var n := -d / far
			p = Layout.ISLE_C - n * (Layout.ISLE_R - R)
			v = _knock_wood(b, n, v, p, 0.50, 0.04, Layout.Mat.METAL)
	for s: float in [-1.0, 1.0]:
		var a := Vector2(1.925 * s, 8.25)
		var ab := Vector2(Layout.ISLE_FLIP.x * s, Layout.ISLE_FLIP.y + 0.10) - a
		var e := p - (a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0))
		var l := e.length()
		if l < R + 0.05 and l > 1e-5:
			p += e / l * (R + 0.05 - l)
			v = _knock_wood(b, e / l, v, p, 0.35, 0.04, Layout.Mat.METAL)
	var q := p - Layout.STOOL
	var l := q.length()
	if l < R + Layout.STOOL_R and l > 1e-5:
		var n := q / l
		p = Layout.STOOL + n * (R + Layout.STOOL_R)
		var hit := -v.dot(n)
		if hit > 0.0 and not dead and time > _stool_cool:
			_stool_cool = time + 0.08
			v += n * (hit + STOOL_KICK + hit * 0.3)
			v = v.rotated(sin(time * 71.0 + b.id * 2.3) * 0.14)
			events.append([Layout.Sw.STOOL, b, hit, p - n * R])
		elif hit > 0.0: v = _knock_wood(b, n, v, p, 0.5, 0.05, Layout.Mat.RUBBER)
	b.p = p
	b.v = v
	for i in 2: if flippers[3 + i].on: _flip_contact(b, flippers[3 + i])
	var ground := isle_z + (b.p.y - Layout.ISLE_C.y) * tan(isle_tip)
	b.vz -= 60.0 * dt
	b.z += b.vz * dt
	if b.z <= ground:
		if b.vz < -3.0: events.append([-100, b, -b.vz, b.p])
		b.vz = -b.vz * 0.3 if b.vz < -4.0 else 0.0
		b.z = ground
	if b.p.y < Layout.ISLE_LOW:
		var way: int = Layout.Way.FEATHER_L if b.p.x < 0.0 else Layout.Way.FEATHER_R
		var z := b.z
		var at := b.p
		var fast := b.v.length()
		send(b, way)
		b.off = at - b.p
		b.p = at
		b.z = z
		events.append([Layout.Sw.OFF, b, fast, at])


func _knock_wood(b: Ball, n: Vector2, v: Vector2, p: Vector2, e: float, mu: float, m: int) -> Vector2:
	var hit := -v.dot(n)
	if hit <= 0.0: return v
	if hit > 2.5: events.append([-(m + 1), b, hit, p - n * R])
	_bounce(b, n, v, Vector2.ZERO, e / (1.0 + 0.03 * hit), mu)
	return b.v


## It turns the ball and never speeds it up or holds it, so nothing can be caught in it for
## good. Of everything that pulls, only the thing it was nearly heading for anyway counts.
## And only on the way up: a ball that is falling past would be steered out at the side
func _bend(p: Vector2, v: Vector2, dt: float) -> Vector2:
	var sp := v.length()
	if v.y < 2.5: return v
	var best := 0.0
	var turn := 0.0
	for q in pulls:
		if q.y > 16.6 and p.y < 15.9: continue            # there is a floor in between
		var to := Vector2(q.x, q.y) - p
		var d := to.length()
		if d > 7.0 or d < 0.35: continue
		var c := v.dot(to) / (sp * d)
		if c < 0.80: continue
		var w := (c - 0.80) * 5.0 * (1.0 - d / 7.0)
		if w > best:
			best = w
			turn = v.angle_to(to) * q.z
	return v.rotated(turn * minf(best * 2.0, 1.0) * dt) if best > 0.0 else v


## the floor runs, and it is stronger than you think, but not as strong as a good shot
func _carried(p: Vector2, v: Vector2, dt: float) -> Vector2:
	var d := p - Layout.FIELD_C
	if absf(d.length() - Layout.BELT_R) > Layout.BELT_HALF: return v
	var side := 1.0 if d.x < 0.0 else -1.0                  # there are two, and they are mirrors
	var a := fposmod(atan2(d.y, d.x * side), TAU)
	if a < Layout.BELT_TO or a > Layout.BELT_FROM: return v
	var run := Vector2(sin(a) * side, -cos(a)) * BELT_SPEED * belt
	return v + (run - v).limit_length(BELT_PULL * belt * dt)


## a disc takes hold of whatever rolls over it. The faster that is, the less it notices
func _whirled(p: Vector2, v: Vector2, dt: float) -> Vector2:
	for c: Vector2 in Layout.WHIRL:
		var d := p - c
		if d.length_squared() > Layout.WHIRL_R * Layout.WHIRL_R: continue
		var run := Vector2(-d.y, d.x) * whirl
		var grip := WHIRL_PULL * minf(absf(whirl) / WHIRL_MAX, 1.0) * clampf(1.35 - v.length() / 26.0, 0.22, 1.0)
		return v + (run - v * 0.35).limit_length(grip * dt)
	return v


static func _crosses(p: Vector2, q: Vector2, a: Vector2, b: Vector2) -> bool:
	var ab := b - a
	var s0 := ab.cross(p - a)
	var s1 := ab.cross(q - a)
	if (s0 > 0.0) == (s1 > 0.0):
		return false
	var pq := q - p
	return (pq.cross(a - p) > 0.0) != (pq.cross(b - p) > 0.0)


## Collision response with spin. `vs` is the velocity of the surface.
func _bounce(b: Ball, n: Vector2, v: Vector2, vs: Vector2, e: float, mu: float) -> void:
	var rel := v - vs
	var vn := rel.dot(n)
	if vn >= 0.0:
		b.v = v
		return
	if vn > -0.9:
		e = 0.0
	var jn := -(1.0 + e) * vn
	var t := Vector2(-n.y, n.x)
	var u := rel.dot(t) - b.w * R
	var jt := clampf(-u * 2.0 / 7.0, -mu * jn, mu * jn)
	b.v = v + n * jn + t * jt
	b.w -= jt / (0.4 * R)


func _flip_contact(b: Ball, f: Flipper) -> void:
	var d := b.p - f.pivot
	if d.length_squared() > f.reach:
		return
	var ax := f.ax
	var perp := Vector2(-ax.y, ax.x)
	var along := d.dot(ax)
	var side := d.dot(perp)
	var sg := 1.0 if side >= 0.0 else -1.0
	side = absf(side)
	var k := -f.bb * side + f.aa * along
	var dist: float
	var n: Vector2
	if k < 0.0:
		dist = d.length()
		n = d / maxf(dist, 1e-5)
		dist -= f.r0
	elif k > f.aa * f.len:
		var e := d - ax * f.len
		dist = e.length()
		n = e / maxf(dist, 1e-5)
		dist -= f.r1
	else:
		dist = f.aa * side + f.bb * along - f.r0
		n = perp * sg * f.aa + ax * f.bb
	if dist >= R:
		return
	b.p += n * (R - dist)
	var rc := b.p - n * R - f.pivot
	var om := f.om * f.side
	var vs := Vector2(-rc.y, rc.x) * om
	var vn := (b.v - vs).dot(n)
	if vn >= 0.0:
		return
	var hit := -vn
	if hit > 3.0 and f.om <= 0.0:
		events.append([-(Layout.Mat.RUBBER + 1), b, hit, b.p - n * R])
	var e0 := 0.62 / (1.0 + 0.055 * hit)
	if f.om > 0.0:
		e0 *= 0.55
		if time > b.sent_t + 0.25: b.sent += 1       # (one stroke can touch it more than once)
		b.sent_t = time
	_bounce(b, n, b.v, vs, e0, 0.55)


func _rail(b: Ball, dt: float) -> void:
	var rl := layout.rails[b.rail]
	if b.rail == Layout.Way.NOSE and nose_to < 1.0 and b.sv > 0.0 and b.s > rl.length * nose_to:
		b.sv = -b.sv * 0.35                    # that is as long as it is
		events.append([Layout.Sw.TIP, b, -b.sv, b.p])
	var i := clampi(int(b.s / rl.step), 0, rl.pts.size() - 2)
	var a := rl.pts[i]
	var c := rl.pts[i + 1]
	var dir := (c - a) / rl.step
	var motor := 0.0 if rl.pace.is_empty() else rl.pace[i]
	if motor > 0.0: b.sv = move_toward(b.sv, motor, 90.0 * dt)
	else: b.sv += (-gravity * dir.y - RAIL_G * rl.steep * dir.z - b.sv * 0.10) * dt
	var was := b.s
	b.s += b.sv * dt
	for m: Array in rl.marks:
		if was < m[0] and b.s >= m[0]: events.append([m[1], b, b.sv, b.p])
	if rl.fork >= 0 and was < rl.fork_s and b.s >= rl.fork_s and (cross_on if b.rail == Layout.Way.RAMP_L else fork_on):
		if b.rail == Layout.Way.RAMP_R: fork_on = false
		b.rail = rl.fork
		b.s = 0.0
		return
	if b.s < 0.0:
		b.mode = Mode.FREE
		b.p = Vector2(rl.pts[0].x, rl.pts[0].y) + b.off * 0.5 + Vector2(0, -0.06)
		b.v = Vector2(rl.spill * (1.0 if sin(time * 71.0) > 0.0 else -1.0), -maxf(absf(b.sv), 1.0))
		b.z = 0.0
		if rl.sw_back != 0: events.append([rl.sw_back, b, absf(b.sv), b.p])
		return
	if b.s >= rl.length:
		var e := rl.pts[rl.pts.size() - 1]
		if rl.next >= 0:
			# one way leads into another
			var way := rl.next
			if rl.other >= 0:
				if turn: way = rl.other
				turn = not turn
			var to := layout.rails[way]
			var q := to.pts[clampi(int(rl.next_s / to.step), 0, to.pts.size() - 1)]
			if rl.sw_next != 0: events.append([rl.sw_next, b, b.sv, b.p])
			b.off = b.p - Vector2(q.x, q.y)
			b.rail = way
			b.s = rl.next_s
			b.sv = maxf(b.sv, to.push)
			return
		b.mode = Mode.FREE
		b.p = Vector2(e.x, e.y)
		b.v = Vector2(dir.x, dir.y).normalized() * (rl.throw if rl.throw > 0.0 else minf(b.sv, 7.0))
		b.z = e.z
		b.vz = -1.0
		events.append([-102, b, b.sv, b.p])
		return
	var t := b.s / rl.step - i
	var q := a.lerp(c, t)
	b.off *= 1.0 - minf(absf(b.sv) * dt * 1.3, 1.0)
	b.p = Vector2(q.x, q.y) + b.off
	b.z = q.z
	b.v = Vector2(dir.x, dir.y) * b.sv


func _pairs() -> void:
	for i in balls.size():
		var a := balls[i]
		if a.mode == Mode.RAIL:
			continue
		for j in range(i + 1, balls.size()):
			var b := balls[j]
			if b.mode == Mode.RAIL or (a.mode == Mode.HELD and b.mode == Mode.HELD):
				continue
			if absf(a.z - b.z) > 0.4:
				continue
			var d := b.p - a.p
			var d2 := d.length_squared()
			if d2 >= 4.0 * R * R or d2 < 1e-8:
				continue
			var dist := sqrt(d2)
			var n := d / dist
			var pen := 2.0 * R - dist
			if a.mode == Mode.HELD:
				b.p += n * pen
				b.v -= n * minf(b.v.dot(n), 0.0) * 1.7
				continue
			if b.mode == Mode.HELD:
				a.p -= n * pen
				a.v -= n * maxf(a.v.dot(n), 0.0) * 1.7
				continue
			a.p -= n * pen * 0.5
			b.p += n * pen * 0.5
			var vn := (b.v - a.v).dot(n)
			if vn < 0.0:
				var jj := -(1.0 + 0.88) * vn * 0.5
				a.v -= n * jj
				b.v += n * jj
				if -vn > 3.0:
					events.append([-101, a, -vn, (a.p + b.p) * 0.5])
