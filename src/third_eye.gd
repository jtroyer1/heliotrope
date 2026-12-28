class_name ThirdEye
extends Node3D
## Up the bridge of the nose, one ball wide and very steep, there is a third eye. It
## glows; it opens a little when you come near; it looks as if it knows something.
##
## It is a sheet of plywood on a hinge. The machine painted it on one night, because it
## had read that people have one, and it would have liked to have one too. When a ball
## gets all the way up there the sheet swings round and shows you its back, and that is
## the end of that. After that it tries antennas.

const TILT := deg_to_rad(-38.0)               # it leans back to be looked at
const AT := Vector3(0.0, 1.97, -15.86)        # the middle of it
const HALF := Vector2(0.92, 0.48)

var exposed := false                          # somebody has been up there
var believe := 1.0                            # .. how much it still glows
var up := 0.0                                 # the antennas, 0 folded away .. 1
var up_goal := 0.0
var listen := 0.0                             # it hears static just now
var near := 0.0                               # a ball is close by
var dare := 0.0                               # seconds: now it really wants you to believe it
var lit := 0.0                                # the slide, while somebody is on it
var call := 0.25
var gone := 0.0                               # 1 while something stands in front of the nose
var grown := 1.0                              # it begins as a button. Every lie makes it a little longer

var _was := -1.0
var _path: PackedVector3Array
var _far := 1.0                               # how long the slide is
var _button: MeshInstance3D                   # the end of its nose, wherever that is now
var _skin: MeshInstance3D
var _lips: MeshInstance3D
var _wires: MeshInstance3D
var _seat: Node3D
var _hard: Array[ShaderMaterial] = []         # what those three are made of ..
var _soft: Array[ShaderMaterial] = []         # .. and while there is less of them than there will be
var _bump := 0.0

var _mat: ShaderMaterial
var _rays: ShaderMaterial
var _slide: ShaderMaterial
var _pivot: Node3D
var _turn := 0.0                              # 0 the painted side .. PI the other one
var _v := 0.0
var _ant: Array[Node3D] = []
var _rods: Array = []
var _tips: Array[ShaderMaterial] = []
var _thread: MeshInstance3D
var _pair := 0.0                              # both lamps, always the same: that is all they can do
var _pair_t := 0.0
var _hue := 0.0
var _open := 0.1
var _gaze := Vector2.ZERO
var _t := 0.0
var _step := 0.0
var _build := 0.0                             # until it has the antennas ready


func setup(lay: Layout, line: ShaderMaterial, metal: ShaderMaterial, shell: ShaderMaterial) -> void:
	_path = lay.rails[Layout.Way.NOSE].pts
	_far = lay.rails[Layout.Way.NOSE].length
	_hard = [shell, line, metal]
	_soft = [Mats.art(Mats.make("sprout", {"tint": Vector3(0.03, 0.03, 0.035), "use_line": 0.04, "edge_glow": 1.1, "gloss": 1.2, "chrome": 0.35})),
		Mats.make("sprout", {"tint": Vector3(0.2, 0.2, 0.2), "use_line": 0.6, "edge_glow": 3.2}),
		Mats.art(Mats.make("sprout", {"tint": Vector3(0.32, 0.32, 0.36), "use_line": 0.18, "edge_glow": 0.10, "gloss": 1.6, "chrome": 1.0}))]
	_nose(lay.rails[Layout.Way.NOSE].pts, lay.rails[Layout.Way.NOSE].step, line, shell)
	var b := Geo.new()
	b.tint = Color(1, 0, 0)
	b.sphere(Vector3.ZERO, 0.235, 24, 14, Vector3(1.0, 0.92, 1.0))
	_button = _mi(b.commit(), Mats.make("solid", {"gloss": 2.2}))
	var g := Geo.new()
	g.born(0.86, 1.0)
	for w: int in [Layout.Way.BROW_L, Layout.Way.BROW_R]:
		var pts := lay.rails[w].pts
		var i := 0
		while pts[i].y < 16.06: i += 1               # they begin behind the sheet
		Works.wires(g, pts, i, pts.size(), 16)
	# two posts carry the ring, two more the far end of the wires
	g.born(0.55, 0.84)
	for s: float in [-1.0, 1.0]:
		Works.post(g, Vector2(s * (HALF.x + 0.06), 15.86), 0.4, 2.02, 0.055)
	_wires = _mi(g.commit(), metal)
	_eye(line, metal)
	_antennas(metal)


func _mi(mesh: Mesh, mat: Material, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## the slide, and the two sides of the nose it is let into
func _nose(pts: PackedVector3Array, step: float, line: ShaderMaterial, shell: ShaderMaterial) -> void:
	_slide = Mats.art(Mats.make("nose"))
	var floor_ := Geo.new()
	var skin := Geo.new()
	var lips := [PackedVector3Array(), PackedVector3Array()]
	var rows := []
	var flanks := [[], []]
	var n := pts.size()
	for i in range(0, n, 2):
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 1, n - 1)]
		var up_ := Vector3(0.0, b.y - a.y, b.z - a.z).normalized()          # out of the floor: x, height, toward you
		var q := pts[i]
		var t := float(i) / (n - 1)
		var wide := lerpf(0.25, 0.20, smoothstep(0.0, 0.25, t))
		var high := 0.20 * smoothstep(0.02, 0.22, t)
		var row := []
		skin.born(t * 0.84, t * 0.84)
		for k: Array in [[-1.0, 1.0, -1.6], [-0.62, 0.30, -1.25], [-0.5, 0.05, -1.0], [0.0, 0.0, 0.0], [0.5, 0.05, 1.0], [0.62, 0.30, 1.25], [1.0, 1.0, 1.6]]:
			var x: float = k[0]
			var side := clampf(absf(x) * 2.0 - 1.0, 0.0, 1.0)
			var px := (wide * 2.0 * minf(absf(x), 0.5) + 0.17 * side * (0.4 + 0.6 * smoothstep(0.0, 0.2, t))) * signf(x)
			var h := high * float(k[1])
			var pos := Vector3(px, q.z + 0.012 + h * up_.y, -q.y + h * up_.z)
			var nor := (up_ - Vector3(signf(x) * side * 1.6, 0.0, 0.0)).normalized()
			row.append(floor_.vert(pos, nor, Vector2(k[2], i * step)))
			if absf(x) == 1.0:
				var j := 0 if x < 0.0 else 1
				lips[j].append(pos)
				# from the lip down to the face
				var foot := Vector2(px + 0.13 * signf(x), q.y)
				var low := Face.height(foot) - 0.06 if Face.sdf(foot) < 0.02 else 0.0
				var out_ := Vector3(signf(x), 0.45, 0.0).normalized()
				flanks[j].append([skin.vert(pos, out_), skin.vert(Vector3(foot.x, minf(low, pos.y), -foot.y), out_)])
		rows.append(row)
	for i in rows.size() - 1:
		for k in 6: floor_.quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k])
		for f: Array in flanks: skin.quad(f[i][0], f[i][1], f[i + 1][1], f[i + 1][0])
	# the flap at the foot of it, where it lies on the wood
	var tongue := []
	for q: Array in [[12.94, 0.006, 0.20], [13.12, 0.014, 0.25], [13.30, 0.030, 0.255]]:
		tongue.append([floor_.vert(Geo.w3(Vector2(-q[2], q[0]), q[1]), Vector3(0, 1, 0.1).normalized(), Vector2(-0.9, q[0] - 13.28)), floor_.vert(Geo.w3(Vector2(q[2], q[0]), q[1]), Vector3(0, 1, 0.1).normalized(), Vector2(0.9, q[0] - 13.28))])
	for k in 2: floor_.quad(tongue[k][0], tongue[k][1], tongue[k + 1][1], tongue[k + 1][0])
	_mi(floor_.commit(), _slide)
	_skin = _mi(skin.commit(), shell)
	var ln := Geo.new()
	ln.born(0.0, 0.84)
	for l: PackedVector3Array in lips: ln.tube(l, 0.046, 8)
	for i in ln.uv2.size(): ln.uv2[i] = Vector2(0.20, 0)
	_lips = _mi(ln.commit(), line)


## as long as it is now. The eye is carried up on the end of it like a flag, and opens at the top
func _lengthen(delta: float) -> void:
	_bump = maxf(_bump - delta * 2.5, 0.0)
	var u := clampf(grown / 0.84, 0.0, 1.0)
	var k := clampf(u * (_path.size() - 1.0), 0.0, _path.size() - 1.001)
	var p := _path[int(k)].lerp(_path[int(k) + 1], k - int(k))
	_button.visible = grown < 0.9
	if _button.visible:
		var home := Vector3(0.0, 0.32, -14.05)
		var size := (1.0 + 0.22 * _bump * sin(_bump * 24.0)) * (1.0 - smoothstep(0.80, 0.9, grown))
		_button.position = home.lerp(Vector3(p.x, p.z + 0.20, -p.y), smoothstep(0.0, 0.10, grown))
		_button.scale = Vector3.ONE * maxf(size, 0.01)
	var out := smoothstep(0.80, 1.0, grown)
	_seat.visible = out > 0.01
	_seat.scale = Vector3.ONE * maxf(out * (1.0 + 0.25 * sin(PI * out)), 0.01)
	_rays.set_shader_parameter("power", 0.0)
	if grown == _was: return
	_was = grown
	var done := grown >= 1.0
	_slide.set_shader_parameter("front", 1000.0 if done else u * _far + 0.02 if grown > 0.0 else -10.0)
	for q: Array in [[_skin, 0], [_lips, 1], [_wires, 2]]:
		(q[0] as MeshInstance3D).visible = grown > 0.0
		(q[0] as MeshInstance3D).material_override = _hard[q[1]] if done else _soft[q[1]]
	for m in _soft: m.set_shader_parameter("front", grown)


## somebody has bumped into it
func bump() -> void: _bump = 1.0


static func outline(h: Vector2, n := 20) -> PackedVector2Array:
	var R := (h.x * h.x + h.y * h.y) / (2.0 * h.y)
	var d := R - h.y
	var a := asin(h.x / R)
	var out := PackedVector2Array()
	for s: float in [1.0, -1.0]:
		for k in n:
			var u := lerpf(-a, a, float(k) / n) * s
			out.append(Vector2(sin(u) * R, (cos(u) * R - d) * s))
	return out


## in the plane of the sheet: x, y up it, z toward you
func _eye(line: ShaderMaterial, metal: ShaderMaterial) -> void:
	var seat := Node3D.new()
	_seat = seat
	seat.position = AT
	seat.rotation.x = TILT
	add_child(seat)
	_rays = Mats.make("rays")
	var fan := QuadMesh.new()
	fan.size = Vector2(3.9, 3.9)
	var fm := _mi(fan, _rays, seat)
	fm.position.z = -0.16
	fm.sorting_offset = -4.0
	# the ring
	var ring := Geo.new()
	var o := outline(HALF + Vector2(0.09, 0.07))
	var path := PackedVector3Array()
	for p: Vector2 in o: path.append(Vector3(p.x, p.y, 0.0))
	path.append(path[0])
	ring.tube(path, 0.050, 8)
	for i in ring.uv2.size(): ring.uv2[i] = Vector2(0.20, 0)
	_mi(ring.commit(), line, seat)
	var pin := Geo.new()
	for s: float in [-1.0, 1.0]:
		pin.sphere(Vector3(s * (HALF.x + 0.09), 0, 0), 0.085, 12, 8)
	_mi(pin.commit(), metal, seat)
	# the sheet
	_pivot = Node3D.new()
	seat.add_child(_pivot)
	_mat = Mats.make("third", {"signs_tex": Mats.t("res://assets/art/signs.png")})
	var g := Geo.new()
	var e := outline(HALF)
	var m := e.size()
	for side: float in [1.0, -1.0]:
		var z := 0.030 * side
		var c := g.vert(Vector3(0, 0, z), Vector3(0, 0, side), Vector2.ZERO, Vector2(0.0 if side > 0.0 else 2.0, 0))
		var rim := []
		for p: Vector2 in e:
			# (the back is hung the right way up for when it has swung over)
			rim.append(g.vert(Vector3(p.x, p.y, z), Vector3(0, 0, side), p if side > 0.0 else Vector2(p.x, -p.y), Vector2(0.0 if side > 0.0 else 2.0, 0)))
		for i in m: g.tri(c, rim[i], rim[(i + 1) % m])
	var a := []; var b := []
	for i in m + 1:
		var p := e[i % m]
		var nn := (e[(i + 1) % m] - e[(i + m - 1) % m]).normalized()
		var nor := Vector3(-nn.y, nn.x, 0.0)
		if nor.dot(Vector3(p.x, p.y, 0)) < 0.0: nor = -nor
		a.append(g.vert(Vector3(p.x, p.y, 0.030), nor, Vector2(float(i) / m, 0), Vector2(1, 0)))
		b.append(g.vert(Vector3(p.x, p.y, -0.030), nor, Vector2(float(i) / m, 1), Vector2(1, 0)))
	for i in m: g.quad(a[i], a[i + 1], b[i + 1], b[i])
	_mi(g.commit(), _mat, _pivot)


## two of them, from a television nobody was watching. They are entangled: whatever one
## of them does the other does too, at once, however far apart they are. It is a real
## effect, and there is no way at all to say anything with it
func _antennas(metal: ShaderMaterial) -> void:
	for s: float in [-1.0, 1.0]:
		var foot := Node3D.new()
		foot.position = AT + Vector3(s * 0.46, 0.36, -0.42)
		add_child(foot)
		var g := Geo.new()
		g.sphere(Vector3.ZERO, 0.105, 14, 9)
		g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.17, -0.20), Vector2(0.17, -0.08), Vector2(0.10, -0.04)]), 14)
		_mi(g.commit(), metal, foot)
		var rods := []
		for k in 4:
			var r := Geo.new()
			var rr := 0.044 - 0.009 * k
			r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(rr, -0.50), Vector2(rr, 0.0), Vector2(rr * 1.35, 0.005), Vector2(rr * 1.35, 0.03), Vector2(0.004, 0.035)]), 10)
			rods.append(_mi(r.commit(), metal, foot))
		var tip := Geo.new()
		tip.sphere(Vector3.ZERO, 0.085, 14, 9)
		var tm := Mats.make("emit", {"power": 0.1})
		_tips.append(tm)
		rods.append(_mi(tip.commit(), tm, foot))
		_rods.append(rods)
		_ant.append(foot)
	_thread = _mi(ImmediateMesh.new(), Mats.make("arc"))


## a ball is up here. The sheet goes round and round, and comes to rest on its back
func strike(v := 15.0) -> void:
	_v = -absf(v)
	dare = 0.0
	if not exposed: _build = 7.0
	exposed = true


## nobody was looking
func swing() -> void:
	_v = -14.0


## (an evening has passed. It has been up there with a pot of paint)
func mend() -> void:
	exposed = false
	up_goal = 0.0
	listen = 0.0
	_build = 0.0
	_v = -7.0


## both lamps, now, whatever they were doing
func measure() -> void:
	_pair_t = 0.0


## where the tip of one of them is
func tip(i: int) -> Vector3:
	return _ant[i].transform * Vector3(0, 0.06 + 1.62 * up, 0)


func update(delta: float, beat: float, look: Vector2, wake: float) -> void:
	_t += delta
	_lengthen(delta)
	# the hinge has a notch at each side, and a tired spring
	var rest := PI if exposed else 0.0
	var off := wrapf(_turn - rest, -PI, PI)
	if absf(_v) < 6.5:
		_v += (-off * 95.0 - _v * 7.5) * minf(delta, 0.03)
	else:
		_v *= exp(-delta * 1.9)
	_turn = fposmod(_turn + _v * delta, TAU)
	_pivot.rotation.x = -_turn
	believe = lerpf(believe, 0.0 if exposed else 1.0, 1.0 - exp(-delta * (30.0 if exposed else 1.2)))
	near = lerpf(near, 1.0 if look.distance_to(Vector2(0, 14.6)) < 3.4 else 0.0, 1.0 - exp(-delta * 3.0))
	dare = maxf(dare - delta, 0.0)
	if _build > 0.0:
		_build -= delta
		if _build <= 0.0: up_goal = 1.0
	var g := Vector2(clampf(look.x / 4.0, -1.0, 1.0), clampf((look.y - 13.0) / 7.0, -1.0, 0.6))
	_gaze = _gaze.lerp(g, 1.0 - exp(-delta * 5.0))
	_open = lerpf(_open, clampf(0.16 + 0.55 * wake + 0.45 * near + 0.05 * sin(_t * 0.9), 0.0, 1.05), 1.0 - exp(-delta * 2.5))
	_mat.set_shader_parameter("open", _open)
	_mat.set_shader_parameter("glow", believe)
	_mat.set_shader_parameter("gaze", _gaze)
	_rays.set_shader_parameter("power", believe * (0.30 + 0.45 * wake + 0.9 * near + 0.20 * beat + (1.6 if dare > 0.0 else 0.0)))
	lit = maxf(lit - delta * 1.3, 0.0)
	_slide.set_shader_parameter("lit", minf(lit, 1.0))
	_slide.set_shader_parameter("call", call * (1.0 - gone))
	_listen_in(delta)


func _listen_in(delta: float) -> void:
	# they go up in clicks
	if absf(up_goal - up) > 0.001:
		_step -= delta
		if _step <= 0.0:
			_step = 0.085
			up = move_toward(up, up_goal, 0.10)
	_pair_t -= delta
	if _pair_t <= 0.0:
		_pair_t = randf_range(0.05, 0.16) if listen > 0.0 else randf_range(0.18, 1.1)
		_pair = 1.0 if randf() < 0.55 else 0.0
		_hue = 1.0 if randf() < 0.5 else 0.0
	listen = maxf(listen - delta, 0.0)
	var im: ImmediateMesh = _thread.mesh
	im.clear_surfaces()
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var hunt := 0.10 * sin(_t * 0.7) + 0.05 * sin(_t * 1.9) + (0.16 * sin(_t * 5.0) if listen > 0.0 else 0.0)
		_ant[i].visible = up > 0.01
		_ant[i].rotation = Vector3(-0.34 + 0.10 * sin(_t * 0.53), 0.0, -s * (0.52 + hunt * s * 0.6))
		var rods: Array = _rods[i]
		for k in 4: rods[k].position.y = 0.06 + 0.405 * (k + 1) * up
		rods[4].position.y = 0.12 + 1.62 * up
		_tips[i].set_shader_parameter("power", (0.12 + 2.2 * _pair) * smoothstep(0.8, 1.0, up))
		_tips[i].set_shader_parameter("use_b", _hue)
	if up > 0.95 and _pair > 0.0:
		var a := tip(0)
		var b := tip(1)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var c := (Color.WHITE if listen > 0.0 else Color(0.55, 0.65, 0.9)) * 0.5
		for k in 33:
			var u := k / 32.0
			var p := a.lerp(b, u) + Vector3(0, -0.24 * sin(PI * u) + 0.05 * sin(u * 40.0 - _t * 21.0) * sin(PI * u), 0)
			for e: float in [-1.0, 1.0]:
				im.surface_set_color(c)
				im.surface_set_uv(Vector2(e * 0.5 + 0.5, u))
				im.surface_add_vertex(p + Vector3(0, e * 0.035, 0))
		im.surface_end()
