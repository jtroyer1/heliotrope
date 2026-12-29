class_name Isle
extends Node3D
## A piece of ground that has come loose, with a tree on it, and a lamp, and a table of its own.
##
## Mostly it hangs about outside, next to the machine, where it is small because it is far away.
## When the magnet in the flower has hold of a ball it comes over, and then it is not small at
## all. What a ball does up there is Sim._up_there; this is where it happens.

const HOME := Vector3(7.45, 21.5, 1.9)      # across, up the table, and how high
const SMALL := 0.50
const COME := 1.15                           # seconds it takes to get here
const GO := 1.7

var grown := 0.0                  # how much of it there is
var up := 0.0                     # 0 where it waits .. 1 over the flower
var goal := 0.0
var lean := 0.0                   # it is time to go: it tips up
var glow := 0.0                   # how brightly the lamp burns
var moons: Array[Vector4] = []    # what hangs over it, for the light on the wood

var _sim: Sim
var _deck: ShaderMaterial
var _gem: ShaderMaterial
var _lamp: ShaderMaterial
var _flips: Array[Node3D] = []
var _bud: Node3D
var _tree: Node3D
var _table: Node3D                # what only comes when the whole thing has grown
var _squash := 0.0
var _tip := 0.0
var _t := 0.0


func setup(sim: Sim, view: TableView) -> void:
	_sim = sim
	var kit: Resource = load("res://assets/parts/island.res")
	var parts: Dictionary = kit.get_meta("parts")
	var ground := Mats.make("figure", {"spot": 0.62})
	_gem = Mats.make("figure", {"spot": 0.9, "glow": 0.9})
	_lamp = Mats.make("figure", {"spot": 1.0, "glow": 3.0})
	view._mi(parts["rock"], ground, self)
	view._mi(parts["gem"], _gem, self)
	view._mi(parts["lamp"], _lamp, self)
	_tree = Node3D.new()
	_tree.position = Vector3(-2.02, 0.0, -1.98)
	add_child(_tree)
	view._mi(parts["tree"], ground, _tree).position = -_tree.position
	_table = Node3D.new()
	add_child(_table)
	_wood(view)
	_wire(view)
	_bud = Node3D.new()
	_bud.position = _at(Layout.STOOL)
	_table.add_child(_bud)
	view._mi(parts["bud"], Mats.make("figure", {"spot": 1.0}), _bud)
	for i in 2:
		var n := Node3D.new()
		n.position = _at(sim.flippers[3 + i].pivot)
		_table.add_child(n)
		_flips.append(n)
		var g := Geo.new()
		g.tint = Color(1, 0, 0)
		g.slab(view._flip_outline(Layout.ISLE_R0, Layout.ISLE_R1, Layout.ISLE_LEN), 0.07, 0.24, 0.035)
		g.tint = Color(0, 0, 1)
		g.slab(view._flip_outline(Layout.ISLE_R0 - 0.05, Layout.ISLE_R1 - 0.035, Layout.ISLE_LEN), 0.04, 0.33, 0.03)
		g.tint = Color(0, 0, 0)
		g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.075, 0.35), Vector2(0.075, 0.41), Vector2(0.05, 0.43), Vector2(0.001, 0.43)]), 14)
		view._mi(g.commit(), view.mat_flip, n)
	for i in 8: moons.append(Vector4.ZERO)
	visible = false


## a place on the table, as seen from the middle of the island
static func _at(p: Vector2, h := 0.0) -> Vector3:
	return Geo.w3(p - Layout.ISLE_C, h)


static func _edge() -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 65:
		out.append(Vector2.from_angle(lerpf(-Layout.ISLE_OPEN, PI + Layout.ISLE_OPEN, k / 64.0)) * (Layout.ISLE_R + 0.10))
	var low: Array[Vector2] = [Vector2(1.62, -1.92), Vector2(1.30, -2.30), Vector2(1.12, -2.58), Vector2(0.80, -2.78), Vector2(0.40, -2.84), Vector2(0.0, -2.85)]
	for p in low: out.append(Vector2(-p.x, p.y))
	for k in range(low.size() - 2, -1, -1): out.append(low[k])
	return out


func _wood(view: TableView) -> void:
	var g := Geo.new()
	var o := _edge()
	var mid := g.vert(Vector3.ZERO, Vector3.UP)
	var n := o.size()
	var top := []
	for p in o: top.append(g.vert(Geo.w3(p), Vector3.UP))
	for i in n: g.tri(mid, top[i], top[(i + 1) % n])
	# and how thick it is
	for i in n:
		var a := o[i]
		var b := o[(i + 1) % n]
		var out := Geo.w3((b - a).orthogonal() * -1.0).normalized()
		g.quad(g.vert(Geo.w3(a), out, Vector2(1, 0)), g.vert(Geo.w3(a, -0.14), out, Vector2(1, 0)), g.vert(Geo.w3(b, -0.14), out, Vector2(1, 0)), g.vert(Geo.w3(b), out, Vector2(1, 0)))
	_deck = Mats.make("deck")
	view._mi(g.commit(), _deck, _table)


func _wire(view: TableView) -> void:
	var g := Geo.new()
	for h: float in [0.13, 0.36]:
		var pts := PackedVector3Array([_at(Vector2(1.06, 7.36), h), _at(Vector2(1.50, 7.77), h)])
		for k in 57: pts.append(Geo.w3(Vector2.from_angle(lerpf(-Layout.ISLE_OPEN, PI + Layout.ISLE_OPEN, k / 56.0)) * (Layout.ISLE_R + 0.045), h))
		pts.append_array([_at(Vector2(-1.50, 7.77), h), _at(Vector2(-1.06, 7.36), h)])
		g.tube(pts, 0.036, 7)
	for k in 11:
		var p := Vector2.from_angle(lerpf(-Layout.ISLE_OPEN, PI + Layout.ISLE_OPEN, k / 10.0)) * (Layout.ISLE_R + 0.045)
		g.lathe(Geo.w3(p), PackedVector2Array([Vector2(0.050, 0.0), Vector2(0.050, 0.41), Vector2(0.060, 0.42), Vector2(0.060, 0.45), Vector2(0.035, 0.48), Vector2(0.001, 0.48)]), 10)
	view._mi(g.commit(), view.mat_metal, _table)


func come() -> void:
	goal = 1.0
	lean = 0.0


func go() -> void: goal = 0.0


func here() -> bool: return up >= 1.0


## at once, without any of that
func home() -> void:
	goal = 0.0
	up = 0.0
	lean = 0.0
	_tip = 0.0


func hit() -> void: _squash = 1.0


## where the eight moons hang: each over its own picture, and none of them quite still
static func month(i: int, t: float) -> Vector2:
	return Layout.ISLE_C + Vector2.from_angle(PI * 0.5 - i * TAU / 8.0) * (1.70 + 0.07 * sin(t * 0.9 + i)) + Vector2(0.07 * sin(t * 1.3 + i * 2.0), 0.0)


func hang(i: int, m: Array, p: Vector2, h: float) -> void:
	m[0].position = spot(p, h)
	moons[i] = Vector4(p.x - Layout.ISLE_C.x, p.y - Layout.ISLE_C.y, m[2], 0.0)


## where something is that hangs over the wood up there, `h` above it
func spot(p: Vector2, h: float) -> Vector3:
	return transform * _at(p, h)


func update(delta: float) -> void:
	_t += delta
	visible = grown > 0.002
	if not visible: return
	up = move_toward(up, goal, delta / (COME if goal > up else GO))
	var u := up * up * (3.0 - 2.0 * up)
	_tip = lerpf(_tip, lean if up > 0.5 else 0.0, 1.0 - exp(-delta * 1.9))
	var at := HOME.lerp(Vector3(Layout.ISLE_C.x, Layout.ISLE_C.y, Layout.ISLE_Z), u)
	at.z += sin(u * PI) * 1.5 + sin(_t * 0.9) * lerpf(0.15, 0.03, u)
	var size := lerpf(SMALL * (0.35 + 0.65 * grown), 1.0, u)
	var yaw := (-0.35 + 0.30 * sin(_t * 0.23)) * (1.0 - u)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _tip + (0.05 * sin(_t * 0.6)) * (1.0 - u)) * Basis(Vector3.BACK, 0.05 * sin(_t * 0.47 + 1.0) * (1.0 - u) - 0.30 * sin(u * PI))
	transform = Transform3D(b.scaled(Vector3.ONE * size), Geo.w3(Vector2(at.x, at.y), at.z))
	_sim.isle_z = at.z
	_sim.isle_tip = _tip if up >= 1.0 else 0.0
	# first there is only the ground. The table comes last
	_table.visible = grown > 0.45
	_table.scale = Vector3.ONE * smoothstep(0.45, 1.0, grown)
	_tree.scale = Vector3.ONE * maxf(smoothstep(0.05, 0.75, grown), 0.01)
	_tree.rotation = Vector3(0.02 * sin(_t * 1.1), 0.0, 0.03 * sin(_t * 0.8))
	for i in 2: _flips[i].rotation.y = _sim.flippers[3 + i].th if i == 0 else PI - _sim.flippers[3 + i].th
	_squash = maxf(_squash - delta * 5.0, 0.0)
	var k := sin(_squash * 9.0) * _squash * 0.22
	_bud.scale = Vector3(1.0 + k, 1.0 - k * 1.2, 1.0 + k)
	_deck.set_shader_parameter("awake", smoothstep(0.6, 1.0, up))
	_deck.set_shader_parameter("thud", _squash)
	_deck.set_shader_parameter("moon", moons)
	_gem.set_shader_parameter("glow", 0.55 + 0.35 * sin(_t * 1.7) * sin(_t * 0.7))
	_lamp.set_shader_parameter("glow", 2.6 + 0.5 * sin(_t * 7.0) * sin(_t * 3.1))
