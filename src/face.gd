class_name Face
extends Node3D
## The one who lives in the machine. It starts asleep. It turns toward light,
## which is to say: toward the ball, which is to say: toward you.

const TILT := 0.278                      # the face leans back to look up at you

var mat_mask: ShaderMaterial
var mat_iris: Array[ShaderMaterial] = []
var mat_lid: Array[ShaderMaterial] = []
var mat_petal: ShaderMaterial
var mat_petal_b: ShaderMaterial
var mat_line: ShaderMaterial
var mat_nose: ShaderMaterial
var lids: Array[Node3D] = []
var petals: Array = []                   # [node, angle, row]
var gem: MeshInstance3D

var open := PackedFloat32Array([0.0, 0.0])        # as shown
var open_goal := PackedFloat32Array([0.0, 0.0])
var held := PackedFloat32Array([0.0, 0.0])
var held_goal := PackedFloat32Array([0.0, 0.0])
var gaze := Vector2.ZERO
var look_at := Vector2(0, 6)
var bloom := 0.25
var bloom_goal := 0.25
var talk := 0.0
var wake := 0.0
var wake_goal := 0.1
var flinch := 0.0
var stray := 0.0                          # the two of them no longer look at the same thing
var love := 0.0                           # hearts, where it used to have pupils
var brow := PackedFloat32Array([0.0, 0.0])         # raised, 0..1: each answers to its own flipper
var brow_goal := PackedFloat32Array([0.0, 0.0])
var _brow_v := PackedFloat32Array([0.0, 0.0])
var _brows: Array[Node3D] = []
var _t := 0.0
var _blink := 3.0
var _blinking := 0.0


static func base_h(y: float) -> float:
	return TILT * maxf(y - 13.5, 0.0)


static func sdf(p: Vector2) -> float:
	var a := p.distance_to(Layout.EYES[0]) - 0.97
	var b := p.distance_to(Layout.EYES[1]) - 0.97
	var q := (p - Vector2(0.0, 15.0)) / Vector2(1.62, 1.22)
	var c := (q.length() - 1.0) * 1.3
	return _smin(_smin(a, b, 0.12), c, 0.34)


static func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


static func height(p: Vector2) -> float:
	var d := -sdf(p)
	var h := base_h(p.y) + 0.30 * (1.0 - exp(-maxf(d, 0.0) * 3.4))
	# brow swell
	var q := p - Vector2(0, 15.25)
	h += 0.16 * exp(-(q.x * q.x * 0.9 + q.y * q.y * 2.2))
	return h


func _ready() -> void:
	mat_mask = Mats.make("mask")
	mat_line = Mats.make("rail", {"tint": Vector3(0.2, 0.2, 0.2), "use_line": 0.6, "edge_glow": 3.2})
	mat_petal = Mats.make("glass", {"use_b": 0.0, "body": 0.30, "rim": 1.1})
	mat_petal_b = Mats.make("glass", {"use_b": 1.0, "body": 0.26, "rim": 1.0})
	_mask()
	for i in 2:
		_eye(i)
	_petals()


func _mi(mesh: Mesh, mat: Material, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _mask() -> void:
	var g := Geo.new()
	var nx := 56
	var ny := 44
	var rows := []
	for j in ny + 1:
		var row := []
		for i in nx + 1:
			var p := Vector2(lerpf(-2.05, 2.05, float(i) / nx), lerpf(13.3, 16.35, float(j) / ny))
			var e := 0.03
			var dx := height(p + Vector2(e, 0)) - height(p - Vector2(e, 0))
			var dy := height(p + Vector2(0, e)) - height(p - Vector2(0, e))
			var n := Vector3(-dx, 2.0 * e, dy).normalized()
			row.append(g.vert(Geo.w3(p, height(p)), n, Vector2(sdf(p), 0)))
		rows.append(row)
	for j in ny:
		for i in nx:
			g.quad(rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i])
	_mi(g.commit(), mat_mask)
	# a bright line round the whole face, and the brow-and-nose drawn in one stroke
	var ln := Geo.new()
	var c := Vector2(0, 14.75)
	var rim := PackedVector3Array()
	for k in 97:
		var a := TAU * k / 96.0
		var dir := Vector2(cos(a), sin(a))
		var lo := 0.2
		var hi := 2.6
		for it in 22:
			var mid := (lo + hi) * 0.5
			if sdf(c + dir * mid) < 0.0: lo = mid
			else: hi = mid
		var p := c + dir * lo
		rim.append(Geo.w3(p, height(p) + 0.01))
	ln.tube(rim, 0.032, 6, 1.0, false)
	# and a hem round each eye, where the mask was cut
	for e: Vector2 in Layout.EYES:
		var hem := PackedVector3Array()
		for k in 65:
			var q := e + Vector2.from_angle(TAU * k / 64.0) * 0.808
			hem.append(Geo.w3(q, height(q) + 0.004))
		ln.tube(hem, 0.027, 6, 1.0, false)
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		pts.append(Geo.w3(Vector2(0.0, 13.92), 0.50))
		pts.append(Geo.w3(Vector2(0.035 * s, 14.25), 0.62))
		pts.append(Geo.w3(Vector2(0.08 * s, 14.7), 0.74))
		var e := Layout.EYES[1] if s > 0.0 else Layout.EYES[0]
		var root_ := e + Vector2(cos(deg_to_rad(150.0)) * s, sin(deg_to_rad(150.0))) * 0.98
		pts.append(Geo.w3(root_, height(root_) + 0.09))
		ln.tube(_smooth(pts), 0.062, 8, 0.9)
		# the brow itself hangs from the bridge of the nose, and lifts
		var hinge := Node3D.new()
		hinge.position = pts[pts.size() - 1]
		add_child(hinge)
		var arch := PackedVector3Array()
		for k in 15:
			var a := deg_to_rad(lerpf(150.0, 22.0, k / 14.0))
			var q := e + Vector2(cos(a) * s, sin(a)) * lerpf(0.98, 1.06, sin(PI * k / 14.0))
			arch.append(Geo.w3(q, height(q) + 0.09) - hinge.position)
		var bg := Geo.new()
		bg.tube(_smooth(arch), 0.088, 8, 0.30)
		for i in bg.uv2.size(): bg.uv2[i] = Vector2(0.20, 0)
		_mi(bg.commit(), mat_line, hinge)
		_brows.append(hinge)
	for i in ln.uv2.size():
		ln.uv2[i] = Vector2(0.20, 0)
	_mi(ln.commit(), mat_line)
	var gg := Geo.new()
	gg.facets(Vector3.ZERO, Geo.gem_tris(6, 0.10, 0.03, -0.12, 0.17))
	gem = _mi(gg.commit(), Mats.make("crystal"))
	# the tip of the nose: a kite of cut glass, and something to hit
	var ng := Geo.new()
	var tris := Geo.gem_tris(4, 0.15, 0.05, -0.30, 0.25, 0.42)
	for t: Array in tris:
		for q in 3:
			t[q] = Vector3(t[q].x * 0.62, t[q].y, t[q].z * 1.35)
	ng.facets(Vector3.ZERO, tris)
	mat_nose = Mats.make("crystal")
	var nose := _mi(ng.commit(), mat_nose)
	nose.position = Geo.w3(Vector2(0, 13.94), 0.46)
	nose.rotation.x = 0.30
	var gp := Vector2(0, 15.28)
	gem.position = Geo.w3(gp, height(gp) + 0.10)


static func _smooth(p: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := p.size()
	for i in n - 1:
		for k in 4:
			out.append(Layout._catmull(p[maxi(i - 1, 0)], p[i], p[i + 1], p[mini(i + 2, n - 1)], k / 4.0))
	out.append(p[n - 1])
	return out


func _eye(i: int) -> void:
	var e := Layout.EYES[i]
	var n := Node3D.new()
	n.position = Geo.w3(e, base_h(e.y) - 0.02)
	n.rotation.x = atan(TILT)
	add_child(n)
	var q := QuadMesh.new()
	q.size = Vector2(1.62, 1.62)
	q.orientation = PlaneMesh.FACE_Y
	var m := Mats.make("iris")
	mat_iris.append(m)
	var iris := _mi(q, m, n)
	iris.position.y = 0.03
	var rim := Geo.new()
	rim.torus(Vector3(0, 0.05, 0), 0.82, 0.055, 40, 8)
	_mi(rim.commit(), mat_line, n)
	# eyelid: half a shell on a hinge
	var lid := Node3D.new()
	n.add_child(lid)
	var g := Geo.new()
	var prof := PackedVector2Array()
	for k in 13:
		var a := PI * 0.5 * k / 12.0
		prof.append(Vector2(cos(a) * 0.80, sin(a) * 0.50))
	g.lathe(Vector3.ZERO, prof, 40)
	var ml := Mats.make("lid")
	mat_lid.append(ml)
	_mi(g.commit(), ml, lid)
	var lash := Geo.new()
	for k in 9:
		var a := deg_to_rad(lerpf(28.0, 152.0, k / 8.0))
		var d := Vector3(cos(a), 0, sin(a))
		var L := 0.15 + 0.07 * sin(PI * k / 8.0)
		lash.tube(PackedVector3Array([d * 0.79 + Vector3(0, 0.02, 0), d * (0.79 + L * 0.55) + Vector3(0, 0.03, 0), d * (0.79 + L) + Vector3(0, 0.12, 0)]), 0.032, 6, 0.25)
	var edge := PackedVector3Array()
	for k in 41:
		var a := deg_to_rad(lerpf(-8.0, 188.0, k / 40.0))
		edge.append(Vector3(cos(a) * 0.805, 0.015, sin(a) * 0.805))
	lash.tube(edge, 0.034, 6)
	_mi(lash.commit(), mat_line, lid)
	lids.append(lid)


func _petals() -> void:
	var g := Geo.new()
	g.petal(Vector3.ZERO, Vector2(0, 1), 1.05, 0.62, 0.0, 0.16, 1.0)
	var mesh := g.commit()
	var c := Vector2(0, 14.75)
	for row in 2:
		var n := 11 if row == 0 else 10
		for k in n:
			var a := deg_to_rad(lerpf(8.0, 172.0, (k + (0.0 if row == 0 else 0.5)) / (n - 1.0 if row == 0 else float(n))))
			var dir := Vector2(cos(a), sin(a))
			var lo := 0.2
			var hi := 2.6
			for it in 18:
				var mid := (lo + hi) * 0.5
				if sdf(c + dir * mid) < 0.0: lo = mid
				else: hi = mid
			var p := c + dir * (lo - 0.10)
			var piv := Node3D.new()
			piv.position = Geo.w3(p, height(p) - 0.02 - row * 0.05)
			piv.rotation.y = a - PI * 0.5
			add_child(piv)
			var tilt := Node3D.new()
			piv.add_child(tilt)
			_mi(mesh, mat_petal if row == 0 else mat_petal_b, tilt)
			petals.append([tilt, a, row])


func update(delta: float, beat: float) -> void:
	_t += delta
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(2.2, 6.0)
		_blinking = 1.0
	_blinking = maxf(_blinking - delta * 7.0, 0.0)
	flinch = maxf(flinch - delta * 3.0, 0.0)
	talk = maxf(talk - delta * 5.0, 0.0)
	wake = lerpf(wake, wake_goal, 1.0 - exp(-delta * 2.0))
	bloom = lerpf(bloom, bloom_goal, 1.0 - exp(-delta * 1.6))
	var to := look_at - Vector2(0, 14.3)
	var g := Vector2(clampf(to.x / 5.0, -1.0, 1.0), clampf(to.y / 8.0, -1.0, 1.0))
	gaze = gaze.lerp(g, 1.0 - exp(-delta * 9.0))
	for i in 2:
		var dt := minf(delta, 0.03)
		_brow_v[i] += ((brow_goal[i] - brow[i]) * 700.0 - _brow_v[i] * 26.0) * dt
		brow[i] = clampf(brow[i] + _brow_v[i] * dt, -0.2, 1.3)
		var s := -1.0 if i == 0 else 1.0
		_brows[i].rotation = Vector3(0.10 * brow[i], s * 0.20 * brow[i], s * 0.05 * brow[i])
		open[i] = lerpf(open[i], open_goal[i], 1.0 - exp(-delta * 7.0))
		held[i] = lerpf(held[i], held_goal[i], 1.0 - exp(-delta * 8.0))
		var o := open[i] * (1.0 - sin(_blinking * PI) * 0.9 * (1.0 if held_goal[i] < 0.5 else 0.0))
		o = clampf(o - flinch * 0.25, 0.0, 1.0)
		mat_lid[i].set_shader_parameter("wake", wake)
		mat_lid[i].set_shader_parameter("shut", 1.0 - smoothstep(0.02, 0.28, o))
		var breathe := 0.012 * sin(_t * 1.3)
		lids[i].rotation.x = lerpf(0.0, -1.42, o) - breathe
		var wander := Vector2(sin(_t * (0.7 + 0.24 * i) + i * 2.6), cos(_t * (0.9 - 0.3 * i) + i * 1.1)) * 0.95
		mat_iris[i].set_shader_parameter("gaze", gaze.lerp(wander, stray * (0.9 if i == 0 else 0.55)))
		mat_iris[i].set_shader_parameter("love", love)
		mat_iris[i].set_shader_parameter("wake", clampf(wake * 0.6 + open[i] * 0.7, 0.0, 1.3))
		mat_iris[i].set_shader_parameter("held", held[i])
		mat_iris[i].set_shader_parameter("dilate", 0.45 + 0.35 * sin(_t * 0.7) * 0.5 + flinch * 0.5)
	mat_mask.set_shader_parameter("wake", wake)
	mat_mask.set_shader_parameter("talk", talk)
	mat_petal.set_shader_parameter("lit", 0.10 * bloom + talk * 0.5 + 0.10 * beat)
	mat_petal_b.set_shader_parameter("lit", 0.06 * bloom + talk * 0.35 + 0.06 * beat)
	gem.rotation.y += delta * 0.8
	mat_nose.set_shader_parameter("lit", 0.06 + wake * 0.2 + flinch * 1.2)
	for e: Array in petals:
		var n: Node3D = e[0]
		var a: float = e[1]
		var row: int = e[2]
		# each petal leans a little toward the light
		var lean := gaze.x * cos(a) * 0.10
		var wind := 0.035 * sin(_t * 1.1 + a * 3.0 + row)
		n.rotation.x = lerpf(1.25, 0.52 - row * 0.16, clampf(bloom, 0.0, 1.0)) + wind - lean + beat * 0.03
		var s := lerpf(0.42, 1.0, clampf(bloom, 0.0, 1.0)) * (1.0 + maxf(bloom - 1.0, 0.0) * 0.5) * (1.12 if row == 1 else 1.0)
		n.scale = Vector3(s, s, s)
