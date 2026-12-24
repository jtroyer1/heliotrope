class_name Layout
extends RefCounted
## The table, as geometry. Everything else (physics, meshes, printed art, lamps)
## reads its positions from here, so there is exactly one place where the
## machine's body is described.
##
## Units: the ball is 0.54 across. x runs right, y runs up-table (away from you).

const BALL_R := 0.27
const TOP_Y := 21.95

# physics primitive shapes
enum Shape { SEG, ARC_IN, ARC_OUT, CIRCLE }
# surface materials
enum Mat { METAL, WOOD, RUBBER, TARGET, SLING, BUMPER, LID, GATE }

# switches: everything the ball can touch that the machine can feel
enum Sw {
	NONE,
	BUMPER_0, BUMPER_1, BUMPER_2,
	SLING_L, SLING_R,
	T_H, T_E, T_L1, T_L2, T_O,
	T_Y, T_O2, T_U,
	LANE_S, LANE_U, LANE_N,
	OUT_L, IN_L, IN_R, OUT_R,
	SPIN_L, SPIN_R,
	ORBIT_L, ORBIT_R, ORBIT_TOP,
	RAMP_L, RAMP_R, RAMP_L_DONE, RAMP_R_DONE,
	LID_L, LID_R, EYE_L, EYE_R,
	SHOOTER_EXIT, DRAIN, MOUTH,
}

# lamps on the second row of the lamp texture (the first row is the 233-lamp field)
enum Lamp {
	ARROW_ORBIT_L, ARROW_RAMP_L, ARROW_FACE, ARROW_RAMP_R, ARROW_ORBIT_R, ARROW_HELLO, ARROW_YOU,
	H, E, L1, L2, O, Y, O2, U,
	S, T, A, Y2,
	SUN_S, SUN_U, SUN_N,
	KNOCK_1, KNOCK_2, KNOCK_3,
	HOUR_1, HOUR_2, HOUR_3, HOUR_4, HOUR_5, HOUR_6, HOUR_7,
	X2, X3, X4, X5,
	NOT_YET,
	GEM_RAMP_L, GEM_RAMP_R, GEM_ORBIT_L, GEM_ORBIT_R,
	EYE_L, EYE_R,
	COUNT,
}

const FIELD_N := 233                     # a Fibonacci number; it is a sunflower
const FIELD_C := Vector2(0.0, 8.55)
const FIELD_R := 2.92
const GOLDEN := 2.399963229728653       # 137.50776 degrees

const EYES: Array[Vector2] = [Vector2(-1.0, 14.35), Vector2(1.0, 14.35)]
const BUMPERS: Array[Vector2] = [Vector2(-1.35, 18.3), Vector2(1.35, 18.3), Vector2(0.0, 17.2)]
const BUMPER_R := 0.55

const FLIP_PIVOT := Vector2(2.12, 2.92)   # mirrored for the left one
const FLIP_LEN := 1.80
const FLIP_R0 := 0.30
const FLIP_R1 := 0.17
const FLIP_REST := -30.0
const FLIP_UP := 32.0

const PLUNGER_X := 5.82
const PLUNGER_Y := 2.42

const C1 := Vector2(0.45, 16.2)
const R1 := 5.75
const C3 := Vector2(0.45, 17.1)
const R3 := 4.85

const HELLO_X := -5.0
const HELLO_Y: Array[float] = [11.32, 10.66, 10.0, 9.34, 8.68]
const YOU_X := 5.0
const YOU_Y: Array[float] = [10.86, 10.2, 9.54]
const TARGET_HALF := 0.295

const SLING_A := Vector2(3.42, 6.55)
const SLING_B := Vector2(3.42, 4.95)
const SLING_C := Vector2(2.0, 4.05)

const UP_POST := Vector2(-1.52, 21.29)


## One collision primitive.
class Prim:
	var shape: int
	var mat: int
	var a: Vector2          # segment start / centre
	var b: Vector2          # segment end
	var r: float            # half thickness, or arc / circle radius
	var a0: float           # arc start angle
	var a1: float           # arc end angle
	var sw: int             # switch id reported on contact
	var on := true
	var e := -1.0               # restitution override
	var block := Vector2.ZERO   # one-way: the side it blocks from (zero = both)
	var tag := ""


class Sensor:
	var a: Vector2
	var b: Vector2
	var dir: Vector2        # only counts when moving this way (zero = any)
	var sw: int


class Rail:
	var pts: PackedVector3Array   # x, y, height, evenly spaced
	var step: float
	var length: float
	var top: float                # distance along it to the highest point
	var entry_a: Vector2
	var entry_b: Vector2
	var sw_in: int
	var sw_done: int


var prims: Array[Prim] = []
var sensors: Array[Sensor] = []
var rails: Array[Rail] = []
var tags := {}              # tag -> Array[int]
var lamp_pos := PackedVector2Array()     # inserts
var lamp_dir := PackedFloat32Array()     # rotation of arrows, radians
var field_pos := PackedVector2Array()
var gi_pos := PackedVector2Array()
var walls_visual: Array = []             # [{pts, r, h, closed, mat}]


func _init() -> void:
	_walls()
	_lower()
	_banks()
	_upper()
	_face()
	_ramps()
	_sensors()
	_lamps()


static func mir(v: Vector2) -> Vector2:
	return Vector2(-v.x, v.y)


func seg(a: Vector2, b: Vector2, r: float, mat: int, sw := 0, tag := "") -> Prim:
	var p := Prim.new()
	p.shape = Shape.SEG
	p.a = a; p.b = b; p.r = r; p.mat = mat; p.sw = sw; p.tag = tag
	_add(p)
	return p


func arc(c: Vector2, r: float, a0: float, a1: float, inside: bool, mat: int, tag := "") -> Prim:
	var p := Prim.new()
	p.shape = Shape.ARC_IN if inside else Shape.ARC_OUT
	p.a = c; p.r = r; p.a0 = a0; p.a1 = a1; p.mat = mat; p.tag = tag
	_add(p)
	return p


func circle(c: Vector2, r: float, mat: int, sw := 0, tag := "") -> Prim:
	var p := Prim.new()
	p.shape = Shape.CIRCLE
	p.a = c; p.r = r; p.mat = mat; p.sw = sw; p.tag = tag
	_add(p)
	return p


func _add(p: Prim) -> void:
	prims.append(p)
	if p.tag != "":
		if not tags.has(p.tag):
			tags[p.tag] = []
		tags[p.tag].append(prims.size() - 1)


func poly(pts: Array, r: float, mat: int, sw := 0, tag := "") -> void:
	for i in pts.size() - 1:
		seg(pts[i], pts[i + 1], r, mat, sw, tag)


func both(pts: Array, r: float, mat: int) -> void:
	poly(pts, r, mat)
	var m := []
	for p: Vector2 in pts:
		m.append(mir(p))
	poly(m, r, mat)


func visual(pts: Array, r: float, h: float, kind := "rail") -> void:
	walls_visual.append({"pts": PackedVector2Array(pts), "r": r, "h": h, "kind": kind})


func visual_both(pts: Array, r: float, h: float, kind := "rail") -> void:
	visual(pts, r, h, kind)
	var m := []
	for p: Vector2 in pts:
		m.append(mir(p))
	visual(m, r, h, kind)


static func arc_pts(c: Vector2, r: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var t := lerpf(a0, a1, float(i) / n)
		out.append(c + Vector2(cos(t), sin(t)) * r)
	return out


# ------------------------------------------------------------------ outer walls
func _walls() -> void:
	seg(Vector2(-5.3, -1.0), Vector2(-5.3, 16.2), 0.0, Mat.METAL)
	arc(C1, R1, 0.0, PI, true, Mat.METAL)
	seg(Vector2(6.2, -1.0), Vector2(6.2, 16.2), 0.0, Mat.METAL)
	# the wall between the playfield and the shooter lane
	seg(Vector2(5.37, 1.0), Vector2(5.37, 17.1), 0.07, Mat.METAL)
	arc(C3, R3, 0.0, PI * 0.5, true, Mat.METAL)          # felt only from inside: a one-way gate
	arc(C3, R3 + 0.14, 0.0, deg_to_rad(9.0), false, Mat.METAL)
	# plunger tip
	seg(Vector2(5.44, PLUNGER_Y - 0.29), Vector2(6.2, PLUNGER_Y - 0.29), 0.0, Mat.WOOD, 0, "plunger")
	# visual shell
	visual([Vector2(-5.42, -1.0), Vector2(-5.42, 16.2)], 0.12, 0.95, "shell")
	visual(arc_pts(C1, R1 + 0.12, PI, 0.0, 56), 0.12, 0.95, "shell")
	visual([Vector2(6.32, 16.2), Vector2(6.32, -1.0)], 0.12, 0.95, "shell")
	var inner := [Vector2(5.37, -1.0), Vector2(5.37, 17.1)]
	inner.append_array(arc_pts(C3, R3 + 0.07, 0.0, deg_to_rad(9.0), 4).slice(1))
	visual(inner, 0.07, 0.7, "rail")
	visual(arc_pts(C3, R3 + 0.03, deg_to_rad(10.0), deg_to_rad(42.0), 10), 0.022, 0.42, "wire")


# --------------------------------------------- flippers, slings, lanes, outlanes
func _lower() -> void:
	var guide := [Vector2(-4.5, 6.6), Vector2(-4.5, 4.62), Vector2(-2.32, 3.25)]
	both(guide, 0.07, Mat.METAL)
	visual_both(guide, 0.07, 0.5, "rail")
	circle(Vector2(-4.5, 6.6), 0.11, Mat.RUBBER)
	circle(Vector2(4.5, 6.6), 0.11, Mat.RUBBER)
	for s: float in [-1.0, 1.0]:
		var a := Vector2(SLING_A.x * s, SLING_A.y)
		var b := Vector2(SLING_B.x * s, SLING_B.y)
		var c := Vector2(SLING_C.x * s, SLING_C.y)
		var sw := Sw.SLING_L if s < 0.0 else Sw.SLING_R
		# the live rubber sits a little proud of the two end posts
		var inset := (c - a).normalized() * 0.28
		seg(a + inset, c - inset, 0.12, Mat.SLING, sw)
		seg(a, b, 0.10, Mat.RUBBER)
		seg(b, c, 0.10, Mat.RUBBER)
		circle(a, 0.12, Mat.RUBBER)
		circle(c, 0.12, Mat.RUBBER)
	# floor under the apron
	both([Vector2(-5.3, 1.7), Vector2(-1.2, 0.1)], 0.05, Mat.WOOD)


# ----------------------------------------------------- HELLO / YOU target banks
func _banks() -> void:
	for i in 5:
		var y := HELLO_Y[i]
		var p := seg(Vector2(HELLO_X, y - TARGET_HALF), Vector2(HELLO_X, y + TARGET_HALF), 0.06, Mat.TARGET, Sw.T_H + i, "hello%d" % i)
		p.block = Vector2.RIGHT
	poly([Vector2(-5.36, 12.4), Vector2(-5.02, 11.86), Vector2(-5.02, 11.66)], 0.05, Mat.METAL)
	poly([Vector2(-5.02, 8.34), Vector2(-5.02, 8.14), Vector2(-5.36, 7.6)], 0.05, Mat.RUBBER)
	visual([Vector2(-5.36, 12.4), Vector2(-5.05, 11.86), Vector2(-5.05, 11.66)], 0.06, 0.6)
	visual([Vector2(-5.05, 8.34), Vector2(-5.05, 8.14), Vector2(-5.36, 7.6)], 0.06, 0.6)
	for i in 3:
		var y := YOU_Y[i]
		seg(Vector2(YOU_X, y - TARGET_HALF), Vector2(YOU_X, y + TARGET_HALF), 0.06, Mat.TARGET, Sw.T_Y + i, "you%d" % i)
	poly([Vector2(5.36, 11.95), Vector2(5.02, 11.4), Vector2(5.02, 11.2)], 0.05, Mat.METAL)
	poly([Vector2(5.02, 9.2), Vector2(5.02, 9.0), Vector2(5.36, 8.45)], 0.05, Mat.RUBBER)
	visual([Vector2(5.36, 11.95), Vector2(5.05, 11.4), Vector2(5.05, 11.2)], 0.06, 0.6)
	visual([Vector2(5.05, 9.2), Vector2(5.05, 9.0), Vector2(5.36, 8.45)], 0.06, 0.6)


# ------------------------------------ orbit guides, top lanes, the three thoughts
func _upper() -> void:
	for s: float in [-1.0, 1.0]:
		var pts := [Vector2(3.72 * s, 12.4), Vector2(3.93 * s, 12.95), Vector2(4.1 * s, 13.45), Vector2(4.2 * s, 14.0), Vector2(4.2 * s, 15.45)]
		poly(pts, 0.07, Mat.METAL)
		visual(pts, 0.07, 0.62)
		circle(pts[0], 0.10, Mat.RUBBER)
		# one-way gate: thoughts may fall out into the orbit, never the other way
		var g := seg(Vector2(4.2 * s, 15.45), Vector2(4.2 * s, 16.6), 0.03, Mat.GATE)
		g.block = Vector2(s, 0.0)
		visual([Vector2(4.2 * s, 15.5), Vector2(4.2 * s, 16.55)], 0.022, 0.42, "wire")
		# guide wall that curves with the arch and keeps the thoughts in the head
		var c := C1 if s < 0.0 else C3
		var rg := 4.65 if s < 0.0 else 3.75
		var ga := arc_pts(c, rg, PI, deg_to_rad(146.0), 7) if s < 0.0 else arc_pts(c, rg, 0.0, deg_to_rad(31.0), 7)
		ga.push_front(Vector2(4.2 * s, 16.6))
		poly(ga, 0.07, Mat.METAL)
		visual(ga, 0.07, 0.55)
		circle(ga[ga.size() - 1], 0.12, Mat.RUBBER)
		circle(Vector2(2.5 * s, 19.55), 0.13, Mat.RUBBER, 0, "post")
		# floor of the thinking room: the crown of the head
		seg(Vector2(0.0, 16.38), Vector2(4.2 * s, 15.45), 0.06, Mat.WOOD)
		visual([Vector2(0.0, 16.38), Vector2(4.2 * s, 15.45)], 0.06, 0.3, "low")
	for x: float in [-1.5, -0.5, 0.5, 1.5]:
		seg(Vector2(x, 19.35), Vector2(x, 20.05), 0.075, Mat.RUBBER)
		visual([Vector2(x, 19.35), Vector2(x, 20.05)], 0.075, 0.42, "lane")
	for i in 3:
		circle(BUMPERS[i], BUMPER_R, Mat.BUMPER, Sw.BUMPER_0 + i)
	var post := circle(UP_POST, 0.16, Mat.RUBBER, 0, "up_post")
	post.on = false
	post.e = 0.04


# ----------------------------------------------------------------------- the face
func _face() -> void:
	for s: float in [-1.0, 1.0]:
		var pts := [Vector2(2.08 * s, 12.4), Vector2(1.98 * s, 13.0), Vector2(1.98 * s, 15.0)]
		poly(pts, 0.08, Mat.WOOD)
		visual(pts, 0.08, 0.5)
		circle(pts[0], 0.10, Mat.RUBBER)
		poly([Vector2(1.98 * s, 15.0), Vector2(1.2 * s, 15.32), Vector2(0.0, 15.18)], 0.06, Mat.WOOD)
	circle(Vector2(0.0, 14.05), 0.22, Mat.WOOD, Sw.MOUTH, "nose")
	seg(Vector2(0.0, 14.05), Vector2(0.0, 15.2), 0.1, Mat.WOOD)
	for i in 2:
		var p := arc(EYES[i], 0.80, PI + 0.12, TAU - 0.12, false, Mat.LID, "lid%d" % i)
		p.sw = Sw.LID_L + i


# ----------------------------------------------------------- ramps: 2 of 5 shots
func _ramps() -> void:
	for s: float in [1.0, -1.0]:
		# entrance walls
		var out := [Vector2(-3.72 * s, 12.4), Vector2(-3.52 * s, 13.3), Vector2(-3.52 * s, 14.3)]
		var inn := [Vector2(-2.08 * s, 12.4), Vector2(-2.28 * s, 13.3), Vector2(-2.28 * s, 14.3)]
		poly(out, 0.07, Mat.METAL)
		poly(inn, 0.07, Mat.METAL)
		visual(out, 0.07, 0.5)
		visual(inn, 0.07, 0.5)
		var ctrl := PackedVector3Array([
			Vector3(-2.90, 13.05, 0.0), Vector3(-2.90, 13.7, 0.10), Vector3(-2.90, 14.6, 0.48),
			Vector3(-2.90, 15.6, 1.02), Vector3(-2.98, 16.5, 1.42), Vector3(-3.34, 17.24, 1.62),
			Vector3(-3.96, 17.56, 1.66), Vector3(-4.56, 17.24, 1.60), Vector3(-4.88, 16.5, 1.50),
			Vector3(-4.92, 15.2, 1.38), Vector3(-4.92, 13.4, 1.22), Vector3(-4.92, 11.4, 1.06),
			Vector3(-4.90, 9.7, 0.94), Vector3(-4.74, 8.55, 0.84), Vector3(-4.32, 7.78, 0.72),
			Vector3(-4.02, 7.18, 0.55), Vector3(-3.97, 6.55, 0.30), Vector3(-3.97, 6.05, 0.08)])
		if s < 0.0:
			for i in ctrl.size():
				ctrl[i].x = -ctrl[i].x
		var rail := _resample(ctrl, 0.08)
		rail.entry_a = Vector2(-3.50 * s, 13.1)
		rail.entry_b = Vector2(-2.30 * s, 13.1)
		rail.sw_in = Sw.RAMP_L if s > 0.0 else Sw.RAMP_R
		rail.sw_done = Sw.RAMP_L_DONE if s > 0.0 else Sw.RAMP_R_DONE
		rails.append(rail)


static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)


func _resample(ctrl: PackedVector3Array, ds: float) -> Rail:
	var dense := PackedVector3Array()
	var n := ctrl.size()
	for i in n - 1:
		var p0 := ctrl[maxi(i - 1, 0)]
		var p3 := ctrl[mini(i + 2, n - 1)]
		for k in 24:
			dense.append(_catmull(p0, ctrl[i], ctrl[i + 1], p3, k / 24.0))
	dense.append(ctrl[n - 1])
	var rail := Rail.new()
	var out := PackedVector3Array([dense[0]])
	var acc := 0.0
	var total := 0.0
	for i in range(1, dense.size()):
		var a := dense[i - 1]
		var b := dense[i]
		var l := a.distance_to(b)
		total += l
		while acc + l >= ds:
			var t := (ds - acc) / l
			a = a.lerp(b, t)
			l = a.distance_to(b)
			acc = 0.0
			out.append(a)
		acc += l
	rail.pts = out
	rail.step = ds
	rail.length = (out.size() - 1) * ds
	var hi := 0
	for i in out.size():
		if out[i].z > out[hi].z: hi = i
	rail.top = hi * ds
	return rail


# ------------------------------------------------------------- rollovers, spinners
func _sensor(a: Vector2, b: Vector2, sw: int, dir := Vector2.ZERO) -> void:
	var s := Sensor.new()
	s.a = a; s.b = b; s.sw = sw; s.dir = dir
	sensors.append(s)


func _sensors() -> void:
	_sensor(Vector2(-5.3, 5.55), Vector2(-4.5, 5.55), Sw.OUT_L, Vector2(0, -1))
	_sensor(Vector2(-4.5, 5.45), Vector2(-3.4, 5.45), Sw.IN_L, Vector2(0, -1))
	_sensor(Vector2(3.4, 5.45), Vector2(4.5, 5.45), Sw.IN_R, Vector2(0, -1))
	_sensor(Vector2(4.5, 5.55), Vector2(5.3, 5.55), Sw.OUT_R, Vector2(0, -1))
	_sensor(Vector2(-1.45, 19.72), Vector2(-0.55, 19.72), Sw.LANE_S)
	_sensor(Vector2(-0.45, 19.72), Vector2(0.45, 19.72), Sw.LANE_U)
	_sensor(Vector2(0.55, 19.72), Vector2(1.45, 19.72), Sw.LANE_N)
	_sensor(Vector2(-5.3, 13.9), Vector2(-4.2, 13.9), Sw.SPIN_L)
	_sensor(Vector2(4.2, 13.9), Vector2(5.3, 13.9), Sw.SPIN_R)
	_sensor(Vector2(-5.3, 16.9), Vector2(-4.2, 16.9), Sw.ORBIT_L, Vector2(0, 1))
	_sensor(Vector2(4.2, 16.9), Vector2(5.3, 16.9), Sw.ORBIT_R, Vector2(0, 1))
	_sensor(Vector2(0.45, 20.7), Vector2(0.45, 22.0), Sw.ORBIT_TOP)
	_sensor(Vector2(-5.3, 0.9), Vector2(5.3, 0.9), Sw.DRAIN, Vector2(0, -1))


# ------------------------------------------------------------------------- lamps
func _lamps() -> void:
	field_pos.resize(FIELD_N)
	for k in FIELD_N:
		var r := FIELD_R * sqrt((k + 0.5) / FIELD_N)
		var a := k * GOLDEN
		field_pos[k] = FIELD_C + Vector2(cos(a), sin(a)) * r
	lamp_pos.resize(Lamp.COUNT)
	lamp_dir.resize(Lamp.COUNT)
	var put := func(i: int, p: Vector2, deg := 0.0) -> void:
		lamp_pos[i] = p
		lamp_dir[i] = deg_to_rad(deg)
	put.call(Lamp.ARROW_ORBIT_L, Vector2(-4.12, 11.62), 24.0)
	put.call(Lamp.ARROW_RAMP_L, Vector2(-2.66, 11.72), 14.0)
	put.call(Lamp.ARROW_FACE, Vector2(0.0, 12.08), 0.0)
	put.call(Lamp.ARROW_RAMP_R, Vector2(2.66, 11.72), -14.0)
	put.call(Lamp.ARROW_ORBIT_R, Vector2(4.12, 11.62), -24.0)
	put.call(Lamp.ARROW_HELLO, Vector2(-3.55, 10.0), 90.0)
	put.call(Lamp.ARROW_YOU, Vector2(3.55, 10.2), -90.0)
	for i in 5:
		put.call(Lamp.H + i, Vector2(-4.42, HELLO_Y[i]))
	for i in 3:
		put.call(Lamp.Y + i, Vector2(4.42, YOU_Y[i]))
	put.call(Lamp.S, Vector2(-4.93, 5.0))
	put.call(Lamp.T, Vector2(-3.97, 5.0))
	put.call(Lamp.A, Vector2(3.97, 5.0))
	put.call(Lamp.Y2, Vector2(4.93, 5.0))
	for i in 3:
		put.call(Lamp.SUN_S + i, Vector2(-1.0 + i, 19.72))
	# three knocks make a smile
	put.call(Lamp.KNOCK_1, Vector2(-0.62, 13.02))
	put.call(Lamp.KNOCK_2, Vector2(0.0, 12.84))
	put.call(Lamp.KNOCK_3, Vector2(0.62, 13.02))
	for i in 7:
		var a := deg_to_rad(270.0 + (i - 3) * 11.6)
		put.call(Lamp.HOUR_1 + i, FIELD_C + Vector2(cos(a), sin(a)) * 3.42, (i - 3) * 11.6)
	for i in 4:
		put.call(Lamp.X2 + i, Vector2(-0.93 + i * 0.62, 4.32 - (0.0 if i in [1, 2] else -0.09)))
	put.call(Lamp.NOT_YET, Vector2(0.0, 3.2))
	put.call(Lamp.GEM_RAMP_L, Vector2(-2.9, 12.78))
	put.call(Lamp.GEM_RAMP_R, Vector2(2.9, 12.78))
	put.call(Lamp.GEM_ORBIT_L, Vector2(-4.62, 12.95))
	put.call(Lamp.GEM_ORBIT_R, Vector2(4.62, 12.95))
	put.call(Lamp.EYE_L, EYES[0])
	put.call(Lamp.EYE_R, EYES[1])
	# general illumination: little bulbs tucked beside posts and under plastics
	for s: float in [-1.0, 1.0]:
		gi_pos.append(Vector2(3.18 * s, 6.05))
		gi_pos.append(Vector2(2.78 * s, 5.2))
		gi_pos.append(Vector2(2.32 * s, 4.45))
		gi_pos.append(Vector2(4.86 * s, 7.3))
		gi_pos.append(Vector2(4.5 * s, 6.95))
		gi_pos.append(Vector2(4.75 * s, 12.1))
		gi_pos.append(Vector2(3.72 * s, 12.7))
		gi_pos.append(Vector2(2.2 * s, 12.8))
		gi_pos.append(Vector2(2.5 * s, 19.55))
		gi_pos.append(Vector2(4.05 * s, 17.75))
		gi_pos.append(Vector2(2.4 * s, 16.4))
		gi_pos.append(Vector2(4.95 * s, 4.1))
		gi_pos.append(Vector2(3.75 * s, 3.75))
		gi_pos.append(Vector2(2.75 * s, 2.35))
		gi_pos.append(Vector2(1.55 * s, 1.35))
	gi_pos.append(Vector2(0.0, 18.7))
	gi_pos.append(Vector2(0.0, 21.2))
