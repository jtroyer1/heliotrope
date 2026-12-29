class_name Rings
extends Node3D
## Two rails round the flower, sunk into the wood until something falls past. Then they come up
## with it and carry it round, and lean a little to the side where it is, because it is heavy.
## There is a light on them for everything that could be reached from there: let go at one of
## those, and that is where it goes. Once it has gone they settle, the way a coin does.

const R := Layout.RING_R
const HEIGHT := 0.86
const DIP := 0.115
const INNER := 2.985                     # between the flower and these there is dust, and outside of them as well
const OUTER := 3.755
const GEMS := 16
const BEADS := 20
const HOOP := 12

var grown := 0.0
var charged := false                     # it would take whatever comes by
var goal := 0.0
var up := 0.0
var at := 0.0                            # where on it the ball is
var way := 1
var gems: Array = []                     # [where to let go for it, its colour, its switch]
var near := -1                           # the one it has just got to
var ice := Color.WHITE
var _lean := Vector2.ZERO
var _high := 0.0
var _ph := 0.0
var _trail := 0.0
var _charge := 0.0
var _flash := 0.0
var _t := 0.0
var _frame: Node3D
var _steel: MeshInstance3D
var _dust: MeshInstance3D
var _dust_mat: ShaderMaterial
var _hard: ShaderMaterial
var _soft: ShaderMaterial
var _mm: MultiMesh
var _field: ShaderMaterial


func setup(view: TableView) -> void:
	_field = view.mat_field
	_hard = view.mat_metal
	_soft = Mats.art(Mats.make("sprout", {"tint": Vector3(0.32, 0.32, 0.36), "use_line": 0.18, "edge_glow": 0.10, "gloss": 1.6, "chrome": 1.0}))
	position = Geo.w3(Layout.FIELD_C)
	_frame = Node3D.new()
	add_child(_frame)
	# it begins at the front, and the two ends of it meet at the back
	var g := Geo.new()
	const N := 36
	for k in N:
		for s: float in [-1.0, 1.0]:
			g.born(k / float(N), (k + 1.0) / N)
			for e: float in [-1.0, 1.0]:
				var arc := PackedVector3Array()
				for j in 4: arc.append(Geo.w3(Vector2.from_angle(-PI * 0.5 + s * PI * (k + j / 3.0) / N) * (R + e * Layout.RING_GAUGE), 0.0))
				g.tube(arc, 0.045, 8, 1.0, false)
			if k % 3 != 1: continue
			# what keeps the two of them apart
			var u := Vector2.from_angle(-PI * 0.5 + s * PI * (k + 0.5) / N)
			var hoop := PackedVector3Array()
			for j in 7:
				var x := j / 3.0 - 1.0
				hoop.append(Geo.w3(u * (R + x * Layout.RING_GAUGE), -0.115 * sqrt(maxf(1.0 - x * x, 0.0)) - 0.012))
			g.tube(hoop, 0.022, 6, 1.0, false)
	_steel = view._mi(g.commit(), _soft, _frame)
	# and the dust: one flat disc with a hole in it. The shader knows the rest
	var d := Geo.new()
	var last := []
	for i in 145:
		var u := Vector2.from_angle(TAU * i / 144.0)
		var row := []
		for j in 2: row.append(d.vert(Geo.w3(u * (OUTER if j == 1 else INNER), 0.0), Vector3.UP, Vector2(i / 144.0, j)))
		if not last.is_empty(): d.quad(last[0], last[1], row[1], row[0])
		last = row
	_dust_mat = Mats.make("dust")
	_dust = view._mi(d.commit(), _dust_mat, _frame)
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_mm.mesh = q
	_mm.instance_count = GEMS + BEADS + HOOP
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = Mats.make("seed")
	mi.material_override.render_priority = 9
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -2, -30), Vector3(24, 12, 36))
	mi.top_level = true                   # (the lights are where they are on the table)
	add_child(mi)
	visible = false


## something has fallen past, and it takes it along
func take(a: float, round: int) -> void:
	at = a
	way = round
	goal = 1.0
	near = -1
	_flash = 1.0


func let_go() -> void:
	goal = 0.0
	near = -1
	gems = []
	_ph = at
	_flash = 1.0


func calm() -> void:
	goal = 0.0
	near = -1
	gems = []
	charged = false


## how high it is just there
func height(a: float, r := R) -> float: return _high - r * _lean.dot(Vector2.from_angle(a))


## where a ball lies on it: across, up the table, and how high
func seat(a: float) -> Vector3:
	var p := Layout.FIELD_C + Vector2.from_angle(a) * R
	return Vector3(p.x, p.y, maxf(height(a) - 0.015, 0.0))


## the way it is going just there
func along(a: float) -> Vector2: return Vector2(-sin(a), cos(a)) * way


func update(dt: float, cam: Camera3D) -> void:
	_t += dt
	visible = grown > 0.0
	if not visible:
		_mm.visible_instance_count = 0
		_field.set_shader_parameter("orbit", Vector4.ZERO)
		return
	_steel.material_override = _hard if grown >= 1.0 else _soft
	if grown < 1.0: _soft.set_shader_parameter("front", grown)
	up = move_toward(up, goal, dt * (2.1 if goal > up else 0.85))
	_flash = maxf(_flash - dt * 1.7, 0.0)
	_trail = move_toward(_trail, goal, dt * (1.6 if goal > 0.0 else 1.1))
	_charge = move_toward(_charge, 1.0 if charged and goal <= 0.0 else 0.0, dt * 1.4)
	if goal > 0.0:
		_high = 0.03 + HEIGHT * smoothstep(0.0, 1.0, up)
		_ph = at
		_lean = _lean.lerp(Vector2.from_angle(_ph) * minf(DIP, _high / (R + 0.40)), 1.0 - exp(-dt * 8.0))
	else:
		# a coin that settles goes round faster and faster, on its edge, the lower it is
		_high = 0.03 + HEIGHT * up * up
		if up > 0.0: _ph += dt * way * 7.5 / sqrt(up + 0.02)
		_lean = Vector2.from_angle(_ph) * minf(lerpf(0.21, DIP, up), _high / (R + 0.40)) * smoothstep(0.0, 0.10, up)
	_frame.position.y = _high
	_frame.quaternion = Quaternion(Vector3.UP, Vector3(_lean.x, 1.0, -_lean.y).normalized())
	_field.set_shader_parameter("orbit", Vector4(_high - 0.03, _lean.x, _lean.y, smoothstep(0.0, 0.25, up)))
	_dust.visible = grown >= 1.0 and (up > 0.0 or _trail > 0.0 or _charge > 0.0)
	if _dust.visible:
		_dust_mat.set_shader_parameter("up", smoothstep(0.0, 0.7, up))
		_dust_mat.set_shader_parameter("charge", _charge)
		_dust_mat.set_shader_parameter("trail", _trail)
		_dust_mat.set_shader_parameter("ball", fposmod(at / TAU, 1.0))
		_dust_mat.set_shader_parameter("way", float(way))
		_dust_mat.set_shader_parameter("burst", _flash * _flash)
		_dust_mat.set_shader_parameter("light", Vector3(ice.r, ice.g, ice.b))
	_lights(cam)


func _lights(cam: Camera3D) -> void:
	var n := 0
	var power := smoothstep(0.35, 1.0, up) * goal
	if power > 0.0:
		var toward := cam.global_basis
		for i in mini(gems.size(), GEMS):
			var a: float = gems[i][0]
			var c: Color = gems[i][1]
			var hot := i == near
			var p := Geo.w3(Layout.FIELD_C + Vector2.from_angle(a) * (R + 0.40), height(a, R + 0.40) + 0.10)
			var size := (0.46 + 0.07 * sin(_t * 16.0)) if hot else 0.29
			_mm.set_instance_transform(n, Transform3D(Basis(toward.x * size, toward.y * size, toward.z * size), p))
			_mm.set_instance_custom_data(n, Color(c.r, c.g, c.b, power * (1.0 if hot else 0.85)))
			n += 1
		# and where it would go if you let go of it now
		var from := seat(at)
		var go := along(at)
		var aim: Array = Layout.goal(gems[near][2]) if near >= 0 and near < gems.size() else []
		var c: Color = gems[near][1] if not aim.is_empty() else ice
		for i in BEADS:
			var u := fposmod(float(i) / BEADS + _t * 0.85, 1.0)
			if aim.is_empty() and i % 2 == 1: continue
			var q := _on(from, go, aim, u)
			var p := Geo.w3(Vector2(q.x, q.y), q.z + Layout.BALL_R)
			var r := _on(from, go, aim, minf(u + 0.04, 1.02))
			var x := Geo.w3(Vector2(r.x, r.y), r.z + Layout.BALL_R) - p
			x -= toward.z * x.dot(toward.z)
			x = x.normalized() if x.length() > 0.001 else toward.x
			var size := (0.070 if aim.is_empty() else 0.135) * smoothstep(0.0, 0.10, u)
			_mm.set_instance_transform(n, Transform3D(Basis(x * size * 1.9, toward.z.cross(x) * size, toward.z * size), p))
			_mm.set_instance_custom_data(n, Color(c.r, c.g, c.b, power * ((1.0 - u) * 0.55 if aim.is_empty() else 1.0)))
			n += 1
		if not aim.is_empty():
			var r := 0.58 + 0.08 * sin(_t * 12.0)
			for i in HOOP:
				var a := TAU * i / HOOP + _t * 2.0
				var p := Geo.w3(aim[0] + Vector2.from_angle(a) * r, 0.10)
				var x := Vector3(-sin(a), 0, -cos(a))
				x -= toward.z * x.dot(toward.z)
				x = x.normalized()
				_mm.set_instance_transform(n, Transform3D(Basis(x * 0.17, toward.z.cross(x) * 0.105, toward.z * 0.105), p))
				_mm.set_instance_custom_data(n, Color(c.r, c.g, c.b, power))
				n += 1
	_mm.visible_instance_count = n


func _on(from: Vector3, go: Vector2, aim: Array, u: float) -> Vector3:
	if aim.is_empty(): return from + Vector3(go.x, go.y, 0.0) * u * 2.6
	return Layout.bow(from, go, aim, u)
