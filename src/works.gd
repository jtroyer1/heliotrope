class_name Works
extends Node3D
## The works: every part of the machine that moves by itself, or because you did.
##
## The plunger and its spring. The three doors. The two ears. The screw that brings
## lost balls back, and the gears that turn it. The disc in the attic. The fork, the
## pistons, and the tray where the balls you have left are waiting.

const LEFT := 0
const RIGHT := 1

var sim: Sim
var lay: Layout

# what the rules tell it
var kicked := PackedFloat32Array([0, 0])     # the outlane pistons, as they fire
var balls_left := 0                          # waiting in the tray
var hour := 0                                # this many of the twelve small wheels are lit. There is none for the thirteenth
var strain := 0.0                            # the plunger is as far back as it goes
var ajar := PackedFloat32Array([0, 0, 0])    # doors that would like a visitor: side, right ear, left ear
var night := 0.0                             # 0 awake .. 1 the machine is asleep: everything idles

var _rod: Node3D
var _spring: MeshInstance3D
var _hatch: MeshInstance3D
var _petals: Array[ShaderMaterial] = []      # round the ears, two rows each, the left ear first
var opened := 1.0                            # before it can hear, both ears are buds
var _hears := PackedFloat32Array([0, 0])     # how much each ear is hearing just now
var _flaps: Array[Node3D] = []               # side, right ear, left ear
var _flap := PackedFloat32Array([0, 0, 0])
var _flap_v := PackedFloat32Array([0, 0, 0])
var _screw: Node3D
var _turn := 0.0                             # how far the screw has carried things, in table lengths
var _pace := 0.0
var _sun: Node3D
var _planets: Array[Node3D] = []
var _planet_mats: Array[ShaderMaterial] = []
var _orbit := 0.0
var _disc: Node3D
var _vane: Node3D
var _vane_at := 0.0
var crossed := 0.0                           # how much of the crossing there is
var _cross: MeshInstance3D
var _cross_soft: ShaderMaterial
var _points: Node3D                          # the blade in the left ramp
var _points_at := 0.0
var tubed := 0.0                             # how much there is of the glass over the top
var _tube: Array[MeshInstance3D] = []        # both halves of it, the way down, and the brass
var _tube_mat: ShaderMaterial
var _tube_soft: ShaderMaterial
var _pearls: Array = []                      # who is in there: [node, how far along, how fast, where to, how far out again]
var beads: Array[ShaderMaterial] = []        # small lamps along both ramps, and along wherever they lead
var _strings: Array[MeshInstance3D] = []
var called := PackedFloat32Array([0, 0])     # somebody ought to go up this one
var _pistons: Array[Node3D] = []
var _up := PackedFloat32Array([0, 0])
var _tray: Array[MeshInstance3D] = []
var _tray_at := PackedFloat32Array()
var _t := 0.0

var _solid: ShaderMaterial
var _metal: ShaderMaterial
var _dark: ShaderMaterial
var _line: ShaderMaterial
var _rail: ShaderMaterial
var _shell: ShaderMaterial
var _ball: ShaderMaterial


func setup(l: Layout, s: Sim, ball: ShaderMaterial, metal: ShaderMaterial, shell: ShaderMaterial, rail: ShaderMaterial) -> void:
	lay = l; sim = s
	_ball = ball; _metal = metal; _shell = shell; _rail = rail
	_solid = Mats.make("solid")
	_dark = Mats.make("solid", {"bright": 0.10, "gloss": 0.25})
	_line = Mats.make("rail", {"tint": Vector3(0.2, 0.2, 0.2), "use_line": 0.6, "edge_glow": 3.0})
	_plunger()
	_doors()
	_ears()
	_lift()
	_gears()
	_attic()
	_fork()
	_crossing()
	_post()
	_beads()
	_outlanes()
	_waiting()


func _mi(mesh: Mesh, mat: Material, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _node(at: Vector3, parent: Node = self) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


## something turned on a lathe lies along the table instead of standing up from it
static func lying(at := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at)


## two wires to roll on and two to lean on, from one point of a rail to another. (Next to
## a real ball the wire is as thick as a pencil lead, and that is how thick it is here)
const WIRE := 0.046

static func wires(g: Geo, pts: PackedVector3Array, from: int, to: int, hoops := 18) -> void:
	var tr := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var life := g.span                       # if this grows, the hoops come when it is their turn
	var i := from
	while i < to:
		var t := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
		var nn := Vector2(-t.y, t.x).normalized()
		var p := Vector2(pts[i].x, pts[i].y)
		var z := pts[i].z
		tr[0].append(Geo.w3(p + nn * 0.17, z - 0.01))
		tr[1].append(Geo.w3(p - nn * 0.17, z - 0.01))
		tr[2].append(Geo.w3(p + nn * 0.34, z + 0.26))
		tr[3].append(Geo.w3(p - nn * 0.34, z + 0.26))
		if (i - from) % hoops == 2 and i < to - 4:
			var hoop := PackedVector3Array()
			for k in 9:
				var a := PI + PI * k / 8.0
				hoop.append(Geo.w3(p + nn * cos(a) * 0.36, z + 0.27 + sin(a) * 0.31))
			if life != Vector2.ZERO:
				var u := lerpf(life.x, life.y, float(i - from) / (to - from))
				g.born(u, u + 0.004)
			g.tube(hoop, 0.034, 6)
		i += 2
	g.span = life
	# (five sides look as thick from everywhere. Six or eight do not, and at this size nobody can count them)
	for q: PackedVector3Array in tr: g.tube(q, WIRE * 1.05, 5)


## a six-sided steel post with a foot and a head, the kind that holds machines like this together
static func post(g: Geo, at: Vector2, z0: float, z1: float, r := 0.060) -> void:
	var from := g.v.size()
	g.lathe(Geo.w3(at), PackedVector2Array([Vector2(r * 1.9, z0), Vector2(r * 1.9, z0 + 0.045), Vector2(r, z0 + 0.05), Vector2(r, z1 - 0.06), Vector2(r * 1.6, z1 - 0.055), Vector2(r * 1.6, z1), Vector2(0.001, z1 + 0.015)]), 6)
	for i in range(from, g.v.size()):
		if absf(g.n[i].y) < 0.35: g.runs.append([i, 1, Vector3(0, r, 0)])


# ------------------------------------------------------------------- the plunger
const BRACKET := 2.75            # the rod runs through this
const COILS := 11

func _plunger() -> void:
	var x := Layout.PLUNGER_X
	# the lane's own furniture: the block the rod runs through
	var b := Geo.new()
	var w := 0.37
	b.slab(PackedVector2Array([Vector2(x - w, BRACKET - 0.12), Vector2(x + w, BRACKET - 0.12), Vector2(x + w, BRACKET + 0.12), Vector2(x - w, BRACKET + 0.12)]), 0.0, 0.62, 0.05)
	_mi(b.commit(), _rail)
	# everything that comes when you pull
	_rod = _node(Geo.w3(Vector2(x, Layout.PLUNGER_Y - Layout.BALL_R), Layout.BALL_R))
	var rod := Geo.new()
	rod.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.075, -4.2), Vector2(0.075, -0.2)]), 14)
	rod.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.08, -0.45), Vector2(0.245, -0.44), Vector2(0.255, -0.40), Vector2(0.245, -0.36), Vector2(0.08, -0.35)]), 22)
	rod.place(lying())
	_mi(rod.commit(), _metal, _rod)
	var g := Geo.new()
	# a rubber tip, for the ball's sake
	g.tint = Color(1, 0, 0)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, -0.35), Vector2(0.15, -0.35), Vector2(0.18, -0.30), Vector2(0.18, -0.08), Vector2(0.14, -0.015), Vector2(0.001, 0.0)]), 20)
	# and a knob for yours
	g.tint = Color(0, 0, 1)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.075, -4.00), Vector2(0.20, -4.01), Vector2(0.23, -4.06), Vector2(0.20, -4.11), Vector2(0.115, -4.16), Vector2(0.115, -4.22)]), 24)
	g.tint = Color(1, 0, 0)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.115, -4.20), Vector2(0.19, -4.25), Vector2(0.29, -4.38), Vector2(0.325, -4.52), Vector2(0.30, -4.68), Vector2(0.21, -4.80), Vector2(0.10, -4.85), Vector2(0.001, -4.86)]), 28)
	var from := g.v.size()
	g.tint = Color(0, 0, 1)
	g.torus(Vector3(0, -4.52, 0), 0.318, 0.030, 32, 6)
	for k in range(from, g.uv2.size()): g.uv2[k] = Vector2(1.4, 0)
	g.place(lying())
	_mi(g.commit(), Mats.make("solid", {"gloss": 1.6}), _rod)
	# the spring: a helix squashed flat, that the shader draws out to whatever length it has now
	var c := Geo.new()
	var n := COILS * 14
	var pts := PackedVector3Array()
	var span := 2.2
	for i in n + 1:
		var a := TAU * COILS * i / n
		pts.append(Vector3(cos(a) * 0.195, span * i / n, sin(a) * 0.195))
	c.tube(pts, 0.036, 6, 1.0, false)
	for i in c.v.size():
		var t := float(i / 7) / n
		c.v[i].y -= span * t
		c.uv2[i] = Vector2(0.10, t)
	var m: ShaderMaterial = Mats.make("rail", {"tint": Vector3(0.42, 0.42, 0.46), "use_line": 0.20, "edge_glow": 0.8, "gloss": 1.7})
	_spring = _mi(c.commit(), m)
	_spring.transform = lying(Geo.w3(Vector2(x, BRACKET + 0.12), Layout.BALL_R))
	_spring.custom_aabb = AABB(Vector3(-0.3, -0.1, -0.3), Vector3(0.6, 4.2, 0.6))
	# where a new ball comes up: a little iris in the floor
	var at := Vector2(x, Layout.SERVE_Y)
	var pit := Geo.new()
	pit.tint = Color.BLACK
	pit.lathe(Geo.w3(at, 0.006), PackedVector2Array([Vector2(0.33, 0.0), Vector2(0.001, 0.002)]), 28)
	_mi(pit.commit(), _dark)
	var ring := Geo.new()
	ring.torus(Geo.w3(at, 0.008), 0.335, 0.022, 32, 6)
	_mi(ring.commit(), _line)
	var lid := Geo.new()
	lid.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.33, 0.0), Vector2(0.30, 0.012), Vector2(0.001, 0.014)]), 28)
	_hatch = _mi(lid.commit(), _metal)
	_hatch.position = Geo.w3(at, 0.010)


# --------------------------------------------------------------------- the doors
## a plate on a hinge at its up-table end
func _flap_at(p: Vector2, length: float, h: float) -> Node3D:
	var n := _node(Geo.w3(p))
	var g := Geo.new()
	g.tint = Color(1, 0, 0)
	g.slab(PackedVector2Array([Vector2(-0.035, -length), Vector2(0.035, -length), Vector2(0.035, -0.02), Vector2(-0.035, -0.02)]), 0.03, h, 0.02)
	g.tint = Color(0, 0, 1)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.075, h + 0.05), Vector2(0.04, h + 0.09), Vector2(0.001, h + 0.09)]), 12)
	_mi(g.commit(), Mats.make("solid", {"edge_glow": 1.5}), n)
	_flaps.append(n)
	return n


func _doors() -> void:
	_flap_at(Vector2(5.37, Layout.FLAP_SIDE.y), Layout.FLAP_SIDE.y - Layout.FLAP_SIDE.x, 0.62)
	_flap_at(Vector2(6.32, Layout.FLAP_IN.y), Layout.FLAP_IN.y - Layout.FLAP_IN.x, 0.78)
	_flap_at(Vector2(-5.42, Layout.FLAP_OUT.y), Layout.FLAP_OUT.y - Layout.FLAP_OUT.x, 0.78)
	# from the side door a little bridge crosses the outlane to the wire that comes home from the ramp
	var g := Geo.new()
	var d := lay.rails[Layout.Way.DOOR].pts
	wires(g, d, 5, d.size(), 40)
	_mi(g.commit(), _metal)


# ---------------------------------------------------------------------- the ears
func _ears() -> void:
	for i in 2:
		var sg := 1.0 if i == RIGHT else -1.0
		var g := Geo.new()
		var nr := 14
		var na := 48
		var hole := 0.31
		var rows := []
		for j in nr + 1:
			var r := lerpf(hole, Layout.EAR_R, float(j) / nr)
			var row := []
			# dark at the bottom, and just a blush of colour at the rim
			g.tint = Color(0.30 * pow(r / Layout.EAR_R, 4.0), 0, 0.03)
			for k in na + 1:
				var a := TAU * k / na
				var u := cos(a) * r
				var w := sin(a) * r
				var q := Layout.ear_at(i, u, w)
				var s := 2.0 * Layout.EAR_DEEP / (Layout.EAR_R * Layout.EAR_R)
				# the dish's own normal, tilted with it
				var nn := Vector3(-u * s, -w * s, 1.0).normalized()
				var ty := nn.y * cos(Layout.EAR_TILT) - nn.z * sin(Layout.EAR_TILT)
				var tz := nn.y * sin(Layout.EAR_TILT) + nn.z * cos(Layout.EAR_TILT)
				row.append(g.vert(Vector3(q.x, q.z, -q.y), Vector3(nn.x, tz, -ty), Vector2(float(k) / na, float(j) / nr), Vector2(0, 0)))
			rows.append(row)
		for j in nr:
			for k in na:
				g.quad(rows[j][k], rows[j][k + 1], rows[j + 1][k + 1], rows[j + 1][k])
		_mi(g.commit(), Mats.make("solid", {"gloss": 1.7, "bright": 0.9}))
		# the way down
		var pit := Geo.new()
		pit.tint = Color.BLACK
		var ring := []
		for lv in 2:
			var row := []
			for k in 25:
				var a := TAU * k / 24.0
				var q := Layout.ear_at(i, cos(a) * hole, sin(a) * hole, -0.7 * lv)
				row.append(pit.vert(Vector3(q.x, q.z, -q.y), Vector3(-cos(a), 0.3, sin(a)).normalized()))
			ring.append(row)
		for k in 24: pit.quad(ring[0][k], ring[0][k + 1], ring[1][k + 1], ring[1][k])
		_mi(pit.commit(), _dark)
		# the rim, open where the door is; the spiral the ball will follow; and a hem round the hole
		var ln := Geo.new()
		var rim := PackedVector3Array()
		for k in 57:
			var a := deg_to_rad(lerpf(154.0, 476.0, k / 56.0))
			if i == LEFT: a = PI - a
			rim.append(_e3(Layout.ear_at(i, cos(a) * Layout.EAR_R, sin(a) * Layout.EAR_R, 0.02)))
		ln.tube(rim, 0.062, 8)
		var sp := PackedVector3Array()
		for k in 81:
			var q := Layout.ear_turn(0.03 + 0.90 * k / 80.0)
			if i == LEFT: q.x = -q.x
			sp.append(_e3(Layout.ear_at(i, q.x, q.y, 0.012)))
		ln.tube(sp, 0.026, 6, 0.6)
		var hem := PackedVector3Array()
		for k in 33:
			var a := TAU * k / 32.0
			hem.append(_e3(Layout.ear_at(i, cos(a) * hole, sin(a) * hole, 0.01)))
		ln.tube(hem, 0.026, 6, 1.0, false)
		_mi(ln.commit(), _line)
		# it is a flower too: petals all round
		var at := Transform3D(Basis(Vector3.RIGHT, Layout.EAR_TILT), _e3(Vector3(Layout.EARS[i].x, Layout.EARS[i].y, Layout.EAR_Z)))
		for layer in 2:
			var pt := Geo.new()
			for k in 17:
				var deg := 360.0 * (k + 0.5 * layer) / 17.0
				if deg > 112.0 and deg < 168.0: continue          # except where the door is
				var d := Vector2.from_angle(deg_to_rad(deg))
				d.x *= sg
				pt.petal(Geo.w3(d * (Layout.EAR_R - 0.02), -0.03 - 0.05 * layer), d, 0.62 - 0.10 * layer, 0.46, 0.30 - 0.22 * layer, 0.10, 1.0, 6, 9)
			var pm := Mats.make("glass", {"use_b": float(layer), "body": 0.34, "rim": 1.1})
			var pn := _mi(pt.commit(), pm)
			pn.transform = at                        # (they shut round their own middle, so they are turned here and not before)
			pn.custom_aabb = AABB(Vector3(-2.0, -0.6, -2.0), Vector3(4.0, 2.6, 4.0))
			_petals.append(pm)
		# what holds it up
		var sk := Geo.new()
		var top := []
		var bot := []
		for k in na + 1:
			var a := TAU * k / na
			var q := Layout.ear_at(i, cos(a) * (Layout.EAR_R + 0.03), sin(a) * (Layout.EAR_R + 0.03))
			var nn := Vector3(cos(a), 0, -sin(a))
			top.append(sk.vert(_e3(q), nn))
			bot.append(sk.vert(Vector3(Layout.EARS[i].x + (q.x - Layout.EARS[i].x) * 0.80, -1.6, -(16.35 + (q.y - 16.35) * 0.80)), nn))
		for k in na: sk.quad(top[k], top[k + 1], bot[k + 1], bot[k])
		_mi(sk.commit(), _shell)
		# and the step the ball takes to get to it, or from it
		var st := Geo.new()
		var x0 := 6.26 if i == RIGHT else -5.36
		var mouth := [Vector2(x0, 16.78), Vector2(x0, 17.66), Vector2(x0 + 0.80 * sg, 17.46), Vector2(x0 + 0.98 * sg, 16.92)]
		if i == LEFT: mouth.reverse()
		st.slab(PackedVector2Array(mouth), -0.14, 0.13, 0.02)
		_mi(st.commit(), _rail)


static func _e3(q: Vector3) -> Vector3:
	return Vector3(q.x, q.z, -q.y)


# ---------------------------------------------------------------------- the lift
func _lift() -> void:
	# a screw as long as the table, with a blade 2.2 between turns
	_screw = _node(Geo.w3(Vector2(Layout.SCREW_X, 0.0), 0.30))
	var y0 := 0.95
	var y1 := 14.05
	var g := Geo.new()
	g.tint = Color(0, 0, 0.35)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, y0 - 0.5), Vector2(0.10, y0 - 0.5), Vector2(0.10, y1 + 0.35), Vector2(0.001, y1 + 0.35)]), 12)
	var n := 150
	for side in 2:
		var up := -1.0 if side == 0 else 1.0
		var rows := []
		for i in n + 1:
			var y := lerpf(y0, y1, float(i) / n)
			var a := TAU * y / Layout.SCREW_PITCH
			var d := Vector3(cos(a), 0, sin(a))
			var t := Vector3(-sin(a), 0, cos(a))
			var row := []
			for q: Array in [[0.09, 0.0], [0.35, 0.0], [Layout.SCREW_R, 1.0]]:
				var r: float = q[0]
				var nn := (Vector3.UP * r - t * Layout.SCREW_PITCH / TAU).normalized() * up
				g.tint = Color(1, 0, 0) if q[1] == 0.0 else Color(0, 0, 1)
				row.append(g.vert(d * r + Vector3(0, y + 0.022 * up, 0), nn, Vector2.ZERO, Vector2(0.55 * q[1], 0)))
			rows.append(row)
		for i in n:
			for k in 2: g.quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k])
	_mi(g.commit(), Mats.make("solid", {"gloss": 1.3, "edge_glow": 1.2}), _screw)
	_screw.basis = lying().basis
	# the glass pipe that takes the ball under the shoulder and up into the ear
	var pts := lay.rails[Layout.Way.LIFT].pts
	var pipe := PackedVector3Array()
	for i in range(0, pts.size(), 4):
		if pts[i].y > Layout.LIFT_Y1 + 0.15: pipe.append(Vector3(pts[i].x, pts[i].z + Layout.BALL_R, -pts[i].y))
	var tb := Geo.new()
	tb.tube(pipe, 0.33, 16, 1.0, false)
	for i in tb.uv2.size(): tb.uv2[i] = Vector2(0.0, 0.0)
	_mi(tb.commit(), Mats.make("glass", {"use_b": 1.0, "body": 0.16, "rim": 1.0}))
	var hoops := Geo.new()
	for k in [0, pipe.size() / 2]:
		var ax := (pipe[k + 1] - pipe[k]).normalized()
		var sd := ax.cross(Vector3.UP).normalized()
		var hoop := PackedVector3Array()
		for q in 33: hoop.append(pipe[k] + sd * cos(TAU * q / 32.0) * 0.34 + sd.cross(ax) * sin(TAU * q / 32.0) * 0.34)
		hoops.tube(hoop, 0.034, 6, 1.0, false)
	_mi(hoops.commit(), _line)
	# and a rail so the ball stays by the blade
	var r2 := Geo.new()
	for z: float in [0.12, 0.34]:
		r2.tube(PackedVector3Array([Geo.w3(Vector2(-5.51, 1.1), z), Geo.w3(Vector2(-5.51, 13.9), z)]), 0.026, 6)
	_mi(r2.commit(), _metal)


# --------------------------------------------------------------------- the gears
const GEAR_AT := Vector2(-4.10, 0.76)
const MODULE := 0.03515
const SUN := 34
const PLANET := 8                             # an even number: a tooth on one side, a tooth on the other
const PLANETS := 12

## a gear lying flat, its teeth turned so that one points along +x
static func gear(g: Geo, teeth: int, module: float, base: float, h: float, inside := false) -> void:
	var out := PackedVector2Array()
	var r := teeth * module * 0.5
	for i in teeth:
		for q: Array in [[-0.36, -1.15], [-0.15, 1.0], [0.15, 1.0], [0.36, -1.15]]:
			var a := TAU * (i + float(q[0])) / teeth
			var rr := r + module * float(q[1]) * (-1.0 if inside else 1.0)
			out.append(Vector2(cos(a), sin(a)) * rr)
	if not inside:
		g.slab(out, base, h, module * 0.25)
		return
	# the ring's teeth point inward, so it is drawn as a strip out to a round edge
	var top := []
	var edge := []
	var low := []
	for p in out:
		top.append(g.vert(Geo.w3(p, base + h), Vector3.UP, Vector2.ZERO, Vector2(0.35, 0)))
		low.append(g.vert(Geo.w3(p, base), Geo.w3(-p.normalized())))
		edge.append(g.vert(Geo.w3(p.normalized() * (r + module * 2.6), base + h), Vector3.UP, Vector2.ZERO, Vector2(0.1, 0)))
	var up2 := []
	for p in out: up2.append(g.vert(Geo.w3(p, base + h), Geo.w3(-p.normalized())))
	for i in out.size():
		var j := (i + 1) % out.size()
		g.quad(top[i], top[j], edge[j], edge[i])
		g.quad(low[i], low[j], up2[j], up2[i])


## where the k-th planet sits on the carrier. A wheel only fits where the teeth on both
## sides allow it, every 84th of a turn; twelve of them stand exactly seven places apart
static func planet_angle(k: int) -> float:
	var ring := SUN + 2 * PLANET
	return TAU * roundf(float(k) / PLANETS * (SUN + ring)) / (SUN + ring)


func _gears() -> void:
	var z := 0.725
	var ring := SUN + 2 * PLANET
	var rr := ring * MODULE * 0.5 + MODULE * 2.6
	var pit := Geo.new()
	pit.tint = Color.BLACK
	pit.lathe(Geo.w3(GEAR_AT, z), PackedVector2Array([Vector2(rr, 0.0), Vector2(0.001, 0.002)]), 48)
	_mi(pit.commit(), _dark)
	var fr := Geo.new()
	fr.torus(Geo.w3(GEAR_AT, z + 0.03), rr + 0.03, 0.045, 56, 8)
	_mi(fr.commit(), _line)
	var rg := Geo.new()
	rg.tint = Color(0, 0, 0.5)
	gear(rg, ring, MODULE, 0.0, 0.09, true)
	var rn := _mi(rg.commit(), _solid)
	rn.position = Geo.w3(GEAR_AT, z)
	_sun = _node(Geo.w3(GEAR_AT, z + 0.01))
	var sg := Geo.new()
	sg.tint = Color(1, 0, 0)
	gear(sg, SUN, MODULE, 0.0, 0.10)
	sg.tint = Color(0, 0, 1)
	sg.lathe(Vector3(0, 0.10, 0), PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.115, 0.05), Vector2(0.001, 0.075)]), 18)
	# a sunflower's face on the sun wheel
	for k in 34:
		var d := Vector2.from_angle(TAU * k / 21.0) * 0.44 if k < 21 else Vector2.from_angle(TAU * (k - 20.5) / 13.0) * 0.285
		var from := sg.v.size()
		sg.tint = Color(0, 0, 1)
		sg.sphere(Geo.w3(d, 0.10), 0.030, 8, 5)
		for q in range(from, sg.uv2.size()): sg.uv2[q] = Vector2(0.7, 0)
	_mi(sg.commit(), _solid, _sun)
	for k in PLANETS:
		var n := _node(Vector3.ZERO)
		var g := Geo.new()
		g.tint = Color(0, 1, 0)
		gear(g, PLANET, MODULE, 0.0, 0.10)
		g.tint = Color(0, 0, 1)
		g.lathe(Vector3(0, 0.10, 0), PackedVector2Array([Vector2(0.058, 0.0), Vector2(0.046, 0.040), Vector2(0.001, 0.050)]), 12)
		var m := Mats.make("solid", {"edge_glow": 1.2})
		_mi(g.commit(), m, n)
		_planets.append(n)
		_planet_mats.append(m)


# ------------------------------------------------------------ the disc in the attic
func _attic() -> void:
	_disc = _node(Geo.w3(Layout.DISC_C, 0.0))
	var r := Layout.DISC_R
	var g := Geo.new()
	g.tint = Color(0, 0, 0)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r, 0.0), Vector2(r - 0.03, 0.012), Vector2(0.001, 0.012)]), 56)
	# thirteen arms, the way a sunflower does it
	for k in 13:
		var rows := []
		for i in 19:
			var t := i / 18.0
			var rr := lerpf(0.26, r - 0.10, t)
			var a := TAU * k / 13.0 + 1.55 * pow(t, 0.8)
			var half := lerpf(0.05, 0.115, t) / rr * (0.2 + 0.8 * sin(PI * minf(t * 1.25 + 0.12, 1.0)))
			g.tint = Color(1, 0, 0) if k % 2 == 0 else Color(0, 1, 0)
			if k == 12: g.tint = Color(0, 0, 1)
			var row := []
			for s: float in [-1.0, 1.0]:
				row.append(g.vert(Geo.w3(Vector2.from_angle(a + half * s) * rr, 0.017), Vector3.UP, Vector2.ZERO, Vector2(0.30, 0)))
			rows.append(row)
		for i in 18: g.quad(rows[i][0], rows[i][1], rows[i + 1][1], rows[i + 1][0])
	_mi(g.commit(), Mats.make("solid", {"gloss": 1.4}), _disc)
	var ln := Geo.new()
	ln.torus(Geo.w3(Layout.DISC_C, 0.012), r + 0.02, 0.026, 64, 6)
	_mi(ln.commit(), _line)
	var hub := Geo.new()
	hub.tint = Color(0, 0, 1)
	hub.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.15, 0.14), Vector2(0.19, 0.17), Vector2(0.20, 0.26), Vector2(0.19, 0.34), Vector2(0.12, 0.36)]), 18)
	_mi(hub.commit(), _solid, _disc)
	var top := Geo.new()
	top.facets(Vector3(0, 0.44, 0), Geo.gem_tris(8, 0.12, 0.02, -0.10, 0.19))
	_mi(top.commit(), Mats.make("crystal"), _disc)


# ---------------------------------------------------------------------- the fork
func _fork() -> void:
	var rl := lay.rails[Layout.Way.FORK]
	var g := Geo.new()
	wires(g, rl.pts, 4, rl.pts.size() - 4, 12)
	# two legs, because it is a long way up
	post(g, Vector2(5.28, 18.16), 0.0, 2.30)
	g.tube(PackedVector3Array([Geo.w3(Vector2(5.28, 18.16), 2.26), Geo.w3(Vector2(5.26, 17.90), 2.36)]), 0.045, 8)
	_mi(g.commit(), _metal)
	var top := lay.rails[Layout.Way.RAMP_R]
	var at := top.pts[mini(int(top.top / top.step) + 8, top.pts.size() - 1)]
	_vane = _node(Geo.w3(Vector2(at.x + 0.10, at.y + 0.20), at.z + 0.02))
	var v := Geo.new()
	v.tint = Color(1, 0, 0)
	v.slab(PackedVector2Array([Vector2(0.10, -0.045), Vector2(0.10, 0.045), Vector2(-0.62, 0.012), Vector2(-0.62, -0.012)]), 0.0, 0.40, 0.02)
	v.tint = Color(0, 0, 1)
	v.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.08, -0.05), Vector2(0.08, 0.48), Vector2(0.04, 0.53), Vector2(0.001, 0.53)]), 12)
	_mi(v.commit(), Mats.make("solid", {"edge_glow": 2.0}), _vane)


# ------------------------------------------------------------------- the crossing
## From the top of the left ramp over the whole head and down into the lane on the right. It
## grows from one end to the other, like everything else here
func _crossing() -> void:
	var rl := lay.rails[Layout.Way.CROSS]
	var n := rl.pts.size()
	var g := Geo.new()
	g.born(0.0, 0.97)
	wires(g, rl.pts, 3, n, 12)
	# it stands on the guides of the three lanes, and holds on to the wall on its way down
	for q: Array in [[Vector2(-1.5, 19.98), 0.50, 0.0], [Vector2(1.5, 19.98), 0.50, 0.0]]:
		var i := rl.pts.size() / 2
		for k in n: if Vector2(rl.pts[k].x, rl.pts[k].y).distance_to(q[0]) < Vector2(rl.pts[i].x, rl.pts[i].y).distance_to(q[0]): i = k
		var u := float(i) / n * 0.97
		g.born(maxf(u - 0.05, 0.0), u)
		post(g, q[0], q[1], rl.pts[i].z + 0.02, 0.052)
		g.tube(PackedVector3Array([Geo.w3(q[0], rl.pts[i].z - 0.03), Geo.w3(Vector2(rl.pts[i].x, rl.pts[i].y), rl.pts[i].z - 0.03)]), 0.042, 8)
	for y: float in [16.0, 14.9]:
		var i := n - 1
		for k in range(n / 2, n): if absf(rl.pts[k].y - y) < absf(rl.pts[i].y - y): i = k
		var u := float(i) / n * 0.97
		g.born(u - 0.03, u)
		g.tube(PackedVector3Array([Geo.w3(Vector2(5.30, y), rl.pts[i].z - 0.03), Geo.w3(Vector2(rl.pts[i].x + 0.17, y), rl.pts[i].z - 0.03)]), 0.042, 8)
	_cross_soft = Mats.art(Mats.make("sprout", {"tint": Vector3(0.32, 0.32, 0.36), "use_line": 0.18, "edge_glow": 0.10, "gloss": 1.6, "chrome": 1.0}))
	_cross = _mi(g.commit(), _cross_soft)
	# and the points: a blade that lies on one side or on the other
	var at := rl.pts[2]
	_points = _node(Geo.w3(Vector2(at.x - 0.02, at.y + 0.62), at.z + 0.12))
	var v := Geo.new()
	v.tint = Color(1, 0, 0)
	v.slab(PackedVector2Array([Vector2(-0.045, 0.10), Vector2(0.045, 0.10), Vector2(0.012, -0.66), Vector2(-0.012, -0.66)]), 0.0, 0.40, 0.02)
	v.tint = Color(0, 0, 1)
	v.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.08, -0.05), Vector2(0.08, 0.48), Vector2(0.04, 0.53), Vector2(0.001, 0.53)]), 12)
	_mi(v.commit(), Mats.make("solid", {"edge_glow": 2.0}), _points)


# ---------------------------------------------------------------------- the tube
## Pneumatic post, out of clear glass, from shoulder to shoulder over the top of the case. It dips
## a little in the middle, and what is in there rests there for as long as you like
const TUBE_R := 0.355
const NEXT := 0.0275                                   # as far round as one of them is thick

static func tube_at(u: float) -> Vector3:              # 0 on the right .. 1 on the left; x, y and height
	var a := deg_to_rad(lerpf(-5.0, 185.0, u))
	var r := 5.95 - 0.24 * exp(-pow((rad_to_deg(a) - 90.0) / 11.0, 2.0))
	var end := 1.0 - smoothstep(0.0, 0.075, minf(u, 1.0 - u))         # it comes up out of the case
	return Vector3(Layout.C1.x + cos(a) * r, Layout.C1.y + sin(a) * r, 1.25 - 0.80 * end)


static func _round(g: Geo, at: Vector3, along: Vector3, r: float, thick: float) -> void:
	var sd := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var hoop := PackedVector3Array()
	for q in 29: hoop.append(at + sd * cos(TAU * q / 28.0) * r + sd.cross(along) * sin(TAU * q / 28.0) * r)
	g.tube(hoop, thick, 6, 1.0, false)


func _post() -> void:
	_tube_mat = Mats.make("glass", {"use_b": 1.0, "body": 0.13, "rim": 1.25, "front": 0.0})
	_tube_soft = Mats.make("sprout", {"tint": Vector3(0.2, 0.2, 0.2), "use_line": 0.6, "edge_glow": 3.0})
	# it grows from both ends, and meets in the middle
	var brass := Geo.new()
	for half in 2:
		var pts := PackedVector3Array()
		for i in 61: pts.append(_e3(tube_at(0.5 * i / 60.0 if half == 0 else 1.0 - 0.5 * i / 60.0)))
		var g := Geo.new()
		g.tube(pts, TUBE_R, 16, 1.0, false)
		for i in g.uv2.size(): g.uv2[i] = Vector2.ZERO
		_tube.append(_mi(g.commit(), _tube_mat))
		for k in 7:
			var i := [1, 4, 14, 24, 34, 44, 53][k] as int
			brass.born(i / 61.0, i / 61.0 + 0.004)
			_round(brass, pts[i], (pts[i + 1] - pts[i - 1]).normalized(), TUBE_R + (0.05 if k < 2 else 0.012), 0.062 if k < 2 else 0.034)
	# the way down is in the middle, over the disc
	var out := PackedVector3Array()
	var top := tube_at(0.5)
	for i in 9:
		var u := i / 8.0
		out.append(_e3(Vector3(top.x, top.y - 0.22 - 0.42 * u, top.z - 0.10 - 0.42 * u * u)))
	var d := Geo.new()
	d.tube(out, TUBE_R - 0.02, 16, 1.0, false)
	for i in d.uv2.size(): d.uv2[i] = Vector2.ZERO
	for i in d.uv.size(): d.uv[i].y = 0.97
	_tube.append(_mi(d.commit(), _tube_mat))
	brass.born(0.975, 0.98)
	_round(brass, out[8], (out[8] - out[7]).normalized(), TUBE_R, 0.050)
	brass.span = Vector2.ZERO
	_tube.append(_mi(brass.commit(), _tube_soft))


## one more for the glass. It comes in at that end: 0 on the right, 1 on the left
func keep(from: float) -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.262
	sm.height = 0.524
	sm.radial_segments = 30
	sm.rings = 15
	_pearls.append([_mi(sm, _ball), from, 0.0, 0.0, 0.0])


## and one of them out again, the one nearest the way down. Says where it comes down
func give() -> float:
	var first: Array = []
	for q: Array in _pearls:
		if q[4] == 0.0 and (first.is_empty() or absf(q[1] - 0.5) < absf(first[1] - 0.5) - 0.001): first = q
	if not first.is_empty(): first[4] = 0.001
	return tube_at(0.5).x


## this many, and they have been there for a while
func resting(n: int) -> void:
	for q: Array in _pearls: (q[0] as Node3D).queue_free()
	_pearls.clear()
	for k in n:
		keep(0.5)
		_pearls[k][1] = 0.5 + (k - (n - 1) * 0.5) * NEXT


## where the light falls that they catch
func pearls() -> Array: return _pearls.map(func(q: Array) -> Vector3: return tube_at(q[1]))


func _pass_on(delta: float) -> void:
	var g := smoothstep(0.0, 1.0, tubed)
	for m in _tube: m.visible = tubed > 0.0
	if tubed > 0.0:
		_tube_mat.set_shader_parameter("front", 9.0 if tubed >= 1.0 else g)
		_tube_soft.set_shader_parameter("front", g)
		_tube[3].material_override = _line if tubed >= 1.0 else _tube_soft
	for q: Array in _pearls.duplicate():
		if q[4] > 0.0:
			q[4] += delta * 2.6
			var u: float = q[4]
			var top := tube_at(0.5)
			q[1] = lerpf(q[1], 0.5, minf(delta * 20.0, 1.0))
			(q[0] as Node3D).position = _e3(tube_at(q[1]).lerp(Vector3(top.x, top.y - 0.70, top.z - 0.60), u * u) - Vector3(0, 0, TUBE_R - 0.27))
			if u >= 1.0:
				(q[0] as Node3D).queue_free()
				_pearls.erase(q)
			continue
		# blown through as far as the dip, and there it rolls to a stop
		q[2] = move_toward(q[2], clampf((0.5 - q[1]) * 7.0, -0.62, 0.62), delta * 3.4)
		q[1] = clampf(q[1] + q[2] * delta, 0.0, 1.0)
	# if there is one there already it gets a push, and they share the place. One that is on
	# its way out does not budge
	var row := _pearls.filter(func(q: Array) -> bool: return q[4] < 0.75)
	row.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for n in row.size():
		for i in row.size() - 1:
			var a: Array = row[i]
			var b: Array = row[i + 1]
			var over: float = NEXT - (b[1] - a[1])
			var ma := 1.0 if a[4] == 0.0 else 0.0
			var mb := 1.0 if b[4] == 0.0 else 0.0
			if over <= 0.0 or ma + mb == 0.0: continue
			a[1] -= over * ma / (ma + mb)
			b[1] += over * mb / (ma + mb)
			if a[2] > b[2]:
				var v: float = (a[2] * ma + b[2] * mb) / (ma + mb)
				if ma > 0.0: a[2] = v
				if mb > 0.0: b[2] = v
	for q: Array in _pearls:
		if q[4] == 0.0: (q[0] as Node3D).position = _e3(tube_at(q[1]) - Vector3(0, 0, TUBE_R - 0.27))


## Small lamps along each ramp and along both of the ways it can lead, so that one sees from
## the flippers where a ball would end up
func _beads() -> void:
	for i in 2:
		var ramp := lay.rails[i]
		var sg := -1.0 if i == 0 else 1.0
		var other := lay.rails[ramp.fork]
		var g := Geo.new()
		var from := int(0.5 / ramp.step)
		var gap := 0.34
		for q: Array in [[ramp, 0.5, ramp.fork_s, 0.0, 0.0], [ramp, ramp.fork_s + gap, ramp.length, 0.0, 1.0], [other, gap, other.length - (0.0 if i == 0 else 0.6), ramp.fork_s, 2.0]]:
			var rl: Layout.Rail = q[0]
			var s: float = q[1]
			while s < q[2]:
				var k := clampi(int(s / rl.step), 1, rl.pts.size() - 2)
				var p := rl.pts[k]
				var t := rl.pts[k + 1] - rl.pts[k - 1]
				# on the side that looks at you: outside on the way up, below on the way across
				var nn := Vector2(t.y, -t.x).normalized()
				if nn.dot(Vector2(sg * 0.5 if q[4] < 1.5 else 0.0, -1.0)) < 0.0: nn = -nn
				var trough := rl == ramp and s < ramp.fork_s + 1.0
				var half := (TableView._ramp_half(p.y) + 0.07) if trough else 0.40
				var at := Geo.w3(Vector2(p.x, p.y) + nn * half, p.z + (0.50 if trough else 0.27))
				var was := g.v.size()
				g.sphere(at, 0.052, 8, 6)
				for z in range(was, g.v.size()):
					g.uv[z] = Vector2(s + q[3], q[4])
					g.uv2[z] = Vector2(s / rl.length if q[4] > 1.5 else 0.0, 0.0)
				s += gap
		var m := Mats.make("beads")
		beads.append(m)
		_strings.append(_mi(g.commit(), m))


func _throw(delta: float) -> void:
	_cross.visible = crossed > 0.0
	_points.visible = crossed > 0.0
	if crossed > 0.0:
		_cross.material_override = _metal if crossed >= 1.0 else _cross_soft
		_cross_soft.set_shader_parameter("front", smoothstep(0.0, 1.0, crossed))
	_points_at = move_toward(_points_at, 1.0 if sim.cross_on else 0.0, delta * 7.0)
	_points.rotation.y = lerpf(-0.50, 0.42, smoothstep(0.0, 1.0, _points_at))
	for i in 2:
		_strings[i].visible = crossed >= 1.0
		if not _strings[i].visible: continue
		beads[i].set_shader_parameter("thrown", _points_at if i == 0 else _vane_at)
		beads[i].set_shader_parameter("call", called[i])


# ------------------------------------------------------- pistons in the outlanes
func _outlanes() -> void:
	for s: float in [-1.0, 1.0]:
		var n := _node(Geo.w3(Vector2(Layout.KICK_X * s, Layout.KICK_Y)))
		var g := Geo.new()
		g.tint = Color(1, 0, 0)
		g.slab(PackedVector2Array([Vector2(-0.33, -0.16), Vector2(0.33, -0.16), Vector2(0.33, 0.05), Vector2(0.20, 0.09), Vector2(-0.20, 0.09), Vector2(-0.33, 0.05)]), 0.0, 0.46, 0.05)
		_mi(g.commit(), Mats.make("solid", {"edge_glow": 1.6}), n)
		var r := Geo.new()
		r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.10, -1.5), Vector2(0.10, -0.12)]), 14)
		r.place(lying(Vector3(0, 0.23, 0)))
		_mi(r.commit(), _metal, n)
		n.position.y = -0.55
		_pistons.append(n)


# ------------------------------------------------------------ the balls you have left
const TRAY_AT := Vector2(4.12, 0.72)

func _waiting() -> void:
	var z := 0.725
	var half := 0.88
	var rr := 0.34
	var out := PackedVector2Array()
	for k in 13: out.append(TRAY_AT + Vector2(half, 0) + Vector2.from_angle(deg_to_rad(lerpf(-90.0, 90.0, k / 12.0))) * rr)
	for k in 13: out.append(TRAY_AT - Vector2(half, 0) + Vector2.from_angle(deg_to_rad(lerpf(90.0, 270.0, k / 12.0))) * rr)
	var pit := Geo.new()
	pit.tint = Color.BLACK
	pit.slab(out, z - 0.02, 0.024, 0.004)
	_mi(pit.commit(), _dark)
	var p3 := PackedVector3Array()
	for k in out.size() + 1: p3.append(Geo.w3(out[k % out.size()], z + 0.05))
	var ln := Geo.new()
	ln.tube(p3, 0.045, 8, 1.0, false)
	_mi(ln.commit(), _line)
	var sm := SphereMesh.new()
	sm.radius = 0.255
	sm.height = 0.51
	sm.radial_segments = 28
	sm.rings = 14
	for k in 4:
		var m := _mi(sm, _ball)
		_tray.append(m)
		_tray_at.append(-1.0)


# ------------------------------------------------------------------------- frame
## how near a ball is to a door, 0..1
func _near(way: int, p: Vector2, reach: float) -> bool:
	for b in sim.balls:
		if b.p.distance_to(p) < reach and b.mode == Sim.Mode.RAIL and (b.rail == way): return true
	return false


func update(delta: float) -> void:
	_t += delta
	# --- the plunger goes where your hand has taken it
	var shiver := Vector3(sin(_t * 91.0), sin(_t * 77.0), 0.0) * 0.012 * strain
	_rod.position = Geo.w3(Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y - Layout.BALL_R + sim.tip), Layout.BALL_R) + shiver
	(_spring.material_override as ShaderMaterial).set_shader_parameter("coil", Layout.PLUNGER_Y - Layout.BALL_R + sim.tip - 0.45 - (BRACKET + 0.12) - 0.036)
	var coming := 0.0
	for b in sim.balls:
		if b.p.x > 5.4 and b.p.distance_to(Vector2(Layout.PLUNGER_X, Layout.SERVE_Y)) < 0.45 and b.z < -0.02: coming = 1.0
	var h := clampf(_hatch.scale.x + (delta * 7.0 if coming < 0.5 else -delta * 14.0), 0.02, 1.0)
	_hatch.scale = Vector3(h, 1.0, h)
	# --- doors: a ball throws them open, a spring brings them back
	var in_at := Vector2(6.25, 17.2)
	var out_at := Vector2(-5.36, 17.2)
	var push := [_near(Layout.Way.DOOR, Vector2(5.2, 7.95), 0.62), _near(Layout.Way.EARS, in_at, 0.62), _near(Layout.Way.EARS, out_at, 0.75)]
	for i in 3:
		var want := 1.0 if push[i] else ajar[i] * (0.17 + 0.05 * sin(_t * 9.0))
		if push[i]: _flap_v[i] = maxf(_flap_v[i], 14.0)
		_flap_v[i] += ((want - _flap[i]) * 260.0 - _flap_v[i] * 13.0) * minf(delta, 0.03)
		_flap[i] = clampf(_flap[i] + _flap_v[i] * minf(delta, 0.03), -0.12, 1.25)
	_flaps[0].rotation.y = -_flap[0] * 1.25
	_flaps[1].rotation.y = _flap[1] * 1.25
	_flaps[2].rotation.y = _flap[2] * 1.25
	# --- the ears open a little when something is going round in them
	for i in 2:
		var got := 0.0
		for b in sim.balls:
			if b.mode == Sim.Mode.RAIL and b.z > -1.0 and b.p.distance_to(Layout.EARS[i]) < 1.5: got = 1.0
		if got == 0.0 and i == RIGHT and ajar[1] > 0.0: got = 0.25 + 0.2 * sin(_t * 5.0)
		_hears[i] = lerpf(_hears[i], got, 1.0 - exp(-delta * 6.0))
		# (a bud lets a ball out if there is one in it, and then it shuts again)
		var shut := (1.0 - opened) * (1.0 - smoothstep(0.1, 0.9, _hears[i]))
		for q in 2:
			_petals[i * 2 + q].set_shader_parameter("lit", _hears[i] * (0.7 - 0.25 * q) + 0.10 * shut)
			_petals[i * 2 + q].set_shader_parameter("fold", Vector2(Layout.EAR_R - 0.02, shut * (2.50 - 0.22 * q + 0.05 * sin(_t * 1.1 + i * 2.0))))
	# --- the screw creeps along by itself, and runs when it has something to carry
	var load_ := false
	for b in sim.balls:
		if b.mode == Sim.Mode.RAIL and b.rail == Layout.Way.LIFT: load_ = true
	_pace = lerpf(_pace, Layout.LIFT_SPEED if load_ else lerpf(0.55, 0.18, night), 1.0 - exp(-delta * (9.0 if load_ else 2.2)))
	_turn = fposmod(_turn + _pace * delta, Layout.SCREW_PITCH * 1000.0)
	_screw.basis = lying().basis * Basis(Vector3.UP, TAU * _turn / Layout.SCREW_PITCH)
	# --- the gears that turn it. The ring stands still, the sun drives, the planets go round
	var ring := SUN + 2 * PLANET
	_orbit += delta * _pace * 0.42
	var arm := _orbit
	var sun_a := arm * (1.0 + float(ring) / SUN)
	_sun.rotation.y = sun_a
	var rp := (SUN + PLANET) * MODULE * 0.5
	for k in PLANETS:
		var a := planet_angle(k) + arm
		_planets[k].position = Geo.w3(GEAR_AT + Vector2.from_angle(a) * rp, 0.735)
		# half a tooth out of step with whatever it touches
		_planets[k].rotation.y = a * (1.0 - float(ring) / PLANET) + PI / PLANET
		_planet_mats[k].set_shader_parameter("lit", lerpf(_lit(k), 0.0, night))
	# --- the attic
	_disc.rotation.y += sim.disc_v * delta
	# --- the fork
	_vane_at = move_toward(_vane_at, 1.0 if sim.fork_on else 0.0, delta * 7.0)
	_vane.rotation.y = lerpf(-0.42, 0.62, smoothstep(0.0, 1.0, _vane_at))
	_throw(delta)
	_pass_on(delta)
	# --- the pistons
	for i in 2:
		kicked[i] = maxf(kicked[i] - delta * 3.6, 0.0)
		var on := sim.tag_on("kick%d" % i) or kicked[i] > 0.0
		_up[i] = move_toward(_up[i], 1.0 if on else 0.0, delta * 5.0)
		var s := -1.0 if i == 0 else 1.0
		var thrust := sin(PI * clampf((1.0 - kicked[i]) * 1.6, 0.0, 1.0)) * 1.15 if kicked[i] > 0.0 else 0.0
		_pistons[i].position = Geo.w3(Vector2(Layout.KICK_X * s, Layout.KICK_Y + thrust), -0.55 + 0.55 * smoothstep(0.0, 1.0, _up[i]))
	# --- the tray
	for k in _tray.size():
		var goal := 0.0 if k < balls_left else -1.0
		_tray_at[k] = move_toward(_tray_at[k], goal, delta * 2.4)
		var u := _tray_at[k]
		var m := _tray[k]
		m.visible = u > -0.98
		m.position = Geo.w3(TRAY_AT + Vector2(0.88 - k * 0.585 + (-u) * 0.5, 0.0), 0.725 + 0.27)
		m.scale = Vector3.ONE * clampf(1.0 + u, 0.02, 1.0)


func _lit(k: int) -> float:
	if k < hour: return 0.45
	if k == hour: return 0.45 + 0.35 * sin(_t * 3.4)
	return 0.0
