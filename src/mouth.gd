class_name Mouth
extends Node3D
## Its mouth. In the first hour there is none. When it has learned that there are words, a
## line opens in the wood, right where one would be, and from then on it moves when it talks.
##
## Now and then it stays open. Then it wants to be told something; and a ball that goes in
## there is chewed over, and answered, and given back.

const CHEW := 1.15

var goal := 0.0                      # 1: open, and waiting for a ball
var grown := 0.0                     # how much of it there is
var gone := 0.0                      # 1 while something stands on top of it
var grin := 0.0                      # it smiles whether it means it or not
var smile := 0.35
var voice := 0.0                     # what it is saying just now, as loud as that is
var chew := 0.0
var near := 0.0                      # there is a ball coming
var door := 0.0                      # the round door right below it is open so far
var open := 0.0                      # and this is how far it is open

var _mat: ShaderMaterial
var _field: ShaderMaterial
var _smile := 0.3
var _wide := 1.0
var _t := 0.0


func setup(field: ShaderMaterial) -> void:
	_field = field
	_mat = Mats.make("mouth")
	_mat.set_shader_parameter("lamp", Layout.Lamp.ARROW_FACE)
	_mat.set_shader_parameter("knock", Layout.Lamp.KNOCK_1)
	position = Geo.w3(Layout.MOUTH)
	var m := MeshInstance3D.new()
	m.mesh = _cook()
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-1.5, -1.3, -1.0), Vector3(3.0, 1.8, 2.0))
	add_child(m)


func _cook() -> ArrayMesh:
	var g := Geo.new()
	var H := Layout.MOUTH_HALF
	# lips: a round bead that is thick in the middle and runs out thin
	g.tint = Color(1, 0, 0)
	for side: float in [1.0, -1.0]:
		var rows := []
		for i in 41:
			var u := i / 20.0 - 1.0
			var full := 1.0 - u * u
			# the upper one has a dip in the middle
			var r := 0.030 + 0.062 * pow(full, 0.6) * (1.0 - (0.16 * exp(-u * u * 90.0) if side > 0.0 else 0.0))
			var row := []
			for j in 13:
				var a := TAU * j / 12.0
				var nn := Vector3(0.0, sin(a), -cos(a))
				row.append(g.vert(Vector3(0.0, 0.012 + nn.y * r * 0.92, nn.z * r), nn, Vector2(u, side), Vector2(r * 0.90, 0.0)))
			rows.append(row)
		for i in 40:
			for j in 12: g.quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])
	# teeth: porcelain, every one with its edges rounded. The upper ones bite in front of the lower
	g.tint = Color(0, 0, 1)
	for side: float in [1.0, -1.0]:
		var n := 8 if side > 0.0 else 7
		var x := -0.80 if side > 0.0 else -0.70
		var step := -2.0 * x / n
		for i in n:
			var u0 := x + step * i
			var mid := u0 + step * 0.5
			var long := (0.125 if side > 0.0 else 0.100) * (1.0 - 0.45 * mid * mid)
			_tooth(g, u0 + 0.010, u0 + step - 0.010, long, side, -0.045 if side > 0.0 else -0.075)
	# and what is behind them
	g.tint = Color(0, 0, 0)
	var grid := []
	for i in 33:
		var u := (i / 16.0 - 1.0)
		var row := []
		for j in 17:
			var v := j / 8.0 - 1.0
			var p := func(uu: float, vv: float) -> Vector3:
				var lens := (1.0 - uu * uu) * 1.42 * H.y
				var s := clampf((1.0 - vv * vv) * (1.0 - uu * uu) * 3.4, 0.0, 1.0)
				return Vector3(uu * H.x * 1.22, -0.035 - 0.95 * pow(s, 0.55), -vv * maxf(lens, 0.02) + (0.18 - 0.55 * uu * uu) * 0.0)
			var du: Vector3 = p.call(minf(u + 0.02, 1.0), v) - p.call(maxf(u - 0.02, -1.0), v)
			var dv: Vector3 = p.call(u, minf(v + 0.02, 1.0)) - p.call(u, maxf(v - 0.02, -1.0))
			var nn := du.cross(dv).normalized()
			if nn.y < 0.0: nn = -nn
			if not nn.is_finite() or nn == Vector3.ZERO: nn = Vector3.UP
			row.append(g.vert(p.call(u, v), nn, Vector2(u, 0.0)))
		grid.append(row)
	for i in 32:
		for j in 16: g.quad(grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j])
	g.tint = Color(0, 1, 0)
	var tongue := []
	for i in 21:
		var u := i / 10.0 - 1.0
		var row := []
		for j in 15:
			var v := j / 7.0 - 1.0
			var p := func(uu: float, vv: float) -> Vector3:
				var s := sqrt(maxf(1.0 - uu * uu * (0.75 + 0.25 * vv) - vv * vv * 0.9, 0.0))
				return Vector3(uu * 0.50, -1.02 + 0.44 * s - 0.05 * s * exp(-uu * uu * 40.0), 0.05 - vv * 0.30)
			var du: Vector3 = p.call(minf(u + 0.04, 1.0), v) - p.call(maxf(u - 0.04, -1.0), v)
			var dv: Vector3 = p.call(u, minf(v + 0.04, 1.0)) - p.call(u, maxf(v - 0.04, -1.0))
			var nn := du.cross(dv).normalized()
			if nn.y < 0.0: nn = -nn
			if not nn.is_finite() or nn == Vector3.ZERO: nn = Vector3.UP
			row.append(g.vert(p.call(u, v), nn, Vector2(u, 0.0), Vector2(0.0, clampf(0.5 - 0.5 * v, 0.0, 1.0) * maxf(1.0 - u * u, 0.0))))
		tongue.append(row)
	for i in 20:
		for j in 14: g.quad(tongue[i][j], tongue[i][j + 1], tongue[i + 1][j + 1], tongue[i + 1][j])
	return g.commit()


## one tooth, from `a` to `b` along the lip and `long` out of the gum
func _tooth(g: Geo, a: float, b: float, long: float, side: float, z: float) -> void:
	var out := PackedVector2Array()          # x along the lip (in half mouths), y out of the gum
	var w := (b - a) * Layout.MOUTH_HALF.x
	var r := minf(w * 0.42, long * 0.55)
	out.append(Vector2(0.0, -0.05)); out.append(Vector2(w, -0.05))
	for k in 6:
		var q := PI * 0.5 * k / 5.0
		out.append(Vector2(w - r + r * cos(q), long - r + r * sin(q)))
	for k in 6:
		var q := PI * 0.5 * k / 5.0
		out.append(Vector2(r - r * sin(q), long - r + r * cos(q)))
	var mid := Vector2(w * 0.5, long * 0.35)
	var rows := [[], [], [], []]
	var bev := w * 0.13
	for p in out:
		var d := (p - mid).normalized()
		for k in 4:
			var q: Vector2 = p - d * [0.0, 0.0, bev, bev * 2.2][k]
			var y: float = z + [-0.20, -0.055, -0.012, 0.0][k]
			var nn := Vector3(d.x, [0.0, 0.35, 1.2, 4.0][k], d.y * side).normalized()
			rows[k].append(g.vert(Vector3(0.0, y, 0.0), nn, Vector2(a + q.x / Layout.MOUTH_HALF.x, side), Vector2(-q.y, 0.0)))
	var m := out.size()
	for k in 3:
		for i in m: g.quad(rows[k][i], rows[k][(i + 1) % m], rows[k + 1][(i + 1) % m], rows[k + 1][i])
	var c := g.vert(Vector3(0.0, z + 0.004, 0.0), Vector3.UP, Vector2(a + mid.x / Layout.MOUTH_HALF.x, side), Vector2(-mid.y, 0.0))
	for i in m: g.tri(c, rows[3][i], rows[3][(i + 1) % m])


## there is something in it
func eat() -> void:
	goal = 0.0
	chew = CHEW


func shut() -> void:
	goal = 0.0
	chew = 0.0


func update(delta: float) -> void:
	_t += delta
	chew = maxf(chew - delta, 0.0)
	var there := grown * (1.0 - smoothstep(0.0, 0.25, gone))
	visible = there > 0.01
	var want := goal * (1.0 + 0.24 * near)
	if goal <= 0.0: want = maxf(clampf(voice * 1.25, 0.0, 0.8), 0.30 * grin)
	var wide := 1.0 + 0.16 * grin - 0.10 * clampf(want, 0.0, 1.0)
	var bend := lerpf(smile, 1.0, grin) * (1.0 - 0.75 * clampf(want, 0.0, 1.0) * (1.0 - grin))
	if chew > 0.0:
		want = 0.10 * absf(sin(_t * 9.0))
		wide = 0.80 + 0.09 * sin(_t * 9.0)
		bend = 0.35 * sin(_t * 4.5)
	# right below the lip there is a round door. As long as that is open it talks through its teeth
	want = minf(want, lerpf(2.0, 0.12, smoothstep(0.0, 0.5, door)))
	open = lerpf(open, want * there, 1.0 - exp(-delta * (20.0 if want > open else 13.0)))
	if open < 0.004: open = 0.0
	_smile = lerpf(_smile, bend, 1.0 - exp(-delta * 9.0))
	_wide = lerpf(_wide, wide, 1.0 - exp(-delta * 10.0))
	position.y = lerpf(-0.12, 0.0, smoothstep(0.0, 0.5, there))
	var m := Vector4(open, _smile, _wide, there)
	_mat.set_shader_parameter("mouth", m)
	_mat.set_shader_parameter("door", door)
	_field.set_shader_parameter("mouth", m)
	_mat.set_shader_parameter("lick", 1.0 if goal > 0.0 and near <= 0.0 and fposmod(_t, 5.0) < 0.8 else 0.0)
