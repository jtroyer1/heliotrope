class_name Flights
extends Node3D
## What leaves the table through the air: lamps, on their way to somebody.

const SEEDS := 170

var _mm: MultiMesh
var _live: Array = []                     # [from, over, to, age, life, size, colour]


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


## nothing in the air
func clear() -> void:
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


## `n` of them, all from one place, and all of them somebody's colour
func swarm(from: Vector3, to: Vector3, n: int, col: Color) -> void:
	for k in n:
		if _live.size() >= SEEDS: _live.pop_front()
		var a := randf() * TAU
		var p := from + Vector3(cos(a) * 0.9, randf_range(-0.6, 0.5), sin(a) * 0.9)
		var over := p.lerp(to, 0.40) + Vector3(randf_range(-1.6, 1.6), 5.0 + randf_range(-1.0, 2.0), randf_range(-1.0, 1.0))
		_live.append([p, over, to + Vector3(randf_range(-0.7, 0.7), randf_range(-0.4, 0.5), randf_range(-0.5, 0.5)), -0.016 * k - randf() * 0.05, randf_range(0.8, 1.05), randf_range(0.14, 0.24), col.lerp(Color.WHITE, randf() * 0.25)])


## something larger, with everything it has got streaming after it
func comet(from: Vector3, to: Vector3, col: Color, secs := 1.25) -> void:
	var over := from.lerp(to, 0.36) + Vector3(0, 6.0, 0)
	for k in 34:
		if _live.size() >= SEEDS: _live.pop_front()
		var q := k / 33.0
		var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.22 * q
		_live.append([from + off * 0.4, over + off, to + off, -0.010 * k, secs, lerpf(0.62, 0.10, pow(q, 0.55)), Color.WHITE.lerp(col, minf(q * 2.0, 1.0))])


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
	var toward := cam.global_transform.basis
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
