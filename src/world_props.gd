class_name WorldProps
extends Node3D
## Things that live around the table. They are not part of the game;
## they are there because somebody might look up.

var level := 0
var grow := 0.0
var grow_goal := 1.0
var rise := 0.0
var t := 0.0
var look_at := Vector2.ZERO
var gust := 0.0
var late := 0.0                # how much of the day has gone, in the one place that has a day
var bored := 0.0
var far := 0.0                 # how far behind all this has been left
var thin := 0.0                # 1 on a phone held upright: there is no room beside the table, only behind it
var away := 0.0                # 1 while nobody is playing, and you are looking at the view
var wide := 1.778              # and otherwise, how much room there is
var goal := 0.0                # how much of it has been built, or how many have been helped
var have := 0.0
var items: Array = []          # {n, p, ph, s, ...}
var whale: Node3D
var mm: MultiMesh
var mm_seed := PackedFloat32Array()


func setup(l: int) -> void:
	level = l
	seed(Levels.DATA[l].dice)
	match l:
		Levels.SEED: _seedlings()
		Levels.WORD: _letters()
		Levels.PATTERN: _polyhedra()
		Levels.MEMORY: _lanterns()
		Levels.DREAM: _jellies()
		Levels.STORM: _petals_wind()
		Levels.DAWN: _sunflowers()
	randomize()
	_place(0.0)


## some hours have more to build than these do
static func of(l: int) -> WorldProps:
	if l == Levels.VANITY: return Desert.new()
	if l == Levels.WANDER: return Cosmos.new()
	return Visions.new() if l in Levels.BRIGHT or l in Levels.DARK else WorldProps.new()


## something out there turns out not to have been worth keeping
func crumble() -> void: pass


## and somebody out there is glad they came
func cheer() -> void: pass


## [where, how bright] of whatever out there is close enough to light the table
func lights() -> Array: return []


## how it looks when it is done, and before it is begun
func finished() -> void: pass
func begin() -> void: pass


## a place out there that something can be sent to
func window(_i: int) -> Vector3:
	return to_global(Vector3(10.0, 5.0, -30.0))


## and it has got there
func arrive(_i: int, _what := 0) -> void: pass
func take(_i: int) -> void: pass


func _mi(mesh: Mesh, mat: Material, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _item(p: Vector3, s := 1.0, extra := {}) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var d := {"n": n, "p": p, "s": s, "ph": randf() * TAU, "k": randf()}
	d.merge(extra)
	items.append(d)
	return d


## spots on both sides of the table; x is measured outward from its edge
func _side(i: int, n: int, spread := 5.0) -> Vector3:
	var s := -1.0 if i % 2 == 0 else 1.0
	var u := (i / 2 + 0.5) / (n / 2.0)
	var y := lerpf(1.0, 25.0, u) + randf_range(-0.8, 0.8)
	var out := 1.6 + randf() * spread * lerpf(0.55, 1.0, u)
	# past the column on the left, and past the ears
	var edge := 9.0 if absf(y - 16.6) < 2.6 else 6.5
	if s < 0.0: edge = 8.2 if absf(y - 16.6) < 2.6 else (7.2 if y < 16.0 else 5.7)
	return Vector3(edge * s + s * out, randf_range(-3.0, 0.6), -y)


func _seedlings() -> void:
	var leaf := Geo.new()
	leaf.tint = Color(0.35, 0.65, 0.2)
	leaf.petal(Vector3.ZERO, Vector2(1, 0), 1.0, 0.56, 0.55, 0.12, 1.0, 4, 8)
	leaf.petal(Vector3.ZERO, Vector2(-1, 0), 1.0, 0.56, 0.55, 0.12, 1.0, 4, 8)
	var leaves := leaf.commit()
	var sd := Geo.new()
	sd.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.12, 0.06), Vector2(0.17, 0.18), Vector2(0.13, 0.32), Vector2(0.05, 0.44), Vector2(0.001, 0.52)]), 14)
	var seedm := sd.commit()
	var em := Mats.make("emit", {"power": 0.9})
	var lm := Mats.make("petal", {"gloss": 0.4, "lit": 0.05})
	var sm := Mats.make("rail", {"tint": Vector3(0.05, 0.03, 0.02), "use_line": 0.25, "edge_glow": 0.6})
	for i in 18:
		var p := _side(i, 18, 4.2)
		p.y = randf_range(-1.6, 0.0)
		var d := _item(p, randf_range(0.7, 1.25))
		var st := Geo.new()
		var pts := PackedVector3Array()
		var bend := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 0.9
		for k in 13:
			var u := k / 12.0
			pts.append(Vector3(bend.x * (1.0 - u) * (1.0 - u), -7.0 * (1.0 - u), bend.y * (1.0 - u) * (1.0 - u)))
		st.tube(pts, 0.045, 6)
		_mi(st.commit(), sm, d.n)
		d.leaf = _mi(leaves, lm, d.n)
		d.leaf.rotation.y = randf() * TAU
		d.seed = _mi(seedm, em, d.n)
		d.at = randf_range(0.0, 0.75)


func _letters() -> void:
	var f: Font = Mats.font("Limelight")
	var chars := "HELLOYOUaeio?&!@"
	var m := Mats.make("solid", {"gloss": 1.6, "lit": 0.03})
	var e := Mats.make("emit", {"power": 0.55})
	for i in 16:
		var d := _item(_side(i, 16, 5.0), randf_range(0.8, 1.7), {"spin": randf_range(-0.25, 0.25)})
		var tm := TextMesh.new()
		tm.text = chars[i]
		tm.font = f
		tm.font_size = 96
		tm.pixel_size = 0.018
		tm.depth = 0.28
		tm.curve_step = 1.2
		_mi(tm, e if i % 4 == 1 else m, d.n)


func _polyhedra() -> void:
	var g := (1.0 + sqrt(5.0)) * 0.5
	var ico := PackedVector3Array()
	for a: float in [-1.0, 1.0]:
		for b: float in [-g, g]:
			ico.append(Vector3(0, a, b)); ico.append(Vector3(a, b, 0)); ico.append(Vector3(b, 0, a))
	var dod := PackedVector3Array()
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			for c: float in [-1.0, 1.0]:
				dod.append(Vector3(a, b, c))
	for a: float in [-1.0 / g, 1.0 / g]:
		for b: float in [-g, g]:
			dod.append(Vector3(0, a, b)); dod.append(Vector3(a, b, 0)); dod.append(Vector3(b, 0, a))
	var oct := PackedVector3Array([Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK])
	var tet := PackedVector3Array([Vector3(1, 1, 1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, 1)])
	var cub := PackedVector3Array()
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			for c: float in [-1.0, 1.0]:
				cub.append(Vector3(a, b, c))
	var meshes := []
	for vs: PackedVector3Array in [ico, dod, oct, tet, cub]:
		var r := vs[0].length()
		var lo := INF
		for i in vs.size():
			for j in range(i + 1, vs.size()):
				lo = minf(lo, vs[i].distance_to(vs[j]))
		var ge := Geo.new()
		for i in vs.size():
			ge.sphere(vs[i] / r, 0.055, 8, 6)
			for j in range(i + 1, vs.size()):
				if vs[i].distance_to(vs[j]) < lo * 1.01:
					ge.tube(PackedVector3Array([vs[i] / r, vs[j] / r]), 0.026, 5, 1.0, false)
		meshes.append(ge.commit())
	var mats := [Mats.make("emit", {"power": 0.7}), Mats.make("emit", {"power": 0.7, "use_b": 1.0}), Mats.make("rail", {"tint": Vector3(0.1, 0.1, 0.12), "use_line": 0.5, "edge_glow": 5.0})]
	for i in 15:
		var d := _item(_side(i, 15, 5.0), [1.15, 1.0, 0.8, 0.85, 0.75][i % 5] * randf_range(0.8, 1.35), {"axis": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), "spin": randf_range(0.2, 0.7)})
		_mi(meshes[i % 5], mats[(i / 2) % 3], d.n)
		# a smaller one inside, turning the other way
		if i % 3 == 0:
			d.inner = _mi(meshes[(i + 2) % 5], mats[(i + 1) % 3], d.n)
			d.inner.scale = Vector3.ONE * 0.45


func _lanterns() -> void:
	var shapes := []
	for q in 3:
		var g := Geo.new()
		var prof := PackedVector2Array()
		for k in 45:
			var u := k / 44.0
			var r := 0.30 + 0.50 * pow(sin(PI * clampf(u * 0.94 + 0.03, 0.0, 1.0)), [0.5, 1.0, 0.7][q])
			prof.append(Vector2(r * (1.0 + 0.03 * cos(u * TAU * 11.0)), u * [1.4, 1.9, 1.2][q]))
		g.lathe(Vector3.ZERO, prof, 26)
		shapes.append(g.commit())
	for i in 18:
		var d := _item(_side(i, 18, 5.0), randf_range(0.55, 1.15), {"v": randf_range(0.18, 0.42)})
		var m := Mats.make("lantern", {"seed": randf(), "lit": randf_range(0.5, 0.95)})
		_mi(shapes[i % 3], m, d.n)
		var gl := Geo.new()
		gl.lathe(Vector3(0, [1.4, 1.9, 1.2][i % 3] * 0.90, 0), PackedVector2Array([Vector2(0.36, 0.0), Vector2(0.001, 0.02)]), 18)
		_mi(gl.commit(), Mats.make("emit", {"power": 0.95}), d.n)
		d.mat = m


func _jellies() -> void:
	var g := Geo.new()
	var prof := PackedVector2Array()
	for k in 15:
		var a := PI * 0.5 * k / 14.0
		prof.append(Vector2(0.62 * cos(a) * (1.0 + 0.10 * cos(a * 6.0) * (1.0 - k / 14.0)), 0.52 * sin(a)))
	g.lathe(Vector3.ZERO, prof, 32)
	for k in 9:
		var a := TAU * k / 9.0
		var r := 0.46 if k % 2 == 0 else 0.24
		var L := 1.5 if k % 2 == 0 else 2.2
		var c0 := g.v.size()
		var p3 := PackedVector3Array()
		for q in 11:
			var u := q / 10.0
			p3.append(Vector3(cos(a) * r * (1.0 - u * 0.3), -u * L, sin(a) * r * (1.0 - u * 0.3)))
		g.tube(p3, 0.030, 5, 0.2)
		for q in range(c0, g.v.size()):
			g.uv2[q] = Vector2(0, clampf(-g.v[q].y / 2.2, 0.02, 1.0))
			g.uv[q].y = 0.0
	var mesh := g.commit()
	for i in 14:
		var d := _item(_side(i, 14, 5.0), randf_range(0.7, 1.7), {"v": randf_range(0.10, 0.26)})
		var m := Mats.make("jelly", {"seed": randf(), "use_b": float(i % 2), "lit": randf_range(0.1, 0.4)})
		_mi(mesh, m, d.n)
	_whale()


func _whale() -> void:
	var g := Geo.new()
	# body: stations along x, from tail (0) to nose (1)
	var nu := 40
	var nv := 22
	var rows := []
	var L := 13.0
	for i in nu + 1:
		var u := float(i) / nu
		var r := 1.75 * pow(sin(PI * pow(u, 0.80)), 0.72) * (0.32 + 0.68 * smoothstep(0.0, 0.55, u))
		r = maxf(r, 0.10 * (1.0 - u) + 0.02)
		var row := []
		for j in nv + 1:
			var a := TAU * j / nv
			var y := sin(a) * r * (0.82 if sin(a) > 0.0 else 0.95)
			var z := cos(a) * r
			row.append(g.vert(Vector3((u - 0.5) * L, y, z), Vector3(0, sin(a), cos(a)), Vector2(u, float(j) / nv), Vector2.ZERO))
		rows.append(row)
	for i in nu:
		for j in nv:
			g.quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])
	# flukes and fins
	for s: float in [-1.0, 1.0]:
		var c0 := g.v.size()
		g.petal(Vector3(-L * 0.485, 0.0, 0.0), Vector2(-0.55, 0.83 * s).normalized(), 2.6, 1.5, 0.0, 0.10, 1.0, 5, 10)
		for q in range(c0, g.v.size()): g.uv[q] = Vector2(0.0, g.uv[q].x)
		c0 = g.v.size()
		g.petal(Vector3(L * 0.22, -0.55, -1.25 * s), Vector2(-0.45, 0.9 * s).normalized(), 4.2, 1.15, -0.28, -0.4, 1.0, 5, 12)
		for q in range(c0, g.v.size()): g.uv[q] = Vector2(0.72, g.uv[q].x)
	whale = Node3D.new()
	add_child(whale)
	var m := _mi(g.commit(), Mats.make("whale"), whale)
	m.extra_cull_margin = 4.0


func _petals_wind() -> void:
	var g := Geo.new()
	g.tint = Color(1, 0, 0)
	g.petal(Vector3(0, 0, 0.35), Vector2(0, 1), 0.75, 0.36, 0.1, 0.12, 1.0, 3, 6)
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = g.commit()
	mm.instance_count = 90
	for i in 90 * 4: mm_seed.append(randf())
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Mats.make("petal", {"gloss": 0.5, "lit": 0.10})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30, -12, -40), Vector3(60, 24, 60))
	add_child(mi)
	# broken pieces of the cabinet, or of the sky
	var rock := Mats.make("crystal", {"lit": 0.02})
	for i in 12:
		var d := _item(_side(i, 12, 5.0), randf_range(0.5, 1.5), {"axis": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), "spin": randf_range(0.15, 0.6)})
		var ge := Geo.new()
		var tris := Geo.gem_tris(5 + i % 3, 0.12, 0.0, -0.18, 0.9, 0.7)
		for tr: Array in tris:
			for q in 3: tr[q] = Vector3(tr[q].x * 1.3, tr[q].y * 1.4, tr[q].z * 0.7)
		ge.facets(Vector3.ZERO, tris)
		_mi(ge.commit(), rock, d.n)


func _sunflowers() -> void:
	var g := Geo.new()
	for row in 2:
		for k in 21:
			var a := TAU * (k + 0.5 * row) / 21
			g.tint = Color(1, 0, 0) if row == 0 else Color(0.70, 0.30, 0)
			g.petal(Vector3(cos(a) * 0.62, -row * 0.06, -sin(a) * 0.62), Vector2(cos(a), sin(a)), 0.95 + 0.12 * row, 0.40, 0.30 - 0.2 * row, 0.10, 1.0, 4, 7)
	for k in g.uv2.size(): g.uv2[k] *= 0.35
	var head := g.commit()
	var h := Geo.new()
	h.tint = Color(0, 0, 0)
	h.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, -0.30), Vector2(0.55, -0.12), Vector2(0.78, 0.0), Vector2(0.74, 0.10), Vector2(0.50, 0.19), Vector2(0.001, 0.24)]), 28)
	for k in 144:
		var r := 0.72 * sqrt((k + 0.5) / 144.0)
		var a := k * Layout.GOLDEN
		h.tint = Color(0.9, 0.15, 0) if k % 3 == 0 else Color(0.3, 0.0, 0)
		h.sphere(Vector3(cos(a) * r, 0.23 - r * r * 0.26, sin(a) * r), 0.040, 6, 4)
	var disc := h.commit()
	var lf := Geo.new()
	lf.tint = Color(0.25, 0.75, 0)
	lf.petal(Vector3.ZERO, Vector2(1, 0), 1.5, 0.9, 0.35, -0.25, 1.0, 5, 9)
	var leaf := lf.commit()
	var pm := Mats.make("petal", {"gloss": 0.5, "lit": 0.10})
	var hm := Mats.make("solid", {"gloss": 0.5})
	var green := Mats.make("petal", {"gloss": 0.5, "lit": 0.0, "leaf": 1.0})
	for i in 14:
		var p := _side(i, 14, 3.4)
		p.y = randf_range(-1.8, 0.4)
		if absf(-p.z - 16.8) < 4.4: p.x += signf(p.x) * 1.3          # they are tall, and an ear is not to be stood in front of
		var d := _item(p, randf_range(0.75, 1.35), {"at": 0.0})
		var st := Geo.new()
		st.tint = Color(0, 0, 0)
		var pts := PackedVector3Array()
		var bend := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 1.2
		for k in 13:
			var u := k / 12.0
			pts.append(Vector3(bend.x * (1.0 - u) * (1.0 - u), -9.0 * (1.0 - u) - 0.2, bend.y * (1.0 - u) * (1.0 - u)))
		st.tube(pts, 0.09, 7)
		_mi(st.commit(), green, d.n)
		for k in 3:
			var l := _mi(leaf, green, d.n)
			l.position = pts[10 - k * 2]
			l.rotation.y = randf() * TAU
		var hd := Node3D.new()
		d.n.add_child(hd)
		_mi(head, pm, hd)
		_mi(disc, hm, hd)
		d.head = hd


func update(delta: float, beat: float) -> void:
	t += delta
	grow = move_toward(grow, grow_goal, delta * 0.8)
	gust = maxf(gust - delta, 0.0)
	_place(delta, beat)


func _place(delta: float, beat := 0.0) -> void:
	var gg := smoothstep(0.0, 1.0, grow)
	for d: Dictionary in items:
		var n: Node3D = d.n
		var p: Vector3 = d.p
		var ph: float = d.ph
		var s: float = d.s
		p.y += 0.18 * sin(t * 0.6 + ph) - (1.0 - gg) * 5.0
		match level:
			Levels.SEED:
				var u := smoothstep(d.at, d.at + 0.25, rise + 0.06)
				p.y += -1.4 * (1.0 - u)
				d.leaf.scale = Vector3.ONE * maxf(u, 0.02) * 0.9
				d.seed.scale = Vector3.ONE * (0.55 + 0.45 * (1.0 - u) + beat * 0.12)
				n.rotation = Vector3(sin(t * 0.7 + ph) * 0.05, 0, cos(t * 0.6 + ph) * 0.05)
			Levels.WORD:
				n.rotation = Vector3(-0.5 + sin(t * 0.4 + ph) * 0.25, sin(t * d.spin + ph) * 0.7, cos(t * 0.33 + ph) * 0.22)
			Levels.PATTERN:
				n.basis = Basis(d.axis, t * d.spin + ph)
				if d.has("inner"): d.inner.rotation = Vector3(t * 0.9, -t * 0.7, 0)
				s *= 1.0 + beat * 0.07
			Levels.MEMORY, Levels.DREAM:
				var span := 9.0
				p.y = fposmod(d.p.y + 6.0 + t * d.v, span) - 6.0 - (1.0 - gg) * 5.0
				var f := smoothstep(-6.0, -4.0, p.y) * smoothstep(3.0, 1.2, p.y)
				s *= f
				p.x += sin(t * 0.35 + ph) * 0.35
				n.rotation = Vector3(sin(t * 0.5 + ph) * 0.08, ph, cos(t * 0.4 + ph) * 0.08)
			Levels.STORM:
				n.basis = Basis(d.axis, t * d.spin + ph)
				p.x += sin(t * 0.9 + ph) * 0.25
			Levels.DAWN:
				var at := Vector2(p.x, -p.z)
				var to := (look_at - at)
				var dir := to.normalized()
				var want := Vector3(-dir.y * 0.45 + 0.42, 0, -dir.x * 0.55)
				if delta > 0.0:
					d.head.rotation = d.head.rotation.lerp(want, 1.0 - exp(-delta * 2.2))
				else:
					d.head.rotation = want
				d.head.scale = Vector3.ONE * (1.0 + beat * 0.03)
				n.rotation = Vector3(sin(t * 0.7 + ph) * 0.03, 0, cos(t * 0.6 + ph) * 0.03)
		n.position = p
		s *= gg
		n.scale = Vector3.ONE * maxf(s, 0.001)
	if whale != null:
		# once every so often it goes by underneath, and nobody mentions it
		var u := fposmod(t / 26.0 + 0.25, 1.0)
		var x := lerpf(-24.0, 24.0, u)
		whale.position = Vector3(x, -6.5 + sin(u * TAU) * 0.8, -11.5 + sin(u * PI * 2.0) * 3.0)
		whale.rotation = Vector3(0.12 * sin(t * 0.4), -cos(u * PI * 2.0) * 0.35, 0.05 * sin(t * 0.7))
		whale.visible = grow > 0.3
	if mm != null:
		for i in mm.instance_count:
			var a := mm_seed[i * 4]
			var b := mm_seed[i * 4 + 1]
			var c := mm_seed[i * 4 + 2]
			var e := mm_seed[i * 4 + 3]
			var sp := 4.0 + 5.0 * e
			var x := fposmod(a * 40.0 + t * sp, 40.0) - 20.0
			var y := lerpf(-4.0, 26.0, b) + sin(t * (1.0 + e) + a * 20.0) * 1.2
			var h := lerpf(-5.0, 3.2, c) + cos(t * (0.8 + e) + b * 20.0) * 0.6
			# do not fly through the machine
			if absf(x - 0.45) < 6.6 and h > -1.8 and h < 1.6: h = -2.5 if c < 0.5 else 1.9
			var bs := Basis(Vector3(a - 0.5, b - 0.5, c - 0.5).normalized(), t * (2.0 + 4.0 * e) + a * 9.0).scaled(Vector3.ONE * (0.55 + 0.7 * c) * maxf(gg, 0.001))
			mm.set_instance_transform(i, Transform3D(bs, Vector3(x, h, -y)))
