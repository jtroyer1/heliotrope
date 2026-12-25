class_name Flights
extends Node3D
## What leaves the table through the air: a word on its way to the tower, and
## lamps on their way to somebody's window.

const SEEDS := 170
const HOVER := 0.95                       # a pair of words is shown this long before it goes
const TRIP := 0.85

enum { IDLE, SHOWN, GOING, FALLING }

var _mm: MultiMesh
var _live: Array = []                     # [from, over, to, age, life, size, colour]
var _bricks: Array = []                   # [node, material, state, age, from, hover, to, spin, aside]
var _k := 0
var _t := 0.0


func _init() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_mm.mesh = q
	_mm.instance_count = SEEDS
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = Mats.make("seed")
	mi.material_override.render_priority = 9
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -10, -60), Vector3(80, 50, 80))
	add_child(mi)
	var mesh := brick_mesh(1.0, 0.445, 0.24, 0.045)
	for i in 4:
		var m := Mats.make("brick", {"we_tex": Mats.t("res://assets/art/we.png")})
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		_bricks.append([n, m, IDLE, 0.0, Vector3.ZERO, Vector3.ZERO, Callable(), 0.0, 0.0])


## a glazed brick: the word is on the front and on the back, the rest is only brick
static func brick_mesh(w: float, h: float, d: float, b: float) -> Mesh:
	var g := Geo.new()
	var rings := [[w - b, h - b, d], [w, h, d - b], [w, h, -d + b], [w - b, h - b, -d]]
	var at := func(r: Array, k: int) -> Vector3:
		return Vector3(r[0] * (-1.0 if k in [0, 3] else 1.0), r[1] * (-1.0 if k < 2 else 1.0), r[2])
	g.tint = Color(1, 0, 0)
	for s: float in [1.0, -1.0]:
		var q := []
		for k: int in ([0, 1, 2, 3] if s > 0.0 else [1, 0, 3, 2]):
			var p: Vector3 = at.call(rings[0] if s > 0.0 else rings[3], k)
			q.append(g.vert(p, Vector3(0, 0, s), Vector2(0.5 + s * p.x / w * 0.5, 0.5 - p.y / h * 0.5)))
		g.quad(q[0], q[1], q[2], q[3])
	g.tint = Color(0, 0, 0)
	for j in 3:
		for k in 4:
			var p := [at.call(rings[j], k), at.call(rings[j + 1], k), at.call(rings[j + 1], (k + 1) % 4), at.call(rings[j], (k + 1) % 4)]
			var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
			var v := []
			for e: Vector3 in p: v.append(g.vert(e, n, Vector2(0.5, 0.5)))
			g.quad(v[0], v[1], v[2], v[3])
	return g.commit()


# ------------------------------------------------------------------ words
## word `i` comes up off the table where it was said, and waits there for an answer
func brick(i: int, at: Vector2, who: int) -> void:
	var b: Array = _bricks[_k % _bricks.size()]
	_k += 1
	b[1].set_shader_parameter("cell", float(i))
	b[1].set_shader_parameter("side", float(who))
	b[2] = SHOWN
	b[3] = 0.0
	b[4] = Geo.w3(at, 0.3)
	b[5] = Geo.w3(Vector2(-3.55 if who == 0 else 3.55, 9.9 if who == 0 else 9.1), 2.5)
	b[7] = -0.16 if who == 0 else 0.16
	b[0].visible = true


## it has been answered: whatever is in the air goes to the tower together, wherever
## that is by the time they get there
func build(to: Callable) -> void:
	var n := 0
	for b: Array in _bricks:
		if b[2] == SHOWN:
			b[2] = GOING
			b[3] = -HOVER - n * 0.14
			b[6] = to
			b[8] = 0.5 - n
			n += 1


## said again, louder
func nudge() -> void:
	for b: Array in _bricks:
		if b[2] == SHOWN: b[3] = minf(b[3], 0.32)


## nobody answered
func forget() -> void:
	for b: Array in _bricks:
		if b[2] == SHOWN:
			b[2] = FALLING
			b[3] = 0.0


## nothing in the air
func clear() -> void:
	for b: Array in _bricks:
		b[2] = IDLE
		b[0].visible = false
	_live.clear()
	_mm.visible_instance_count = 0


# ------------------------------------------------------------------ lamps
## `n` lamps leave the flower, the outermost first, and go to one place
func seeds(field: PackedVector2Array, n: int, to: Vector3, warm: Color, cool: Color) -> void:
	for k in n:
		if _live.size() >= SEEDS: _live.pop_front()
		var j := field.size() - 1 - (k * 5) % 200
		var from := Geo.w3(field[j], 0.1)
		var over := from.lerp(to, 0.42) + Vector3(randf_range(-1.6, 1.6), 5.5 + randf_range(-1.0, 2.0), randf_range(-1.0, 1.0))
		_live.append([from, over, to + Vector3(randf_range(-0.5, 0.5), randf_range(-0.35, 0.35), randf_range(-0.4, 0.4)), -0.022 * k - randf() * 0.05, randf_range(0.95, 1.2), randf_range(0.13, 0.21), warm.lerp(cool, randf() * 0.5)])


## `n` of them blow away, and they are not going anywhere
func sand(field: PackedVector2Array, n: int, col: Color) -> void:
	var s := -1.0 if randf() < 0.5 else 1.0
	for k in n:
		if _live.size() >= SEEDS: _live.pop_front()
		var from := Geo.w3(field[field.size() - 1 - (k * 5 + randi() % 5) % 200], 0.1)
		var to := from + Vector3(s * randf_range(7.0, 15.0), randf_range(0.5, 4.5), randf_range(-7.0, 2.0))
		_live.append([from, from.lerp(to, 0.4) + Vector3(0, randf_range(0.6, 2.2), 0), to, -0.012 * k - randf() * 0.1, randf_range(1.1, 1.9), randf_range(0.07, 0.13), col.lerp(Color(0.95, 0.80, 0.55), randf() * 0.8)])


# ------------------------------------------------------------------ the frame
static func _arc(a: Vector3, b: Vector3, c: Vector3, u: float) -> Vector3:
	return a.lerp(b, u).lerp(b.lerp(c, u), u)


func update(dt: float, cam: Camera3D) -> void:
	_t += dt
	var toward := cam.global_transform.basis
	for i in _bricks.size():
		var b: Array = _bricks[i]
		if b[2] == IDLE: continue
		b[3] += dt
		var n: Node3D = b[0]
		var age: float = b[3]
		var glow := 0.0
		var s := 1.0
		var p: Vector3 = b[5] + Vector3(0, 0.10 * sin(_t * 1.7 + i), 0)
		var turn: float = b[7] + 0.05 * sin(_t * 1.1 + i * 2.0)
		match b[2]:
			SHOWN:
				var u := clampf(age / 0.45, 0.0, 1.0)
				var e := 1.0 - pow(1.0 - u, 3.0)
				p = (b[4] as Vector3).lerp(p, e)
				s = 1.18 * e * (1.0 + 0.35 * sin(u * PI))
				glow = 0.35 + 1.2 * (1.0 - u) + 0.2 * sin(_t * 4.0)
			GOING:
				var u := clampf(age / TRIP, 0.0, 1.0)
				var first := clampf((age + HOVER) / 0.35, 0.0, 1.0)
				p = (b[4] as Vector3).lerp(p, 1.0 - pow(1.0 - first, 3.0)) if age < 0.0 else p
				s = 1.18 * maxf(first, 0.01)
				glow = 0.7
				if u > 0.0:
					var e := u * u * (3.0 - 2.0 * u)
					var to: Vector3 = b[6].call() + Vector3(b[8], 0.0, 0.0)
					p = _arc(p, p.lerp(to, 0.4) + Vector3(0, 6.0, 0), to, e)
					s = lerpf(1.18, 0.9, e)
					turn = lerpf(turn, turn + TAU, e)
				if u >= 1.0:
					b[2] = IDLE
					n.visible = false
					continue
			FALLING:
				p += Vector3(0, -9.0 * age * age, 0)
				turn += age * 2.0
				s = 1.18 * (1.0 - clampf(age / 0.7, 0.0, 1.0))
				if age > 0.7:
					b[2] = IDLE
					n.visible = false
					continue
		n.global_transform = Transform3D(toward * Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * maxf(s, 0.01)), p)
		b[1].set_shader_parameter("lit", glow)
	var k := 0
	var i := 0
	while i < _live.size():
		var e: Array = _live[i]
		e[3] += dt
		if e[3] > e[4]:
			_live.remove_at(i)
			continue
		i += 1
		if e[3] < 0.0 or k >= SEEDS: continue
		var u: float = e[3] / e[4]
		var w := u * u * (3.0 - 2.0 * u) * 0.6 + u * 0.4
		var p := _arc(e[0], e[1], e[2], w)
		var q := _arc(e[0], e[1], e[2], minf(w + 0.03, 1.0))
		# drawn out along the way it is going, as seen from here
		var d := q - p
		d -= toward.z * d.dot(toward.z)
		var x := d.normalized() if d.length() > 0.001 else toward.x
		var y := toward.z.cross(x)
		var size: float = e[5] * (0.55 + 0.9 * sin(minf(u * 1.15, 1.0) * PI))
		_mm.set_instance_transform(k, Transform3D(Basis(x * size * 2.3, y * size, toward.z * size), p))
		var c: Color = e[6]
		_mm.set_instance_custom_data(k, Color(c.r, c.g, c.b, clampf(minf(u * 9.0, (1.0 - u) * 9.0), 0.0, 1.0)))
		k += 1
	_mm.visible_instance_count = k
