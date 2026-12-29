class_name Visions
extends WorldProps
## What several hours need to build their things with: a box, a hand with as many fingers as
## you like, and a shape that cannot be made.


static func ink(hex: String) -> Color:
	return Color(hex).srgb_to_linear()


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
