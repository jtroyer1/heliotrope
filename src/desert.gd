class_name Desert
extends Visions
## Where the last hour is. Everything a king could think of is here, in gold, looking
## at the table with its back to the sand. It is the sand that will still be here.
##
## There are eight places at the table, and nobody in them. Whoever comes in over the
## ridge brings a lamp, because by then it is getting late.

const SHORE := 6.95              # how far out the sand begins, beside the table
const HEAD := Vector2(-0.1, 19.2)
const ROUND := 6.85
const SIDE := 25.2               # how much of the shore is straight, on each side
const LONG := SIDE * 2.0 + PI * ROUND
const FLOOR_ := -1.75
const PLACES := 8
const STEPS := 30                # footprints it takes to get here

## where they sit, as they arrive: measured along the shore from the near left corner,
## first beside the table, then (held upright, where there is no beside) round its head
const SEATS := [[21.4, 29.2], [50.7, 42.6], [15.2, 31.8], [56.8, 40.0], [9.6, 34.2], [62.4, 37.6], [4.6, 26.8], [67.5, 45.0]]
const LIONS := [[12.4, 28.0], [59.6, 43.8], [18.4, 25.6], [53.6, 46.2], [6.9, 6.9], [65.0, 65.0], [24.6, 24.6], [47.3, 47.3]]

const WEARS := ["c8402a", "2f5fd0", "e8b23a", "3f8a5a", "8a4fb8", "f2ead8", "d2577a", "1f8f9a"]
const TRIM := ["f6d98a", "f2ead8", "a02c3a", "f6d98a", "f2c24a", "3a62c8", "f6e7c0", "f0a63a"]
const SKIN := ["8a5634", "d8a070", "5a3420", "f0c8a0", "b87a4c", "6e4226", "f4d4b4", "9a6238"]
const HAIR := ["d8d2c8", "20141a", "141014", "8a3a1a", "1a1414", "141014", "6a4a2a", "2a1a14"]
const SIZE := [1.0, 0.72, 1.06, 0.98, 1.0, 1.04, 0.80, 0.96]        # two of them are not grown up yet

var sand: ShaderMaterial
var folk: Array = []
var lions: Array = []
var glow := PackedVector4Array()
var treads: MultiMesh
var _thin := -1.0
var _way: Array = []             # each one's path in
var _shown := PackedInt32Array()
var _spent := 0
var _all: Array[ShaderMaterial] = []


func setup(l: int) -> void:
	level = l
	seed(Levels.DATA[l].dice)
	glow.resize(PLACES)
	_dunes()
	for i in LIONS.size(): lions.append(_lion(i))
	for i in PLACES: folk.append(_traveller(i))
	_grove()
	var foot := QuadMesh.new()
	foot.size = Vector2.ONE
	foot.orientation = PlaneMesh.FACE_Y
	treads = _many(foot, PLACES * STEPS, Mats.make("tread"))
	for i in PLACES * STEPS: treads.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -40, 0)))
	_shown.resize(PLACES)
	randomize()
	finished()
	_place(0.0)


## as it will be when it is done: everybody has come, and nobody minds about the lions
func finished() -> void:
	for f: Dictionary in folk:
		f.goal = 1.0
		f.at = 1.0
	for q: Dictionary in lions: q.goal = 0.0


## as it is before anybody has done anything
func begin() -> void:
	for f: Dictionary in folk:
		f.goal = 0.0
		f.at = 0.0
		f.cheer = 0.0
	for q: Dictionary in lions: q.goal = 0.0
	_spent = 0


func window(i: int) -> Vector3:
	return _way[i % PLACES][0].lerp(_way[i % PLACES][8], 0.35) + Vector3(0, 1.4, 0)


func arrive(i: int, _what := 0) -> void:
	if i < folk.size(): folk[i].goal = 1.0


## a king's lion is worth exactly what it is made of
func crumble() -> void:
	if _spent >= lions.size(): return
	lions[_spent].goal = 1.0
	_spent += 1


## where there is a lamp at the table, and how bright it is
func lights() -> Array:
	var out := []
	for i in PLACES:
		if glow[i].w > 0.05: out.append([Vector2(glow[i].x, -glow[i].z), glow[i].w])
	return out


func cheer() -> void:
	for f: Dictionary in folk:
		f.goal = 1.0
		f.cheer = 1.0


# ------------------------------------------------------------------ the shape of the ground
## a point on the shore, and which way is away from the table
static func shore(q: float) -> Array:
	if q < SIDE: return [Vector2(-SHORE, q - 6.0), Vector2(-1, 0)]
	if q > LONG - SIDE: return [Vector2(ROUND * 2.0 - SHORE, LONG - q - 6.0), Vector2(1, 0)]
	var a := PI - (q - SIDE) / ROUND
	var d := Vector2(cos(a), sin(a))
	return [HEAD + d * ROUND, d]


## how far out the ridge runs, and how high
static func ridge(q: float) -> Vector2:
	var near := smoothstep(11.0, 0.0, minf(q, LONG - q))
	var top := smoothstep(ROUND * 1.5, ROUND * 0.7, absf(q - LONG * 0.5))
	var out := 4.9 + 0.95 * sin(q * 0.37 + 0.6) + 0.45 * sin(q * 0.89 + 4.0) + near * 2.6 - top * 1.5
	var up := -0.25 + 0.62 * sin(q * 0.41 + 2.3) + 0.34 * sin(q * 0.97 + 0.4) + near * 0.5 - top * 0.35
	return Vector2(out, up)


static func height(q: float, d: float) -> float:
	var r := ridge(q)
	if d > r.x:
		var o := d - r.x
		return r.y - 1.55 * o - 0.10 * o * o
	var t := clampf((d + 0.4) / (r.x + 0.4), 0.0, 1.0)
	var h := lerpf(FLOOR_, r.y, pow(t, 1.75))
	h += 0.17 * sin(q * 0.83 + d * 1.3) * sin(t * PI)
	return h + 0.42 * exp(-maxf(d + 0.2, 0.0) * 1.7)


static func ground(q: float, d: float) -> Vector3:
	var s := shore(q)
	var p: Vector2 = s[0] + s[1] * d
	return Vector3(p.x, height(q, d), -p.y)


func _dunes() -> void:
	var g := Geo.new()
	var rows := 170
	var ins := 13
	var outs := 9
	var grid := []
	for i in rows + 1:
		var q := LONG * i / rows
		var r := ridge(q)
		var row := []
		for k in ins + outs + 2:
			var d: float
			if k <= ins: d = lerpf(-1.9, r.x, float(k) / ins)
			else: d = r.x + 11.0 * pow(float(k - ins - 1) / outs, 1.5)
			# the crest belongs to both sides, and each of them has its own idea of which way is up
			var e := 0.05
			var inner := k <= ins
			var d0 := minf(d - e, r.x - 2.0 * e) if inner else maxf(d - e, r.x + 0.001)
			var gd := (height(q, d0 + 2.0 * e) - height(q, d0)) / (2.0 * e)
			var gq := (height(minf(q + e, LONG), clampf(d, -9.0, ridge(minf(q + e, LONG)).x) if inner else d) - height(maxf(q - e, 0.0), clampf(d, -9.0, ridge(maxf(q - e, 0.0)).x) if inner else d)) / (2.0 * e)
			var s := shore(q)
			var out2: Vector2 = s[1]
			var on := Vector2(out2.y, -out2.x)
			var grad := out2 * gd + on * clampf(gq, -2.0, 2.0)
			row.append(g.vert(ground(q, d), Vector3(-grad.x, 1.0, grad.y).normalized()))
		grid.append(row)
	for i in rows:
		for k in ins + outs + 1:
			if k == ins: continue
			g.quad(grid[i][k], grid[i + 1][k], grid[i + 1][k + 1], grid[i][k + 1])
	sand = Mats.make("sand")
	_all.append(sand)
	_mi(g.commit(), sand, self)


# ------------------------------------------------------------------ what the king had made
## a lion with a sunflower for a mane. It is lying down, and it has never once got up
static func lion_mesh() -> ArrayMesh:
	var g := Geo.new()
	g.tint = Color(0.93, 0.74, 0.52, 0.0)
	box(g, Vector3(0, -5.4, 0.05), Vector3(1.75, 5.52, 3.25))
	box(g, Vector3(0, 0.10, 0.05), Vector3(1.45, 0.20, 2.95))
	g.tint = Color(1.0, 0.72, 0.28)
	g.sphere(Vector3(0, 0.86, -0.25), 1.0, 18, 12, Vector3(0.43, 0.46, 1.02))
	g.sphere(Vector3(0, 1.02, 0.58), 1.0, 16, 11, Vector3(0.44, 0.56, 0.46))
	for s: float in [-1.0, 1.0]:
		g.sphere(Vector3(0.36 * s, 0.72, -0.82), 1.0, 14, 10, Vector3(0.27, 0.44, 0.52))
		g.sphere(Vector3(0.50 * s, 0.39, -0.36), 1.0, 10, 7, Vector3(0.13, 0.11, 0.34))
		g.tube(PackedVector3Array([Vector3(0.27 * s, 0.70, 0.62), Vector3(0.28 * s, 0.48, 0.92), Vector3(0.28 * s, 0.42, 1.36)]), 0.155, 10, 0.86)
		g.sphere(Vector3(0.28 * s, 0.40, 1.44), 1.0, 10, 7, Vector3(0.17, 0.12, 0.21))
	# the head, and all the way round it the only thing the machine knows how to draw
	var from := g.v.size()
	for ring: Array in [[21, 0.30, 0.74, 0.32, -0.62, -0.16, -0.22], [21, 0.32, 0.64, 0.30, -0.12, -0.12, -0.06], [13, 0.27, 0.46, 0.30, 0.42, -0.06, 0.02]]:
		for k: int in ring[0]:
			var a: float = TAU * (k + 0.5 * float(ring[4] == -0.12)) / ring[0]
			var d := Vector2(cos(a), sin(a))
			g.petal(Vector3(d.x * ring[1], ring[6], -d.y * ring[1]), d, ring[2], ring[3], ring[4], ring[5], 0.8, 3, 5)
	g.place(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.16), Vector3(0, 1.62, 0.66)), from)
	g.sphere(Vector3(0, 1.36, 0.42), 1.0, 14, 10, Vector3(0.40, 0.50, 0.40))
	g.sphere(Vector3(0, 1.62, 0.84), 1.0, 16, 12, Vector3(0.36, 0.40, 0.36))
	g.sphere(Vector3(0, 1.50, 1.16), 1.0, 12, 9, Vector3(0.20, 0.16, 0.17))
	g.sphere(Vector3(0, 1.36, 1.08), 1.0, 10, 7, Vector3(0.13, 0.10, 0.14))
	g.sphere(Vector3(0, 1.60, 1.30), 1.0, 8, 6, Vector3(0.075, 0.055, 0.05))
	for s: float in [-1.0, 1.0]:
		g.sphere(Vector3(0.14 * s, 1.76, 1.09), 1.0, 8, 6, Vector3(0.095, 0.05, 0.10))
		g.sphere(Vector3(0.29 * s, 1.97, 0.80), 1.0, 9, 6, Vector3(0.12, 0.14, 0.06))
	g.tube(PackedVector3Array([Vector3(0.0, 0.62, -1.24), Vector3(0.42, 0.44, -1.36), Vector3(0.70, 0.36, -0.96), Vector3(0.74, 0.37, -0.40)]), 0.065, 7, 0.8)
	g.sphere(Vector3(0.74, 0.40, -0.26), 1.0, 8, 6, Vector3(0.11, 0.11, 0.20))
	return g.commit()


static var _lions_look: ArrayMesh

func _lion(i: int) -> Dictionary:
	if _lions_look == null: _lions_look = lion_mesh()
	var n := Node3D.new()
	add_child(n)
	var m := Mats.make("relic", {"metal": 1.0, "tall": 2.75})
	_all.append(m)
	_mi(_lions_look, m, n)
	# what there will be instead of it
	var g := Geo.new()
	g.lathe(Vector3(0, -0.35, 0), PackedVector2Array([Vector2(1.75, 0.0), Vector2(1.05, 0.40), Vector2(0.52, 0.80), Vector2(0.16, 1.05), Vector2(0.001, 1.10)]), 22)
	var heap := _mi(g.commit(), sand, n)
	return {"n": n, "mat": m, "heap": heap, "goal": 0.0, "gone": 0.0, "i": i}


# ------------------------------------------------------------------ who comes
func _traveller(i: int) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var g := Geo.new()
	var robe := ink(WEARS[i])
	var trim := ink(TRIM[i])
	var skin := ink(SKIN[i])
	# a robe, in folds
	g.tint = robe
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.47, 0.20), Vector2(0.40, 0.80), Vector2(0.335, 1.28), Vector2(0.30, 1.52), Vector2(0.20, 1.68), Vector2(0.09, 1.76)]), 26, 0.80, 9, 0.10)
	g.tint = trim
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.515, 0.02), Vector2(0.505, 0.13)]), 26, 0.80, 9, 0.10)
	g.torus(Vector3(0, 1.02, 0), 0.375, 0.045, 20, 6)
	g.tint = skin
	g.sphere(Vector3(0, 1.98, 0.02), 1.0, 14, 11, Vector3(0.215, 0.25, 0.225))
	g.sphere(Vector3(0, 1.95, 0.24), 1.0, 7, 5, Vector3(0.035, 0.05, 0.05))
	g.tint = ink("1a0f14")
	for s: float in [-1.0, 1.0]: g.sphere(Vector3(0.082 * s, 2.02, 0.215), 0.030, 6, 5)
	# arms, both of them held out: they have brought something
	g.tint = robe.lerp(Color.BLACK, 0.12)
	for s: float in [-1.0, 1.0]:
		g.tube(PackedVector3Array([Vector3(0.27 * s, 1.50, 0.0), Vector3(0.40 * s, 1.22, 0.16), Vector3(0.27 * s, 1.26, 0.44)]), 0.115, 8, 1.15)
		g.tint = skin
		g.sphere(Vector3(0.15 * s, 1.27, 0.54), 0.085, 8, 6)
		g.tint = robe.lerp(Color.BLACK, 0.12)
	_wears(g, i, robe, trim)
	var m := Mats.make("relic", {"lit": 0.03})
	_all.append(m)
	_mi(g.commit(), m, n)
	# the lamp: a clay bowl with a wick in it, the same in every century
	var held := Node3D.new()
	held.position = Vector3(0, 1.30, 0.60)
	n.add_child(held)
	var b := Geo.new()
	b.tint = ink("d98a3a")
	b.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.08, 0.0), Vector2(0.19, 0.05), Vector2(0.23, 0.13), Vector2(0.19, 0.17), Vector2(0.05, 0.14)]), 18)
	_mi(b.commit(), m, held)
	var fl := Geo.new()
	fl.lathe(Vector3(0, 0.14, 0), PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.075, 0.07), Vector2(0.080, 0.13), Vector2(0.035, 0.27), Vector2(0.001, 0.36)]), 10)
	var flame := Mats.make("emit", {"tint": Color(1.0, 0.70, 0.26, 1.0), "power": 1.6})
	var fire := _mi(fl.commit(), flame, held)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var hm := Mats.make("wick")
	var halo := _mi(quad, hm, held)
	halo.position.y = 0.28
	halo.sorting_offset = 6.0
	var d := {"n": n, "held": held, "fire": fire, "flame": flame, "halo": halo, "hm": hm, "i": i, "s": SIZE[i], "goal": 1.0, "at": 1.0, "pop": 0.0, "cheer": 0.0, "ph": randf() * TAU, "turn": 0.0}
	if i == 3: d.beast = _goat(n, m)
	return d


## what each of them looks like from a long way off
func _wears(g: Geo, i: int, robe: Color, trim: Color) -> void:
	var hair := ink(HAIR[i])
	match i:
		0:  # old, and in no hurry: a stick, and a beard he has been working on
			g.tint = hair
			g.sphere(Vector3(0, 1.80, 0.17), 1.0, 10, 8, Vector3(0.15, 0.26, 0.10))
			_scarf(g, trim, robe)
			g.tint = ink("6a4424")
			g.tube(PackedVector3Array([Vector3(0.62, 0.0, 0.30), Vector3(0.58, 1.75, 0.34), Vector3(0.50, 1.98, 0.36), Vector3(0.40, 1.92, 0.38)]), 0.035, 6)
		1:  # seven years old, two plaits
			g.tint = hair
			g.sphere(Vector3(0, 2.05, -0.03), 1.0, 14, 10, Vector3(0.24, 0.235, 0.235))
			for s: float in [-1.0, 1.0]:
				g.tube(PackedVector3Array([Vector3(0.20 * s, 2.02, -0.04), Vector3(0.36 * s, 1.84, -0.04), Vector3(0.38 * s, 1.56, 0.02)]), 0.062, 7, 0.7)
				g.tint = trim
				g.sphere(Vector3(0.38 * s, 1.60, 0.02), 0.075, 7, 5)
				g.tint = hair
		2:  # carries what she sells on her head, and has not dropped one yet
			g.tint = trim
			g.sphere(Vector3(0, 2.07, -0.03), 1.0, 14, 10, Vector3(0.255, 0.235, 0.25))
			g.torus(Vector3(0, 2.28, 0), 0.13, 0.05, 14, 6)
			g.tint = ink("b8743a")
			g.lathe(Vector3(0, 2.30, 0), PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.42, 0.16), Vector2(0.46, 0.24), Vector2(0.40, 0.24)]), 20)
			for k in 7:
				var a := TAU * k / 6.0
				var r := 0.24 if k < 6 else 0.0
				g.tint = [ink("e2572b"), ink("ffb02a"), ink("8aa83a")][k % 3]
				g.sphere(Vector3(cos(a) * r, 2.60 + (0.12 if k == 6 else 0.0), sin(a) * r), 0.13, 9, 7)
		3:  # came with a goat. The goat had not been asked
			g.tint = hair
			g.sphere(Vector3(0, 2.06, -0.04), 1.0, 12, 9, Vector3(0.235, 0.225, 0.23))
			g.tint = trim
			g.lathe(Vector3(0, 2.12, 0), PackedVector2Array([Vector2(0.42, 0.0), Vector2(0.24, 0.05), Vector2(0.20, 0.22), Vector2(0.001, 0.27)]), 20)
		4:  # a musician: something with strings, on the back
			_scarf(g, robe, trim)
			g.tint = ink("a8602c")
			g.sphere(Vector3(0.02, 1.18, -0.42), 1.0, 14, 10, Vector3(0.34, 0.42, 0.17))
			g.tint = ink("e8b878")
			g.sphere(Vector3(0.02, 1.18, -0.50), 1.0, 14, 10, Vector3(0.30, 0.38, 0.12))
			g.tint = ink("3a2014")
			g.tube(PackedVector3Array([Vector3(0.08, 1.54, -0.46), Vector3(0.24, 2.16, -0.42), Vector3(0.30, 2.30, -0.56)]), 0.055, 7)
		5:  # somebody who has been in the dark for a long time, reading
			g.tint = trim
			g.sphere(Vector3(0, 2.10, -0.02), 1.0, 16, 11, Vector3(0.30, 0.20, 0.30))
			g.torus(Vector3(0, 2.06, -0.01), 0.24, 0.085, 18, 7)
			g.tint = hair
			g.sphere(Vector3(0, 1.84, 0.17), 1.0, 9, 7, Vector3(0.12, 0.12, 0.08))
		6:  # eleven, and has come by himself, and would like that to be known
			g.tint = hair
			g.sphere(Vector3(0, 2.07, -0.03), 1.0, 14, 10, Vector3(0.24, 0.225, 0.24))
			g.sphere(Vector3(0.10, 2.27, 0.04), 1.0, 8, 6, Vector3(0.10, 0.07, 0.10))
			g.tint = trim
			g.torus(Vector3(0, 1.66, 0.02), 0.19, 0.065, 16, 6)
			g.tube(PackedVector3Array([Vector3(-0.10, 1.62, -0.16), Vector3(-0.16, 1.40, -0.40), Vector3(-0.34, 1.26, -0.62)]), 0.055, 6, 0.6)
		7:  # one, and one more, asleep
			_scarf(g, trim, robe)
			g.tint = ink("f6e7c0")
			g.sphere(Vector3(0.05, 1.42, -0.36), 1.0, 12, 9, Vector3(0.27, 0.34, 0.22))
			g.tint = ink(SKIN[i])
			g.sphere(Vector3(0.10, 1.76, -0.36), 0.135, 10, 8)
			g.tint = ink("e2572b")
			g.sphere(Vector3(0.10, 1.82, -0.39), 1.0, 10, 7, Vector3(0.15, 0.11, 0.14))


static func _scarf(g: Geo, cloth: Color, band: Color) -> void:
	g.tint = cloth
	g.sphere(Vector3(0, 2.06, -0.045), 1.0, 14, 10, Vector3(0.262, 0.245, 0.255))
	g.tube(PackedVector3Array([Vector3(0, 2.0, -0.12), Vector3(0, 1.74, -0.24), Vector3(0, 1.36, -0.32)]), 0.21, 10, 1.25)
	g.tint = band
	g.torus(Vector3(0, 2.12, -0.03), 0.245, 0.035, 18, 6)


func _goat(n: Node3D, m: Material) -> Node3D:
	var d := Node3D.new()
	n.add_child(d)
	var g := Geo.new()
	g.tint = ink("f6efe2")
	g.sphere(Vector3(0, 0.62, 0), 1.0, 14, 10, Vector3(0.23, 0.25, 0.42))
	g.sphere(Vector3(0, 0.98, 0.46), 1.0, 10, 8, Vector3(0.12, 0.13, 0.20))
	g.tube(PackedVector3Array([Vector3(0, 0.70, 0.30), Vector3(0, 0.94, 0.42)]), 0.13, 8, 0.7)
	for x: float in [-0.12, 0.12]:
		for z: float in [-0.26, 0.24]: g.tube(PackedVector3Array([Vector3(x, 0.55, z), Vector3(x, 0.0, z)]), 0.050, 6, 0.8)
	g.tint = ink("5a4030")
	for s: float in [-1.0, 1.0]:
		g.tube(PackedVector3Array([Vector3(0.05 * s, 1.08, 0.42), Vector3(0.10 * s, 1.27, 0.34), Vector3(0.15 * s, 1.33, 0.20)]), 0.032, 6, 0.4)
		g.sphere(Vector3(0.17 * s, 1.02, 0.38), 1.0, 7, 5, Vector3(0.09, 0.035, 0.05))
	g.tube(PackedVector3Array([Vector3(0, 0.88, 0.56), Vector3(0, 0.74, 0.58)]), 0.035, 5, 0.3)
	g.sphere(Vector3(0, 0.76, -0.44), 1.0, 7, 5, Vector3(0.05, 0.09, 0.07))
	_mi(g.commit(), m, d)
	return d


# ------------------------------------------------------------------ what grows when somebody stays
var green: Array = []

func _grove() -> void:
	var crown := Geo.new()
	for k in 11:
		var a := TAU * k / 11.0 + randf() * 0.25
		_frond(crown, Vector2(cos(a), sin(a)), [1.55, 1.30, 1.42][k % 3], [0.95, 0.5, 0.2][k % 3], [-1.25, -1.0, -0.9][k % 3])
	crown.tint = ink("c8641e")
	for k in 16:
		var a := k * Layout.GOLDEN
		crown.sphere(Vector3(cos(a) * (0.12 + 0.05 * (k % 3)), -0.14 - 0.022 * k, sin(a) * (0.12 + 0.05 * (k % 3))), 0.058, 6, 4)
	var top := crown.commit()
	var m := Mats.make("relic", {"lit": 0.02})
	_all.append(m)
	for i in PLACES:
		var n := Node3D.new()
		add_child(n)
		var e := {"n": n, "bed": MeshInstance3D.new(), "palm": null}
		e.bed.material_override = m
		e.bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(e.bed)
		if i in [0, 1, 4, 5, 7]:
			var p := Node3D.new()
			n.add_child(p)
			var tr := Geo.new()
			var pts := PackedVector3Array()
			var lean := randf_range(-0.35, 0.35)
			for k in 10:
				var u := k / 9.0
				pts.append(Vector3(lean * u * u, 2.5 * u, 0.15 * sin(u * 3.0)))
			tr.tint = ink("9a6a40")
			tr.tube(pts, 0.125, 8, 0.72)
			tr.tint = ink("b98652")
			for k in 13: tr.torus(pts[int(k * 0.72)].lerp(pts[mini(int(k * 0.72) + 1, 9)], fposmod(k * 0.72, 1.0)), 0.122 * lerpf(1.0, 0.74, k / 13.0), 0.022, 8, 4)
			_mi(tr.commit(), m, p)
			var c := _mi(top, m, p)
			c.position = pts[9]
			c.rotation.y = randf() * TAU
			e.palm = p
		green.append(e)


## the ground round a place, once it has been asked nicely
func _bed(i: int, q: float, d: float) -> Mesh:
	var g := Geo.new()
	var here := ground(q, d)
	seed(4000 + i)
	for k in 64:
		var a := k * Layout.GOLDEN
		var r := 0.62 + 1.25 * sqrt(k / 64.0)
		var q2 := q + cos(a) * r * 1.15
		var d2 := d + sin(a) * r * 0.92
		if d2 < -0.1: continue
		var p := ground(clampf(q2, 0.0, LONG), d2) - here
		var h := randf_range(0.10, 0.30) * (1.0 - 0.3 * r / 1.9)
		g.tint = ink("4f9a3a").lerp(ink("9ac84a"), randf())
		for b in 3:
			var o := Vector3(randf_range(-0.10, 0.10), 0.0, randf_range(-0.10, 0.10))
			var tip := p + o * 2.2 + Vector3(0, h * randf_range(0.8, 1.2), 0)
			var side := Vector3(-o.z, 0, o.x).normalized() * 0.035
			g.tri(g.vert(p + o - side, Vector3(0, 0.9, 0.4)), g.vert(p + o + side, Vector3(0, 0.9, 0.4)), g.vert(tip, Vector3(0, 0.9, 0.4)))
		if k % 3 == 0: continue
		g.tint = [ink("ff5a6e"), ink("ffd23a"), ink("ffffff"), ink("b06cf0"), ink("ff8a3a")][randi() % 5]
		g.sphere(p + Vector3(0, h + 0.03, 0), randf_range(0.055, 0.10), 7, 5, Vector3(1, 0.7, 1))
	randomize()
	return g.commit()


# ------------------------------------------------------------------ the way in
func _lay_out() -> void:
	_thin = thin
	var k := int(thin > 0.5)
	_way.clear()
	for i in PLACES:
		var q: float = SEATS[i][k]
		var r := ridge(q)
		var d := 1.55 if k == 0 else 1.15
		if k == 0 and (q > 19.0 and q < LONG - 19.0): d = 0.75
		var dq := (3.4 if i % 4 < 2 else -3.0) * (1.0 if i % 2 == 0 else -1.0)
		var pts: Array[Vector3] = []
		for e in 25:
			var u := e / 24.0
			var out := lerpf(r.x + 2.6, d, u)
			pts.append(ground(clampf(q + dq * pow(1.0 - u, 1.6) + 0.34 * sin(u * 5.5 + i) * sin(u * PI), 0.0, LONG), out))
		_way.append(pts)
		green[i].n.position = pts[24]
		green[i].bed.mesh = _bed(i, q, d)
		if green[i].palm != null: green[i].palm.position = ground(clampf(q + (1.7 if i % 2 == 0 else -1.7), 0.0, LONG), d + 1.25) - pts[24]
		for s in STEPS:
			var u := (s + 0.5) / STEPS
			var p := _along(i, u)
			var way := (_along(i, minf(u + 0.02, 1.0)) - _along(i, maxf(u - 0.02, 0.0)))
			var a := atan2(way.x, way.z)
			var side := Vector3(cos(a), 0, -sin(a)) * (0.15 if s % 2 == 0 else -0.15) * float(SIZE[i])
			var up := Vector3(0, 0.035, 0)
			treads.set_instance_transform(i * STEPS + s, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -atan2(way.y, Vector2(way.x, way.z).length())) * Basis.from_scale(Vector3(0.24, 1.0, 0.40) * float(SIZE[i])), p + side + up))
		_shown[i] = STEPS
	for q: Dictionary in lions:
		var at: float = LIONS[q.i][k]
		var r := ridge(at)
		var p := ground(at, r.x - 0.75)
		var s := shore(at)
		q.p = Vector3(p.x, p.y + 0.22, p.z)
		q.turn = atan2(-(s[1] as Vector2).x, (s[1] as Vector2).y)
		q.s = 0.92 if k == 0 or (at > SIDE - 1.0 and at < LONG - SIDE + 1.0) else 0.0
		if k == 1: q.s *= 0.85


func _along(i: int, u: float) -> Vector3:
	var x := clampf(u, 0.0, 1.0) * 24.0
	var k := mini(int(x), 23)
	return _way[i][k].lerp(_way[i][k + 1], x - k)


func _place(delta: float, beat := 0.0) -> void:
	if thin != _thin: _lay_out()
	var gg := smoothstep(0.0, 1.0, grow)
	position.y = -(1.0 - gg) * 7.5
	var night := smoothstep(0.30, 0.80, late)
	for i in PLACES:
		var f: Dictionary = folk[i]
		var walking: bool = f.at < f.goal
		f.at = move_toward(f.at, f.goal, delta / 4.2)
		f.cheer = maxf(f.cheer - delta * 0.22, 0.0)
		var u := 1.0 - pow(1.0 - float(f.at), 1.35)
		var p := _along(i, u)
		var n: Node3D = f.n
		n.visible = f.at > 0.001 and gg > 0.02
		var here := smoothstep(0.985, 1.0, float(f.at))
		if n.visible:
			# they look where they are going, and then at the ball, like everybody
			var to := _along(i, minf(u + 0.05, 1.0)) - p
			var see := Vector3(look_at.x * 0.6, 0, -8.6 - (look_at.y - 8.6) * 0.55) - p
			var want := atan2(see.x, see.z) if here > 0.3 or to.length() < 0.01 else atan2(to.x, to.z)
			f.turn = lerp_angle(f.turn, want, 1.0 - exp(-delta * 5.0)) if delta > 0.0 else want
			var step_: float = absf(sin(float(f.at) * STEPS * PI * 0.5)) if walking else 0.0
			var hop: float = absf(sin(t * 5.2 + f.ph)) * 0.34 * minf(f.cheer * 2.0, 1.0)
			var breath := 0.012 * sin(t * 1.3 + f.ph)
			var s: float = f.s * 1.22 * smoothstep(0.0, 0.10, f.at)
			n.transform = Transform3D(Basis(Vector3.UP, f.turn) * Basis(Vector3.BACK, 0.05 * sin(float(f.at) * STEPS * PI * 0.5) if walking else 0.015 * sin(t * 0.9 + f.ph)) * Basis.from_scale(Vector3(s, s * (1.0 + breath), s)), p + Vector3(0, (0.07 * step_ + hop) * s, 0))
			f.held.position = Vector3(0, 1.30 + 0.55 * smoothstep(0.0, 0.4, f.cheer), 0.60)
			if f.has("beast"):
				f.beast.transform = Transform3D(Basis(Vector3.UP, 0.35 + 0.5 * sin(t * 0.37)) * Basis(Vector3.RIGHT, 0.10 * maxf(sin(t * 0.9), 0.0)), Vector3(0.95, 0.0, -0.25))
			var fl := 1.0 + 0.10 * sin(t * 11.0 + f.ph) + 0.06 * sin(t * 23.0 + f.ph * 3.0)
			f.fire.scale = Vector3(1.0, fl, 1.0)
			f.flame.set_shader_parameter("power", 1.5 + 0.5 * night + 0.3 * beat)
			var big: float = lerpf(0.9, 3.1, night) * (1.0 + 0.05 * beat + 0.5 * f.cheer) * fl
			f.halo.scale = Vector3.ONE * big
			f.hm.set_shader_parameter("power", lerpf(0.35, 0.85, night) * smoothstep(0.0, 0.1, f.at))
			var w: Vector3 = n.transform * (f.held.position + Vector3(0, 0.30, 0)) + position
			glow[i] = Vector4(w.x, w.y, w.z, smoothstep(0.05, 0.25, float(f.at)) * fl * (1.0 + 0.9 * f.cheer) * gg)
		else: glow[i] = Vector4(0, -50, 0, 0)
		var steps := int(u * STEPS) if n.visible else 0
		if steps != _shown[i]: _tread(i, steps)
		var e: Dictionary = green[i]
		f.pop = move_toward(f.pop, here, delta * 0.8)
		var x: float = f.pop
		var sp := maxf(1.0 - pow(1.0 - x, 3.0) * cos(x * 7.0), 0.001)
		e.n.visible = x > 0.01
		if e.n.visible:
			e.bed.scale = Vector3(1.0, sp, 1.0)
			if e.palm != null: e.palm.scale = Vector3.ONE * sp * 0.95
	for q: Dictionary in lions:
		q.gone = move_toward(q.gone, q.goal, delta / 1.9)
		var n: Node3D = q.n
		n.visible = q.s > 0.0
		n.transform = Transform3D(Basis(Vector3.UP, q.turn) * Basis.from_scale(Vector3.ONE * maxf(q.s, 0.001)), q.p)
		var g: float = q.gone
		q.mat.set_shader_parameter("gone", g)
		var h := smoothstep(0.15, 1.0, g)
		q.heap.visible = g > 0.02
		q.heap.scale = Vector3(0.75 + 0.25 * h, maxf(h, 0.001), 0.85 + 0.35 * h)
	for m in _all:
		m.set_shader_parameter("late", late)
		m.set_shader_parameter("bored", bored)
		m.set_shader_parameter("lamp", glow)


## (what is not walked yet waits a long way down)
func _tread(i: int, steps: int) -> void:
	var from := mini(steps, _shown[i])
	for s in range(from, maxi(steps, _shown[i])):
		var x := treads.get_instance_transform(i * STEPS + s)
		x.origin.y += 60.0 if s < steps else -60.0
		treads.set_instance_transform(i * STEPS + s, x)
	_shown[i] = steps


func _frond(g: Geo, dir: Vector2, long: float, lift: float, curl: float) -> void:
	var side := Vector3(-dir.y, 0, -dir.x)
	var P := func(u: float) -> Vector3:
		return Vector3(dir.x, 0, -dir.y) * long * u * cos(lift * u * 0.6) + Vector3(0, sin(lift) * long * u + curl * u * u, 0)
	var spine := PackedVector3Array()
	for k in 9: spine.append(P.call(k / 8.0))
	g.tint = ink("7f9a3c")
	g.tube(spine, 0.035, 5, 0.3)
	for k in 17:
		var u := 0.10 + 0.90 * k / 16.0
		var p: Vector3 = P.call(u)
		var q: Vector3 = P.call(minf(u + 0.045, 1.0))
		var along := (q - (P.call(u - 0.045) as Vector3)).normalized()
		var w := 0.62 * sin(PI * pow(u, 0.7)) + 0.10
		g.tint = ink("2f7d3a").lerp(ink("a6c84a"), u * 0.8 + randf() * 0.2)
		for s: float in [-1.0, 1.0]:
			var tip := p + side * s * w + along * w * 0.55 + Vector3(0, -0.28 * w, 0)
			var n := (along.cross(side * s) * s).normalized()
			if n.y < 0.0: n = -n
			g.tri(g.vert(p - along * 0.055, n), g.vert(p + along * 0.075, n), g.vert(tip, n))
