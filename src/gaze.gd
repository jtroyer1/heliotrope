class_name Gaze
extends Node3D
## The right eye, once it has learned to do more than look. What it catches it takes into a
## barrel that comes up out of the eye, and a string of lights shows where that would go.

const BEADS := 24
const RING := 12
const TEETH := 18

var goal := 0.0                          # somebody is in there
var loaded := 0.0                        # how far the barrel has come out
var grown := 0.0                         # the ring round the eye that it needs for that
var right := 0.0                         # it is looking at something it wants
var hot := Color.WHITE
var cold := Color.WHITE
var kick := 0.0
var _was := PackedVector3Array()
var _now := PackedVector3Array()
var _go := 1.0
var _t := 0.0
var _mm: MultiMesh
var _turret: Node3D
var _tubes: Array[MeshInstance3D] = []
var _teeth: MeshInstance3D
var _hard: ShaderMaterial
var _soft: ShaderMaterial
var _lean := Vector2(0, -0.4)


func setup(metal: ShaderMaterial, line: ShaderMaterial) -> void:
	var e := Layout.EYES[1]
	var root := Node3D.new()
	root.position = Geo.w3(e, Face.base_h(e.y))
	root.rotation.x = atan(Face.TILT)
	add_child(root)
	_hard = metal
	_soft = Mats.art(Mats.make("sprout", {"tint": Vector3(0.32, 0.32, 0.36), "use_line": 0.18, "edge_glow": 0.10, "gloss": 1.6, "chrome": 1.0}))
	# a ring of teeth, like the one on a lens
	var g := Geo.new()
	for k in TEETH:
		g.born(k / float(TEETH), (k + 0.8) / TEETH)
		var arc := PackedVector3Array()
		for j in 5:
			var a := TAU * (k + 0.16 + 0.17 * j) / TEETH
			arc.append(Vector3(cos(a) * 0.925, 0.055, sin(a) * 0.925))
		g.tube(arc, 0.050, 6, 1.0)
	_teeth = _mi(g.commit(), _soft, root)
	# three tubes, one inside the other
	_turret = Node3D.new()
	root.add_child(_turret)
	for j in 3:
		var r := 0.700 - 0.115 * j
		var h := 0.36
		var w := 0.055
		var b := Geo.new()
		b.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r, 0.0), Vector2(r, h - 0.02), Vector2(r - 0.012, h), Vector2(r - w + 0.012, h), Vector2(r - w, h - 0.02), Vector2(r - w, 0.0)]), 40)
		_tubes.append(_mi(b.commit(), metal, _turret))
		var lip := Geo.new()
		lip.torus(Vector3(0, h, 0), r - w * 0.5, 0.030, 40, 6)
		_mi(lip.commit(), line, _tubes[j])
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_mm.mesh = q
	_mm.instance_count = BEADS + RING
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = Mats.make("seed")
	mi.material_override.render_priority = 9
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -2, -30), Vector3(24, 12, 36))
	add_child(mi)


func _mi(mesh: Mesh, mat: Material, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## it looks at something else: this is the way a ball would take there
func aim(way: PackedVector3Array) -> void:
	var a := PackedVector3Array()
	for i in 48:
		var x := i / 47.0 * (way.size() - 1)
		var k := mini(int(x), way.size() - 2)
		a.append(way[k].lerp(way[k + 1], x - k))
	_was = _line() if not _now.is_empty() else a
	_now = a
	_go = 0.0


func _line() -> PackedVector3Array:
	var out := PackedVector3Array()
	var k := smoothstep(0.0, 1.0, _go)
	for i in _now.size(): out.append(_was[i].lerp(_now[i], k))
	return out


## how high the ball sits in there
func rest() -> Vector3:
	var c := _turret.global_transform * Vector3(0, _tubes[2].position.y + 0.36, 0)
	return Vector3(c.x, -c.z, maxf(c.y - Layout.BALL_R + 0.02, 0.05))


func update(dt: float, cam: Camera3D) -> void:
	_t += dt
	kick = maxf(kick - dt * 3.4, 0.0)
	_teeth.visible = grown > 0.0
	_teeth.material_override = _hard if grown >= 1.0 else _soft
	if grown < 1.0: _soft.set_shader_parameter("front", grown)
	_teeth.rotation.y = loaded * 1.1 + (0.0 if right < 0.5 else 0.12 * sin(_t * 9.0))
	loaded = move_toward(loaded, goal, dt * (2.6 if goal > loaded else 4.2))
	_go = minf(_go + dt * 5.5, 1.0)
	_turret.visible = loaded > 0.0
	if not _turret.visible:
		_mm.visible_instance_count = 0
		return
	var line := _line()
	if not line.is_empty(): line[0] = rest()          # it starts where the ball is
	var end := line[line.size() - 1] if not line.is_empty() else Vector3(0, 5, 0)
	var to := (Vector2(end.x, end.y) - Layout.EYES[1]).normalized()
	_lean = _lean.lerp(to, 1.0 - exp(-dt * 9.0))
	# it leans over to where it is looking (up here is away from the wood, x to the right, z toward you)
	_turret.rotation = Vector3(-_lean.y, 0.0, -_lean.x) * 0.50 * smoothstep(0.3, 1.0, loaded)
	for j in 3:
		var u := smoothstep(0.12 * j, 0.62 + 0.19 * j, loaded)
		_tubes[j].position.y = lerpf(-0.40, 0.02 + 0.265 * j, u) - kick * 0.17 * j
	var toward := cam.global_transform.basis
	var n := 0
	var power := smoothstep(0.45, 1.0, loaded)
	if not line.is_empty() and power > 0.0 and goal > 0.0:
		var c := cold.lerp(hot, right)
		for i in BEADS:
			var u := fposmod(float(i) / BEADS + _t * 0.62, 1.0)
			var p := _on(line, u)
			var x := (_on(line, minf(u + 0.03, 1.0)) - p)
			x -= toward.z * x.dot(toward.z)
			x = x.normalized() if x.length() > 0.001 else toward.x
			var size := lerpf(0.085, 0.15, right) * smoothstep(0.0, 0.12, u)
			_mm.set_instance_transform(n, Transform3D(Basis(x * size * 1.9, toward.z.cross(x) * size, toward.z * size), p))
			_mm.set_instance_custom_data(n, Color(c.r, c.g, c.b, power * lerpf(0.45, 1.0, right)))
			n += 1
		# and a ring round whatever it is
		var r := lerpf(0.52, 0.62 + 0.10 * sin(_t * 11.0), right)
		for i in RING:
			var a := TAU * i / RING + _t * 1.8
			var p := Geo.w3(Vector2(end.x, end.y) + Vector2.from_angle(a) * r, 0.10)
			var x := Vector3(-sin(a), 0, -cos(a))
			x -= toward.z * x.dot(toward.z)
			x = x.normalized()
			var size := lerpf(0.055, 0.11, right)
			_mm.set_instance_transform(n, Transform3D(Basis(x * size * 1.6, toward.z.cross(x) * size, toward.z * size), p))
			_mm.set_instance_custom_data(n, Color(c.r, c.g, c.b, power * lerpf(0.40, 1.0, right)))
			n += 1
	_mm.visible_instance_count = n


func _on(line: PackedVector3Array, u: float) -> Vector3:
	var x := u * (line.size() - 1)
	var i := mini(int(x), line.size() - 2)
	var q := line[i].lerp(line[i + 1], x - i)
	return Geo.w3(Vector2(q.x, q.y), q.z + Layout.BALL_R)
