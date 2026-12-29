class_name TableView
extends Node3D
## The body of the machine: everything you can see that the ball can touch.

const COMPANY := -1                          # not an engraving at all: the same brick, everywhere

var layout: Layout
var sim: Sim
var lamps: Lamps

var mat_field: ShaderMaterial
var mat_ball: ShaderMaterial
var mat_gold: ShaderMaterial                 # and in the last hour, yours
var mat_lapis: ShaderMaterial                # and theirs
var mat_rail: ShaderMaterial
var mat_metal: ShaderMaterial
var mat_shell: ShaderMaterial
var mat_glass: ShaderMaterial
var mat_glass_b: ShaderMaterial
var mat_solid: ShaderMaterial
var mat_flip: ShaderMaterial

var flips: Array[Node3D] = []
var targets: Array[MeshInstance3D] = []      # HELLO then YOU
var target_mats: Array[ShaderMaterial] = []
var target_up := PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1])
var target_goal := PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1])
var spinners: Array[Node3D] = []
var spin_v := PackedFloat32Array([0, 0])
var spin_a := PackedFloat32Array([0, 0])
var ball_nodes: Array[MeshInstance3D] = []
var trails := {}
var trail_mesh: ImmediateMesh
var works: Works                             # everything that moves by itself, or because you pulled it
var up_post: MeshInstance3D
var sling_kick := PackedFloat32Array([0, 0])
var sling_nodes: Array[MeshInstance3D] = []
var sling_mats: Array[ShaderMaterial] = []
var growth: Growth                           # how much of all this is there yet
var arms: Array[Arm] = []
var _burst := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var ripe := PackedFloat32Array([0, 0])       # how near each of the two that are rolled up is to opening
var _ready_ := PackedFloat32Array([0, 0])
var _jolt := PackedFloat32Array([0, 0])
var _hand_was := 0.0
var flat := PackedFloat32Array([0, 0])       # an arm that was not there after all (Sim.fold)
var _flat := PackedFloat32Array([0, 0])
var _flat_v := PackedFloat32Array([0, 0])
var _stretch := 0.0
var mat_edge: ShaderMaterial
var _soft: Array[ShaderMaterial] = []        # metal, while it grows
var _soft_edge: Array[ShaderMaterial] = []
var ramp_mats: Array[ShaderMaterial] = []
var ramp_lit := PackedFloat32Array([0, 0])
var _asked := PackedFloat32Array([0, 0])
var kick_plates: Array[MeshInstance3D] = []
var apron_mats: Array[ShaderMaterial] = []


func setup(l: Layout, s: Sim, lp: Lamps, gr: Growth) -> void:
	layout = l; sim = s; lamps = lp; growth = gr
	mat_field = Mats.art(Mats.make("playfield", {"signs": Mats.t("res://assets/art/signs.png")}))
	mat_ball = Mats.art(Mats.make("ball"))
	mat_gold = Mats.art(Mats.make("ball", {"coat": Color("ffb52a"), "metal": 1.0, "glow": Color(1.0, 0.72, 0.25)}))
	mat_lapis = Mats.art(Mats.make("ball", {"coat": Color("1b3fd0"), "stone": 1.0, "glow": Color(0.30, 0.52, 1.0)}))
	mat_rail = Mats.art(Mats.make("rail", {"tint": Vector3(0.05, 0.05, 0.06), "use_line": 0.10, "edge_glow": 0.55, "chrome": 0.80}))
	mat_metal = Mats.art(Mats.make("rail", {"tint": Vector3(0.32, 0.32, 0.36), "use_line": 0.18, "edge_glow": 0.10, "gloss": 1.6, "chrome": 1.0}))
	mat_shell = Mats.art(Mats.make("rail", {"tint": Vector3(0.03, 0.03, 0.035), "use_line": 0.04, "edge_glow": 1.1, "gloss": 1.2, "chrome": 0.35}))
	mat_glass = Mats.make("glass", {"use_b": 0.0})
	mat_glass_b = Mats.make("glass", {"use_b": 1.0})
	mat_solid = Mats.make("solid")
	mat_flip = Mats.make("solid", {"gloss": 1.3, "edge_glow": 1.3})
	_playfield()
	_walls()
	_slings()
	_ramps()
	_flippers()
	_targets()
	_spinners()
	works = Works.new()
	add_child(works)
	works.setup(l, s, mat_ball, mat_metal, mat_shell, mat_rail)
	_balls()
	_cabinet()
	_apron()
	_bulbs()


func _mi(mesh: Mesh, mat: Material, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _playfield() -> void:
	var g := Geo.new()
	var m := Layout.MAP
	var a := g.vert(Geo.w3(m.position), Vector3.UP)
	var b := g.vert(Geo.w3(Vector2(m.end.x, m.position.y)), Vector3.UP)
	var c := g.vert(Geo.w3(m.end), Vector3.UP)
	var d := g.vert(Geo.w3(Vector2(m.position.x, m.end.y)), Vector3.UP)
	g.quad(a, b, c, d)
	# five pieces of it can move (Hatches). Each knows which one it is
	for k in 5:
		var at := Layout.DOOR_AT[k]
		var h := Layout.DOOR_HALF[k]
		var q: Array[int] = []
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append(g.vert(Geo.w3(at + s * h), Vector3.UP, Vector2.ZERO, Vector2(k + 1, 0)))
		g.quad(q[0], q[1], q[2], q[3])
	_mi(g.commit(), mat_field)


func _walls() -> void:
	var rail := Geo.new()
	var shell := Geo.new()
	var wire := Geo.new()
	for w: Dictionary in layout.walls_visual:
		if (w.kind as String).begins_with("arm"): continue          # (those come with the ramps)
		match w.kind:
			"shell":
				shell.wall(w.pts, w.r, w.h, -0.05, 0.05)
			"wire":
				for h: float in [0.16, 0.40]:
					var p3 := PackedVector3Array()
					for p: Vector2 in w.pts: p3.append(Geo.w3(p, h))
					wire.tube(p3, 0.028, 6)
				for p: Vector2 in [w.pts[0], w.pts[w.pts.size() - 1]]:
					wire.tube(PackedVector3Array([Geo.w3(p, 0.0), Geo.w3(p, 0.44)]), 0.035, 6)
			_:
				rail.wall(w.pts, w.r, w.h, 0.0)
	# posts with rubber rings
	var post := Geo.new()
	for p in layout.prims:
		if p.shape == Layout.Shape.CIRCLE and p.mat == Layout.Mat.RUBBER and p.tag != "up_post" and not p.tag.begins_with("bud"):
			var at := Geo.w3(p.a)
			post.tint = Color(0, 0, 1)
			post.lathe(at, PackedVector2Array([Vector2(p.r * 0.55, 0), Vector2(p.r * 0.55, 0.14), Vector2(p.r, 0.16), Vector2(p.r * 1.06, 0.24), Vector2(p.r, 0.32), Vector2(p.r * 0.55, 0.34)]), 14)
			post.tint = Color(1, 0, 0)
			post.lathe(at, PackedVector2Array([Vector2(p.r * 0.72, 0.34), Vector2(p.r * 0.72, 0.56), Vector2(p.r * 0.5, 0.64), Vector2(0.001, 0.66)]), 14)
	_mi(rail.commit(), mat_rail)
	_mi(shell.commit(), mat_shell)
	_mi(wire.commit(), mat_metal)
	_mi(post.commit(), mat_solid)
	var up := Geo.new()
	up.tint = Color(0, 1, 0)
	up.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.15, -0.6), Vector2(0.15, 0.42), Vector2(0.1, 0.5), Vector2(0.001, 0.52)]), 14)
	up_post = _mi(up.commit(), mat_solid)
	up_post.position = Geo.w3(Layout.UP_POST, -0.6)


func _slings() -> void:
	for s: float in [-1.0, 1.0]:
		var a := Vector2(Layout.SLING_A.x * s, Layout.SLING_A.y)
		var b := Vector2(Layout.SLING_B.x * s, Layout.SLING_B.y)
		var c := Vector2(Layout.SLING_C.x * s, Layout.SLING_C.y)
		var band := Geo.new()
		band.tint = Color(0, 0, 1)
		band.tube(PackedVector3Array([Geo.w3(a, 0.27), Geo.w3(b, 0.27), Geo.w3(c, 0.27)]), 0.07, 7)
		_mi(band.commit(), mat_solid)
		var live := Geo.new()
		live.tint = Color(0, 0, 1)
		var pts := PackedVector3Array()
		for i in 9:
			pts.append(Geo.w3(a.lerp(c, i / 8.0), 0.27))
		live.tube(pts, 0.085, 7)
		sling_nodes.append(_mi(live.commit(), mat_solid))
		var ctr := (a + b + c) / 3.0
		var pl := Geo.new()
		var poly := PackedVector2Array()
		for q: Vector2 in [a, b, c]:
			poly.append(q + (ctr - q) * 0.02)
		pl.slab(_round_poly(poly, 0.22, 5), 0.86, 0.07, 0.03)
		var m := Mats.make("glass", {"use_b": 1.0, "body": 0.30, "rim": 1.0})
		sling_mats.append(m)
		_mi(pl.commit(), m)
		# two sheets of it, one above the other, on three steel posts
		var st := Geo.new()
		for q: Vector2 in [a, b, c]: Works.post(st, q + (ctr - q) * 0.16, 0.0, 0.97, 0.050)
		_mi(st.commit(), mat_metal)


static func _round_poly(p: PackedVector2Array, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := p.size()
	for i in m:
		var a := p[(i + m - 1) % m]
		var b := p[i]
		var c := p[(i + 1) % m]
		var s := b + (a - b).normalized() * r
		var e := b + (c - b).normalized() * r
		for k in n + 1:
			var t := float(k) / n
			out.append(s.lerp(b, t).lerp(b.lerp(e, t), t))
	return out


## The two big ramps. They are not there from the beginning: each of them unrolls from one
## end to the other, and every bit of it knows when it is its turn (Geo.born)
class Arm:
	var length := 1.0                        # of all of it, with a little to spare
	var path: PackedVector3Array
	var step := 0.08
	var trough: MeshInstance3D
	var edge: MeshInstance3D
	var steel: MeshInstance3D
	var walls: MeshInstance3D                # where it begins. These come up through the wood
	var roll: Node3D                         # what is not unrolled yet
	var grown := -1.0


func _ramps() -> void:
	mat_edge = Mats.make("rail", {"tint": Vector3(0.1, 0.1, 0.1), "use_line": 0.3, "edge_glow": 3.0})
	for i in 2:
		_soft.append(Mats.art(Mats.make("sprout", {"tint": Vector3(0.32, 0.32, 0.36), "use_line": 0.18, "edge_glow": 0.10, "gloss": 1.6, "chrome": 1.0})))
		_soft_edge.append(Mats.make("sprout", {"tint": Vector3(0.1, 0.1, 0.1), "use_line": 0.3, "edge_glow": 3.0}))
	for ri in 2:
		var sg := -1.0 if ri == 0 else 1.0
		var rl := layout.rails[ri]
		var pts := rl.pts
		var arm := Arm.new()
		arm.path = pts
		arm.step = rl.step
		arm.length = rl.length + 0.5
		var due := func(i: int) -> float: return i * rl.step / arm.length
		# the plastic trough runs until the top of the turn
		var cut := 0
		for i in pts.size():
			if pts[i].y > 17.45:
				cut = i
				break
		var ch := Geo.new()
		var edge := Geo.new()
		var lft := PackedVector3Array(); var rgt := PackedVector3Array()
		var rows := []
		for i in range(0, cut + 1, 2):
			var a := pts[maxi(i - 1, 0)]
			var b := pts[mini(i + 1, pts.size() - 1)]
			var nn := Vector2(-(b - a).y, (b - a).x).normalized()
			var p := Vector2(pts[i].x, pts[i].y)
			var hw := _ramp_half(p.y)
			var z := pts[i].z + 0.015
			# the floor's own normal leans back as it climbs, so its slope can be seen
			var t3 := Geo.w3(Vector2(b.x, b.y), b.z) - Geo.w3(Vector2(a.x, a.y), a.z)
			var floor_n := Geo.w3(nn).cross(t3).normalized()
			if floor_n.y < 0.0: floor_n = -floor_n
			var row := []
			for q: Array in [[-1.0, 0.50, -1.5], [-1.0, 0.02, -1.01], [-1.0, 0.02, -1.0], [-0.5, 0.0, -0.5], [0.0, 0.0, 0.0], [0.5, 0.0, 0.5], [1.0, 0.02, 1.0], [1.0, 0.02, 1.01], [1.0, 0.50, 1.5]]:
				var nor := floor_n if absf(q[2]) <= 1.0 else Geo.w3(nn * -signf(q[0]), 0.15).normalized()
				row.append(ch.vert(Geo.w3(p + nn * hw * float(q[0]), z + float(q[1])), nor, Vector2(q[2], i * rl.step), Vector2.ZERO))
			lft.append(Geo.w3(p - nn * hw, z + 0.50))
			rgt.append(Geo.w3(p + nn * hw, z + 0.50))
			rows.append(row)
		for i in rows.size() - 1:
			for j in 8:
				if j != 1 and j != 6: ch.quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])
		edge.born(0.0, due.call(cut))
		edge.tube(lft, 0.042, 8)
		edge.tube(rgt, 0.042, 8)
		var m := Mats.make("ramp", {"use_b": 0.0})
		m.render_priority = 1
		ramp_mats.append(m)
		arm.trough = _mi(ch.commit(), m)
		arm.edge = _mi(edge.commit(), mat_edge)
		# a steel tongue lies on the wood where the ball rolls up
		var steel := Geo.new()
		var hw0 := _ramp_half(13.0)
		var tongue := []
		steel.born(0.0, 0.0)
		for q: Array in [[12.72, 0.006, 0.86], [13.05, 0.020, 0.97], [13.42, 0.055, 0.98]]:
			tongue.append([steel.vert(Geo.w3(Vector2(-hw0 * q[2] + 2.90 * sg, q[0]), q[1]), Vector3(0, 1, 0.12).normalized()), steel.vert(Geo.w3(Vector2(hw0 * q[2] + 2.90 * sg, q[0]), q[1]), Vector3(0, 1, 0.12).normalized())])
		for k in 2: steel.quad(tongue[k][0], tongue[k][1], tongue[k + 1][1], tongue[k + 1][0])
		# the wire that brings the ball home
		steel.born(due.call(cut - 1), due.call(pts.size()))
		Works.wires(steel, pts, cut - 1, pts.size(), 18)
		# and what holds all of it up in the air. Each post is there just before it is needed
		var stand := func(i: int) -> void: steel.born(due.call(i) - 0.05, due.call(i))
		for y: float in [14.45, 15.15]:
			var i := _along(pts, y, 0, cut)
			stand.call(i)
			for side: float in [-1.0, 1.0]:
				Works.post(steel, Vector2(pts[i].x + (_ramp_half(y) + 0.10) * side, y), 0.0, pts[i].z + 0.50)
		var neck := _along(pts, 16.3, 0, cut)
		var at := Vector2(4.2 * sg, 15.62)
		stand.call(neck)
		Works.post(steel, at, 0.60, pts[neck].z + 0.10)
		steel.tube(PackedVector3Array([Geo.w3(at, pts[neck].z + 0.05), Geo.w3(Vector2(pts[neck].x + 0.46 * sg, 16.3), pts[neck].z + 0.05)]), 0.048, 8)
		var top := int(rl.top / rl.step)
		stand.call(top)
		Works.post(steel, Vector2(4.2 * sg, 17.52), 0.52, pts[top].z - 0.05)
		for y: float in [15.0, 12.9, 10.8, 9.0]:
			var i := _along(pts, y, top, pts.size())
			var foot := Vector2(5.40 * sg if ri == 0 else 5.37 * sg, y)
			stand.call(i)
			Works.post(steel, foot, 0.93 if ri == 0 else 0.68, pts[i].z + 0.02, 0.052)
			steel.tube(PackedVector3Array([Geo.w3(foot, pts[i].z - 0.03), Geo.w3(Vector2(pts[i].x + 0.17 * sg, y), pts[i].z - 0.03)]), 0.042, 8)
		var last := _along(pts, 6.8, top, pts.size())
		stand.call(last)
		Works.post(steel, Vector2(4.36 * sg, 6.62), 0.62, pts[last].z + 0.20, 0.052)
		arm.steel = _mi(steel.commit(), mat_metal)
		# the two walls you shoot between
		var w := Geo.new()
		for q: Dictionary in layout.walls_visual:
			if q.kind == "arm%d" % ri: w.wall(q.pts, q.r, q.h, 0.0)
		arm.walls = _mi(w.commit(), mat_rail)
		arm.roll = _roll(m)
		arms.append(arm)


## A ramp that has not been unrolled: the same plastic, wound up like the head of a fern. Its
## winding is the kind that looks the same however small it gets, so to unroll it, it only has
## to shrink. (Seen from its axis: it lies on the origin, and unrolls along -z)
const CURL := 0.42

func _roll(m: ShaderMaterial) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var g := Geo.new()
	var e := Geo.new()
	var rows := []
	var rims := [PackedVector3Array(), PackedVector3Array()]
	var N := 92
	var turns := 2.75
	for i in N + 1:
		var u := float(i) / N
		# from the wood, where it is as big as it gets, round and round into the middle
		var a := -PI * 0.5 - TAU * turns * u
		var r := CURL * exp(-0.200 * TAU * turns * u)
		var half := lerpf(0.50, 0.36, u)
		var out := Vector3(0.0, sin(a), cos(a))
		var row := []
		for x: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			row.append(g.vert(Vector3(x * half, CURL, 0.0) + out * r, out, Vector2(x, -40.0 - u * 5.0)))
		for s in 2: rims[s].append(Vector3((s * 2.0 - 1.0) * half, CURL, 0.0) + out * r)
		rows.append(row)
	for i in N:
		for j in 4: g.quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])
	for s in 2: e.tube(rims[s], 0.040, 7, 0.55)
	_mi(g.commit(), m, n)
	_mi(e.commit(), mat_edge, n)
	return n


## how far the one on this side has got: 0 all rolled up, 1 all there
func _grow_arm(i: int, delta: float) -> void:
	var a := arms[i]
	# one that folds up like something in a book, and stands up again as if nothing had happened
	if flat[i] != _flat[i] or _flat_v[i] != 0.0:
		_flat_v[i] += ((flat[i] - _flat[i]) * (900.0 if flat[i] > 0.0 else 420.0) - _flat_v[i] * (38.0 if flat[i] > 0.0 else 17.0)) * minf(delta, 0.02)
		_flat[i] += _flat_v[i] * minf(delta, 0.02)
		if absf(flat[i] - _flat[i]) < 0.002 and absf(_flat_v[i]) < 0.02:
			_flat[i] = flat[i]
			_flat_v[i] = 0.0
		var high := clampf(1.0 - _flat[i], 0.015, 1.25)
		for m: MeshInstance3D in [a.trough, a.edge, a.steel, a.walls, works._strings[i]]: m.scale.y = high
	var g := growth.at[Growth.ARM_L + i]
	_jolt[i] = maxf(_jolt[i] - delta * 2.2, 0.0)
	_ready_[i] = move_toward(_ready_[i], ripe[i], delta * 1.6)
	a.roll.visible = g < 1.0
	if g < 1.0: _place_roll(i, g)
	if g == a.grown: return
	a.grown = g
	var done := g >= 1.0
	var far := smoothstep(0.0, 1.0, g)
	for m: MeshInstance3D in [a.trough, a.edge, a.steel, a.walls]: m.visible = g > 0.0
	ramp_mats[i].set_shader_parameter("front", 1000.0 if done else far * a.length)
	a.steel.material_override = mat_metal if done else _soft[i]
	a.edge.material_override = mat_edge if done else _soft_edge[i]
	for m: ShaderMaterial in [_soft[i], _soft_edge[i]]: m.set_shader_parameter("front", far)
	a.walls.position.y = lerpf(-0.56, 0.0, smoothstep(0.02, 0.22, g))


func _place_roll(i: int, g: float) -> void:
	var a := arms[i]
	var sg := -1.0 if i == 0 else 1.0
	# in its pocket: it stands a bit sideways, so that one can see it is wound up, and never quite still
	var t := lamps.time + i * 2.4
	var big := 1.0 + 0.16 * _ready_[i] + 0.10 * _jolt[i] * sin(_jolt[i] * 26.0)
	var here := Transform3D(Basis(Vector3.UP, -sg * (0.85 - 0.35 * _ready_[i]) + 0.10 * sin(t * 0.9)) * Basis(Vector3.RIGHT, 0.05 * sin(t * 1.3) - 0.35 * _jolt[i]), Geo.w3(Layout.BUDS[i], 0.0) + Vector3(0, 0, CURL * 0.2))
	here.basis = here.basis.scaled(Vector3(big * 0.92, big, big))
	if g > 0.0:
		# and on its way, as far as it has come: smaller and smaller, until there is nothing left to unroll
		var s := smoothstep(0.0, 1.0, g) * a.length
		var k := clampf(s / a.step, 0.0, a.path.size() - 1.001)
		var p := a.path[int(k)].lerp(a.path[int(k) + 1], k - int(k))
		var q0 := a.path[maxi(int(k) - 3, 0)]
		var q1 := a.path[mini(int(k) + 3, a.path.size() - 1)]
		var fwd := (Vector3(q1.x, q1.z, -q1.y) - Vector3(q0.x, q0.z, -q0.y)).normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		var r := lerpf(1.18, 0.30, pow(clampf(s / a.length, 0.0, 1.0), 0.7)) * (1.0 - smoothstep(0.93, 1.0, s / a.length))
		var there := Transform3D(Basis(side, side.cross(fwd), -fwd).scaled(Vector3.ONE * maxf(r, 0.001)), Vector3(p.x, p.z + 0.02, -p.y))
		var w := smoothstep(0.0, 0.16, g)
		here = Transform3D(Basis(here.basis.orthonormalized().get_rotation_quaternion().slerp(there.basis.orthonormalized().get_rotation_quaternion(), w)).scaled(Vector3.ONE * lerpf(big, maxf(r, 0.001), w)), here.origin.lerp(there.origin, w))
	a.roll.transform = here


## a knob in the wall, that turns out to be the end of something
func _grow_hand(delta: float) -> void:
	var g := growth.at[Growth.HAND]
	var n := flips[2]
	n.visible = g > 0.0
	if g <= 0.0: return
	# it stretches, and shakes itself when it is done
	if g >= 1.0 and _hand_was < 1.0: _stretch = 1.0
	_hand_was = g
	_stretch = maxf(_stretch - delta * 1.5, 0.0)
	var s := smoothstep(0.0, 1.0, g)
	n.scale = Vector3(lerpf(0.10, 1.0, s) + 0.14 * sin((1.0 - _stretch) * 16.0) * _stretch, minf(g * 6.0, 1.0), lerpf(0.85, 1.0, s))
	n.rotation.y += 0.35 * sin((1.0 - _stretch) * 21.0) * _stretch * _stretch


## somebody has bumped into the one that is still rolled up
func bump(i: int) -> void: _jolt[i] = 1.0


## half as wide as the trough is there
static func _ramp_half(y: float) -> float:
	return lerpf(0.60, 0.46, clampf((y - 13.0) / 1.6, 0.0, 1.0))


## which point of a rail is at this y, between two others
static func _along(pts: PackedVector3Array, y: float, from: int, to: int) -> int:
	var best := from
	for i in range(from, to):
		if absf(pts[i].y - y) < absf(pts[best].y - y): best = i
	return best


func _flip_outline(r0: float, r1: float, L := Layout.FLIP_LEN, n := 9) -> PackedVector2Array:
	var out := PackedVector2Array()
	var b := asin((r0 - r1) / L)
	for i in n + 1:
		var a := lerpf(PI * 0.5 - b, PI * 1.5 + b, float(i) / n)
		out.append(Vector2(cos(a), sin(a)) * r0)
	for i in n + 1:
		var a := lerpf(-PI * 0.5 + b, PI * 0.5 - b, float(i) / n)
		out.append(Vector2(L, 0) + Vector2(cos(a), sin(a)) * r1)
	return out


func _flippers() -> void:
	# left, right, and a third one that grows out of the wall later on. It is smaller, and very keen
	for i in 3:
		var at := Vector2(Layout.FLIP_PIVOT.x * (1.0 if i > 0 else -1.0), Layout.FLIP_PIVOT.y) if i < 2 else Layout.HAND
		var r0 := Layout.FLIP_R0 if i < 2 else Layout.HAND_R0
		var r1 := Layout.FLIP_R1 if i < 2 else Layout.HAND_R1
		var far := Layout.FLIP_LEN if i < 2 else Layout.HAND_LEN
		var n := Node3D.new()
		n.position = Geo.w3(at)
		add_child(n)
		flips.append(n)
		var g := Geo.new()
		g.tint = Color(1, 0, 0)
		g.slab(_flip_outline(r0, r1, far), 0.10, 0.30, 0.05)
		g.tint = Color(0, 0, 1)
		g.slab(_flip_outline(r0 - 0.075, r1 - 0.05, far), 0.06, 0.44, 0.05)
		g.tint = Color(0, 0, 0)
		g.lathe(Vector3(0, 0, 0), PackedVector2Array([Vector2(0.13, 0.48), Vector2(0.13, 0.56), Vector2(0.09, 0.6), Vector2(0.001, 0.6)]), 16)
		_mi(g.commit(), mat_flip, n)


func _targets() -> void:
	for i in 8:
		var left := i < 5
		var y: float = Layout.HELLO_Y[i] if left else Layout.YOU_Y[i - 5]
		var x := Layout.HELLO_X if left else Layout.YOU_X
		var s := 1.0 if left else -1.0
		var g := Geo.new()
		g.tint = Color(1, 0, 0)
		var hw := Layout.TARGET_HALF - 0.02
		g.slab(PackedVector2Array([Vector2(-0.05 * s, -hw), Vector2(0.05 * s, -hw), Vector2(0.05 * s, hw), Vector2(-0.05 * s, hw)]), 0.0, 0.62, 0.03)
		var m := Mats.make("solid", {"edge_glow": 1.6})
		var mi := _mi(g.commit(), m)
		mi.position = Geo.w3(Vector2(x, y))
		targets.append(mi)
		target_mats.append(m)


func _spinners() -> void:
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = Geo.w3(Vector2(4.75 * s, 13.9), 0.62)
		add_child(n)
		var g := Geo.new()
		g.tint = Color(0, 1, 0)
		# a thin plate that hangs from a wire across the lane
		var hw := 0.44
		for z: float in [-0.012, 0.012]:
			var nn := Vector3(0, 0, signf(z))
			var a := g.vert(Vector3(-hw, -0.24, z), nn, Vector2(0, 0), Vector2(0.4, 0))
			var b := g.vert(Vector3(hw, -0.24, z), nn, Vector2(1, 0), Vector2(0.4, 0))
			var c := g.vert(Vector3(hw, 0.24, z), nn, Vector2(1, 1), Vector2(0.4, 0))
			var d := g.vert(Vector3(-hw, 0.24, z), nn, Vector2(0, 1), Vector2(0.4, 0))
			g.quad(a, b, c, d)
		_mi(g.commit(), mat_solid, n)
		var w := Geo.new()
		w.tube(PackedVector3Array([Vector3(-0.55, 0, 0), Vector3(0.55, 0, 0)]), 0.02, 6)
		var wn := _mi(w.commit(), mat_metal)
		wn.position = n.position
		spinners.append(n)


func _balls() -> void:
	var sm := SphereMesh.new()
	sm.radius = Layout.BALL_R
	sm.height = Layout.BALL_R * 2.0
	sm.radial_segments = 40
	sm.rings = 20
	for i in 4:
		var m := _mi(sm, mat_ball)
		m.visible = false
		ball_nodes.append(m)
	trail_mesh = ImmediateMesh.new()
	var tm := MeshInstance3D.new()
	tm.mesh = trail_mesh
	var mat := Mats.make("trail")
	mat.render_priority = 5
	tm.material_override = mat
	tm.custom_aabb = AABB(Vector3(-10, -3, -28), Vector3(21, 9, 32))
	add_child(tm)


func _cabinet() -> void:
	# a stained-glass-window of a table: an arch, floating
	var out := PackedVector2Array([Vector2(-7.22, -1.15), Vector2(6.52, -1.15)])
	for p: Vector2 in Layout.arc_pts(Layout.C1, 6.07, 0.0, PI, 56):
		out.append(p)
	# down the left side to the shoulder, and round it to the column the screw stands in
	out.append(Vector2(-5.62, 15.42))
	for k in 9:
		var a := deg_to_rad(lerpf(90.0, 180.0, k / 8.0))
		out.append(Vector2(-6.72, 14.92) + Vector2.from_angle(a) * 0.50)
	var g := Geo.new()
	var m := out.size()
	for i in m:
		var a := out[i]
		var b := out[(i + 1) % m]
		var t := (b - a).normalized()
		var nn := Geo.w3(Vector2(t.y, -t.x))
		var p := [g.vert(Geo.w3(a, 0.86), nn, Vector2.ZERO, Vector2(1, 0)), g.vert(Geo.w3(b, 0.86), nn, Vector2.ZERO, Vector2(1, 0)), g.vert(Geo.w3(b, 0.72), nn), g.vert(Geo.w3(a, 0.72), nn), g.vert(Geo.w3(b, -1.6), nn), g.vert(Geo.w3(a, -1.6), nn)]
		g.quad(p[0], p[1], p[2], p[3])
		g.quad(p[3], p[2], p[4], p[5])
	_mi(g.commit(), mat_shell)
	# the bright work: a steel rail down each side, to rest your hands on, and the bar across the front
	var br := Geo.new()
	br.wall(PackedVector2Array([Vector2(-7.13, -1.0), Vector2(-7.13, 14.70)]), 0.13, 0.12, 0.88, 0.078)
	br.wall(PackedVector2Array([Vector2(6.47, -1.0), Vector2(6.47, 18.9)]), 0.13, 0.12, 0.88, 0.078)
	var bar := PackedVector2Array()
	for k in 25:
		var u := k / 12.0 - 1.0
		bar.append(Vector2(-0.33 + 6.98 * u, -1.02 - 0.16 * (1.0 - u * u)))
	br.wall(bar, 0.27, 0.22, 0.88, 0.11)
	_mi(br.commit(), mat_metal)


func _apron() -> void:
	# two wings that hide the way out, with a well of light between them
	var g := Geo.new()
	var ln := Geo.new()
	for s: float in [-1.0, 1.0]:
		var poly := PackedVector2Array()
		poly.append(Vector2(5.32, -1.1))
		poly.append(Vector2(5.32, 2.62))
		poly.append(Vector2(4.62, 2.46))
		for k in 13:
			# the top edge sags like cloth from the lane guide to the well
			var u := k / 12.0
			poly.append(Vector2(lerpf(4.3, 1.46, u), 2.34 - 1.42 * pow(u, 1.25)))
		for k in 9:
			var a := deg_to_rad(lerpf(42.0, -18.0, k / 8.0))
			poly.append(Vector2(0.0, 0.0) + Vector2(cos(a) * 1.32, sin(a) * 1.28 - 0.05))
		poly.append(Vector2(1.20, -1.1))
		if s < 0.0:
			for k in poly.size(): poly[k].x = -poly[k].x
		g.tint = Color(0, 0, 0)
		g.slab(poly, 0.62, 0.10, 0.03)
		# three contour lines, one inside the other
		for q in 3:
			var off := 0.13 + 0.115 * q
			var p3 := PackedVector3Array()
			for k in 13:
				var u := k / 12.0
				var x := lerpf(5.0, 1.62 + off * 0.8, u)
				p3.append(Geo.w3(Vector2(x * s, 2.40 - off * 1.05 - 1.42 * pow(clampf((4.3 - x) / 2.84, 0.0, 1.0), 1.25)), 0.725))
			ln.tube(p3, 0.013 - 0.002 * q, 5)
	_mi(g.commit(), Mats.make("solid", {"gloss": 1.2, "edge_glow": 0.9}))
	for k in ln.uv2.size(): ln.uv2[k] = Vector2(0.8 , 0)
	_mi(ln.commit(), Mats.make("rail", {"tint": Vector3(0.1, 0.1, 0.1), "use_line": 0.6, "edge_glow": 0.8}))
	for q: Array in [["HELIO", -2.16, 0.42, 41, "Limelight"], ["TROPE", -2.12, 0.0, 41, "Limelight"], ["TURNS", 2.12, 0.52, 19, "Jost"], ["TOWARD", 2.10, 0.28, 19, "Jost"], ["THE LIGHT", 2.12, 0.04, 19, "Jost"]]:
		var tm := TextMesh.new()
		tm.text = q[0]
		tm.font = Mats.font(q[4])
		tm.font_size = q[3]
		tm.pixel_size = 0.0085
		tm.depth = 0.02
		var m := Mats.make("emit", {"power": 0.40, "use_line": 1.0})
		var mi := _mi(tm, m)
		mi.position = Geo.w3(Vector2(q[1], q[2]), 0.74)
		mi.rotation = Vector3(-PI * 0.5, 0, 0)
		apron_mats.append(m)


## a bead of glass wherever there is a bulb along the edge of the case, round the ears and over the brow
func _bulbs() -> void:
	var g := Geo.new()
	g.tint = Color(0, 0, 0.75)
	for p in layout.chain_pos: g.sphere(Geo.w3(p, 0.97), 0.075, 10, 6)
	for q in layout.ear_pos: g.sphere(Vector3(q.x, q.z + 0.04, -q.y), 0.070, 10, 6)
	for p in layout.crown_pos: g.sphere(Geo.w3(p, 0.33), 0.055, 8, 5)
	_mi(g.commit(), Mats.make("solid", {"gloss": 1.8}))


# ------------------------------------------------------------------------ frame
func set_motif(old: int, new: int) -> void:
	mat_field.set_shader_parameter("grid", 1.0 if old == COMPANY else 0.0)
	mat_field.set_shader_parameter("many", 1.0 if new == Levels.DATA[Levels.BABEL].motif else 0.0)
	mat_field.set_shader_parameter("many0", 1.0 if old == Levels.DATA[Levels.BABEL].motif else 0.0)
	var a := Mats.onehot(old) if old >= 0 else [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var b := Mats.onehot(new)
	mat_field.set_shader_parameter("mot_a0", a[0])
	mat_field.set_shader_parameter("mot_b0", a[1])
	mat_field.set_shader_parameter("mot_c0", a[2])
	mat_field.set_shader_parameter("mot_d0", a[3])
	for m: ShaderMaterial in [mat_field, mat_ball, mat_gold, mat_lapis, mat_rail, mat_metal, mat_shell]:
		m.set_shader_parameter("mot_a1", b[0])
		m.set_shader_parameter("mot_b1", b[1])
		m.set_shader_parameter("mot_c1", b[2])
		m.set_shader_parameter("mot_d1", b[3])


## a letter that nobody has ever seen before
func burst(i: int) -> void: _burst[i] = 1.0


func update(delta: float) -> void:
	for i in 3:
		var f := sim.flippers[i]
		flips[i].rotation.y = f.th if i == 0 else PI - f.th
	_grow_hand(delta)
	for i in 8:
		target_up[i] = move_toward(target_up[i], target_goal[i], delta * (9.0 if target_goal[i] < target_up[i] else 4.0))
		targets[i].position.y = (target_up[i] - 1.0) * 0.66
		if _burst[i] > 0.0:
			# the first time it comes up it comes up too far, and has to look where it is
			_burst[i] = maxf(_burst[i] - delta * 1.3, 0.0)
			var u := 1.0 - _burst[i]
			targets[i].position.y += 0.30 * sin(minf(u * 3.2, 1.0) * PI) * _burst[i]
			targets[i].rotation = Vector3(0.0, 0.0, 0.20 * sin(u * 34.0) * _burst[i] * _burst[i])
			target_mats[i].set_shader_parameter("lit", _burst[i] * 1.6)
	for i in 2:
		spin_a[i] += spin_v[i] * delta
		spin_v[i] *= exp(-delta * 1.1)
		if absf(spin_v[i]) < 2.5:
			spin_v[i] = lerpf(spin_v[i], -sin(spin_a[i]) * 3.0, 1.0 - exp(-delta * 6.0))
		spinners[i].rotation.x = spin_a[i]
		sling_kick[i] = maxf(sling_kick[i] - delta * 9.0, 0.0)
		var s := -1.0 if i == 0 else 1.0
		var nn := Vector2(-(Layout.SLING_A.y - Layout.SLING_C.y) * s, -(Layout.SLING_A.x - Layout.SLING_C.x)).normalized() * -1.0
		nn = Vector2(-s * 0.89, 0.45)
		sling_nodes[i].position = Geo.w3(nn * sling_kick[i] * 0.16)
		sling_mats[i].set_shader_parameter("lit", sling_kick[i])
		ramp_lit[i] = maxf(ramp_lit[i] - delta * 1.4, 0.0)
		ramp_mats[i].set_shader_parameter("lit", ramp_lit[i])
		# its own arrows run when the one in front of it is lit
		_asked[i] = move_toward(_asked[i], 1.0 if lamps.wanted(Cues.SHOTS["ramp_l" if i == 0 else "ramp_r"][0]) else 0.0, delta * 3.0)
		ramp_mats[i].set_shader_parameter("call", _asked[i])
		works.called[i] = _asked[i]
		_grow_arm(i, delta)
	works.update(delta)
	up_post.position.y = lerpf(up_post.position.y, 0.0 if sim.tag_on("up_post") else -0.6, 1.0 - exp(-delta * 12.0))
	_update_balls(delta)


func _update_balls(delta: float) -> void:
	var seen := {}
	var bi: Array = []
	var tints: Array = []
	for i in 4:
		var node := ball_nodes[i]
		if i < sim.balls.size():
			var b := sim.balls[i]
			node.visible = true
			var to := Geo.w3(b.p, b.z + Layout.BALL_R)
			node.material_override = [mat_ball, mat_gold, mat_lapis][b.who]
			if b.who == 2:
				# chrome looks the same whichever way up it is. A stone rolls
				var d := to - node.position
				var ax := Vector3(d.z, 0.0, -d.x)
				if ax.length() > 0.0005 and d.length() < 2.0: node.basis = (Basis(ax.normalized(), Vector2(d.x, d.z).length() / Layout.BALL_R) * node.basis).orthonormalized()
			node.position = to
			tints.append(b.who)
			RenderingServer.global_shader_parameter_set("ball%d" % i, Vector4(b.p.x, b.p.y, b.z, 1.0))
			bi.append(Vector3(b.p.x, b.p.y, b.z))
			seen[b.id] = true
			if not trails.has(b.id):
				trails[b.id] = []
			var tr: Array = trails[b.id]
			tr.push_front([node.position, b.hue])
			if tr.size() > 22:
				tr.pop_back()
		else:
			node.visible = false
			RenderingServer.global_shader_parameter_set("ball%d" % i, Vector4(0, -50, 0, 0))
	lamps.balls_in = bi
	lamps.owners = tints
	for k: int in trails.keys():
		if not seen.has(k):
			trails.erase(k)
	trail_mesh.clear_surfaces()
	for k: int in trails:
		var tr: Array = trails[k]
		if tr.size() < 3:
			continue
		var total := 0.0
		for i in tr.size() - 1:
			total += (tr[i][0] as Vector3).distance_to(tr[i + 1][0])
		if total < 0.35:
			continue
		trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var n := tr.size()
		for i in n:
			var p: Vector3 = tr[i][0]
			var q: Vector3 = tr[mini(i + 1, n - 1)][0]
			var o: Vector3 = tr[maxi(i - 1, 0)][0]
			var d := (q - o)
			var side := Vector3(-d.z, 0, d.x)
			side = side.normalized() if side.length() > 0.001 else Vector3.ZERO
			var t := float(i) / (n - 1)
			var w := 0.24 * (1.0 - t)
			var al := (1.0 - t) * clampf(total * 0.18, 0.0, 1.0)
			trail_mesh.surface_set_color(Color(al, tr[i][1], 0, 1))
			trail_mesh.surface_set_uv(Vector2(0, t))
			trail_mesh.surface_add_vertex(p + side * w)
			trail_mesh.surface_set_color(Color(al, tr[i][1], 0, 1))
			trail_mesh.surface_set_uv(Vector2(1, t))
			trail_mesh.surface_add_vertex(p - side * w)
		trail_mesh.surface_end()
