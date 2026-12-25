class_name PropSet
extends Node3D
## What the machine wears at each level. Same bones, different dreams:
## bulbs, typewriter keys, crystals, paper lanterns, jellyfish, Tesla coils, sunflowers.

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
			0: d = _bulb(n, i)
			1: d = _key(n, i)
			2: d = _gem(n, i)
			3: d = _lantern(n, i)
			4: d = _jelly(n, i)
			5: d = _coil(n, i)
			6: d = _flower(n, i)
		parts.append(d)
	for i in 2:
		_topper(i)
	if level == 5:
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


## the little sculpture that rides on each slingshot
func _topper(i: int) -> void:
	var s := -1.0 if i == 0 else 1.0
	var n := Node3D.new()
	n.position = Geo.w3(Vector2(2.98 * s, 5.18), 0.70)
	add_child(n)
	tops.append(n)
	var g := Geo.new()
	var mat: ShaderMaterial = Mats.make("solid", {"gloss": 1.4})
	match level:
		0:  # a seedling
			g.tint = Color(0, 0, 0)
			g.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.03, 0.2, 0), Vector3(0, 0.42, 0)]), 0.03, 6)
			g.tint = Color(0.8, 0.2, 0)
			g.petal(Vector3(0, 0.42, 0), Vector2(1, 0.2), 0.42, 0.24, 0.55, 0.05, 1.0, 4, 7)
			g.petal(Vector3(0, 0.42, 0), Vector2(-1, 0.2), 0.42, 0.24, 0.55, 0.05, 1.0, 4, 7)
			mat = Mats.make("petal", {"gloss": 0.6})
		1:  # an open quotation, a closed one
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
		2:
			g.facets(Vector3(0, 0.30, 0), Geo.gem_tris(6, 0.16, 0.06, -0.26, 0.26))
			mat = Mats.make("crystal", {"lit": 0.1})
		3:  # a key: this one opens something you kept
			g.tint = Color(1, 0, 0)
			g.torus(Vector3(0, 0.12, -0.32), 0.15, 0.04, 22, 7)
			g.tube(PackedVector3Array([Vector3(0, 0.12, -0.17), Vector3(0, 0.12, 0.45)]), 0.04, 8)
			g.tube(PackedVector3Array([Vector3(0, 0.12, 0.30), Vector3(0.15 * s, 0.12, 0.30)]), 0.035, 6)
			g.tube(PackedVector3Array([Vector3(0, 0.12, 0.42), Vector3(0.18 * s, 0.12, 0.42)]), 0.035, 6)
		4:  # a crescent
			var poly := PackedVector2Array()
			for k in 19: poly.append(Vector2(0, 0) + Vector2.from_angle(lerpf(0.9, TAU - 0.9, k / 18.0)) * 0.36)
			for k in 19: poly.append(Vector2(0.17, 0) + Vector2.from_angle(lerpf(TAU - 1.32, 1.32, k / 18.0)) * 0.29)
			g.tint = Color(0, 1, 0)
			g.slab(poly, 0.10, 0.10, 0.03)
		5:  # a bolt
			g.tint = Color(0, 1, 0)
			g.slab(PackedVector2Array([Vector2(0.05, 0.48), Vector2(-0.20, 0.0), Vector2(-0.02, 0.02), Vector2(-0.10, -0.46), Vector2(0.20, 0.10), Vector2(0.03, 0.08), Vector2(0.18, 0.44)]), 0.10, 0.10, 0.02)
		6:  # a butterfly, resting
			g.tint = Color(0, 1, 0)
			for q: float in [-1.0, 1.0]:
				g.petal(Vector3(0, 0.10, 0), Vector2(q, 0.55).normalized(), 0.46, 0.36, 0.75, 0.0, 0.7, 4, 7)
				g.tint = Color(0.6, 0.4, 0)
				g.petal(Vector3(0, 0.10, 0), Vector2(q, -0.7).normalized(), 0.34, 0.28, 0.75, 0.0, 0.7, 4, 7)
			mat = Mats.make("petal", {"gloss": 0.6})
	var m := _mi(g.commit(), mat, n)
	if level in [4, 5]:
		m.scale.x = s
	top_mats.append(mat)


func sling(i: int) -> void:
	top_kick[i] = 1.0


func hit(i: int) -> void:
	kick[i] = 1.0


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
			0:
				var hum := 0.9 + 0.1 * sin(t * 41.0 + i)
				d.fil.set_shader_parameter("power", (0.10 + e * 2.0 + k * 3.2 + beat * 0.25 * e) * hum)
				d.glass.set_shader_parameter("lit", e * 0.22 + k * 0.6)
			1:
				d.top.position.y = -0.26 * sin(minf(k, 1.0) * PI * 0.5)
				d.ink.set_shader_parameter("power", 0.25 + e * 0.9 + k * 2.5)
				d.mat.set_shader_parameter("lit", k * 0.6)
			2:
				d.spin += delta * (0.5 + e * 0.8 + k * 16.0)
				d.top.rotation = Vector3(0.28, d.spin * (1.0 if i != 1 else -1.0), 0.10)
				d.top.position.y = 1.02 + 0.05 * sin(t * 1.7 + i * 2.0) - k * 0.14
				d.top.scale = Vector3.ONE * (1.0 + k * 0.16)
				d.mat.set_shader_parameter("lit", 0.08 + e * 0.35 + k * 1.2)
			3:
				d.sv += (-d.sw * 60.0 - d.sv * 2.4) * delta
				d.sw += d.sv * delta
				d.top.rotation = Vector3(d.sw.y, 0, d.sw.x) + Vector3(sin(t * 0.9 + i) * 0.03, 0, cos(t * 0.8 + i * 2.0) * 0.03)
				d.mat.set_shader_parameter("lit", 0.25 + e * 0.75 + k * 1.2 + beat * 0.12)
			4:
				d.top.position.y = 1.02 + 0.10 * sin(t * 1.9 - 0.9 + i * 2.46) - k * 0.22
				d.top.scale = Vector3(1.0 + k * 0.22, 1.0 - k * 0.25, 1.0 + k * 0.22)
				d.mat.set_shader_parameter("lit", e * 0.6 + k * 1.4 + beat * 0.15)
			5:
				d.mat.set_shader_parameter("lit", k * 1.3 + e * 0.1)
			6:
				var to := ball - Layout.BUMPERS[i]
				var dir := to.normalized() * clampf(to.length() * 0.2, 0.0, 1.0)
				var want := Vector3(-dir.y * 0.42 + 0.30, 0, -dir.x * 0.42)
				d.top.rotation = d.top.rotation.lerp(want, 1.0 - exp(-delta * 4.0))
				d.top.scale = Vector3.ONE * (1.0 + k * 0.22 + beat * 0.03)
				d.pet.set_shader_parameter("lit", 0.12 + e * 0.35 + k * 1.0)
				d.mat.set_shader_parameter("lit", k * 0.8)
	for i in 2:
		top_kick[i] = maxf(top_kick[i] - delta * 4.0, 0.0)
		var k := top_kick[i]
		var s := -1.0 if i == 0 else 1.0
		tops[i].position.y = 0.70 + 0.22 * sin(k * PI) + (0.03 * sin(t * 2.0 + i) if level in [2, 4] else 0.0)
		tops[i].rotation.y = s * sin(k * PI) * 0.5 + (t * 0.6 * s if level == 2 else 0.0)
		if level == 1: top_mats[i].set_shader_parameter("power", 0.5 + k * 2.0 + beat * 0.2)
		else: top_mats[i].set_shader_parameter("lit", 0.08 + k * 1.2 + beat * 0.08)
	if level == 5:
		_arcs(delta)


func swing(i: int, dir: Vector2) -> void:
	if level == 3:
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
