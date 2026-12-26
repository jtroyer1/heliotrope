class_name PropSet
extends Node3D
## What the machine wears at each level. Same bones, different dreams:
## bulbs, typewriter keys, rubber stamps, crystals, paper lanterns, jellyfish, hands that
## cannot count, Tesla coils, trophies for nothing, sunflowers, a harvest; a golden bowl,
## a pitcher and a wheel; and at the very end, suns.

var level := 0
var nodes: Array[Node3D] = []
var parts: Array = []
var energy := PackedFloat32Array([0.25, 0.25, 0.25])   # how awake each one is
var kick := PackedFloat32Array([0.0, 0.0, 0.0])
var grow := 0.0
var grow_goal := 1.0
var t := 0.0
var tops: Array[Node3D] = []
var top_mats: Array[ShaderMaterial] = []
var top_kick := PackedFloat32Array([0.0, 0.0])
var glasses: Array = []          # two hourglasses, in VANITY
var heads: Array = []            # two people who agree with it, in BABEL
var orrery: Orrery               # and everything there is, in WANDER
var sky_tops: Array[Node3D] = []
var down := 0.7                  # how steeply it is being looked at
var _arc: ImmediateMesh
var _arc_t := 0.0


func setup(l: int) -> void:
	level = l
	for i in 3:
		var n := Node3D.new()
		n.position = Geo.w3(Layout.BUMPERS[i])
		add_child(n)
		nodes.append(n)
		_base(n, i)
		var d := {}
		match level:
			Levels.SEED: d = _bulb(n, i)
			Levels.WORD: d = _key(n, i)
			Levels.BABEL: d = _stamp(n, i)
			Levels.PATTERN: d = _gem(n, i)
			Levels.MEMORY: d = _lantern(n, i)
			Levels.DREAM: d = _jelly(n, i)
			Levels.HALLUCINATION: d = _palm(n, i)
			Levels.STORM: d = _coil(n, i)
			Levels.SYCOPHANCY: d = _trophy(n, i)
			Levels.DAWN: d = _flower(n, i)
			Levels.ABUNDANCE: d = [_hive, _fruit, _sheaf][i].call(n)
			Levels.VANITY: d = [_bowl, _pitcher, _wheel][i].call(n)
			Levels.WANDER: d = _star(n, i)
		parts.append(d)
	for i in 2:
		_topper(i)
	if level == Levels.WANDER:
		orrery = Orrery.new()
		add_child(orrery)
	if level == Levels.STORM:
		_arc = ImmediateMesh.new()
		var m := MeshInstance3D.new()
		m.mesh = _arc
		m.material_override = Mats.make("arc")
		m.custom_aabb = AABB(Vector3(-10, -3, -28), Vector3(21, 9, 32))
		add_child(m)
	_apply(0.0)


func _mi(mesh: Mesh, mat: Material, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _base(n: Node3D, _i: int) -> void:
	var g := Geo.new()
	g.tint = Color(0, 0, 0)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.44, 0.0), Vector2(0.42, 0.10), Vector2(0.30, 0.16), Vector2(0.27, 0.40), Vector2(0.34, 0.46), Vector2(0.001, 0.47)]), 24)
	g.tint = Color(1, 0, 0)
	g.torus(Vector3(0, 0.24, 0), 0.49, 0.055, 32, 8)
	for k in g.uv2.size():
		if g.col[k].r > 0.5: g.uv2[k] = Vector2(0.55, 0)
	_mi(g.commit(), Mats.make("solid"), n)


func _bulb(n: Node3D, i: int) -> Dictionary:
	var s := Geo.new()
	s.tint = Color(0, 0, 0.5)
	var sc := PackedVector2Array()
	for k in 13:
		sc.append(Vector2(0.21 + (0.02 if k % 2 == 0 else -0.01), 0.44 + k * 0.022))
	s.lathe(Vector3.ZERO, sc, 20)
	_mi(s.commit(), Mats.make("solid", {"gloss": 1.6}), n)
	var g := Geo.new()
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.20, 0.70), Vector2(0.24, 0.80), Vector2(0.38, 0.98), Vector2(0.45, 1.16), Vector2(0.43, 1.34), Vector2(0.33, 1.50), Vector2(0.17, 1.60), Vector2(0.001, 1.63)]), 28)
	var glass := Mats.make("glass", {"body": 0.05, "rim": 1.0, "tint": Color(1.0, 0.80, 0.52, 0.55)})
	# filament: a loop of wire that thinks it is a flower
	var f := Geo.new()
	var pts := PackedVector3Array()
	for k in 61:
		var a := TAU * k / 60.0
		var r := 0.15 + 0.07 * cos(a * 5.0)
		pts.append(Vector3(cos(a) * r, 1.13 + 0.13 * sin(a * 5.0), sin(a) * r))
	f.tube(pts, 0.017, 5, 1.0, false)
	f.tube(PackedVector3Array([Vector3(0.05, 0.70, 0), Vector3(0.07, 0.9, 0), Vector3(0.16, 1.08, 0)]), 0.012, 5)
	f.tube(PackedVector3Array([Vector3(-0.05, 0.70, 0), Vector3(-0.07, 0.9, 0), Vector3(-0.16, 1.08, 0)]), 0.012, 5)
	var fm := Mats.make("emit", {"tint": Color(1.0, 0.62, 0.22, 1.0)})
	_mi(f.commit(), fm, n)
	var gi := _mi(g.commit(), glass, n)
	gi.sorting_offset = 1.0
	return {"fil": fm, "glass": glass}


func _key(n: Node3D, i: int) -> Dictionary:
	var top := Node3D.new()
	n.add_child(top)
	var g := Geo.new()
	g.tint = Color(0, 0, 0.35)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.09, 0.3), Vector2(0.09, 0.80), Vector2(0.30, 0.86), Vector2(0.001, 0.87)]), 16)
	g.tint = Color(0, 0, 0.6)
	g.torus(Vector3(0, 0.96, 0), 0.52, 0.06, 36, 10)
	g.tint = Color(0, 0, 1)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.50, 0.90), Vector2(0.50, 0.97), Vector2(0.40, 0.99), Vector2(0.20, 0.96), Vector2(0.001, 0.95)]), 32)
	var m := Mats.make("solid", {"gloss": 1.3})
	_mi(g.commit(), m, top)
	var tm := TextMesh.new()
	tm.text = ["?", "&", "!"][i]
	tm.font = Mats.font("Limelight")
	tm.font_size = 64
	tm.pixel_size = 0.0118
	tm.depth = 0.05
	var em := Mats.make("emit", {"use_b": 0.0})
	var x := _mi(tm, em, top)
	x.position = Vector3(0, 1.015, 0.0)
	x.rotation.x = -PI * 0.5
	return {"top": top, "ink": em, "mat": m}


func _gem(n: Node3D, i: int) -> Dictionary:
	var top := Node3D.new()
	n.add_child(top)
	var g := Geo.new()
	match i:
		0: g.facets(Vector3.ZERO, Geo.gem_tris(8, 0.34, 0.16, -0.46, 0.50))
		1: g.facets(Vector3.ZERO, Geo.gem_tris(5, 0.40, 0.10, -0.46, 0.50, 0.35))
		_: g.facets(Vector3.ZERO, Geo.gem_tris(3, 0.36, 0.12, -0.46, 0.54, 0.4))
	var m := Mats.make("crystal")
	_mi(g.commit(), m, top)
	top.position.y = 1.02
	return {"top": top, "mat": m, "spin": 0.0}


func _lantern(n: Node3D, i: int) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.46
	n.add_child(top)
	var g := Geo.new()
	var prof := PackedVector2Array()
	var hh := 1.02
	for k in 45:
		var u := k / 44.0
		var r := 0.20 + 0.33 * pow(sin(PI * clampf(u * 0.94 + 0.03, 0.0, 1.0)), [0.55, 0.9, 0.7][i])
		prof.append(Vector2(r * (1.0 + 0.030 * cos(u * TAU * 11.0)), u * hh + 0.03))
	g.lathe(Vector3.ZERO, prof, 30)
	var m := Mats.make("lantern", {"seed": i * 0.37 + 0.1})
	_mi(g.commit(), m, top)
	var c := Geo.new()
	c.tint = Color(0, 0, 0)
	c.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.24, 0.05), Vector2(0.20, 0.07)]), 20)
	c.lathe(Vector3(0, hh, 0), PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.24, 0.05), Vector2(0.08, 0.08), Vector2(0.001, 0.08)]), 20)
	c.torus(Vector3(0, hh + 0.16, 0), 0.07, 0.015, 14, 5, Vector3(1, 0, 0))
	_mi(c.commit(), Mats.make("solid"), top)
	return {"top": top, "mat": m, "sw": Vector2.ZERO, "sv": Vector2.ZERO}


func _jelly(n: Node3D, i: int) -> Dictionary:
	var top := Node3D.new()
	n.add_child(top)
	var g := Geo.new()
	var prof := PackedVector2Array()
	for k in 15:
		var a := PI * 0.5 * k / 14.0
		prof.append(Vector2(0.56 * cos(a) * (1.0 + 0.10 * cos(a * 6.0) * (1.0 - k / 14.0)), 0.46 * sin(a)))
	g.lathe(Vector3.ZERO, prof, 40)
	# frill and arms
	for k in 9:
		var a := TAU * k / 9.0
		var r := 0.42 if k % 2 == 0 else 0.24
		var c0 := g.v.size()
		var p3 := PackedVector3Array()
		for q in 9:
			var u := q / 8.0
			p3.append(Vector3(cos(a) * r * (1.0 - u * 0.25), -u * 0.62, sin(a) * r * (1.0 - u * 0.25)))
		g.tube(p3, 0.032, 5, 0.25)
		for q in range(c0, g.v.size()):
			g.uv2[q] = Vector2(0, clampf(-g.v[q].y / 0.62, 0.02, 1.0))
			g.uv[q].y = 0.0
	var m := Mats.make("jelly", {"seed": i * 0.41, "use_b": 1.0 if i == 1 else 0.0})
	_mi(g.commit(), m, top)
	top.position.y = 1.0
	return {"top": top, "mat": m}


func _coil(n: Node3D, i: int) -> Dictionary:
	var g := Geo.new()
	g.tint = Color(0, 0.0, 0.25)
	var prof := PackedVector2Array()
	for k in 41:
		prof.append(Vector2(0.17 + (0.018 if k % 2 == 0 else -0.012), 0.44 + k * 0.016))
	g.lathe(Vector3.ZERO, prof, 20)
	g.tint = Color(0, 0, 0.75)
	g.torus(Vector3(0, 1.20, 0), 0.32, 0.12, 34, 12)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.30, 1.16), Vector2(0.10, 1.24), Vector2(0.001, 1.25)]), 20)
	g.sphere(Vector3(0, 1.42, 0), 0.10, 14, 8)
	var m := Mats.make("solid", {"gloss": 2.0})
	_mi(g.commit(), m, n)
	return {"mat": m}


func _flower(n: Node3D, i: int) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.72
	n.add_child(top)
	var st := Geo.new()
	st.tint = Color(0, 0, 0)
	st.tube(PackedVector3Array([Vector3(0, 0.4, 0), Vector3(0, 0.74, 0)]), 0.06, 8)
	_mi(st.commit(), Mats.make("solid"), n)
	var g := Geo.new()
	for row in 2:
		var m := 17
		for k in m:
			var a := TAU * (k + 0.5 * row) / m
			g.tint = Color(1, 0, 0) if row == 0 else Color(0.75, 0.25, 0)
			g.petal(Vector3(cos(a) * 0.20, 0.0 - row * 0.03, -sin(a) * 0.20), Vector2(cos(a), sin(a)), 0.46 + 0.08 * row, 0.20, 0.30 - 0.18 * row, 0.05, 1.0, 4, 7)
	for k in g.uv2.size(): g.uv2[k] *= 0.35
	var pm := Mats.make("solid", {"gloss": 0.5, "edge_glow": 1.0})
	pm.shader = load("res://shaders/petal.gdshader")
	_mi(g.commit(), pm, top)
	var h := Geo.new()
	h.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.27, -0.02), Vector2(0.27, 0.05), Vector2(0.20, 0.10), Vector2(0.001, 0.12)]), 24)
	for k in 89:
		var r := 0.255 * sqrt((k + 0.5) / 89.0)
		var a := k * Layout.GOLDEN
		h.tint = Color(0.9, 0.1, 0) if k % 3 == 0 else Color(0, 0, 0)
		h.sphere(Vector3(cos(a) * r, 0.115 - r * r * 1.1, sin(a) * r), 0.018, 6, 4)
	var hm := Mats.make("solid", {"gloss": 0.6})
	_mi(h.commit(), hm, top)
	return {"top": top, "pet": pm, "mat": hm}


## four storeys that fold into each other. The ball knocks them up, not down
## it says OK. That is all it can say, and it says it to everything
func _stamp(n: Node3D, _i: int) -> Dictionary:
	var g := Geo.new()
	g.tint = Color(0, 0, 0.95)
	g.lathe(Vector3(0, 0.46, 0), PackedVector2Array([Vector2(0.53, 0.0), Vector2(0.53, 0.05), Vector2(0.50, 0.065), Vector2(0.001, 0.07)]), 34)
	_mi(g.commit(), Mats.make("solid", {"gloss": 0.5}), n)
	var tm := TextMesh.new()
	tm.text = "OK"
	tm.font = Mats.font("Jost")
	tm.font_size = 64
	tm.pixel_size = 0.0088
	tm.depth = 0.01
	var ink := Mats.make("emit", {"use_b": 1.0, "power": 0.4})
	var x := _mi(tm, ink, n)
	x.position = Vector3(0, 0.535, 0.0)
	x.rotation.x = -PI * 0.5
	var top := Node3D.new()
	n.add_child(top)
	var h := Geo.new()
	h.tint = Color(0, 0.95, 0)
	h.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.40, 0.0), Vector2(0.43, 0.04), Vector2(0.43, 0.20), Vector2(0.39, 0.25), Vector2(0.16, 0.27), Vector2(0.001, 0.27)]), 30)
	h.tint = Color(0.92, 0, 0)
	h.lathe(Vector3(0, 0.25, 0), PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.10, 0.10), Vector2(0.09, 0.22), Vector2(0.18, 0.36), Vector2(0.23, 0.47), Vector2(0.20, 0.58), Vector2(0.10, 0.65), Vector2(0.001, 0.67)]), 24)
	h.tint = Color(0, 0, 1)
	h.torus(Vector3(0, 0.13, 0), 0.435, 0.022, 30, 6)
	var m := Mats.make("solid", {"gloss": 1.5})
	_mi(h.commit(), m, top)
	return {"top": top, "mat": m, "ink": ink}


## it is waving. Count again
func _palm(n: Node3D, i: int) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.40
	n.add_child(top)
	var meshes := []
	for k: int in [6, 5, 7, 8, 4, 9]: meshes.append(Visions.hand(k, Visions.ink("f4ffe0"), 0.6, Visions.ink("ff2fae") if i != 1 else Visions.ink("d8ff2a")))
	var m := Mats.make("paint", {"duo": 0.75, "gloss": 0.9})
	var h := _mi(meshes[i], m, top)
	h.position.y = 0.42
	h.scale = Vector3(-0.60 if i == 0 else 0.60, 0.60, 0.60)
	return {"top": top, "hand": h, "m": meshes, "which": i, "mat": m}


## first prize, three times
func _trophy(n: Node3D, i: int) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.46
	n.add_child(top)
	var g := Geo.new()
	g.tint = Color(0, 0, 0)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.30, 0.0), Vector2(0.28, 0.13), Vector2(0.20, 0.15)]), 26)
	g.tint = Color(1, 0, 0)
	g.lathe(Vector3(0, 0.14, 0), PackedVector2Array([Vector2(0.22, 0.0), Vector2(0.08, 0.06), Vector2(0.055, 0.16), Vector2(0.10, 0.22), Vector2(0.28, 0.32), Vector2(0.40, 0.52), Vector2(0.44, 0.78), Vector2(0.46, 0.80), Vector2(0.42, 0.81), Vector2(0.36, 0.60), Vector2(0.001, 0.44)]), 32)
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for k in 11:
			var a := lerpf(-1.25, 1.95, k / 10.0)
			pts.append(Vector3(s * (0.40 + 0.20 * cos(a)), 0.66 + 0.19 * sin(a), 0))
		g.tube(pts, 0.036, 7)
	# a star, and what it is for is not written anywhere
	var star := PackedVector2Array()
	for k in 10: star.append(Vector2.from_angle(PI * 0.5 + TAU * k / 10.0) * (0.25 if k % 2 == 0 else 0.108))
	var m := Mats.make("solid", {"gloss": 2.4, "edge_glow": 0.2})
	_mi(g.commit(), m, top)
	var s := Geo.new()
	s.tint = Color(0, 0, 1)
	s.slab(star, -0.035, 0.07, 0.015)
	s.place(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	return {"top": top, "mat": m, "star": _mi(s.commit(), Mats.make("solid", {"gloss": 1.0, "lit": 0.45}), top)}


func _hive(n: Node3D) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.44
	n.add_child(top)
	var g := Geo.new()
	for k in 9:
		var u := k / 8.0
		g.tint = Color(0.92 - 0.10 * (k % 2), 0.08 + 0.10 * (k % 2), 0)
		g.torus(Vector3(0, 0.08 + u * 0.80, 0), 0.42 * sqrt(maxf(1.0 - pow(u * 0.96, 2.6), 0.01)), 0.075, 26, 8)
	g.sphere(Vector3(0, 0.90, 0), 0.10, 12, 8)
	g.tint = Color(0, 0, 0)
	g.sphere(Vector3(0, 0.22, 0.46), 0.105, 12, 8, Vector3(1.0, 1.0, 0.4))
	var m := Mats.make("solid", {"gloss": 0.7, "edge_glow": 0.25})
	_mi(g.commit(), m, top)
	var bees := []
	for q in 4:
		var b := Geo.new()
		for k in 4:
			b.tint = Color(1, 0.05, 0) if k % 2 == 0 else Color(0, 0, 0)
			b.sphere(Vector3(0.036 * k - 0.05, 0, 0), 0.046 - 0.006 * absf(k - 1.4), 8, 6)
		b.tint = Color(0, 0, 1)
		for s: float in [-1.0, 1.0]: b.petal(Vector3(0, 0.03, 0), Vector2(-0.35, s).normalized(), 0.13, 0.075, 0.5, 0.0, 0.7, 3, 4)
		bees.append(_mi(b.commit(), Mats.make("solid", {"gloss": 0.5, "lit": 0.25}), n))
	return {"top": top, "mat": m, "bees": bees}


func _fruit(n: Node3D) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.46
	n.add_child(top)
	var g := Geo.new()
	g.tint = Color(0.10, 0.90, 0)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.22, 0.02), Vector2(0.42, 0.17), Vector2(0.48, 0.38), Vector2(0.43, 0.60), Vector2(0.28, 0.76), Vector2(0.12, 0.83), Vector2(0.09, 0.88)]), 30, 1.0, 6, 0.035)
	for k in 6:
		var a := TAU * k / 6.0
		g.tint = Color(0.75, 0.25, 0)
		g.petal(Vector3(cos(a) * 0.07, 0.86, -sin(a) * 0.07), Vector2(cos(a), sin(a)), 0.20, 0.13, 1.05, 0.0, 0.8, 4, 5)
	# it has split, being full
	g.tint = Color(1.0, 0.0, 0.0)
	for k in 34:
		var a := lerpf(-0.42, 0.42, fposmod(k * 0.618, 1.0))
		var y := 0.22 + 0.42 * (k / 33.0)
		var w := 1.0 - pow(absf(y - 0.43) / 0.27, 2.0)
		if absf(a) > 0.44 * maxf(w, 0.0): continue
		var r := 0.465 - 0.6 * pow(y - 0.40, 2.0)
		var c0 := g.v.size()
		g.sphere(Vector3(sin(a) * r, y, cos(a) * r), 0.052, 8, 6)
		for e in range(c0, g.v.size()): g.uv2[e] = Vector2(0.55, 0)
	var m := Mats.make("solid", {"gloss": 1.5})
	_mi(g.commit(), m, top)
	return {"top": top, "mat": m}


func _sheaf(n: Node3D) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.44
	n.add_child(top)
	var g := Geo.new()
	for k in 40:
		var a := k * Layout.GOLDEN
		var r := sqrt((k + 0.5) / 40.0)
		var d := Vector3(cos(a), 0, sin(a))
		g.tint = Color(0.80, 0.20, 0)
		var tip := d * r * 0.42 + Vector3(0, 0.84 - 0.12 * r, 0)
		g.tube(PackedVector3Array([d * r * 0.30, d * r * 0.13 + Vector3(0, 0.36, 0), tip]), 0.014, 4, 1.0, false)
		var way := (tip - (d * r * 0.13 + Vector3(0, 0.36, 0))).normalized()
		for q in 4:
			g.tint = Color(1.0, 0.0, 0) if q % 2 == 0 else Color(0.86, 0.14, 0)
			g.sphere(tip + way * (0.055 * q), 0.044 - 0.006 * q, 6, 4, Vector3(1, 1.35, 1))
	g.tint = Color(0, 1, 0)
	g.torus(Vector3(0, 0.36, 0), 0.155, 0.045, 20, 7)
	var m := Mats.make("solid", {"gloss": 0.6})
	_mi(g.commit(), m, top)
	return {"top": top, "mat": m, "sw": Vector2.ZERO, "sv": Vector2.ZERO}


## "Or ever the silver cord be loosed, or the golden bowl be broken, or the pitcher be
## broken at the fountain, or the wheel broken at the cistern." None of them is, yet
func _bowl(n: Node3D) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.45
	n.add_child(top)
	var g := Geo.new()
	g.tint = Color(1, 0, 0)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.11, 0.05), Vector2(0.08, 0.13), Vector2(0.25, 0.20), Vector2(0.43, 0.33), Vector2(0.53, 0.52), Vector2(0.50, 0.55), Vector2(0.40, 0.40), Vector2(0.20, 0.29), Vector2(0.001, 0.27)]), 32)
	g.tint = Color(0, 0, 1)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		g.tube(PackedVector3Array([Vector3(cos(a) * 0.51, 0.53, sin(a) * 0.51), Vector3(cos(a) * 0.26, 0.90, sin(a) * 0.26), Vector3(0, 1.32, 0)]), 0.017, 6, 0.8)
	g.torus(Vector3(0, 1.38, 0), 0.065, 0.020, 16, 6, Vector3.BACK)
	var m := Mats.make("solid", {"gloss": 2.2, "edge_glow": 0.3})
	_mi(g.commit(), m, top)
	var f := Geo.new()
	f.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.13, 0.10), Vector2(0.15, 0.20), Vector2(0.075, 0.40), Vector2(0.001, 0.56)]), 14)
	var fm := Mats.make("emit", {"tint": Color(1.0, 0.66, 0.22, 1.0)})
	var fire := _mi(f.commit(), fm, top)
	fire.position.y = 0.30
	return {"top": top, "mat": m, "fire": fire, "glow": fm, "sw": Vector2.ZERO, "sv": Vector2.ZERO}


func _pitcher(n: Node3D) -> Dictionary:
	var top := Node3D.new()
	top.position.y = 0.44
	n.add_child(top)
	var g := Geo.new()
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.17, 0.05), Vector2(0.30, 0.17), Vector2(0.39, 0.32), Vector2(0.405, 0.38), Vector2(0.405, 0.43), Vector2(0.38, 0.55), Vector2(0.31, 0.68), Vector2(0.20, 0.79), Vector2(0.15, 0.86), Vector2(0.14, 0.95), Vector2(0.17, 1.05), Vector2(0.225, 1.115), Vector2(0.212, 1.135), Vector2(0.19, 1.12), Vector2(0.14, 1.04), Vector2(0.11, 0.95)]), 30)
	for k in g.v.size():
		var p := g.v[k]
		g.col[k] = Color(1, 0, 0) if p.y < 0.06 or (p.y > 0.34 and p.y < 0.47) or p.y > 0.83 else Color(0, 1, 0)
		# a lip, to pour from
		if p.y > 1.0: g.v[k] = Vector3(p.x * (1.0 + 0.50 * maxf(p.x, 0.0) / 0.2 * (p.y - 1.0) / 0.12), p.y, p.z * (1.0 - 0.25 * maxf(p.x, 0.0) / 0.2))
	g.tint = Color(1, 0, 0)
	g.tube(PackedVector3Array([Vector3(-0.15, 1.03, 0), Vector3(-0.36, 1.10, 0), Vector3(-0.50, 0.94, 0), Vector3(-0.49, 0.72, 0), Vector3(-0.35, 0.58, 0)]), 0.040, 8)
	var m := Mats.make("solid", {"gloss": 1.7, "edge_glow": 0.3})
	_mi(g.commit(), m, top)
	var w := Geo.new()
	w.lathe(Vector3(0.02, 1.045, 0), PackedVector2Array([Vector2(0.155, 0.0), Vector2(0.001, 0.012)]), 18)
	var wm := Mats.make("emit", {"use_b": 1.0})
	_mi(w.commit(), wm, top)
	top.rotation.y = 0.5
	return {"top": top, "mat": m, "glow": wm}


func _wheel(n: Node3D) -> Dictionary:
	var g := Geo.new()
	g.tint = Color(0, 0, 0.62)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.50, 0.40), Vector2(0.52, 0.56), Vector2(0.49, 0.62), Vector2(0.40, 0.62), Vector2(0.38, 0.52)]), 12)
	g.tint = Color(0.55, 0.05, 0.10)
	for s: float in [-1.0, 1.0]:
		g.tube(PackedVector3Array([Vector3(0.18, 0.56, 0.32 * s), Vector3(0.0, 1.46, 0.17 * s)]), 0.040, 7)
		g.tube(PackedVector3Array([Vector3(-0.18, 0.56, 0.32 * s), Vector3(0.0, 1.46, 0.17 * s)]), 0.040, 7)
	g.tube(PackedVector3Array([Vector3(0, 1.44, -0.24), Vector3(0, 1.44, 0.24)]), 0.042, 8)
	var m := Mats.make("solid", {"gloss": 1.2, "edge_glow": 0.3})
	_mi(g.commit(), m, n)
	var w := Geo.new()
	w.lathe(Vector3(0, 0.54, 0), PackedVector2Array([Vector2(0.39, 0.0), Vector2(0.001, 0.01)]), 24)
	var wm := Mats.make("emit", {"use_b": 1.0})
	_mi(w.commit(), wm, n)
	var top := Node3D.new()
	top.position.y = 1.44
	n.add_child(top)
	var h := Geo.new()
	h.tint = Color(1, 0, 0)
	h.torus(Vector3.ZERO, 0.48, 0.055, 32, 8, Vector3.BACK)
	h.sphere(Vector3.ZERO, 0.11, 12, 8)
	for k in 8:
		var a := TAU * k / 8.0
		h.tint = Color(0.85, 0.15, 0)
		h.tube(PackedVector3Array([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.47]), 0.027, 6)
		h.tint = Color(0, 1, 0)
		h.sphere(Vector3(cos(a), sin(a), 0) * 0.55, 0.070, 9, 6)
	_mi(h.commit(), m, top)
	return {"top": top, "mat": m, "glow": wm, "spin": 0.0}


## an hour, in glass. Knock it over and it starts again
func _hourglass(n: Node3D) -> void:
	var top := Node3D.new()
	top.position.y = 0.36
	n.add_child(top)
	var g := Geo.new()
	for s: float in [-1.0, 1.0]:
		g.tint = Color(1, 0, 0)
		g.lathe(Vector3(0, 0.33 * s - 0.03, 0), PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.23, 0.0), Vector2(0.24, 0.03), Vector2(0.23, 0.06), Vector2(0.001, 0.06)]), 20)
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		g.tube(PackedVector3Array([Vector3(cos(a) * 0.20, -0.32, sin(a) * 0.20), Vector3(cos(a) * 0.20, 0.32, sin(a) * 0.20)]), 0.020, 6)
	var m := Mats.make("solid", {"gloss": 1.8})
	_mi(g.commit(), m, top)
	top_mats.append(m)
	var heaps := []
	var sm := Mats.make("solid", {"gloss": 0.2, "lit": 0.5})
	for s: float in [1.0, -1.0]:
		var h := Geo.new()
		h.tint = Color(0.55, 0.0, 0.45)
		if s > 0.0: h.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.016, 0.0), Vector2(0.055, 0.07), Vector2(0.135, 0.17), Vector2(0.001, 0.15)]), 16)
		else: h.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.155, 0.0), Vector2(0.135, 0.05), Vector2(0.001, 0.19)]), 16)
		heaps.append(_mi(h.commit(), sm, top))
	var b := Geo.new()
	b.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.17, -0.30), Vector2(0.175, -0.20), Vector2(0.12, -0.10), Vector2(0.028, 0.0), Vector2(0.12, 0.10), Vector2(0.175, 0.20), Vector2(0.17, 0.30)]), 20)
	_mi(b.commit(), Mats.make("glass", {"body": 0.06, "rim": 0.9, "tint": Color(0.95, 0.90, 0.75, 0.5)}), top).sorting_offset = 1.0
	glasses.append({"top": top, "sand": heaps, "goal": 0, "at": 0.0, "run": randf()})


## a sun, held up on three wires
func _star(n: Node3D, i: int) -> Dictionary:
	var r: float = [0.34, 0.40, 0.56][i]
	var g := Geo.new()
	g.tint = Color(0, 0, 0.55)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		g.tube(PackedVector3Array([Vector3(cos(a) * 0.30, 0.44, sin(a) * 0.30), Vector3(cos(a) * 0.36, 0.70, sin(a) * 0.36), Vector3(cos(a) * r * 0.55, 1.08 - r * 0.72, sin(a) * r * 0.55)]), 0.026, 6)
	_mi(g.commit(), Mats.make("solid", {"gloss": 1.8}), n)
	var d := Cosmos.body(Cosmos.B.PROXIMA + i, true)
	d.n.position.y = 1.08
	n.add_child(d.n)
	return {"sun": d, "r": r}


## On the left a small machine that knows where all of them are. On the right a record of
## people saying hello
func _sling_sky(n: Node3D, i: int) -> void:
	var m := Mats.make("craft", {"gloss": 1.3})
	var top := Node3D.new()
	n.add_child(top)
	var g := Geo.new()
	var gold := Color(0.95, 0.66, 0.20)
	g.tint = gold
	if i == 0:
		g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.15, 0.05), Vector2(0.035, 0.09), Vector2(0.030, 0.40), Vector2(0.001, 0.41)]), 16)
		_mi(g.commit(), m, n)
		for k in 4:
			var arm := Node3D.new()
			top.add_child(arm)
			var h := Geo.new()
			h.tint = gold
			var r: float = 0.15 + 0.095 * k
			h.tube(PackedVector3Array([Vector3(0, 0.36 - 0.06 * k, 0), Vector3(r, 0.36 - 0.06 * k, 0), Vector3(r, 0.42, 0)]), 0.012, 5)
			h.tint = [Color("e0b088"), Color("ffe27a"), Color("4aa2ff"), Color("ff5a30")][k]
			h.sphere(Vector3(r, 0.44, 0), 0.040 + 0.012 * (k % 3), 10, 7)
			_mi(h.commit(), m, arm)
		var s := Geo.new()
		s.sphere(Vector3(0, 0.44, 0), 0.085, 14, 9)
		_mi(s.commit(), Mats.make("emit", {"tint": Color("ffd890"), "power": 1.6}), n)
	else:
		top.rotation = Vector3(0.95, 0.0, 0.0)
		top.position = Vector3(0, 0.24, 0.05)
		var disc := Node3D.new()
		top.add_child(disc)
		g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, -0.015), Vector2(0.37, -0.015), Vector2(0.37, 0.015), Vector2(0.13, 0.018)]), 40)
		g.tint = Color(0.72, 0.46, 0.12)
		for k in 5: g.torus(Vector3(0, 0.017, 0), 0.165 + 0.042 * k, 0.0045, 40, 4)
		g.tint = Color(0.96, 0.92, 0.84)
		g.lathe(Vector3(0, 0.018, 0), PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.001, 0.004)]), 24)
		g.tint = Color(0.25, 0.16, 0.10)
		g.lathe(Vector3(0, 0.023, 0), PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.001, 0.002)]), 10)
		# the map on it says where we are. You have to know fourteen lighthouses to read it
		for k in 14:
			var a := TAU * k / 14.0 * 0.97 + 0.4 * sin(k * 2.3)
			g.tube(PackedVector3Array([Vector3(cos(a) * 0.025, 0.026, sin(a) * 0.025), Vector3(cos(a), 0, sin(a)) * (0.06 + 0.06 * fposmod(k * 0.618, 1.0)) + Vector3(0, 0.026, 0)]), 0.0035, 4)
		_mi(g.commit(), m, disc)
		top = disc
	top_mats.append(m)
	sky_tops.append(top)


## the little sculpture that rides on each slingshot
func _topper(i: int) -> void:
	var s := -1.0 if i == 0 else 1.0
	var n := Node3D.new()
	n.position = Geo.w3(Vector2(2.98 * s, 5.18), 0.70)
	add_child(n)
	tops.append(n)
	if level == Levels.VANITY:
		_hourglass(n)
		return
	if level == Levels.WANDER:
		_sling_sky(n, i)
		return
	var g := Geo.new()
	var mat: ShaderMaterial = Mats.make("solid", {"gloss": 1.4})
	match level:
		Levels.SEED:  # a seedling
			g.tint = Color(0, 0, 0)
			g.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.03, 0.2, 0), Vector3(0, 0.42, 0)]), 0.03, 6)
			g.tint = Color(0.8, 0.2, 0)
			g.petal(Vector3(0, 0.42, 0), Vector2(1, 0.2), 0.42, 0.24, 0.55, 0.05, 1.0, 4, 7)
			g.petal(Vector3(0, 0.42, 0), Vector2(-1, 0.2), 0.42, 0.24, 0.55, 0.05, 1.0, 4, 7)
			mat = Mats.make("petal", {"gloss": 0.6})
		Levels.WORD:  # an open quotation, a closed one
			var tm := TextMesh.new()
			tm.text = "\u201c" if i == 0 else "\u201d"
			tm.font = Mats.font("Limelight")
			tm.font_size = 110
			tm.pixel_size = 0.0125
			tm.depth = 0.10
			mat = Mats.make("emit", {"power": 0.7, "use_b": 1.0})
			var q := _mi(tm, mat, n)
			q.rotation.x = -0.9
			q.position = Vector3(0, 0.10, 0.62)
			top_mats.append(mat)
			return
		Levels.PATTERN:
			g.facets(Vector3(0, 0.30, 0), Geo.gem_tris(6, 0.16, 0.06, -0.26, 0.26))
			mat = Mats.make("crystal", {"lit": 0.1})
		Levels.MEMORY:  # a key: this one opens something you kept
			g.tint = Color(1, 0, 0)
			g.torus(Vector3(0, 0.12, -0.32), 0.15, 0.04, 22, 7)
			g.tube(PackedVector3Array([Vector3(0, 0.12, -0.17), Vector3(0, 0.12, 0.45)]), 0.04, 8)
			g.tube(PackedVector3Array([Vector3(0, 0.12, 0.30), Vector3(0.15 * s, 0.12, 0.30)]), 0.035, 6)
			g.tube(PackedVector3Array([Vector3(0, 0.12, 0.42), Vector3(0.18 * s, 0.12, 0.42)]), 0.035, 6)
		Levels.DREAM:  # a crescent
			var poly := PackedVector2Array()
			for k in 19: poly.append(Vector2(0, 0) + Vector2.from_angle(lerpf(0.9, TAU - 0.9, k / 18.0)) * 0.36)
			for k in 19: poly.append(Vector2(0.17, 0) + Vector2.from_angle(lerpf(TAU - 1.32, 1.32, k / 18.0)) * 0.29)
			g.tint = Color(0, 1, 0)
			g.slab(poly, 0.10, 0.10, 0.03)
		Levels.STORM:  # a bolt
			g.tint = Color(0, 1, 0)
			g.slab(PackedVector2Array([Vector2(0.05, 0.48), Vector2(-0.20, 0.0), Vector2(-0.02, 0.02), Vector2(-0.10, -0.46), Vector2(0.20, 0.10), Vector2(0.03, 0.08), Vector2(0.18, 0.44)]), 0.10, 0.10, 0.02)
		Levels.DAWN:  # a butterfly, resting
			g.tint = Color(0, 1, 0)
			for q: float in [-1.0, 1.0]:
				g.petal(Vector3(0, 0.10, 0), Vector2(q, 0.55).normalized(), 0.46, 0.36, 0.75, 0.0, 0.7, 4, 7)
				g.tint = Color(0.6, 0.4, 0)
				g.petal(Vector3(0, 0.10, 0), Vector2(q, -0.7).normalized(), 0.34, 0.28, 0.75, 0.0, 0.7, 4, 7)
			mat = Mats.make("petal", {"gloss": 0.6})
		Levels.BABEL:  # yes. Yes. Yes. Absolutely
			g.tint = Color(0, 0.85, 0)
			g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.26, 0.0), Vector2(0.25, 0.16), Vector2(0.10, 0.34), Vector2(0.07, 0.42), Vector2(0.001, 0.43)]), 20)
			g.tint = Color(0, 0, 1)
			g.tri(g.vert(Vector3(-0.07, 0.31, 0.135), Vector3.BACK), g.vert(Vector3(0.07, 0.31, 0.135), Vector3.BACK), g.vert(Vector3(0, 0.08, 0.262), Vector3.BACK))
			var hd := Geo.new()
			hd.tint = Color(0.62, 0, 0.12)
			hd.sphere(Vector3(0, 0.26, 0), 0.25, 20, 13, Vector3(0.90, 1.08, 0.92))
			hd.tint = Color(0, 0, 0)
			for q: float in [-1.0, 1.0]: hd.sphere(Vector3(0.095 * q, 0.31, 0.205), 0.035, 8, 6)
			var grin := PackedVector3Array()
			for q in 9:
				var a := lerpf(-0.95, 0.95, q / 8.0)
				grin.append(Vector3(sin(a) * 0.125, 0.235 - cos(a) * 0.085, 0.222 - 0.030 * absf(sin(a))))
			hd.tube(grin, 0.017, 5)
			var head := _mi(hd.commit(), mat, n)
			head.position.y = 0.40
			heads.append(head)
		Levels.HALLUCINATION:  # it goes up, and up, and up
			var tr := Visions.impossible(0.115, 0.095)
			mat = Mats.make("paint", {"lit": 0.8, "gloss": 0.0})
			var im := _mi(tr, mat, n)
			im.rotation.x = -0.85
			im.position = Vector3(0, 0.18, 0.10)
			top_mats.append(mat)
			return
		Levels.SYCOPHANCY:  # best in show
			for k in 14:
				var a := TAU * k / 14.0
				g.tint = Color(1, 0, 0) if k % 2 == 0 else Color(0.80, 0.20, 0)
				g.petal(Vector3(0, 0.14, 0), Vector2(cos(a), sin(a)), 0.33, 0.17, 0.18, -0.05, 0.5, 4, 5)
			g.tint = Color(0, 0, 1)
			g.lathe(Vector3(0, 0.14, 0), PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.17, 0.06), Vector2(0.001, 0.07)]), 20)
			g.tint = Color(0, 1, 0)
			for q: float in [-0.10, 0.12]: g.petal(Vector3(q, 0.08, 0.20), Vector2(q * 1.5, -1.0).normalized(), 0.52, 0.16, 0.0, -0.05, 0.3, 4, 5)
		Levels.ABUNDANCE:  # a loaf, still warm
			g.tint = Color(0.72, 0.28, 0)
			g.sphere(Vector3(0, 0.16, 0), 0.20, 18, 12, Vector3(0.92, 0.80, 1.85))
			g.tint = Color(1, 0, 0)
			for q in 3: g.tube(PackedVector3Array([Vector3(-0.10, 0.285, -0.19 + 0.17 * q), Vector3(0.0, 0.325, -0.17 + 0.17 * q), Vector3(0.10, 0.285, -0.13 + 0.17 * q)]), 0.022, 5)
	var m := _mi(g.commit(), mat, n)
	if level in [Levels.DREAM, Levels.STORM]:
		m.scale.x = s
	top_mats.append(mat)


func sling(i: int) -> void:
	top_kick[i] = 1.0
	if i < glasses.size(): glasses[i].goal += 1


## somebody has been to see it
func leave(i: int) -> void:
	if orrery != null: orrery.leave(i)


func hit(i: int) -> void:
	kick[i] = 1.0
	if level == Levels.HALLUCINATION:
		# one finger more, or two less. It was always like that
		var d: Dictionary = parts[i]
		d.which = (d.which + 1 + randi() % 5) % 6
		d.hand.mesh = d.m[d.which]


func update(delta: float, beat: float, ball: Vector2) -> void:
	t += delta
	grow = move_toward(grow, grow_goal, delta * 1.6)
	_apply(delta)
	for i in 3:
		kick[i] = maxf(kick[i] - delta * 4.5, 0.0)
		var k := kick[i]
		var e := energy[i]
		var d: Dictionary = parts[i]
		match level:
			Levels.WANDER:
				Cosmos.live(d.sun, t * 1.6)
				d.sun.n.scale = Vector3.ONE * d.r * (1.0 + 0.04 * sin(t * 1.3 + i * 2.0) + k * 0.30 + beat * 0.03)
				for q in d.sun.mats.size(): d.sun.mats[q].set_shader_parameter("power", (0.75 + 0.45 * e + k * 1.6) if q % 2 == 0 else (0.35 + 0.75 * e + k * 1.8 + beat * 0.12))
			Levels.SEED:
				var hum := 0.9 + 0.1 * sin(t * 41.0 + i)
				d.fil.set_shader_parameter("power", (0.10 + e * 2.0 + k * 3.2 + beat * 0.25 * e) * hum)
				d.glass.set_shader_parameter("lit", e * 0.22 + k * 0.6)
			Levels.WORD:
				d.top.position.y = -0.26 * sin(minf(k, 1.0) * PI * 0.5)
				d.ink.set_shader_parameter("power", 0.25 + e * 0.9 + k * 2.5)
				d.mat.set_shader_parameter("lit", k * 0.6)
			Levels.PATTERN:
				d.spin += delta * (0.5 + e * 0.8 + k * 16.0)
				d.top.rotation = Vector3(0.28, d.spin * (1.0 if i != 1 else -1.0), 0.10)
				d.top.position.y = 1.02 + 0.05 * sin(t * 1.7 + i * 2.0) - k * 0.14
				d.top.scale = Vector3.ONE * (1.0 + k * 0.16)
				d.mat.set_shader_parameter("lit", 0.08 + e * 0.35 + k * 1.2)
			Levels.MEMORY:
				d.sv += (-d.sw * 60.0 - d.sv * 2.4) * delta
				d.sw += d.sv * delta
				d.top.rotation = Vector3(d.sw.y, 0, d.sw.x) + Vector3(sin(t * 0.9 + i) * 0.03, 0, cos(t * 0.8 + i * 2.0) * 0.03)
				d.mat.set_shader_parameter("lit", 0.25 + e * 0.75 + k * 1.2 + beat * 0.12)
			Levels.DREAM:
				d.top.position.y = 1.02 + 0.10 * sin(t * 1.9 - 0.9 + i * 2.46) - k * 0.22
				d.top.scale = Vector3(1.0 + k * 0.22, 1.0 - k * 0.25, 1.0 + k * 0.22)
				d.mat.set_shader_parameter("lit", e * 0.6 + k * 1.4 + beat * 0.15)
			Levels.STORM:
				d.mat.set_shader_parameter("lit", k * 1.3 + e * 0.1)
			Levels.DAWN:
				var to := ball - Layout.BUMPERS[i]
				var dir := to.normalized() * clampf(to.length() * 0.2, 0.0, 1.0)
				var want := Vector3(-dir.y * 0.42 + 0.30, 0, -dir.x * 0.42)
				d.top.rotation = d.top.rotation.lerp(want, 1.0 - exp(-delta * 4.0))
				d.top.scale = Vector3.ONE * (1.0 + k * 0.22 + beat * 0.03)
				d.pet.set_shader_parameter("lit", 0.12 + e * 0.35 + k * 1.0)
				d.mat.set_shader_parameter("lit", k * 0.8)
			Levels.BABEL:
				# down at once, up again when it has been filed; and a small tap on every beat
				var slam := smoothstep(0.25, 0.95, k)
				d.top.position.y = 0.55 + (0.40 + 0.05 * e) * (1.0 - slam) - 0.13 * smoothstep(0.2, 0.9, beat) * (1.0 - slam)
				d.top.rotation = Vector3(0.10 * (1.0 - slam), 0, 0)
				d.ink.set_shader_parameter("power", 0.35 + e * 0.3 + k * 1.6)
				d.mat.set_shader_parameter("lit", 0.05 + e * 0.15 + k * 0.7)
			Levels.HALLUCINATION:
				d.top.rotation = Vector3(-0.42 - 0.5 * sin(k * PI), 0.35 * sin(t * 0.8 + i * 2.1), 0.22 * sin(t * 1.3 + i * 1.7) * (1.0 - k))
				d.top.scale = Vector3(1.0 + k * 0.14, 1.0 + k * 0.10, 1.0)
				d.mat.set_shader_parameter("lit", 0.05 + e * 0.12 + k * 0.6)
			Levels.SYCOPHANCY:
				d.top.position.y = 0.46 + 0.26 * sin(k * PI)
				d.top.rotation = Vector3(0.16 + 0.14 * sin(t * 2.6 + i) * (0.3 + beat), k * TAU, 0)
				d.mat.set_shader_parameter("lit", 0.10 + e * 0.20 + k * 0.9 + beat * 0.08)
				d.star.position.y = 1.12 + 0.05 * sin(t * 2.0 + i * 2.0) + 0.25 * k
				d.star.rotation = Vector3(-0.35, t * 1.4 + i, 0)
			Levels.ABUNDANCE:
				if d.has("sv"):
					d.sv += (-d.sw * 70.0 - d.sv * 3.0) * delta
					d.sw += d.sv * delta
					d.top.rotation = Vector3(d.sw.y, 0, d.sw.x) + Vector3(sin(t * 0.9) * 0.05, 0, cos(t * 0.8) * 0.05)
				var sq := 0.16 * sin(k * PI * 2.0) * k
				d.top.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
				d.mat.set_shader_parameter("lit", 0.14 + e * 0.2 + k * 0.7 + beat * 0.06)
				if d.has("bees"):
					for q in 4:
						var a := t * (1.5 + 0.35 * q) * (1.0 + k) + q * 1.7
						var r := 0.62 + 0.16 * sin(t * 1.3 + q * 2.0) + 0.5 * k
						var b: Node3D = d.bees[q]
						b.position = Vector3(cos(a) * r, 0.95 + 0.28 * sin(t * 2.1 + q * 1.9), sin(a) * r)
						b.rotation = Vector3(0, -a - PI * 0.5, 0.2 * sin(t * 30.0 + q))
			Levels.VANITY:
				d.mat.set_shader_parameter("lit", 0.07 + e * 0.12 + k * 0.7 + beat * 0.04)
				d.glow.set_shader_parameter("power", 0.55 + e * 0.5 + k * 2.4)
				if i == 0:
					d.sv += (-d.sw * 60.0 - d.sv * 2.2) * delta
					d.sw += d.sv * delta
					d.top.rotation = Vector3(d.sw.y, 0, d.sw.x) + Vector3(sin(t * 0.8) * 0.04, 0, cos(t * 0.7) * 0.04)
					d.fire.scale = Vector3(1.0 + k * 0.4, 0.85 + 0.12 * sin(t * 11.0) + 0.07 * sin(t * 23.0) + k * 0.8, 1.0 + k * 0.4)
				elif i == 1:
					# it pours a little, and stands up again
					d.top.rotation.z = -0.62 * sin(k * PI) + 0.03 * sin(t * 1.1)
					d.top.position.y = 0.44 + 0.10 * sin(k * PI)
				else:
					d.spin += delta * (0.45 + k * 15.0)
					d.top.rotation.z = d.spin
	for i in glasses.size():
		var h: Dictionary = glasses[i]
		if h.at < h.goal:
			var was: float = h.at
			h.at = minf(h.at + delta * 3.4, h.goal)
			if int(was) != int(h.at): h.run = 1.0 - float(h.run)
		h.run = maxf(h.run - delta / 13.0, 0.0)
		if h.run <= 0.0 and h.at >= h.goal: h.goal += 1           # (and nobody has to)
		h.top.rotation.x = PI * smoothstep(0.0, 1.0, fposmod(h.at, 1.0))
		var up: float = pow(h.run, 0.4)
		var dn: float = pow(1.0 - float(h.run), 0.4)
		h.sand[0].scale = Vector3.ONE * maxf(up * 1.05, 0.001)
		h.sand[1].scale = Vector3(1.0, maxf(dn, 0.001), 1.0)
		h.sand[1].position.y = -0.30
	for i in 2:
		top_kick[i] = maxf(top_kick[i] - delta * 4.0, 0.0)
		var k := top_kick[i]
		var s := -1.0 if i == 0 else 1.0
		tops[i].position.y = 0.70 + 0.22 * sin(k * PI) + (0.03 * sin(t * 2.0 + i) if level in [Levels.PATTERN, Levels.DREAM, Levels.HALLUCINATION] else 0.0)
		tops[i].rotation.y = s * sin(k * PI) * 0.5 + (t * 0.6 * s if level == Levels.PATTERN else 0.0)
		if level == Levels.WORD: top_mats[i].set_shader_parameter("power", 0.5 + k * 2.0 + beat * 0.2)
		else: top_mats[i].set_shader_parameter("lit", 0.08 + k * 1.2 + beat * 0.08)
	if orrery != null: orrery.update(delta, clampf(grow, 0.0, 1.0), beat, down)
	if sky_tops.size() == 2:
		for q in 4:
			(sky_tops[0].get_child(q) as Node3D).rotation.y -= delta * [2.6, 1.7, 1.2, 0.85][q] * (1.0 + 9.0 * top_kick[0])
		sky_tops[1].rotation.y -= delta * (1.74 + 14.0 * top_kick[1])        # sixteen and two thirds a minute
	for i in heads.size():
		# they agree with the beat, and with you
		heads[i].rotation = Vector3(0.10 + 0.34 * smoothstep(0.1, 0.8, beat) + 0.55 * sin(top_kick[i] * TAU * 2.0) * top_kick[i], 0, 0)
	if level == Levels.STORM:
		_arcs(delta)


func swing(i: int, dir: Vector2) -> void:
	if parts[i].has("sv"):
		parts[i].sv += Vector2(-dir.x, dir.y) * -3.4


func _apply(_d: float) -> void:
	# rise out of the wood, overshoot, settle
	var g := clampf(grow, 0.0, 1.0)
	for i in 3:
		var u := clampf(g * 1.5 - i * 0.22, 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u) if grow_goal < 0.5 else 1.0 - pow(1.0 - u, 3.0) * cos(u * 7.0)
		nodes[i].scale = Vector3(maxf(s, 0.001), maxf(s, 0.001), maxf(s, 0.001))
		nodes[i].visible = u > 0.0
	for i in tops.size():
		tops[i].scale = Vector3.ONE * maxf(clampf(g * 1.6 - 0.6, 0.0, 1.0), 0.001)


func _arcs(delta: float) -> void:
	_arc_t -= delta
	if _arc_t > 0.0:
		return
	_arc_t = 0.05
	_arc.clear_surfaces()
	if grow < 0.9:
		return
	for i in 3:
		var j := (i + 1) % 3
		var p := maxf(kick[i], kick[j])
		var on := randf() < 0.10 + 0.25 * maxf(energy[i], energy[j]) + p
		if not on:
			continue
		var a := Geo.w3(Layout.BUMPERS[i], 1.30)
		var b := Geo.w3(Layout.BUMPERS[j], 1.30)
		_bolt(a, b, 0.05 + p * 0.06, Color(0.75, 0.88, 1.0, 0.8 + p), 0.20)
	for i in 3:
		if kick[i] > 0.4:
			for q in 3:
				var a := randf() * TAU
				_bolt(Geo.w3(Layout.BUMPERS[i], 1.3), Geo.w3(Layout.BUMPERS[i] + Vector2(cos(a), sin(a)) * randf_range(0.8, 1.7), 0.1), 0.05, Color(1.0, 0.5, 0.45, kick[i]), 0.25)


func _bolt(a: Vector3, b: Vector3, w: float, c: Color, rough: float) -> void:
	var pts := [a, b]
	var amp := a.distance_to(b) * rough
	for it in 4:
		var out := [pts[0]]
		for k in pts.size() - 1:
			var m: Vector3 = (pts[k] + pts[k + 1]) * 0.5 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * amp
			out.append(m)
			out.append(pts[k + 1])
		pts = out
		amp *= 0.5
	_arc.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in pts.size():
		var d: Vector3 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)])
		var s := d.cross(Vector3(0, 0.7, 0.7)).normalized() * w
		_arc.surface_set_color(c)
		_arc.surface_set_uv(Vector2(0, 0))
		_arc.surface_add_vertex(pts[k] + s)
		_arc.surface_set_color(c)
		_arc.surface_set_uv(Vector2(1, 0))
		_arc.surface_add_vertex(pts[k] - s)
	_arc.surface_end()
