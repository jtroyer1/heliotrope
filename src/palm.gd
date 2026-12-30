class_name Palm
extends Node3D
## A wooden hand, of the kind that people who draw have standing on a shelf. It comes up through a
## round door in front of the face with its fingers closed, and opens like something in spring. Then
## it waits. What you put into it, it gives to somebody else; it has never kept anything yet.

const SIZE := 0.86
const LIES := Vector3(0.0, 0.150, -0.56)          # where a ball lies in it (before SIZE)
const UPRIGHT := deg_to_rad(88.0)
const OFFERED := deg_to_rad(43.0)
const HELD_UP := deg_to_rad(70.0)
const UNDER := -2.05                              # how far down it lives
const LEAVES := 8

# how far the three joints of each finger are bent; then how far the thumb has come across, and its own two
const FIST: Array[float] = [1.42, 1.55, 1.10, 1.20, 0.75, 0.60]
const OPEN: Array[float] = [0.10, 0.17, 0.15, -0.12, 0.12, 0.10]
const HOLD: Array[float] = [0.60, 0.90, 0.74, 0.62, 0.50, 0.44]
const WIDE: Array[float] = [-0.20, -0.06, -0.04, -0.50, -0.10, 0.0]
const SPLAY: Array[float] = [-0.085, -0.022, 0.045, 0.135]

var goal := 0.0                  # it would like to have something to give
var up := 0.0                    # 0 under the floor .. 1 open, and waiting
var door := 0.0                  # how far the floor has opened
var grown := 0.0
var full := false
var shade := 0.0                 # how much of the light it takes from the wood
var lip := 0.0                   # how far the mouth right above it is open
var _grip := 0.0
var _high := 0.0
var _fling := 0.0
var _yaw := 0.0
var _to := 0.0
var _tv := 0.0
var _tilt := UPRIGHT
var _t := 0.0
var _arm: Node3D                 # turns about the place where it comes through the wood
var _hand: Node3D                # and slides along itself
var _joints: Array = []          # [node, finger, joint]
var _sun: ShaderMaterial
var _shaft: MeshInstance3D
var _ring: MeshInstance3D
var _clasp: MeshInstance3D       # the piece of it that is under the lip
var _dip := 0.0
var _hard: ShaderMaterial
var _soft: ShaderMaterial
var _field: ShaderMaterial


func setup(view: TableView) -> void:
	_field = view.mat_field
	position = Geo.w3(Layout.PALM)
	var kit: Resource = load("res://assets/parts/hand.res")
	var parts: Dictionary = kit.get_meta("parts")
	var where: Dictionary = kit.get_meta("where")
	var wood := Mats.make("figure", {"spot": 0.85})
	_sun = Mats.make("figure", {"spot": 1.0, "glow": 0.3})
	_arm = Node3D.new()
	add_child(_arm)
	_hand = Node3D.new()
	_hand.scale = Vector3.ONE * SIZE
	_arm.add_child(_hand)
	view._mi(parts["palm"], wood, _hand)
	view._mi(parts["sun"], _sun, _hand)
	for f in 5:
		var last: Node3D = _hand
		var at := Vector3.ZERO
		for j in 3:
			var k := "f%d%d" % [f, j] if f < 4 else "t%d" % j
			var n := Node3D.new()
			n.position = where[k] - at
			at = where[k]
			last.add_child(n)
			view._mi(parts[k], wood, n)
			_joints.append([n, f, j])
			last = n
	# the ring that keeps the door in the wood, and what one sees when it is open
	_hard = view.mat_metal
	_soft = Mats.art(Mats.make("sprout", {"tint": Vector3(0.32, 0.32, 0.36), "use_line": 0.18, "edge_glow": 0.10, "gloss": 1.6, "chrome": 1.0}))
	# (it grows from the near side, both ways round, and closes under the lip)
	var near := Geo.new()
	var far := Geo.new()
	for k in 8:
		var g := near if k < 5 else far
		g.born(k / 8.0, (k + 1.0) / 8.0)
		for way: float in [1.0, -1.0]:
			var arc := PackedVector3Array()
			for j in 5: arc.append(Geo.w3(Vector2.from_angle(way * PI * (k + j / 4.0) / 8.0 - PI * 0.5) * (Layout.PALM_R + 0.045), 0.028))
			g.tube(arc, 0.042, 7, 1.0, k == 4)
	_ring = view._mi(near.commit(), _soft, self)
	_clasp = view._mi(far.commit(), _soft, self)
	var s := Geo.new()
	var rows := []
	for i in 9:
		var d := i / 8.0
		var row := []
		s.tint = Color(0.30, 0.17, 0.08, 0.75 * pow(1.0 - d, 1.4))
		for j in 33:
			var a := Vector2.from_angle(TAU * j / 32.0)
			row.append(s.vert(Geo.w3(a * (Layout.PALM_R + 0.02), -1.5 * d - 0.01), Geo.w3(-a), Vector2(0.5, 0.0), Vector2(-9, 0)))
		rows.append(row)
	for i in 8:
		for j in 32: s.quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])
	s.tint = Color(0, 0, 0, 0)
	var mid := s.vert(Vector3(0, -1.5, 0), Vector3.UP, Vector2.ZERO, Vector2(-9, 0))
	for j in 32:
		var a := Vector2.from_angle(TAU * j / 32.0) * (Layout.PALM_R + 0.02)
		var b := Vector2.from_angle(TAU * (j + 1) / 32.0) * (Layout.PALM_R + 0.02)
		s.tri(mid, s.vert(Geo.w3(a, -1.5), Vector3.UP, Vector2.ZERO, Vector2(-9, 0)), s.vert(Geo.w3(b, -1.5), Vector3.UP, Vector2.ZERO, Vector2(-9, 0)))
	_shaft = view._mi(s.commit(), Mats.make("figure", {"spot": 0.5}), self)
	visible = false


## somebody has put something into it
func take(to: Vector3) -> void:
	full = true
	var d := to - global_position
	_to = clampf(atan2(-d.x, -d.z), -1.15, 1.15)


## .. and there it goes
func let_go() -> void:
	full = false
	goal = 0.0
	_fling = 1.0


## as if nobody had ever built one
func calm() -> void:
	goal = 0.0
	full = false
	_fling = 0.0


## open, and nothing in it
func ready() -> bool:
	return up >= 1.0 and goal > 0.0 and not full


## where the ball in it is: across the table, up the table, and how high
func rest() -> Vector3:
	var n := _hand.global_transform.basis.y.normalized()
	var c := _hand.global_transform * LIES + n * (Layout.BALL_R - 0.015)
	return Vector3(c.x, -c.z, maxf(c.y - Layout.BALL_R, 0.0))


func _bend(f: int, j: int) -> float:
	var i := j if f < 4 else 3 + j
	# one after the other, the little one last; the thumb gets out of the way first
	var late := 0.055 * f if f < 4 else -0.10
	var o := smoothstep(0.46 + late, 0.76 + late, up)
	var a := lerpf(FIST[i], OPEN[i], o)
	a = lerpf(a, HOLD[i] + (0.05 * absf(f - 1.5) if f < 4 else 0.0), smoothstep(0.04 * f, 0.72 + 0.04 * f, _grip))
	a = lerpf(a, WIDE[i], smoothstep(0.0, 0.35, _fling))
	if f < 4 and up >= 1.0 and not full:
		# come on
		a += [0.30, 0.42, 0.26][j] * pow(maxf(sin(_t * 2.5 - f * 0.50), 0.0), 4.0) * (1.0 - _grip)
	return a


func update(dt: float) -> void:
	_t += dt
	visible = grown > 0.0
	_field.set_shader_parameter("palm", Vector4(smoothstep(0.0, 1.0, door), grown, shade, 0.0))
	if not visible: return
	_ring.material_override = _hard if grown >= 1.0 else _soft
	_clasp.material_override = _ring.material_override
	if grown < 1.0: _soft.set_shader_parameter("front", grown)
	# when the mouth opens wide it needs the place, and that piece goes down into the wood
	var wide := lip > 0.13
	_dip = move_toward(_dip, 1.0 if wide else 0.0, dt * (9.0 if wide else 1.8))
	_clasp.position.y = -0.11 * smoothstep(0.0, 1.0, _dip)
	_clasp.visible = _dip < 1.0
	var want := goal > 0.0 or full or up > 0.0
	door = move_toward(door, 1.0 if want else 0.0, dt * 3.0)
	if full or (goal > 0.0 and door >= 0.9): up = minf(up + dt / 1.10, 1.0)
	elif _fling < 0.45: up = maxf(up - dt / 0.80, 0.0)
	_fling = maxf(_fling - dt * 1.7, 0.0)
	_grip = move_toward(_grip, 1.0 if full else 0.0, dt * (4.6 if full else 7.0))
	_high = move_toward(_high, 1.0 if full and _grip > 0.55 else 0.0, dt * (2.4 if full else 1.7))
	_yaw = lerpf(_yaw, _to if full or _fling > 0.0 else 0.0, 1.0 - exp(-dt * (6.0 if full else 3.0)))
	shade = smoothstep(0.15, 0.8, up)
	_shaft.visible = door > 0.0
	_arm.visible = up > 0.0
	if not _arm.visible: return
	var h := smoothstep(0.0, 1.0, _high)
	var o := smoothstep(0.48, 1.0, up)
	var aim := lerpf(lerpf(UPRIGHT, OFFERED, o), HELD_UP, h)
	# it swings a little back before it lets go, and then after what it has given
	aim += 0.50 * sin(_fling * PI) * smoothstep(0.0, 0.3, _fling)
	_tv += ((aim - _tilt) * 190.0 - _tv * 19.0) * dt
	_tilt += _tv * dt
	_arm.rotation = Vector3(_tilt + 0.018 * sin(_t * 1.3), _yaw, 0.0)
	_hand.position.z = -(lerpf(UNDER, 0.0, smoothstep(0.0, 0.66, up)) + 0.80 * h)
	for e: Array in _joints:
		var f: int = e[1]
		var j: int = e[2]
		var a := _bend(f, j)
		var n: Node3D = e[0]
		if f < 4:
			var s := Basis(Vector3.UP, SPLAY[f])
			n.basis = s * Basis(Vector3.RIGHT, a) * s.inverse()
		elif j == 0: n.basis = Basis(Vector3.BACK, a)
		else: n.basis = Basis(Vector3(0.652, 0.0, 0.758), a)
	_sun.set_shader_parameter("glow", 0.25 + (1.3 * o * (0.6 + 0.4 * sin(_t * 5.0)) if not full else 2.6))
