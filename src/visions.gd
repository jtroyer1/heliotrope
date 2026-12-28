class_name Visions
extends WorldProps
## Seven houses with the lights on, for the hour in which there is enough (ABUNDANCE), and
## what the desert and the galaxy need to build theirs.

const SITE := Vector3(11.3, -9.6, -25.5)       # what grew out of the tower stands here in the end

var tower: Tower
var homes: Array = []


func setup(l: int) -> void:
	level = l
	seed(Levels.DATA[l].dice)
	if l == Levels.ABUNDANCE: _plenty()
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
	if level != Levels.ABUNDANCE: return
	var gg := smoothstep(0.0, 1.0, grow)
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
