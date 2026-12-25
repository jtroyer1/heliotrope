class_name Visions
extends WorldProps
## What there is around the table in the hours that are bigger than the table: eight people
## who all have the same desk, a dark in which nothing can be trusted, a dark in which
## nothing is allowed to be wrong, and seven houses with the lights on.

const SITE := Vector3(11.3, -9.6, -25.5)       # what grew out of the tower stands here in the end. In the dark it hangs here

var tower: Tower
var homes: Array = []
var crowd: MultiMesh
var gloves: MultiMesh
var seats: Array = []
var _clap := 0.0


func setup(l: int) -> void:
	level = l
	seed(Levels.DATA[l].dice)
	match l:
		Levels.BABEL: _babel()
		Levels.HALLUCINATION: _mirage()
		Levels.SYCOPHANCY: _theatre()
		Levels.ABUNDANCE: _plenty()
	randomize()
	finished()
	_place(0.0)


static func ink(hex: String) -> Color:
	return Color(hex).srgb_to_linear()


## as it will be when it is done
func finished() -> void:
	goal = Tower.STOREYS
	have = goal
	for h: Dictionary in homes:
		h.goal.fill(1.0)
		h.has.fill(1.0)


## as it is before anybody has done anything
func begin() -> void:
	goal = 0.0
	have = 0.0
	for h: Dictionary in homes:
		h.goal.fill(0.0)
		h.has.fill(0.0)


func window(i: int) -> Vector3:
	if i < homes.size(): return homes[i].n.to_global(Vector3(0, 0.9, 0.5))
	return super(i)


func arrive(i: int, what := 0) -> void:
	if i < homes.size():
		homes[i].goal[what] = 1.0
		homes[i].pop = 1.0


## .. and somebody has come to fetch it
func take(i: int) -> void:
	if i < homes.size():
		homes[i].goal[0] = 0.0
		homes[i].pop = 0.6


# ---------------------------------------------------------------- building blocks
static func box(g: Geo, at: Vector3, s: Vector3, turn := 0.0) -> void:
	var b := Basis(Vector3.UP, turn)
	var h := s * 0.5
	for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var q := []
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p: Vector3 = f[0] + f[1] * c.x + f[2] * c.y
			q.append(g.vert(at + b * (p * h + Vector3(0, h.y, 0)), b * f[0], (c + Vector2.ONE) * 0.5))
		g.quad(q[0], q[1], q[2], q[3])


## a pitched roof with the ridge along x
static func gable(g: Geo, at: Vector3, s: Vector3, turn := 0.0) -> void:
	var b := Basis(Vector3.UP, turn)
	var x := s.x * 0.5
	var z := s.z * 0.5
	for k: float in [-1.0, 1.0]:
		var n := b * Vector3(0, z, s.y * k).normalized()
		g.quad(g.vert(at + b * Vector3(-x, 0, z * k), n), g.vert(at + b * Vector3(x, 0, z * k), n), g.vert(at + b * Vector3(x, s.y, 0), n), g.vert(at + b * Vector3(-x, s.y, 0), n))
		var e := b * Vector3(k, 0, 0)
		var x2 := x - 0.09
		g.tri(g.vert(at + b * Vector3(x2 * k, 0, z - 0.09), e), g.vert(at + b * Vector3(x2 * k, 0, -z + 0.09), e), g.vert(at + b * Vector3(x2 * k, s.y - 0.06, 0), e))


static func pane(g: Geo, at: Vector3, w: float, h: float, turn := 0.0) -> void:
	var b := Basis(Vector3.UP, turn)
	var n := b * Vector3.BACK
	g.quad(g.vert(at + b * Vector3(-w * 0.5, 0, 0), n), g.vert(at + b * Vector3(w * 0.5, 0, 0), n), g.vert(at + b * Vector3(w * 0.5, h, 0), n), g.vert(at + b * Vector3(-w * 0.5, h, 0), n))


## a hand, and how many fingers somebody was sure it had
static func hand(fingers: int, skin: Color, arm := 7.0, cuff := Color(0, 0, 0), small := false) -> Mesh:
	var g := Geo.new()
	var s := 6 if small else 10               # seen small and in crowds, it needs far fewer corners
	var bend := 4 if small else 6
	g.tint = skin
	g.sphere(Vector3(0, 0.60, 0), 0.5, s * 2 + 2, s + 2, Vector3(0.84, 1.02, 0.36))
	g.sphere(Vector3(-0.20, 0.42, 0.05), 0.24, s + 4, s - 1 if small else s, Vector3(0.9, 1.15, 0.72))
	g.tube(PackedVector3Array([Vector3(0, -arm, -0.4), Vector3(0, -arm * 0.4, -0.1), Vector3(0, -0.5, 0), Vector3(0, 0.38, 0)]), 0.205, s + 2)
	var f := fingers - 1
	var r := minf(0.098, 0.37 / f)
	for i in f:
		var x := lerpf(-0.33, 0.35, (i + 0.0) / maxf(f - 1.0, 1.0))
		var lean := x * 0.62
		var root := Vector3(x, 0.96 - 0.85 * x * x, 0.0)
		var long := 0.60 + 0.20 * cos((x - 0.04) * 3.4)
		var pts := PackedVector3Array()
		for k in bend + 1:
			var u := float(k) / bend
			pts.append(root + Vector3(sin(lean) * long * u, cos(lean) * long * u, 0.03 + 0.20 * long * u * u))
		g.tube(pts, r, s, 0.84, false)
		g.sphere(pts[bend], r * 0.84, s, s - 2)
		if small: continue
		g.sphere(pts[bend / 2], r * 1.02, s, s - 2)
		g.sphere(root, r * 1.12, s, s - 2)
	var th := PackedVector3Array([Vector3(-0.26, 0.42, 0.06), Vector3(-0.46, 0.60, 0.10), Vector3(-0.60, 0.80, 0.13), Vector3(-0.66, 0.99, 0.15)])
	g.tube(th, 0.115, s, 0.86, false)
	g.sphere(th[3], 0.099, s, s - 2)
	if cuff != Color(0, 0, 0):
		g.tint = cuff
		g.lathe(Vector3(0, -0.62, 0), PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.36, 0.03), Vector2(0.37, 0.30), Vector2(0.27, 0.34)]), s * 2)
	return g.commit()


## three bars that each lie in front of the next
static func impossible(r: float, t: float) -> Mesh:
	var g := Geo.new()
	var nn := []
	for i in 3: nn.append(Vector2.from_angle(-PI * 0.5 + TAU * i / 3.0))
	var P := func(i: int, a: float, j: int, b: float) -> Vector2:
		var m: Vector2 = nn[i % 3]
		var q: Vector2 = nn[j % 3]
		var d := m.cross(q)
		return Vector2(a * q.y - b * m.y, m.x * b - q.x * a) / d
	var d0 := r
	var d1 := r + t
	var d2 := r + 2.0 * t
	for i in 3:
		var j := i + 1
		var k := i + 2
		g.tint = [ink("d8ff2a"), ink("ff2fae"), ink("f4ffe0")][i]
		var poly := [P.call(i, d2, k, d1), P.call(i, d2, j, d1), P.call(j, d1, k, d0), P.call(j, d0, k, d0), P.call(j, d0, i, d1), P.call(i, d1, k, d2)]
		var tr := Geometry2D.triangulate_polygon(PackedVector2Array(poly))
		var v := []
		for p: Vector2 in poly: v.append(g.vert(Vector3(p.x, p.y, 0), Vector3.BACK))
		for q in range(0, tr.size(), 3): g.tri(v[tr[q]], v[tr[q + 1]], v[tr[q + 2]])
	return g.commit()


# -------------------------------------------------------------------- 3  BABEL
## where the eight of them stand. Held upright there is only room behind the table
const ROOFS := [Vector3(-21.0, 0.9, -24.0), Vector3(-9.8, 0.5, -28.2), Vector3(-11.9, -1.5, -15.9), Vector3(-10.7, -1.3, -22.6),
	Vector3(10.9, -1.3, -23.2), Vector3(12.5, -1.5, -16.2), Vector3(11.8, -1.7, -9.8), Vector3(11.3, -1.9, -3.8)]
const BEHIND := [Vector3(-9.1, -2.9, -21.6), Vector3(-6.7, -3.7, -25.0), Vector3(-5.9, 1.9, -30.6), Vector3(-2.7, 2.9, -32.4),
	Vector3(2.9, 2.9, -32.4), Vector3(8.9, -2.3, -23.6), Vector3(6.6, -1.7, -27.0), Vector3(9.7, -3.9, -20.6)]
## and where they stand when you have time to look at them
const SKYLINE := [Vector3(-8.6, -2.2, -23.6), Vector3(-8.9, 0.6, -28.6), Vector3(-6.0, 1.9, -30.6), Vector3(-2.7, 2.9, -32.4),
	Vector3(2.9, 2.9, -32.4), Vector3(6.2, 1.9, -30.6), Vector3(9.1, 0.6, -28.6), Vector3(9.0, -2.2, -23.6)]
var desks: MultiMesh
var clerks: MultiMesh


func _babel() -> void:
	var mesh := Babylon.block()
	var mat := Mats.make("paint", {"gloss": 0.30, "lit": 0.10})
	desks = _many(Babylon.desk(), 8, mat)
	clerks = _many(Babylon.clerk(), 8, mat)
	for i in 8:
		var n := Node3D.new()
		add_child(n)
		var h := {"n": n, "goal": [0.0], "has": [0.0], "pop": 0.0, "ph": randf() * TAU}
		h.block = Mats.make("office", {"coat": Babylon.PEOPLE[i][3], "roof": Color(Babylon.LAWN[i]), "dice": float(i) + 1.0})
		_mi(mesh, h.block, n)
		h.own = Node3D.new()
		n.add_child(h.own)
		_mi(Babylon.thing(i), mat, h.own)
		h.who = _mi(Babylon.person(i), mat, n)
		match i:
			0: h.many = _many(Babylon.bee(), 9, mat)
			1: h.many = _many(Babylon.drop(), 16, Mats.make("paint", {"lit": 0.7, "gloss": 0.0}))
			2: h.many = _many(Babylon.note(), 5, Mats.make("paint", {"lit": 0.6, "gloss": 0.2}))
			3: h.kite = _kite(0)
			4: h.part = _mi(Babylon.whale(), mat, h.own)
			5:
				h.part = _mi(Babylon.door(), mat, h.own)
				h.part.position = Vector3(-0.52, 0, 0)
			6:
				h.part = _mi(Babylon.fish(), mat, h.own)
				var g := Geo.new()
				var bowl := PackedVector2Array()
				for k in 15:
					var a := lerpf(-1.18, 0.98, k / 14.0)
					bowl.append(Vector2(cos(a) * 0.78, 1.18 + sin(a) * 0.72))
				g.lathe(Vector3.ZERO, bowl, 30)
				_mi(g.commit(), Mats.make("glass", {"body": 0.16, "rim": 1.0, "tint": Color(0.45, 0.88, 1.0, 0.5)}), h.own).sorting_offset = 1.0
		homes.append(h)


func _roof(i: int) -> Vector3:
	var p: Vector3 = ROOFS[i]
	if i == 0: p.x = 4.0 - 14.06 * wide               # over the words on the left, and those stay at the edge of the window
	return p.lerp((BEHIND[i] as Vector3).lerp(SKYLINE[i], away), thin)


## where everybody is, and whether they are themselves today
func _go_home(h: Dictionary, i: int, delta: float, beat: float, gg: float) -> void:
	h.has[0] = move_toward(h.has[0], h.goal[0], delta * (1.25 if h.goal[0] > 0.5 else 2.4))
	h.pop = maxf(h.pop - delta * 1.6, 0.0)
	var me: float = h.has[0]
	var n: Node3D = h.n
	var sq: float = 0.09 * sin(h.pop * PI * 3.0) * h.pop
	n.position = _roof(i) + Vector3(0, -(1.0 - gg) * 8.0, 0)
	n.rotation.y = -signf(n.position.x) * lerpf([0.30, 0.20, 0.28, 0.22][i] if i < 4 else [0.22, 0.28, 0.36, 0.42][i - 4], 0.12, thin)
	n.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq) * maxf(gg, 0.001) * lerpf(1.12, 0.86, thin)
	h.block.set_shader_parameter("mine", me)
	# the walls go first
	var work := 1.0 - smoothstep(0.02, 0.22, me)
	desks.set_instance_transform(i, n.transform * Transform3D(Basis.from_scale(Vector3(1.0, maxf(work, 0.001), 1.0)), Vector3.ZERO))
	var nod := Basis(Vector3.RIGHT, -0.10 - 0.30 * smoothstep(0.1, 0.8, beat))
	clerks.set_instance_transform(i, n.transform * Transform3D(nod * Basis.from_scale(Vector3.ONE * maxf(work * 1.12, 0.001)), Vector3(0, 0, 0.46)))
	var up := clampf((me - 0.18) / 0.82, 0.0, 1.0)
	var spring := maxf(1.0 - pow(1.0 - up, 3.0) * cos(up * 9.0), 0.001) if up > 0.0 else 0.001
	h.own.scale = Vector3(lerpf(0.6, 1.0, minf(up * 2.0, 1.0)), spring, lerpf(0.6, 1.0, minf(up * 2.0, 1.0))) if up > 0.0 else Vector3.ONE * 0.001
	var ph: float = h.ph
	var hop: float = absf(sin(t * [2.6, 1.7, 3.4, 2.2, 2.0, 1.4, 1.9, 2.8][i] + ph)) * [0.10, 0.03, 0.16, 0.05, 0.12, 0.04, 0.05, 0.09][i]
	var out := smoothstep(0.0, 0.7, up)
	var side := 1.0 if i in [0, 2, 5, 7] else -1.0
	var at := Vector3(0, 0, 0.46).lerp(Vector3(0.98 * side, 0, 0.62) if i != 1 else Vector3(-0.10, 0, 0.06), out)
	h.who.position = at + Vector3(0, hop * out + 0.9 * sin(PI * clampf(up * 1.6, 0.0, 1.0)), 0)
	h.who.rotation.y = -side * 0.35 + 0.35 * sin(t * 0.8 + ph) + TAU * (1.0 - out)
	h.who.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.25, up) * 1.12, 0.001)
	match i:
		0:
			for k in 9:
				var a := t * (1.3 + 0.21 * k) * (1.0 if k % 2 == 0 else -1.0) + k * 2.4
				var r := (0.95 + 0.10 * k) * up
				var p := Vector3(cos(a) * r, 0.95 + 0.55 * sin(a * 1.7 + k) + 0.05 * sin(t * 31.0 + k), sin(a) * r * 0.8)
				h.many.set_instance_transform(k, n.transform * Transform3D(Basis(Vector3.UP, -a - PI * 0.5 * (1.0 if k % 2 == 0 else -1.0)) * Basis.from_scale(Vector3.ONE * maxf(up * 1.25, 0.001)), p))
		1:
			for k in 16:
				var u := fposmod(t * 1.5 + k * 0.618, 1.0)
				var p := Vector3(0.80 * sin(k * 2.4), lerpf(2.45, 0.0, u), 0.42 * cos(k * 3.7))
				if Vector2(p.x, p.z).length() < 0.84: p.y = maxf(p.y, 1.80 - 0.45 * Vector2(p.x, p.z).length())
				h.many.set_instance_transform(k, n.transform * Transform3D(Basis.from_scale(Vector3.ONE * maxf(up, 0.001)), p))
		2:
			for k in 5:
				var u := fposmod(t * 0.42 + k * 0.2, 1.0)
				var p := Vector3(0.10 + 0.55 * u + 0.16 * sin(u * 9.0 + k), 1.55 + 1.25 * u, 0.55 + 0.35 * u)
				h.many.set_instance_transform(k, n.transform * Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, 0.4 * sin(t * 3.0 + k * 2.0)) * Basis.from_scale(Vector3.ONE * maxf(sin(PI * u) * up * 1.15, 0.001)), p))
		3: _fly(h, n.to_global(h.who.position + Vector3(0.36, 1.02, 0.08) * 1.1), signf(n.position.x), out if gg > 0.3 else 0.0)
		4:
			var a := t * 0.55 + ph
			h.part.position = Vector3(cos(a) * 0.62, 1.78 + 0.16 * sin(t * 0.9), -sin(a) * 0.42)
			h.part.rotation = Vector3(0.18 * sin(a * 2.0), a + PI * 0.5, 0.12 * sin(t * 1.3))
			h.part.scale = Vector3.ONE * 0.92
		5: h.part.rotation.y = -0.30 - 0.55 * (0.5 + 0.5 * sin(t * 0.55 + ph)) - h.pop * 1.4
		6:
			var a := t * 0.9 + ph
			h.part.position = Vector3(cos(a) * 0.38, 1.12 + 0.12 * sin(t * 1.3), sin(a) * 0.38)
			h.part.rotation = Vector3(0, -a - PI * 0.5, 0.12 * sin(t * 2.6))
		7: h.own.rotation.z = 0.03 * sin(t * 1.1 + ph)


# ------------------------------------------------------------- 7  HALLUCINATION
func _mirage() -> void:
	# the same tower. It was standing on something, I am sure of it
	tower = Tower.new(20)
	tower.position = Vector3(SITE.x + 0.4, 2.4, SITE.z)
	tower.rotation = Vector3(0, 0, PI)
	tower.mat.set_shader_parameter("dream", 1.0)
	add_child(tower)
	var skin := ink("eef4d8")
	var hands := []
	for k: int in [5, 6, 7, 8, 9, 4]: hands.append(hand(k, skin))
	var mat := Mats.make("paint", {"duo": 1.0, "gloss": 0.8})
	for i in 11:
		var p := _side(i, 11, 4.4)
		p.x += signf(p.x) * 0.5
		p.y = randf_range(-1.6, 0.2)
		if absf(-p.z - 16.8) < 3.4: p.x += signf(p.x) * 1.5
		var d := _item(p, randf_range(1.35, 2.0), {"next": randf_range(0.5, 5.0), "m": hands, "which": i % 6, "left": -1.0 if i % 3 == 0 else 1.0})
		d.hand = _mi(hands[i % 6], mat, d.n)
	var tri := impossible(0.42, 0.34)
	var flat := Mats.make("paint", {"lit": 0.75, "gloss": 0.0})
	for p: Array in [[-9.6, 1.0, 27.0, 1.25], [10.2, 0.6, 12.6, 0.9], [-12.6, 0.0, 13.5, 1.05], [13.0, 0.0, 20.0, 0.8]]:
		var d := _item(Vector3(p[0], p[1], -p[2]), p[3], {"spin": randf_range(0.12, 0.25) * (1.0 if randf() < 0.5 else -1.0)})
		_mi(tri, flat, d.n)
	# whenever anybody asked for a clock, it was this one. It has thirteen hours
	var c := Geo.new()
	c.tint = ink("f4ffe0")
	c.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.96, 0.0), Vector2(0.94, 0.06), Vector2(0.001, 0.07)]), 40)
	c.tint = ink("ff2fae")
	c.torus(Vector3(0, 0.05, 0), 1.0, 0.085, 40, 8)
	c.tint = ink("171a08")
	for k in 13:
		var a := TAU * k / 13.0
		c.tube(PackedVector3Array([Vector3(sin(a) * 0.72, 0.09, -cos(a) * 0.72), Vector3(sin(a) * 0.85, 0.09, -cos(a) * 0.85)]), 0.032, 5)
	for h: Array in [[10.0 / 12.0 + 10.0 / 720.0, 0.46, 0.05], [10.0 / 60.0, 0.70, 0.038]]:
		var a: float = TAU * h[0]
		c.tube(PackedVector3Array([Vector3(-sin(a) * 0.12, 0.12, cos(a) * 0.12), Vector3(sin(a) * h[1], 0.12, -cos(a) * h[1])]), h[2], 6)
	c.sphere(Vector3(0, 0.12, 0), 0.075, 10, 6)
	var clock := c.commit()
	for p: Array in [[-10.4, 0.4, 7.4, 0.95], [-13.2, 1.0, 21.4, 0.7], [11.8, 0.3, 4.4, 0.85], [8.8, 0.6, 29.5, 0.6]]:
		var d := _item(Vector3(p[0], p[1], -p[2]), p[3], {"clock": true})
		_mi(clock, Mats.make("paint", {"lit": 0.35, "gloss": 0.3}), d.n)


# --------------------------------------------------------------- 9  SYCOPHANCY
func _theatre() -> void:
	# one face, thirty-six times, and it loves this
	var g := Geo.new()
	var z := func(x: float, y: float) -> float: return 0.40 * sqrt(maxf(1.0 - x * x / 0.4356 - y * y / 0.7225, 0.0))
	g.tint = ink("fff1e2")
	g.sphere(Vector3.ZERO, 1.0, 22, 14, Vector3(0.66, 0.85, 0.40))
	g.tint = ink("ff9a90")
	for s: float in [-1.0, 1.0]: g.sphere(Vector3(0.36 * s, -0.08, z.call(0.36, -0.08) - 0.015), 0.13, 10, 6, Vector3(1.0, 0.75, 0.30))
	g.tint = ink("3a0410")
	for s: float in [-1.0, 1.0]:
		var eye := PackedVector3Array()
		for k in 9:
			var a := lerpf(0.25, PI - 0.25, k / 8.0)
			var x := 0.255 * s + cos(a) * 0.145
			var y := 0.17 + sin(a) * 0.115
			eye.append(Vector3(x, y, z.call(x, y) + 0.015))
		g.tube(eye, 0.034, 4)
	# a smile with too much in it
	var up := []
	var lo := []
	for k in 13:
		var u := k / 12.0 * 2.0 - 1.0
		var x := u * 0.40
		var y0 := -0.22 + 0.05 * u * u
		var y1 := -0.52 + 0.33 * u * u
		up.append(g.vert(Vector3(x, y0, z.call(x, y0) + 0.02), Vector3.BACK))
		lo.append(g.vert(Vector3(x, y1, z.call(x, y1) + 0.02), Vector3.BACK))
	for k in 12: g.quad(up[k], up[k + 1], lo[k + 1], lo[k])
	g.tint = ink("ffffff")
	up = []; lo = []
	for k in 13:
		var u := k / 12.0 * 2.0 - 1.0
		var x := u * 0.345
		var y0 := -0.235 + 0.05 * u * u
		var y1 := -0.345 + 0.12 * u * u
		up.append(g.vert(Vector3(x, y0, z.call(x, y0) + 0.032), Vector3.BACK))
		lo.append(g.vert(Vector3(x, y1, z.call(x, y1) + 0.032), Vector3.BACK))
	for k in 12: g.quad(up[k], up[k + 1], lo[k + 1], lo[k])
	g.tint = ink("e8a72a")
	var from := g.v.size()
	g.torus(Vector3(0, 0.0, -0.02), 0.755, 0.045, 28, 4, Vector3.BACK)
	for q in range(from, g.v.size()): g.v[q].x *= 0.89; g.v[q].y *= 1.14
	var mask := g.commit()
	for s: float in [-1.0, 1.0]:
		for col in 2:
			for row in 9:
				seats.append([Vector3(s * (8.9 + col * 2.05 + (0.75 if row in [5, 6] and col == 0 else 0.0)), -1.7 + col * 1.25, -(1.8 + row * 2.75 + col * 1.3)), randf()])
	crowd = _many(mask, seats.size(), Mats.make("paint", {"gloss": 0.9, "lit": 0.55}))
	gloves = _many(hand(5, ink("ffffff"), 0.5, ink("e8a72a"), true), seats.size() * 2, Mats.make("paint", {"gloss": 0.5, "lit": 0.50}))
	# and roses, from people who are paid to throw them
	var r := Geo.new()
	for k in 15:
		var a := k * Layout.GOLDEN
		var u := k / 14.0
		r.tint = ink("8f0a20").lerp(ink("ff5a6e"), u)
		r.petal(Vector3(cos(a), 0, -sin(a)) * (0.05 + 0.06 * u), Vector2(cos(a), sin(a)), 0.16 + 0.26 * u, 0.30 + 0.16 * u, 1.35 - 1.0 * u, 0.10 - 0.05 * u, 0.6, 3, 3)
	mm = _many(r.commit(), 46, Mats.make("paint", {"gloss": 0.5, "lit": 0.40}))
	for i in 46 * 4: mm_seed.append(randf())


func _many(mesh: Mesh, n: int, mat: Material) -> MultiMesh:
	var q := MultiMesh.new()
	q.transform_format = MultiMesh.TRANSFORM_3D
	q.mesh = mesh
	q.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = q
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30, -12, -40), Vector3(60, 24, 60))
	add_child(mi)
	return q


# ---------------------------------------------------------------- 11  ABUNDANCE
const PLOTS := [Vector3(-10.9, -1.9, -3.6), Vector3(-11.1, -1.9, -9.7), Vector3(-11.4, -1.8, -15.9), Vector3(-10.6, -1.6, -22.6), Vector3(12.0, -1.8, -15.9), Vector3(11.5, -1.9, -9.6), Vector3(11.2, -1.9, -3.4)]

func _plenty() -> void:
	tower = Tower.new(30)
	tower.position = SITE + Vector3(0.2, 0.2, -1.5)
	tower.mat.set_shader_parameter("green", 1.0)
	tower.mat.set_shader_parameter("light", 1.0)
	add_child(tower)
	var mat := Mats.make("paint", {"gloss": 0.2})
	for i in 7:
		var n := Node3D.new()
		add_child(n)
		n.position = PLOTS[i]
		n.rotation.y = [0.45, 0.35, 0.30, 0.25, -0.35, -0.40, -0.45][i]
		var h := {"n": n, "goal": [0.0, 0.0, 0.0], "has": [0.0, 0.0, 0.0], "pop": 0.0, "ph": randf() * TAU}
		_hill(n, mat, i)
		var g := Geo.new()
		var glow := Geo.new()
		_house(i, g, glow)
		_mi(g.commit(), mat, n)
		h.glow = Mats.make("emit", {"tint": Color(1.0, 0.72, 0.30, 1.0), "power": 0.0})
		_mi(glow.commit(), h.glow, n)
		h.garden = _mi(_flowers(i), mat, n)
		h.bread = _supper(n, mat, i)
		h.who = _somebody(n, i)
		h.kite = _kite(i)
		homes.append(h)


func _hill(n: Node3D, mat: Material, i: int) -> void:
	var g := Geo.new()
	# terraces, all the way down: each has a wall, and something growing on it
	var steps := [[2.45, -0.02], [2.72, -0.42], [2.96, -0.90], [3.18, -1.46], [3.38, -2.10], [3.56, -2.84], [3.72, -3.70], [3.86, -4.80], [3.98, -9.0]]
	for q in range(steps.size() - 1, -1, -1):
		var r1: float = steps[q][0]
		var y1: float = steps[q][1]
		var y0: float = steps[q + 1][1] if q < steps.size() - 1 else -9.0
		var r0: float = steps[q - 1][0] - 0.05 if q > 0 else 0.001
		if y1 > y0:
			g.tint = ink("4a7f35").lerp(ink("2f6a3a"), q / 9.0)
			g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r1 + 0.04, y0), Vector2(r1, y1 - 0.04), Vector2(r1 - 0.03, y1)]), 34)
		g.tint = [ink("8fce4c"), ink("e6cf55"), ink("79c24a"), ink("a9d85a"), ink("e0b548"), ink("6fbf55"), ink("c9d85a"), ink("7fc850"), ink("6fbf55")][(q + (i if q > 0 else 0)) % 9] if q > 0 else ink("93d350")
		g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r1 - 0.03, y1), Vector2(r0, y1 + 0.02)]), 34)
	for k in g.v.size():
		var p := g.v[k]
		var a := atan2(p.z, p.x)
		var r := 1.0 + 0.07 * sin(a * 3.0 + i) + 0.05 * sin(a * 7.0 + i * 2.0)
		g.v[k] = Vector3(p.x * r, p.y, p.z * r)
	# a path from the door to the edge of it
	g.tint = ink("f0dba6")
	var a0 := []
	var b0 := []
	for k in 9:
		var u := k / 8.0
		var c := Vector3(0.12 * sin(u * 5.0 + i), 0.0, 0.7 + u * 1.75)
		c.y = 0.045 - 0.62 * pow(clampf((c.z - 1.2) / 1.25, 0.0, 1.0), 2.0)
		a0.append(g.vert(c - Vector3(0.17, 0, 0), Vector3.UP))
		b0.append(g.vert(c + Vector3(0.17, 0, 0), Vector3.UP))
	for k in 8: g.quad(a0[k], b0[k], b0[k + 1], a0[k + 1])
	_mi(g.commit(), mat, n)


## seven, and none of them is the normal one
func _house(i: int, g: Geo, w: Geo) -> void:
	match i:
		0:  # white walls and a blue dome, by some sea
			g.tint = ink("fffaf0")
			box(g, Vector3(0, 0, 0), Vector3(1.5, 1.05, 1.2))
			box(g, Vector3(-0.95, 0, 0.1), Vector3(0.7, 0.70, 0.9))
			g.tint = ink("2f7fd0")
			g.lathe(Vector3(0.15, 1.05, 0), PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.47, 0.20), Vector2(0.34, 0.40), Vector2(0.12, 0.52), Vector2(0.001, 0.54)]), 22)
			box(g, Vector3(0.45, 0, 0.61), Vector3(0.30, 0.62, 0.03))
			g.tint = ink("ffd23a")
			g.sphere(Vector3(0.15, 1.64, 0), 0.06, 8, 6)
			pane(w, Vector3(-0.15, 0.38, 0.612), 0.30, 0.34)
			pane(w, Vector3(-0.95, 0.28, 0.562), 0.24, 0.26)
		1:  # felt, on a plain with a lot of wind
			g.tint = ink("fbf2df")
			g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.0, 0.0), Vector2(1.03, 0.40), Vector2(1.0, 0.78)]), 28)
			g.lathe(Vector3(0, 0.78, 0), PackedVector2Array([Vector2(1.10, 0.0), Vector2(0.62, 0.36), Vector2(0.22, 0.52)]), 28)
			g.tint = ink("e2572b")
			g.lathe(Vector3(0, 0.62, 0), PackedVector2Array([Vector2(1.03, 0.0), Vector2(1.035, 0.07), Vector2(1.02, 0.13)]), 28)
			g.lathe(Vector3(0, 1.28, 0), PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.24, 0.06), Vector2(0.001, 0.08)]), 16)
			box(g, Vector3(0, 0, 0.98), Vector3(0.42, 0.62, 0.10))
			for k: float in [-0.62, 0.62]: pane(w, Vector3(sin(k) * 1.045, 0.24, cos(k) * 1.045), 0.24, 0.26, k)
		2:  # on legs, because of the river
			g.tint = ink("8a5a34")
			for x: float in [-0.62, 0.0, 0.62]:
				for z: float in [-0.45, 0.45]: g.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x * 0.94, 0.62, z * 0.94)]), 0.045, 6)
			box(g, Vector3(0, 0.58, 0.12), Vector3(1.75, 0.08, 1.45))
			g.tint = ink("c98a4a")
			box(g, Vector3(0, 0.66, -0.05), Vector3(1.35, 0.62, 0.95))
			g.tint = ink("d9b24a")
			gable(g, Vector3(0, 1.24, -0.05), Vector3(1.95, 0.86, 1.65))
			g.tint = ink("8a5a34")
			for k in 6: box(g, Vector3(0.62, 0.58 - 0.1 * k, 0.90 + 0.09 * k), Vector3(0.34, 0.05, 0.10))
			for x: float in [-0.32, 0.28]: pane(w, Vector3(x, 0.84, 0.432), 0.26, 0.28)
		3:  # everybody's: four floors, and washing on the roof
			g.tint = ink("f3b7a0")
			box(g, Vector3(0, 0, 0), Vector3(1.35, 2.05, 1.0))
			g.tint = ink("fff6e6")
			for k in 4: box(g, Vector3(0, 0.49 + 0.5 * k, 0.0), Vector3(1.42, 0.05, 1.07))
			g.tint = ink("d2563f")
			g.lathe(Vector3(0.38, 2.05, -0.2), PackedVector2Array([Vector2(0.18, 0.0), Vector2(0.18, 0.30), Vector2(0.001, 0.42)]), 14)
			for k in 4:
				g.tint = [ink("ffd23a"), ink("ffffff"), ink("4aa0e0"), ink("ff7a4a")][k]
				pane(g, Vector3(-0.50 + 0.21 * k, 2.12, 0.30), 0.17, 0.22)
			for f in 4:
				for k in 3:
					if (f * 3 + k) % 5 != 3: pane(w, Vector3(-0.42 + 0.42 * k, 0.12 + 0.5 * f, 0.512), 0.22, 0.27)
		4:  # clay and thatch
			g.tint = ink("cf7a45")
			g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.86, 0.0), Vector2(0.84, 0.85)]), 26)
			g.tint = ink("fff1d0")
			g.lathe(Vector3(0, 0.30, 0), PackedVector2Array([Vector2(0.862, 0.0), Vector2(0.858, 0.12)]), 26)
			g.tint = ink("c99a3a")
			for k in 3: g.lathe(Vector3(0, 0.74 + 0.36 * k, 0), PackedVector2Array([Vector2(1.22 - 0.36 * k, 0.0), Vector2(1.16 - 0.36 * k, 0.06), Vector2(0.72 - 0.36 * k if k < 2 else 0.001, 0.44)]), 26)
			g.tint = ink("5a2f1c")
			box(g, Vector3(0, 0, 0.82), Vector3(0.36, 0.62, 0.08))
			for k: float in [-0.75, 0.75]: pane(w, Vector3(sin(k) * 0.862, 0.44, cos(k) * 0.862), 0.22, 0.22, k)
		5:  # bricks, a chimney, rain most days
			g.tint = ink("b8452f")
			box(g, Vector3(0, 0, 0), Vector3(1.55, 0.95, 1.05))
			box(g, Vector3(0.52, 0.9, -0.12), Vector3(0.24, 0.95, 0.24))
			g.tint = ink("4d5a78")
			gable(g, Vector3(0, 0.93, 0), Vector3(1.80, 0.72, 1.40))
			g.tint = ink("fff6e6")
			box(g, Vector3(0.52, 1.82, -0.12), Vector3(0.31, 0.07, 0.31))
			g.tint = ink("2d8a5a")
			box(g, Vector3(0.0, 0, 0.53), Vector3(0.30, 0.62, 0.04))
			for x: float in [-0.48, 0.48]: pane(w, Vector3(x, 0.34, 0.532), 0.32, 0.34)
		6:  # wherever they happen to be this year
			g.tint = ink("fffaf0")
			g.sphere(Vector3(0, 0.80, 0), 1.0, 24, 14, Vector3(1.0, 0.56, 0.56))
			g.tint = ink("ff7a4a")
			g.torus(Vector3(0, 0.80, 0), 0.985, 0.05, 30, 6)
			for q in range(g.v.size() - 31 * 7, g.v.size()): g.v[q].z *= 0.57
			g.tint = ink("2b2b33")
			for s: float in [-1.0, 1.0]: g.torus(Vector3(0.30 * s, 0.24, 0.40), 0.17, 0.07, 18, 7, Vector3.BACK)
			g.tint = ink("9aa3b0")
			g.tube(PackedVector3Array([Vector3(0.9, 0.55, 0), Vector3(1.4, 0.18, 0)]), 0.04, 6)
			g.tint = ink("4aa0e0")
			box(g, Vector3(-0.42, 0.42, 0.50), Vector3(0.30, 0.60, 0.06))
			for x: float in [0.0, 0.40]: pane(w, Vector3(x, 0.80, 0.565 - 0.10 * x), 0.28, 0.24, 0.25 * x)


func _flowers(i: int) -> Mesh:
	var g := Geo.new()
	for k in 46:
		var a := randf_range(-2.6, 2.6) + PI * 0.5
		var r := randf_range(1.25, 2.3)
		var y := 0.02 - 0.30 * pow(clampf((r - 1.2) / 1.1, 0.0, 1.0), 2.0)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		g.tint = ink("4f9a3a")
		g.tube(PackedVector3Array([p, p + Vector3(0, 0.16, 0)]), 0.018, 4, 1.0, false)
		g.tint = [ink("ff5a6e"), ink("ffd23a"), ink("ffffff"), ink("8a6cf0"), ink("ff9a3a")][(k + i) % 5]
		g.sphere(p + Vector3(0, 0.19, 0), randf_range(0.065, 0.11), 7, 5, Vector3(1, 0.7, 1))
	return g.commit()


## a table outside, a tree with something on it
func _supper(n: Node3D, mat: Material, i: int) -> Node3D:
	var d := Node3D.new()
	n.add_child(d)
	var side := 1.0 if i % 2 == 0 else -1.0
	var g := Geo.new()
	g.tint = ink("a86a3a")
	g.lathe(Vector3(1.05 * side, 0, 1.15), PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.06, 0.26), Vector2(0.44, 0.28), Vector2(0.44, 0.33), Vector2(0.001, 0.34)]), 18)
	for k in 5:
		var a := TAU * k / 5.0
		g.tint = ink("e8a04a").lerp(ink("b8642a"), 0.5 * (k % 2))
		g.sphere(Vector3(1.05 * side + cos(a) * 0.23, 0.41, 1.15 + sin(a) * 0.23), 0.13, 10, 7, Vector3(1.25, 0.72, 0.85))
	g.tint = ink("8a5a34")
	g.tube(PackedVector3Array([Vector3(-1.45 * side, -0.1, 0.35), Vector3(-1.42 * side, 0.55, 0.35)]), 0.07, 7)
	for k in 6:
		var a := TAU * k / 6.0
		g.tint = ink("3f9a45").lerp(ink("86c94a"), 0.5 * (k % 3))
		g.sphere(Vector3(-1.42 * side + cos(a) * 0.26, 0.92 + 0.14 * (k % 2), 0.35 + sin(a) * 0.26), 0.36, 12, 8)
	for k in 11:
		var a := k * Layout.GOLDEN
		var y := 1.35 - 0.075 * k
		var r := 0.60 * sqrt(maxf(1.0 - pow((y - 0.95) / 0.62, 2.0), 0.05))
		g.tint = ink("ff4a3a") if i % 2 == 0 else ink("ffb02a")
		g.sphere(Vector3(-1.42 * side + cos(a) * r, y, 0.35 + sin(a) * r), 0.075, 8, 6)
	_mi(g.commit(), mat, d)
	return d


func _somebody(n: Node3D, i: int) -> Node3D:
	var d := Node3D.new()
	d.position = Vector3(0.42 if i % 2 == 0 else -0.42, 0.02, 1.55)
	n.add_child(d)
	var g := Geo.new()
	g.tint = [ink("ff7a4a"), ink("4a6fe0"), ink("ffd23a"), ink("d2408a"), ink("fffaf0"), ink("2d8a5a"), ink("8a6cf0")][i]
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.17, 0.32), Vector2(0.09, 0.52), Vector2(0.001, 0.56)]), 14)
	g.tint = [ink("f0c8a0"), ink("d8a070"), ink("8a5634"), ink("5a3420"), ink("6e4226"), ink("f4d4b4"), ink("b87a4c")][i]
	g.sphere(Vector3(0, 0.66, 0), 0.125, 12, 9)
	for s: float in [-1.0, 1.0]: g.tube(PackedVector3Array([Vector3(0.10 * s, 0.44, 0), Vector3(0.24 * s, 0.62, 0.04), Vector3(0.27 * s, 0.82, 0.06)]), 0.035, 6)
	g.tint = [ink("3a2a20"), ink("1a1414"), ink("141014"), ink("141014"), ink("e2572b"), ink("b8642a"), ink("1a1414")][i]
	g.sphere(Vector3(0, 0.70, -0.025), 0.13, 12, 8, Vector3(1.02, 0.92, 1.0))
	_mi(g.commit(), Mats.make("paint", {"gloss": 0.2, "lit": 0.1}), d)
	return d


func _kite(i: int) -> Array:
	var g := Geo.new()
	var c := [ink("ff7a4a"), ink("ffd23a"), ink("4aa0e0"), ink("fffaf0"), ink("d2408a"), ink("8a6cf0"), ink("ff4a3a")]
	var pts := [Vector3(0, 0.62, 0), Vector3(0.42, 0.10, 0.05), Vector3(0, -0.70, 0), Vector3(-0.42, 0.10, 0.05)]
	for k in 4:
		g.tint = c[(i + k % 2 * 3) % 7]
		g.tri(g.vert(Vector3(0, 0.10, 0.10), Vector3.BACK), g.vert(pts[k], Vector3.BACK), g.vert(pts[(k + 1) % 4], Vector3.BACK))
	for k in 5:
		g.tint = c[(i + k) % 7]
		var y := -0.86 - 0.22 * k
		var x := 0.09 * sin(k * 1.4)
		for s: float in [-1.0, 1.0]: g.tri(g.vert(Vector3(x, y, 0), Vector3.BACK), g.vert(Vector3(x + 0.13 * s, y + 0.07, 0), Vector3.BACK), g.vert(Vector3(x + 0.13 * s, y - 0.07, 0), Vector3.BACK))
	var k := _mi(g.commit(), Mats.make("paint", {"lit": 0.25, "gloss": 0.2}), self)
	var s := Geo.new()
	s.tint = ink("fffaf0")
	s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 1)]), 0.012, 4, 1.0, false)
	return [k, _mi(s.commit(), Mats.make("paint", {"lit": 0.3}), self)]


# -------------------------------------------------------------------- the frame
func _place(delta: float, beat := 0.0) -> void:
	var gg := smoothstep(0.0, 1.0, grow)
	match level:
		Levels.BABEL:
			for i in homes.size(): _go_home(homes[i], i, delta, beat, gg)
		Levels.HALLUCINATION:
			have = Tower.STOREYS
			tower.built = have
			tower.position = Vector3(_site().x + 0.4, 2.9 + 0.35 * sin(t * 0.31) + (1.0 - gg) * 12.0, SITE.z)
			tower.rotation.y = 0.10 * sin(t * 0.17)
			# it comes and goes, and it is always more certain than you are
			tower.mat.set_shader_parameter("seen", clampf(0.88 + 0.42 * sin(t * 0.7) * sin(t * 0.43 + 1.0), 0.45, 1.0) * gg)
			tower.update(delta)
			for d: Dictionary in items: _dream(d, delta, gg)
		Levels.SYCOPHANCY: _applaud(delta, beat, gg)
		Levels.ABUNDANCE:
			have = Tower.STOREYS
			tower.built = have
			tower.position = _site() + Vector3(0.2, 0.2 - (1.0 - gg) * 10.0, -1.5)
			tower.update(delta)
			for i in homes.size(): _live_in(homes[i], i, delta, beat, gg)


func _site() -> Vector3:
	return SITE.lerp(Vector3(7.9, SITE.y, -25.0), thin)


## where a house is. Held upright, two of them move up to where they can be seen
func _plot(i: int) -> Vector3:
	var p: Vector3 = PLOTS[i]
	if i == 3: return p.lerp(Vector3(-7.9, -2.4, -25.4), thin)
	return Vector3(p.x * lerpf(1.0, 0.82, thin), p.y, p.z)


func _dream(d: Dictionary, delta: float, gg: float) -> void:
	var p: Vector3 = d.p
	var s: float = d.s
	p.y += 0.18 * sin(t * 0.6 + d.ph) - (1.0 - gg) * 5.0
	var b := Basis(Vector3.RIGHT, -0.76)
	if d.has("hand"):
		d.next -= delta
		if d.next <= 0.0:
			# nobody saw that
			d.next = randf_range(1.6, 6.0)
			d.which = (d.which + 1 + randi() % 5) % 6
			d.hand.mesh = d.m[d.which]
			d.k = 1.0
		d.k = maxf(d.k - delta * 5.0, 0.0)
		b = Basis(Vector3.RIGHT, -0.50) * Basis(Vector3.BACK, 0.20 * sin(t * 0.9 + d.ph)) * Basis(Vector3.UP, 0.35 * sin(t * 0.5 + d.ph * 2.0))
		b = b * Basis.from_scale(Vector3(d.left * (1.0 + 0.12 * d.k), 1.0 - 0.08 * d.k, 1.0))
	elif d.has("clock"):
		b = Basis(Vector3.RIGHT, 0.80) * Basis(Vector3.BACK, 0.12 * sin(t * 0.4 + d.ph))
		s *= 1.0 + 0.03 * sin(t * 6.2832 * 1.0 + d.ph)
	else:
		b = b * Basis(Vector3.BACK, t * d.spin + d.ph)
	d.n.transform = Transform3D(b * Basis.from_scale(Vector3.ONE * maxf(s * gg, 0.001)), p)


func _applaud(delta: float, beat: float, gg: float) -> void:
	if gust > 0.0: _clap = 1.6
	gust = 0.0
	_clap = maxf(_clap - delta, 0.0)
	have = move_toward(have, rise, delta * 0.4)
	var on := smoothstep(0.0, 0.25, _clap)
	var n := seats.size()
	for i in n:
		var c: Array = seats[i]
		var p: Vector3 = c[0]
		# they leave one at a time, as the mistakes do. Nobody says goodbye
		var here := 1.0 - smoothstep(0.0, 0.10, have * 1.08 - 0.02 - fposmod(i * 0.618, 1.0) * 0.98)
		here = clampf(here, 0.0, 1.0) * gg
		var nod := 0.10 * sin(t * 1.4) + 0.24 * beat + 0.10 * on * sin(t * 26.0)
		p.y += 0.16 * absf(sin(t * 2.0)) * on - (1.0 - here) * 6.0
		var turn := -signf(p.x) * 0.30
		var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -0.62 + nod)
		var s := maxf(here, 0.001) * 1.12
		crowd.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3.ONE * s), p))
		var wide := 0.62 - 0.40 * on * (0.5 + 0.5 * cos(t * 30.0 + c[1] * 0.8))
		for q in 2:
			var e := -1.0 if q == 0 else 1.0
			var hb := b * Basis(Vector3.UP, -e * (0.5 + 0.8 * on)) * Basis(Vector3.BACK, -e * 0.30 * (1.0 - on))
			var hp := p + b * Vector3(e * wide * 1.15, -1.02 + 0.22 * on, 0.55)
			gloves.set_instance_transform(i * 2 + q, Transform3D(hb * Basis.from_scale(Vector3(e, 1, 1) * s * 0.46), hp))
	for i in mm.instance_count:
		var a := mm_seed[i * 4]
		var k := mm_seed[i * 4 + 1]
		var e := mm_seed[i * 4 + 2]
		var side := -1.0 if i % 2 == 0 else 1.0
		var u := fposmod(a + t * (0.05 + 0.05 * k), 1.0)
		var p := Vector3(side * (7.9 + 4.6 * e) + 0.6 * sin(t * 0.7 + k * 9.0), lerpf(9.0, -7.0, u), -lerpf(0.0, 26.0, k))
		var here := clampf(1.0 - have * 1.3 + 0.2 * e, 0.0, 1.0) * gg
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(a - 0.5, 0.7, e - 0.5).normalized(), t * (0.6 + k) + a * 9.0) * Basis.from_scale(Vector3.ONE * maxf(here * (0.75 + 0.5 * e), 0.001)), p))


func _live_in(h: Dictionary, i: int, delta: float, beat: float, gg: float) -> void:
	for k in 3: h.has[k] = move_toward(h.has[k], h.goal[k], delta * 1.4)
	h.pop = maxf(h.pop - delta * 1.6, 0.0)
	var n: Node3D = h.n
	n.position = _plot(i) + Vector3(0, -(1.0 - gg) * 7.0 + 0.05 * sin(t * 0.5 + h.ph), 0)
	var sq: float = 0.10 * sin(h.pop * PI * 3.0) * h.pop
	n.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq) * maxf(gg, 0.001)
	var lit: float = h.has[0]
	h.glow.set_shader_parameter("power", 0.03 + lit * (1.05 + 0.10 * sin(t * 3.1 + h.ph) + 0.15 * beat) + h.pop * 1.5)
	var spring := func(x: float) -> float: return maxf(1.0 - pow(1.0 - x, 3.0) * cos(x * 7.0), 0.001) if x > 0.0 else 0.001
	h.garden.scale = Vector3(1.0, spring.call(lit), 1.0) if lit > 0.02 else Vector3.ONE * 0.001
	h.bread.scale = Vector3.ONE * spring.call(h.has[1])
	# whoever has been given time goes outside and does nothing useful with it
	var free: float = h.has[2]
	var hop := absf(sin(t * 3.0 + h.ph)) * 0.10
	h.who.scale = Vector3.ONE * spring.call(free)
	h.who.position.y = 0.02 + hop * free
	h.who.rotation.y = 0.5 * sin(t * 0.8 + h.ph)
	_fly(h, n.to_global(h.who.position + Vector3(0, 0.80, 0.05)), signf(PLOTS[i].x), free if gg > 0.3 else 0.0)


## a kite, and the string from it to somebody's hand
func _fly(h: Dictionary, hand_: Vector3, s: float, free: float) -> void:
	var kite: MeshInstance3D = h.kite[0]
	var line: MeshInstance3D = h.kite[1]
	kite.visible = free > 0.02
	line.visible = kite.visible
	if not kite.visible: return
	var air := hand_ + Vector3(s * (0.6 + 0.5 * sin(t * 0.45 + h.ph)) + 0.5 * sin(t * 0.9 + h.ph), 3.0 + 0.4 * sin(t * 0.7 + h.ph * 2.0), -1.6) * smoothstep(0.0, 1.0, free)
	kite.global_transform = Transform3D(Basis(Vector3.RIGHT, -0.55) * Basis(Vector3.BACK, 0.30 * sin(t * 1.1 + h.ph)) * Basis.from_scale(Vector3.ONE * 1.05 * free), air)
	var d := air - hand_
	if d.length() > 0.05: line.global_transform = Transform3D(Basis.looking_at(-d.normalized(), Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, d.length())), hand_)
