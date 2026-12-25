class_name Tower
extends Node3D
## The tower. The old story says it was stopped by taking away the one language
## everybody had. So it is built out of the opposite: one word, in all of them.
##
## It is a single ramp that winds up seven times, and the people on it are walking.

const STOREYS := 7
const H := 1.25                 # as in tower.gdshader
const WIDE := 4.2
const TOP := 1.25
const FROM := -1.0              # the first turn of the ramp lies on the ground
const FRONT := PI * 0.5         # a storey begins on the side you can see

var built := 0.0
var mat: ShaderMaterial
var heat := 0.0
var _cap: MeshInstance3D
var _folk: MultiMesh
var _way := PackedFloat32Array()
var _pace := PackedFloat32Array()
var _t := 0.0


static func radius(u: float) -> float:
	return WIDE - (WIDE - TOP) * pow(maxf(u + 1.0, 0.0) / (STOREYS + 1.0), 0.86) + 0.0


static func on(u: float, r: float, y: float) -> Vector3:
	var a := FRONT + u * TAU
	return Vector3(cos(a) * r, y, sin(a) * r)


func _init(folk := 34) -> void:
	mat = Mats.make("tower", {"we_tex": Mats.t("res://assets/art/we.png")})
	var g := Geo.new()
	var n := 44
	var walls := []
	var s := 0.0
	for i in (STOREYS + 1) * n + 1:
		var u := FROM + float(i) / n
		var r := radius(u)
		var a := FRONT + u * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var y0 := maxf(H * u, 0.0)
		var y1 := H * (u + 1.0) + 0.26
		var up := out + Vector3(0, 0.12, 0)
		var v0 := g.vert(out * r + Vector3(0, y0, 0), up.normalized(), Vector2(s, y0 - H * u), Vector2(u, 0.0))
		var v1 := g.vert(out * (r - 0.05) + Vector3(0, y1, 0), up.normalized(), Vector2(s, H + 0.26), Vector2(u, 0.0))
		# the ramp on top of it, as wide as the tower gets narrower in one turn
		var q := radius(u + 1.0)
		var f0 := g.vert(out * q + Vector3(0, H * (u + 1.0), 0), Vector3.UP, Vector2(s, 0.0), Vector2(u, 1.0))
		var f1 := g.vert(out * (r - 0.04) + Vector3(0, H * (u + 1.0), 0), Vector3.UP, Vector2(s, 1.0), Vector2(u, 1.0))
		walls.append([v0, v1, f0, f1])
		s += TAU * r / n
	for i in walls.size() - 1:
		g.quad(walls[i][0], walls[i + 1][0], walls[i + 1][1], walls[i][1])
		if i < STOREYS * n: g.quad(walls[i][2], walls[i + 1][2], walls[i + 1][3], walls[i][3])
	var m := MeshInstance3D.new()
	m.mesh = g.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var c := Geo.new()
	var mid := c.vert(Vector3.ZERO, Vector3.UP, Vector2.ZERO, Vector2(-9, 2))
	var ring := []
	for i in 37: ring.append(c.vert(Vector3(cos(TAU * i / 36.0), 0, sin(TAU * i / 36.0)), Vector3.UP, Vector2.ZERO, Vector2(-9, 2)))
	for i in 36: c.tri(mid, ring[i], ring[i + 1])
	_cap = MeshInstance3D.new()
	_cap.mesh = c.commit()
	_cap.material_override = mat
	_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cap)
	_people(folk)


func _people(n: int) -> void:
	var g := Geo.new()
	g.tint = Color(1, 1, 1)
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.085, 0.16), Vector2(0.05, 0.27), Vector2(0.001, 0.29)]), 8)
	g.sphere(Vector3(0, 0.34, 0), 0.062, 8, 6)
	_folk = MultiMesh.new()
	_folk.transform_format = MultiMesh.TRANSFORM_3D
	_folk.use_colors = true
	_folk.mesh = g.commit()
	_folk.instance_count = n
	for i in n:
		_folk.set_instance_color(i, [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1), Color(0, 0, 0.35), Color(0.4, 0.6, 0)][i % 5])
		_way.append(randf())
		_pace.append(randf_range(0.7, 1.3))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _folk
	mi.material_override = Mats.make("solid", {"gloss": 0.3, "lit": 0.15})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 14, 12))
	add_child(mi)


## where the first brick of a storey goes, as seen from outside
func door(storey: float) -> Vector3:
	return to_global(on(storey, radius(storey) + 0.1, H * (storey + 0.55)))


func crown() -> Vector3:
	return to_global(Vector3(0, H * (built + 1.0), 0))


func update(dt: float) -> void:
	_t += dt
	heat = maxf(heat - dt * 0.35, 0.0)
	mat.set_shader_parameter("built", built)
	mat.set_shader_parameter("heat", heat)
	var r := radius(built) + 0.06
	_cap.transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, H * built, 0))
	# up along the ramp, as far as there is one, and then you see them on the next errand
	var top := built
	for i in _folk.instance_count:
		_way[i] += dt * 0.018 * _pace[i] * 4.0 / maxf(top + 1.0, 1.0)
		var u := FROM + fposmod(_way[i], 1.0) * (top - FROM)
		var lane := lerpf(radius(u + 1.0) + 0.10, radius(u) - 0.10, 0.25 + 0.5 * fposmod(i * 0.618, 1.0))
		var hop := absf(sin(_t * 6.0 * _pace[i] + i)) * 0.05
		var p := on(u, lane, H * (u + 1.0) + hop)
		var show := clampf(minf(u - FROM, top - u) * 8.0, 0.0, 1.0)
		_folk.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(show, 0.001) * 1.25), p))
