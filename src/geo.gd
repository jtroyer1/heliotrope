class_name Geo
extends RefCounted
## A tiny mesh kitchen. Every solid thing in the game is cooked here from
## profiles, paths and formulas; there are no imported models.
##
## Table space (x, y up-table, z height) becomes world space (x, z, -y).

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var col := PackedColorArray()
var idx := PackedInt32Array()
var tint := Color.WHITE
var runs: Array = []           # rings of thin wire: [first vertex, how many, the way it goes, as long as it is thick]
var span := Vector2.ZERO       # for things that grow: when the two ends of this are born, 0 .. 1 (it goes into the colour's alpha)


static func w3(p: Vector2, h := 0.0) -> Vector3:
	return Vector3(p.x, h, -p.y)


func vert(p: Vector3, nn: Vector3, u := Vector2.ZERO, u2 := Vector2.ZERO) -> int:
	v.append(p); n.append(nn); uv.append(u); uv2.append(u2); col.append(tint)
	return v.size() - 1


## (nearly 1 is the last thing before it is finished, and 1 is anything that does not grow at all)
func _born(u: float) -> void:
	if span != Vector2.ZERO: tint.a = minf(lerpf(span.x, span.y, u), 0.99)


## everything from here on is a part of something that grows, from this moment to that one
func born(from: float, to: float) -> void:
	span = Vector2(maxf(from, 0.004), maxf(to, 0.004))
	tint.a = minf(span.x, 0.99)


func tri(a: int, b: int, c: int) -> void:
	var f := (v[b] - v[a]).cross(v[c] - v[a])
	if f.dot(n[a] + n[b] + n[c]) > 0.0:
		idx.append(a); idx.append(c); idx.append(b)
	else:
		idx.append(a); idx.append(b); idx.append(c)


func quad(a: int, b: int, c: int, d: int) -> void:
	tri(a, b, c)
	tri(a, c, d)


func commit(mat: Material = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var more := 0
	if not runs.is_empty():
		var way := PackedFloat32Array()
		way.resize(v.size() * 4)
		for q: Array in runs:
			var d: Vector3 = q[2]
			for i in range(int(q[0]) * 4, (int(q[0]) + int(q[1])) * 4, 4):
				way[i] = d.x; way[i + 1] = d.y; way[i + 2] = d.z
		arr[Mesh.ARRAY_CUSTOM0] = way
		more = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, more)
	if mat != null:
		m.surface_set_material(0, mat)
	return m


## A wall that follows a polyline: rounded ends, bevelled lit top edge.
func wall(pts: PackedVector2Array, r: float, h: float, base := 0.0, bev := 0.04) -> void:
	var c := pts.size()
	if c < 2:
		return
	bev = minf(bev, r * 0.6)
	var lft := []      # [point, outward normal]
	var rgt := []
	for i in c:
		var d0 := (pts[i] - pts[maxi(i - 1, 0)]).normalized()
		var d1 := (pts[mini(i + 1, c - 1)] - pts[i]).normalized()
		if i == 0: d0 = d1
		if i == c - 1: d1 = d0
		var t := (d0 + d1).normalized()
		var nn := Vector2(-t.y, t.x)
		var k := 1.0 / maxf(nn.dot(Vector2(-d1.y, d1.x)), 0.5)
		lft.append([pts[i], nn, k])
		rgt.append([pts[i], -nn, k])
	var loop := []
	loop.append_array(lft)
	var end: Vector2 = pts[c - 1]
	var en: Vector2 = lft[c - 1][1]
	for i in range(1, 6):
		loop.append([end, en.rotated(-PI * i / 6.0), 1.0])
	for i in range(c - 1, -1, -1):
		loop.append(rgt[i])
	var sn: Vector2 = rgt[0][1]
	for i in range(1, 6):
		loop.append([pts[0], sn.rotated(-PI * i / 6.0), 1.0])
	var m := loop.size()
	var ring := []
	for lv in 4:
		var row := []
		for j in m:
			var p: Vector2 = loop[j][0]
			var nn: Vector2 = loop[j][1]
			var off := (r if lv < 2 else r - bev) * float(loop[j][2])
			var y: float = [base, base + h - bev, base + h, base + h][lv]
			var nor: Vector3 = [w3(nn, 0.0), w3(nn, 0.4).normalized(), w3(nn * 0.5, 1.0).normalized(), Vector3.UP][lv]
			row.append(vert(w3(p + nn * off, y), nor, Vector2(float(j) / m, y), Vector2([0.0, 0.0, 1.0, 0.22][lv], 0)))
		ring.append(row)
	for lv in 2:
		for j in m:
			var j2 := (j + 1) % m
			quad(ring[lv][j], ring[lv][j2], ring[lv + 1][j2], ring[lv + 1][j])
	# top
	var top: Array = ring[3]
	var ci := []
	for i in c:
		ci.append(vert(w3(pts[i], base + h), Vector3.UP, Vector2.ZERO, Vector2(0.22, 0)))
	for i in c - 1:
		quad(top[i], top[i + 1], ci[i + 1], ci[i])
		var ra := c + 5 + (c - 1 - i)
		quad(top[ra], top[ra - 1], ci[i + 1], ci[i])
	for i in 6:
		tri(ci[c - 1], top[c - 1 + i], top[c + i])
		tri(ci[0], top[(2 * c + 4 + i) % m], top[(2 * c + 5 + i) % m])


## Surface of revolution. profile: (radius, height) from bottom to top.
func lathe(at: Vector3, profile: PackedVector2Array, segs := 24, squash := 1.0, ribs := 0, rib_amp := 0.0) -> void:
	var m := profile.size()
	var rows := []
	for i in m:
		_born(float(i) / (m - 1))
		var p := profile[i]
		var a := profile[maxi(i - 1, 0)]
		var b := profile[mini(i + 1, m - 1)]
		var t := (b - a)
		var nn := Vector2(t.y, -t.x).normalized()
		if nn == Vector2.ZERO: nn = Vector2.RIGHT
		var row := []
		for j in segs + 1:
			var ang := TAU * j / segs
			var rr := p.x * (1.0 + (rib_amp * absf(sin(ang * ribs * 0.5)) if ribs > 0 else 0.0))
			row.append(vert(at + Vector3(cos(ang) * rr, p.y, sin(ang) * rr * squash), Vector3(cos(ang) * nn.x, nn.y, sin(ang) * nn.x), Vector2(float(j) / segs, float(i) / (m - 1)), Vector2.ZERO))
		rows.append(row)
	for i in m - 1:
		for j in segs:
			quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])


## Turn whatever was cooked since `from` and set it down somewhere else.
func place(t: Transform3D, from := 0) -> void:
	for i in range(from, v.size()):
		v[i] = t * v[i]
		n[i] = (t.basis * n[i]).normalized()
	for q: Array in runs:
		if int(q[0]) >= from: q[2] = t.basis * (q[2] as Vector3)


## Which points of a path it cannot do without: leave out the others and it strays from
## where it went by no more than `off`. (A wire that runs straight needs two)
static func _bends(pts: PackedVector3Array, off: float) -> PackedInt32Array:
	var keep := PackedByteArray()
	keep.resize(pts.size())
	keep[0] = 1
	keep[-1] = 1
	var todo := [Vector2i(0, pts.size() - 1)]
	while not todo.is_empty():
		var s: Vector2i = todo.pop_back()
		var far := off
		var at := -1
		for i in range(s.x + 1, s.y):
			var d := pts[i].distance_to(Geometry3D.get_closest_point_to_segment(pts[i], pts[s.x], pts[s.y]))
			if d > far: far = d; at = i
		if at > 0:
			keep[at] = 1
			todo.append(Vector2i(s.x, at)); todo.append(Vector2i(at, s.y))
	var out := PackedInt32Array()
	for i in keep.size(): if keep[i] == 1: out.append(i)
	return out


## Round tube along world-space points.
func tube(pts: PackedVector3Array, r: float, segs := 8, taper := 1.0, caps := true) -> void:
	var c := pts.size()
	if c < 2:
		return
	var up := Vector3.UP
	var rows := []
	for i: int in _bends(pts, r * 0.05):
		var t := (pts[mini(i + 1, c - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var s := t.cross(up)
		if s.length() < 0.05:
			s = t.cross(Vector3.RIGHT)
		s = s.normalized()
		var u := s.cross(t).normalized()
		up = u
		var rr := r * lerpf(1.0, taper, float(i) / (c - 1))
		var row := []
		_born(float(i) / (c - 1))
		if r < 0.07: runs.append([v.size(), segs + 1, t * rr])
		for j in segs + 1:
			var a := TAU * j / segs
			var nn := s * cos(a) + u * sin(a)
			row.append(vert(pts[i] + nn * rr, nn, Vector2(float(j) / segs, float(i) / (c - 1)), Vector2(0.25, 0)))
		rows.append(row)
	for i in rows.size() - 1:
		for j in segs:
			quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])
	if caps:
		for e in 2:
			var i: int = 0 if e == 0 else c - 1
			_born(float(e))
			var t := (pts[1] - pts[0]).normalized() * -1.0 if e == 0 else (pts[c - 1] - pts[c - 2]).normalized()
			var ce := vert(pts[i], t)
			var ring := []
			for j in segs + 1:
				ring.append(vert(v[rows[0 if e == 0 else -1][j]], t))
			for j in segs:
				tri(ce, ring[j], ring[j + 1])


## Convex-ish polygon pushed up into a slab with a bevel.
func slab(poly: PackedVector2Array, base: float, h: float, bev := 0.03, side := true) -> void:
	var m := poly.size()
	var ctr := Vector2.ZERO
	for p in poly: ctr += p / m
	var area := 0.0
	for i in m:
		area += poly[i].cross(poly[(i + 1) % m])
	var sg := 1.0 if area > 0.0 else -1.0
	var nor := []
	for i in m:
		var a := (poly[i] - poly[(i + m - 1) % m]).normalized()
		var b := (poly[(i + 1) % m] - poly[i]).normalized()
		nor.append((Vector2(a.y, -a.x) + Vector2(b.y, -b.x)).normalized() * sg)
	var r0 := []; var r1 := []; var r2 := []; var r3 := []
	for i in m:
		var nn: Vector2 = nor[i]
		r0.append(vert(w3(poly[i], base), w3(nn), Vector2(float(i) / m, 0)))
		r1.append(vert(w3(poly[i], base + h - bev), w3(nn, 0.3).normalized(), Vector2(float(i) / m, 0.5)))
		r2.append(vert(w3(poly[i] - nn * bev, base + h), w3(nn * 0.5, 1.0).normalized(), Vector2(float(i) / m, 1), Vector2(1, 0)))
		r3.append(vert(w3(poly[i] - nn * bev, base + h), Vector3.UP, poly[i], Vector2(0.2, 0)))
	for i in m:
		var j := (i + 1) % m
		if side:
			quad(r0[i], r0[j], r1[j], r1[i])
		quad(r1[i], r1[j], r2[j], r2[i])
	var tr := Geometry2D.triangulate_polygon(poly)
	for i in range(0, tr.size(), 3):
		tri(r3[tr[i]], r3[tr[i + 1]], r3[tr[i + 2]])


func sphere(at: Vector3, r: float, segs := 20, rings := 12, sq := Vector3.ONE) -> void:
	var rows := []
	for i in rings + 1:
		var ph := PI * i / rings
		var row := []
		for j in segs + 1:
			var th := TAU * j / segs
			var d := Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th))
			row.append(vert(at + d * r * sq, (d / sq).normalized(), Vector2(float(j) / segs, float(i) / rings)))
		rows.append(row)
	for i in rings:
		for j in segs:
			quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])


func torus(at: Vector3, big: float, small: float, segs := 28, sides := 8, axis := Vector3.UP) -> void:
	var q := Quaternion(Vector3.UP, axis.normalized()) if absf(axis.normalized().dot(Vector3.UP)) < 0.999 else Quaternion.IDENTITY
	var rows := []
	for i in segs + 1:
		var a := TAU * i / segs
		var c := Vector3(cos(a), 0, sin(a))
		var row := []
		for j in sides + 1:
			var b := TAU * j / sides
			var nn := c * cos(b) + Vector3.UP * sin(b)
			row.append(vert(at + q * (c * big + nn * small), q * nn, Vector2(float(i) / segs, float(j) / sides), Vector2(0.3, 0)))
		rows.append(row)
	for i in segs:
		for j in sides:
			quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])


## A petal / leaf: root at origin, pointing along +dir in table space, curling up.
func petal(root: Vector3, dir: Vector2, length: float, width: float, lift: float, curl: float, pointy := 1.0, nu := 8, nv := 12) -> void:
	var side := Vector2(-dir.y, dir.x)
	var P := func(u: float, t: float) -> Vector3:
		var w := width * 0.5 * pow(sin(PI * pow(t, 0.62)), 0.85 * pointy) * (1.0 - 0.15 * t)
		var out := dir * (t * length * cos(lift * t)) + side * (u * w)
		var h := sin(lift) * length * t + curl * t * t - (1.0 - u * u) * w * 0.32
		return root + Vector3(out.x, h, -out.y)
	var rows := []
	for i in nv + 1:
		var row := []
		for j in nu + 1:
			var t := clampf(float(i) / nv, 0.001, 0.999)
			var u := float(j) / nu * 2.0 - 1.0
			var p: Vector3 = P.call(u, t)
			var du: Vector3 = P.call(u + 0.02, t) - P.call(u - 0.02, t)
			var dt: Vector3 = P.call(u, minf(t + 0.01, 1.0)) - P.call(u, maxf(t - 0.01, 0.0))
			var nn := du.cross(dt).normalized()
			if nn.y < 0.0: nn = -nn
			if not nn.is_finite() or nn == Vector3.ZERO: nn = Vector3.UP
			row.append(vert(p, nn, Vector2(u * 0.5 + 0.5, t), Vector2(pow(absf(u), 6.0), 0)))
		rows.append(row)
	for i in nv:
		for j in nu:
			quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])


## Faceted solid from raw triangles; flat normals.
func facets(at: Vector3, tris: Array, scale := 1.0) -> void:
	for t: Array in tris:
		var a: Vector3 = t[0] * scale
		var b: Vector3 = t[1] * scale
		var c: Vector3 = t[2] * scale
		var nn := (b - a).cross(c - a).normalized()
		if nn.dot(a + b + c) < 0.0: nn = -nn
		var i0 := vert(at + a, nn, Vector2(0, 0), Vector2(1, 0))
		var i1 := vert(at + b, nn, Vector2(1, 0), Vector2(1, 0))
		var i2 := vert(at + c, nn, Vector2(0, 1), Vector2(1, 0))
		tri(i0, i1, i2)


static func gem_tris(sides: int, crown: float, girdle: float, pavilion: float, r: float, table := 0.55) -> Array:
	var out := []
	var g := []; var t := []
	for i in sides:
		var a := TAU * i / sides
		var a2 := TAU * (i + 0.5) / sides
		g.append(Vector3(cos(a) * r, girdle, sin(a) * r))
		t.append(Vector3(cos(a2) * r * table, crown, sin(a2) * r * table))
	var bot := Vector3(0, pavilion, 0)
	var top := Vector3(0, crown + 0.02 * r, 0)
	for i in sides:
		var j := (i + 1) % sides
		out.append([g[i], g[j], t[i]])
		out.append([t[i], g[j], t[j]])
		out.append([g[i], g[j], bot])
		out.append([t[i], t[j], top])
	return out
