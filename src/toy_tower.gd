class_name ToyTower
extends Node3D
## The tower that stands in front of its face in the third hour. Seven floors, one ramp
## all the way round them, and a sign on the roof in case anybody was wondering.
##
## It is built from underneath: a new floor pushes the others up. It comes down the same
## way. Somebody knocks the lowest one out sideways, everything else drops with a thud,
## and a great deal of paper comes out.

signal changed(floors: int)

const H := 0.42                               # a floor
const FLOORS := 7
const SHEETS := 48

var floors := 0                               # how many are standing, as far as the ball is concerned
var standing := 0.0                           # .. and as far as the eye is
var call := 0.0                               # it would count, just now
var mat: ShaderMaterial
var _want := 0
var _wait := 0.0
var _pace := 0.28
var _tiers: Array[Node3D] = []                # the smallest first
var _y := PackedFloat32Array()
var _v := PackedFloat32Array()
var _loose: Array = []                        # [node, age, velocity, spin, axis]: on its way out
var _gone := PackedByteArray()                # is that one flying about just now
var _sign: Node3D
var _hurt := 0.0
var _lean := Vector2.ZERO                     # it rocks when it is hit
var _lv := Vector2.ZERO
var _paper: MultiMesh
var _sheets: Array = []                       # [position, velocity, axis, angle, age, size]
var _k := 0
var _t := 0.0


func _init() -> void:
	mat = Mats.make("toy", {"signs": Mats.t("res://assets/art/signs.png")})
	position = Geo.w3(Layout.TOWER)
	for j in range(1, FLOORS + 1):
		var n := Node3D.new()
		n.visible = false
		add_child(n)
		_mi(_tier(Layout.TOWER_R[j] - 0.02, Layout.TOWER_R[j - 1] - 0.04 if j > 1 else 0.0, j), mat, n)
		_tiers.append(n)
		_y.append(-H * 2.2)
		_v.append(0.0)
		_gone.append(0)
	_sign = Node3D.new()
	_tiers[0].add_child(_sign)
	_billboard()
	var q := Geo.new()
	q.tint = Color(0.93, 0.95, 0.97)
	# a sheet of paper, bent a little so that it catches the light
	var rows := []
	for i in 4:
		var u := i / 3.0 * 2.0 - 1.0
		var nn := Vector3(u * 0.5, 1.0, 0.0).normalized()
		rows.append([q.vert(Vector3(u * 0.105, 0.03 * u * u, -0.148), nn), q.vert(Vector3(u * 0.105, 0.03 * u * u, 0.148), nn)])
	for i in 3: q.quad(rows[i][0], rows[i + 1][0], rows[i + 1][1], rows[i][1])
	_paper = MultiMesh.new()
	_paper.transform_format = MultiMesh.TRANSFORM_3D
	_paper.mesh = q.commit()
	_paper.instance_count = SHEETS
	_paper.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _paper
	mi.material_override = Mats.make("paint", {"lit": 0.30, "gloss": 0.0})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 14, 24))
	add_child(mi)


func _mi(mesh: Mesh, m: Material, parent: Node) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	return i


## one turn of the ramp. It begins at the back, comes round the left, passes in front of
## you half way up, and at the back again it is one floor higher
func _tier(r: float, inner: float, j: int) -> Mesh:
	var g := Geo.new()
	var n := 52
	var wall := []
	var way := []
	var lip := []
	for i in n + 1:
		var u := float(i) / n
		var a := -PI * 0.5 - u * TAU              # x = cos, z = sin: the back is -z
		var out := Vector3(cos(a), 0.0, sin(a))
		var y := H * (1.0 + u) if j > 1 else H * 1.0 + H * 0.35 * u
		wall.append([
			g.vert(out * r, out, Vector2(u, 0.0), Vector2(0, j)),
			g.vert(out * (r - 0.012) + Vector3(0, H, 0), out, Vector2(u, 1.0), Vector2(0, j)),
			g.vert(out * (r - 0.012) + Vector3(0, H, 0), out, Vector2(u, 0.0), Vector2(4, j)),
			g.vert(out * (r - 0.016) + Vector3(0, y, 0), out, Vector2(u, 1.0), Vector2(4, j))])
		way.append([g.vert(out * inner + Vector3(0, y - 0.03, 0), Vector3.UP, Vector2(u, 0), Vector2(1, j)), g.vert(out * (r - 0.03) + Vector3(0, y - 0.03, 0), Vector3.UP, Vector2(u, 1), Vector2(1, j))])
		var c := []
		for k in 5:
			var b := PI * k / 4.0
			var nn := (out * cos(b) + Vector3.UP * sin(b)).normalized()
			c.append(g.vert(out * (r - 0.012) + Vector3(0, y - 0.015, 0) + nn * 0.034, nn, Vector2.ZERO, Vector2(2, j)))
		lip.append(c)
	for i in n:
		g.quad(wall[i][0], wall[i + 1][0], wall[i + 1][1], wall[i][1])
		g.quad(wall[i][2], wall[i + 1][2], wall[i + 1][3], wall[i][3])
		g.quad(way[i][0], way[i + 1][0], way[i + 1][1], way[i][1])
		for k in 4: g.quad(lip[i][k], lip[i + 1][k], lip[i + 1][k + 1], lip[i][k + 1])
	return g.commit()


## bigger than the roof it stands on. They always are
func _billboard() -> void:
	var g := Geo.new()
	var w := 1.12
	var h := 0.33
	var d := 0.05
	var flat := func(c: Vector3, x: Vector3, y: Vector3, nn: Vector3, kind: float, u := Rect2()) -> void:
		var q := []
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append(g.vert(c + x * e.x + y * e.y, nn, u.position + u.size * Vector2(0.5 + e.x * 0.5, 0.5 - e.y * 0.5), Vector2(kind, 0)))
		g.quad(q[0], q[1], q[2], q[3])
	flat.call(Vector3(0, h, d), Vector3(w, 0, 0), Vector3(0, h, 0), Vector3.BACK, 3.0, Rect2(0.5, 0.027, 0.5, 0.147))
	flat.call(Vector3(0, h, -d), Vector3(w, 0, 0), Vector3(0, h, 0), Vector3.FORWARD, 4.0)
	flat.call(Vector3(0, h * 2.0, 0), Vector3(w, 0, 0), Vector3(0, 0, d), Vector3.UP, 4.0)
	for s: float in [-1.0, 1.0]: flat.call(Vector3(w * s, h, 0), Vector3(0, 0, d), Vector3(0, h, 0), Vector3(s, 0, 0), 4.0)
	# a frame, and three legs
	g.tint = Color.WHITE
	var ring := PackedVector3Array([Vector3(-w, 0, d), Vector3(w, 0, d), Vector3(w, h * 2.0, d), Vector3(-w, h * 2.0, d), Vector3(-w, 0, d)])
	var c0 := g.v.size()
	for k in 4: g.tube(PackedVector3Array([ring[k], ring[k + 1]]), 0.032, 6)
	for x: float in [-0.55, 0.0, 0.55]: g.tube(PackedVector3Array([Vector3(x * 0.5, -0.42, -0.02), Vector3(x, 0.02, -0.02)]), 0.03, 6)
	for k in range(c0, g.uv2.size()): g.uv2[k] = Vector2(4, 0)
	_mi(g.commit(), mat, _sign)
	_sign.position = Vector3(0, H * 1.35 + 0.16, 0.0)
	_sign.rotation.x = -0.42                  # so that you can read it from where you sit


# ------------------------------------------------------------------ what can happen to it
## go up, a floor at a time, until there are this many
func build(to := FLOORS, pace := 0.28) -> void:
	_want = to
	_pace = pace


## somebody did something else: the lowest floor goes, away from wherever that came from
func knock(from: Vector2, hard := 1.0) -> void:
	_want = maxi(floors - 1, 0)
	_out(from, hard)
	_wait = _pace


## and somebody did the same thing twice
func grow() -> void:
	_want = mini(floors + 1, FLOORS)
	_wait = 0.0


## all of it, at once
func fall() -> void:
	_want = 0
	while floors > 0: _out(Vector2.from_angle(randf() * TAU) * 3.0 + Layout.TOWER, randf_range(0.7, 1.4))
	_scatter(30, 0.8)


## it was only ever here for this one hour
func leave() -> void:
	_want = 0
	if floors > 0:
		floors = 0
		changed.emit(0)


func shudder(from: Vector2, much := 1.0) -> void:
	_hurt = maxf(_hurt, 0.5 * much)
	_lv += (Layout.TOWER - from).normalized() * 1.7 * much


func _out(from: Vector2, hard: float) -> void:
	if floors <= 0: return
	var j := floors - 1
	var side := Layout.TOWER.x - from.x
	var dir := Vector3(signf(side) if absf(side) > 0.15 else (1.0 if randf() < 0.5 else -1.0), 0.0, randf_range(0.15, 0.6)).normalized()
	_loose.append([_tiers[j], 0.0, dir * 9.0 * hard + Vector3(0, 1.4, 0), 2.6 * hard, dir.cross(Vector3.UP).normalized() * -1.0, _tiers[j].position])
	_gone[j] = 1
	floors -= 1
	_hurt = 1.0
	_lv += Vector2(-dir.x, 0.3) * 1.2
	_scatter(12, _y[j])
	changed.emit(floors)


## memos, mostly
func _scatter(n: int, y: float) -> void:
	for k in n:
		var a := randf() * TAU
		var r: float = Layout.TOWER_R[mini(floors + 1, FLOORS)] * 0.9
		var d := Vector3(cos(a), 0, sin(a))
		var s := [d * r + Vector3(0, y + randf() * 0.4, 0), d * randf_range(1.0, 3.6) + Vector3(0, randf_range(2.6, 6.4), 0),
			Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf() * TAU, 0.0, randf_range(0.85, 1.25)]
		if _sheets.size() < SHEETS: _sheets.append(s)
		else:
			_sheets[_k % SHEETS] = s
			_k += 1


## nothing here at all, and nothing in the air
func clear() -> void:
	_want = 0
	floors = 0
	standing = 0.0
	for j in FLOORS:
		_y[j] = -H * 2.2
		_v[j] = 0.0
		_gone[j] = 0
		_tiers[j].visible = false
	_loose.clear()
	_sheets.clear()
	_paper.visible_instance_count = 0
	changed.emit(0)


# ------------------------------------------------------------------ the frame
func busy() -> bool:
	return floors > 0 or _want > 0 or standing > 0.01 or not _loose.is_empty() or not _sheets.is_empty()


func update(dt: float) -> float:
	_t += dt
	var thud := 0.0
	if not busy():
		visible = false
		return 0.0
	visible = true
	_wait -= dt
	if floors < _want and _wait <= 0.0:
		# the one underneath comes up out of the wood
		_wait = _pace
		var j := floors
		_gone[j] = 0
		for q in range(_loose.size() - 1, -1, -1):
			if _loose[q][0] == _tiers[j]: _loose.remove_at(q)
		_tiers[j].transform = Transform3D.IDENTITY
		_y[j] = -H * 2.2 if floors == 0 else minf(_y[maxi(j - 1, 0)] - H, 0.0)
		_v[j] = 0.0
		floors += 1
		_hurt = maxf(_hurt, 0.35)
		changed.emit(floors)
	elif floors > _want and _wait <= 0.0:
		_wait = 0.08
		_out(Vector2.from_angle(randf() * TAU) + Layout.TOWER, 1.0)
	standing = move_toward(standing, floors, dt * maxf(3.6, absf(standing - floors) * 6.0))
	_hurt = maxf(_hurt - dt * 2.6, 0.0)
	mat.set_shader_parameter("hurt", _hurt)
	mat.set_shader_parameter("call", call)
	_lv += (-_lean * 210.0 - _lv * 9.0) * dt
	_lean += _lv * dt
	for j in FLOORS:
		if _gone[j] == 1: continue
		var goal := H * (floors - 1 - j) if j < floors else -H * 2.4
		if _y[j] < goal - 0.001:
			# pushed up from below: quick, and a little too far
			_v[j] = maxf(_v[j], 0.0)
			_v[j] += ((goal - _y[j]) * 420.0 - _v[j] * 26.0) * dt
			_y[j] = minf(_y[j] + _v[j] * dt, goal)
			if _y[j] >= goal: _v[j] = 0.0
		elif _y[j] > goal + 0.001:
			_v[j] -= 30.0 * dt if j < floors else 9.0 * dt
			_y[j] += _v[j] * dt
			if _y[j] <= goal:
				if j < floors and _v[j] < -1.4 and j == floors - 1: thud = maxf(thud, clampf(-_v[j] / 5.0, 0.2, 1.0))
				_y[j] = goal
				_v[j] = 0.0
		var n := _tiers[j]
		n.visible = _y[j] > -H * 2.1 or j < floors
		if n.visible:
			# the higher up, the further it leans
			var e := (_y[j] + H) * 0.5
			n.position = Vector3(_lean.x * e * 0.30, _y[j], -_lean.y * e * 0.30)
			n.rotation = Vector3(-_lean.y * 0.10, 0.0, -_lean.x * 0.10)
	var k := 0
	while k < _loose.size():
		var e: Array = _loose[k]
		e[1] += dt
		var u: float = e[1]
		var n: Node3D = e[0]
		var p: Vector3 = e[5] + (e[2] as Vector3) * u * (1.0 - 0.35 * u) + Vector3(0, -7.0 * u * u, 0)
		n.transform = Transform3D(Basis(e[4], float(e[3]) * u * u * 2.2), p)
		if u > 0.85:
			n.visible = false
			n.transform = Transform3D.IDENTITY
			var j := _tiers.find(n)
			_gone[j] = 0
			_y[j] = -H * 2.4
			_v[j] = 0.0
			_loose.remove_at(k)
		else: k += 1
	_flutter(dt)
	return thud


func _flutter(dt: float) -> void:
	var i := 0
	while i < _sheets.size():
		var s: Array = _sheets[i]
		s[4] += dt
		var v: Vector3 = s[1]
		# paper stops being thrown almost at once, and after that it takes its time
		var k := 1.0 - exp(-dt * 2.6)
		v = v.lerp(Vector3(1.1 * sin(_t * 3.1 + s[3]), -1.35, 0.8 * cos(_t * 2.3 + float(s[3]) * 2.0)), k)
		s[1] = v
		s[0] += v * dt
		if s[0].y < 0.03 or s[4] > 5.0:
			_sheets.remove_at(i)
			continue
		var a: float = s[3] + _t * 2.4 + sin(_t * 4.0 + float(s[3])) * 0.8
		var here := minf(minf(s[4] * 9.0, 1.0), clampf(s[0].y * 2.5, 0.0, 1.0))
		_paper.set_instance_transform(i, Transform3D(Basis(s[2], a) * Basis.from_scale(Vector3.ONE * maxf(s[5] * here, 0.001)), s[0]))
		i += 1
	_paper.visible_instance_count = _sheets.size()
