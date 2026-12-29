class_name Cosmos
extends Visions
## What is out there. All of it is a very long way from all the rest of it, and it goes by
## anyway: whatever you have been to on the table comes past the window, as large as will fit.

enum B { MERCURY, VENUS, EARTH, MARS, JUPITER, SATURN, URANUS, NEPTUNE, PROXIMA, SIRIUS, BETELGEUSE, SUN, HALLEY, HALE_BOPP, VOYAGER_1, VOYAGER_2, HOLE, PLUTO }

## what it is called, one thing about it that is true, and the colour of its lamp
const BODIES := [
	["MERCURY", "A DAY IS 2 YEARS", Color("e0b088")],
	["VENUS", "SPINS BACKWARDS", Color("ffe27a")],
	["EARTH", "IS WHERE YOU ARE", Color("3f9cff")],
	["MARS", "HAS ONLY ROBOTS", Color("ff4a26")],
	["JUPITER", "STORM SINCE 1831", Color("ffa35c")],
	["SATURN", "WOULD FLOAT", Color("ffc93c")],
	["URANUS", "LIES ON ITS SIDE", Color("6ff5e6")],
	["NEPTUNE", "FOUND BY MATH", Color("3a58ff")],
	["PROXIMA", "THE NEXT SUN", Color("ff2f22")],
	["SIRIUS", "IS TWO SUNS", Color("bcd8ff")],
	["BETELGEUSE", "WILL GO BANG", Color("ff7a1c")],
	["THE SUN", "IS ONE OF MANY", Color("fff0b4")],
	["HALLEY", "BACK IN 2061", Color("8cf0ff")],
	["HALE-BOPP", "BACK IN 4385", Color("b39cff")],
	["VOYAGER 1", "A LIGHT DAY AWAY", Color("ffd23a")],
	["VOYAGER 2", "HELLO IN 55 WAYS", Color("ffd23a")],
	["BLACK HOLE", "NOTHING GETS OUT", Color("ff3fc4")],
	["PLUTO", "STILL COUNTS", Color("ffbfa0")],
]
## and what it sounds like when it goes by, and how far from the note of the hour. What is
## large is low, and none of them is out of tune
const HUM := [["flyby", 7], ["flyby", 2], ["flyby", 0], ["flyby", 4], ["flyby", -10], ["flyby", -8], ["flyby", -5], ["flyby", -3],
	["flare", 12], ["flare", 0], ["flare", -12], ["flare", 0], ["comet", 0], ["comet", -3], ["signal", 0], ["signal", 2], ["hole", 0], ["flyby", 9]]
## square of the sheet, turns a second, colour of the air, how much of it, how far it leans
const WORLDS := {
	B.MERCURY: [Vector2(0, 0), 0.006, "c8b8a8", 0.05, 0.0],
	B.VENUS: [Vector2(1, 0), -0.010, "ffe0a0", 0.55, 3.0],
	B.EARTH: [Vector2(2, 0), 0.030, "5aa8ff", 0.95, 23.4],
	B.MARS: [Vector2(3, 0), 0.029, "ff9a70", 0.28, 25.2],
	B.JUPITER: [Vector2(0, 1), 0.060, "ffd8b0", 0.18, 3.1],
	B.SATURN: [Vector2(1, 1), 0.055, "ffe2a8", 0.20, 26.7],
	B.URANUS: [Vector2(2, 1), -0.040, "a0fff4", 0.55, 82.0],
	B.NEPTUNE: [Vector2(3, 1), 0.042, "6a90ff", 0.60, 28.3],
	B.PLUTO: [Vector2(0, 2), -0.008, "a8c8ff", 0.20, 57.0],
}
## hot, cool, grain, how fast it boils, corona, how far that reaches, rays
const SUNS := {
	B.PROXIMA: ["ff9a5a", "7a0804", 0.55, 0.034, "ff3018", 3.4, 0.9],
	B.SIRIUS: ["eef6ff", "2a62ff", 0.42, 0.030, "7ab4ff", 4.4, 0.7],
	B.BETELGEUSE: ["ffc060", "a81804", 0.26, 0.016, "ff5a14", 2.7, 0.4],
	B.SUN: ["fffbe4", "ff9a14", 0.70, 0.022, "ffd04a", 3.8, 0.6],
}
## how big they are when they come past
const SIZE := [0.85, 1.45, 1.75, 1.15, 3.7, 2.7, 1.9, 1.9, 1.25, 2.3, 4.6, 2.9, 0.62, 0.70, 1.15, 1.15, 1.35, 0.8]

const FROM := -74.0            # where they come from,
const TO := 10.0               # and by here they have gone by
const NEW := -44.0             # and one you have only just been to is already on its way
const PACE := 1.35
const SLOWS := 0.58             # how quickly a new one falls into step with the others

var bodies: Array = []         # {n, i, s, z, v, x, y, r}
var here := 0
var rush := 0.0
var lean := 0.7                # how far down whoever is looking looks
var rocks: MultiMesh
var _rock := PackedFloat32Array()

static var _balls := {}


func setup(l: int) -> void:
	level = l
	seed(Levels.DATA[l].dice)
	_asteroids()
	randomize()
	_place(0.0)


# ------------------------------------------------------------------ making them
static func ball(small: bool) -> SphereMesh:
	if not _balls.has(small):
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = 22 if small else 48
		m.rings = 11 if small else 24
		_balls[small] = m
	return _balls[small]


static func _put(mesh: Mesh, mat: Material, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## something flat that always faces you, `size` times as large as the thing it belongs to
static func _facing(mat: ShaderMaterial, parent: Node, size: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := _put(q, mat, parent)
	m.custom_aabb = AABB(Vector3.ONE * -size, Vector3.ONE * size * 2.0)
	return m


## any of them, one unit in radius. `small` is the one on the table
static func body(i: int, small := false) -> Dictionary:
	var n := Node3D.new()
	var d := {"n": n, "i": i, "mats": []}
	var noise := Mats.t("res://assets/art/noise.png")
	if WORLDS.has(i):
		var w: Array = WORLDS[i]
		var tip := Node3D.new()
		n.add_child(tip)
		d.tip = tip
		d.leans = -deg_to_rad(w[4])
		var m := Mats.make("planet", {"map": Mats.t("res://assets/art/planets.png"), "cell": w[0], "rate": float(w[1]) * (3.0 if small else 1.0), "start": i * 0.37, "air": Color(w[2] as String), "thick": w[3],
			"earth": 1.0 if i == B.EARTH else 0.0, "ringed": 1.0 if i == B.SATURN else 0.0})
		_put(ball(small), m, tip)
		d.mats.append(m)
		if i == B.SATURN or i == B.URANUS:
			var g := Geo.new()
			var rows := []
			for q in 49:
				var a := TAU * q / 48.0
				rows.append([g.vert(Vector3(cos(a), 0, sin(a)) * 1.20, Vector3.UP), g.vert(Vector3(cos(a), 0, sin(a)) * 2.31, Vector3.UP)])
			for q in 48: g.quad(rows[q][0], rows[q][1], rows[q + 1][1], rows[q + 1][0])
			var rm := Mats.make("ring", {"thin": 1.0 if i == B.URANUS else 0.0, "tint": Color("bff6f0") if i == B.URANUS else Color("ecd09a")})
			_put(g.commit(), rm, tip)
			d.mats.append(rm)
		if i == B.EARTH and not small:
			var mm_ := Mats.make("planet", {"map": Mats.t("res://assets/art/planets.png"), "cell": Vector2(1, 2), "rate": 0.004, "air": Color.WHITE, "thick": 0.0})
			var mo := _put(ball(true), mm_, n)
			mo.scale = Vector3.ONE * 0.27
			d.mats.append(mm_)
			d.moon = mo
	elif SUNS.has(i):
		var s: Array = SUNS[i]
		d.mats += _sun(n, s, small, noise)
		if i == B.SIRIUS:
			# the other one is no larger than the Earth, and weighs as much as the Sun
			var two := Node3D.new()
			n.add_child(two)
			two.scale = Vector3.ONE * (0.30 if small else 0.17)
			d.mats += _sun(two, ["ffffff", "d8e6ff", 0.8, 0.05, "bcd4ff", 6.0, 0.8], true, noise)
			d.two = two
	elif i == B.HALLEY or i == B.HALE_BOPP:
		var m := Mats.make("comet", {"noise_tex": noise, "size": 12.0 if small else 15.0, "power": 1.15 if small else 1.3})
		if i == B.HALE_BOPP:
			m.set_shader_parameter("gas", Color("8a7aff"))
			m.set_shader_parameter("dust", Color("fff0d8"))
		if small: m.render_priority = 2                    # the ramp is clear, and this hangs in front of it
		_facing(m, n, 16.0)
		d.mats.append(m)
	elif i == B.HOLE:
		var m := Mats.make("hole", {"noise_tex": noise})
		_facing(m, n, 4.6)
		d.mats.append(m)
	else:
		var m := Mats.make("craft", {"gloss": 0.7})
		var tip := Node3D.new()
		n.add_child(tip)
		_put(voyager(), m, tip)
		d.mats.append(m)
		d.craft = tip
	return d


static func _sun(n: Node3D, s: Array, small: bool, noise: Texture2D) -> Array:
	var m := Mats.make("star", {"noise_tex": noise, "hot": Color(s[0] as String), "mid": Color(s[4] as String), "cool": Color(s[1] as String), "grain": float(s[2]) * (0.8 if small else 1.0), "churn": s[3], "swell": 0.05 if s[2] < 0.3 else 0.0})
	_put(ball(small), m, n)
	var c := Mats.make("corona", {"noise_tex": noise, "tint": Color(s[4] as String), "size": s[5], "rays": s[6]})
	_facing(c, n, s[5]).sorting_offset = -0.5
	return [m, c]


static var _craft: Mesh

## It left in 1977 with a gold record on its side, in case anybody out there has a player
static func voyager() -> Mesh:
	if _craft != null: return _craft
	var g := Geo.new()
	var white := Color(0.86, 0.87, 0.90)
	var gold := Color(0.95, 0.66, 0.20)
	var dark := Color(0.20, 0.19, 0.22)
	# the dish, which has been pointing home the whole way
	g.tint = white
	var dish := PackedVector2Array()
	for k in 9: dish.append(Vector2(maxf(k / 8.0, 0.001), 0.30 * pow(k / 8.0, 2.0) + 0.02))
	g.lathe(Vector3(0, 0.12, 0), dish, 28)
	g.tint = Color(0.60, 0.61, 0.66)
	g.torus(Vector3(0, 0.44, 0), 1.0, 0.022, 28, 5)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		g.tube(PackedVector3Array([Vector3(cos(a) * 0.62, 0.24, sin(a) * 0.62), Vector3(cos(a) * 0.10, 0.74, sin(a) * 0.10)]), 0.013, 4)
	g.tint = white
	g.lathe(Vector3(0, 0.70, 0), PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.13, 0.03), Vector2(0.15, 0.09), Vector2(0.001, 0.10)]), 14)
	# ten boxes in a ring
	g.tint = dark
	var ring := PackedVector2Array()
	for k in 10: ring.append(Vector2.from_angle(TAU * k / 10.0) * 0.44)
	g.slab(ring, -0.14, 0.24, 0.02)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		g.tint = gold if k % 3 == 0 else (Color(0.42, 0.40, 0.44) if k % 3 == 1 else Color(0.72, 0.55, 0.26))
		Visions.box(g, Vector3(cos(a) * 0.425, -0.02, sin(a) * 0.425), Vector3(0.10, 0.17, 0.20), -a)
	# the record
	var from := g.v.size()
	g.tint = gold
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.17, 0.0), Vector2(0.17, 0.02), Vector2(0.001, 0.025)]), 20)
	g.place(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.02, 0.49)), from)
	# one arm for the instruments, one for the power, and a very long one so that it can
	# feel where the magnetic field of the Sun leaves off
	g.tint = Color(0.62, 0.62, 0.68)
	g.tube(PackedVector3Array([Vector3(0.40, -0.05, 0.0), Vector3(1.55, -0.16, 0.0)]), 0.030, 5)
	g.tube(PackedVector3Array([Vector3(-0.40, -0.05, 0.0), Vector3(-1.10, -0.20, 0.10)]), 0.030, 5)
	g.tube(PackedVector3Array([Vector3(-0.25, -0.05, -0.32), Vector3(-1.9, 0.10, -2.5)]), 0.016, 4)
	g.tint = Color(0.30, 0.29, 0.32)
	for k in 3: g.lathe(Vector3(1.0 + 0.27 * k, -0.24 - 0.02 * k, 0.0), PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.09, 0.01), Vector2(0.09, 0.24), Vector2(0.001, 0.25)]), 8)
	g.tint = white
	Visions.box(g, Vector3(-1.18, -0.20, 0.12), Vector3(0.24, 0.20, 0.30))
	g.tint = dark
	g.lathe(Vector3(-1.18, -0.42, 0.16), PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.075, 0.0), Vector2(0.075, 0.24), Vector2(0.001, 0.24)]), 10)
	_craft = g.commit()
	return _craft


## what they do all day
static func live(d: Dictionary, t: float, down := 0.0) -> void:
	# whoever is looking down at them should still see them from the side
	if d.has("tip"): d.tip.rotation = Vector3((0.44 if d.i == B.SATURN else 0.20) - down, 0.0, d.leans)
	if d.has("moon"):
		var a := t * 0.16 + 0.8
		d.moon.position = Vector3(cos(a) * 1.75, 0.55 * sin(a), sin(a) * 1.75)
	if d.has("two"):
		var a := t * 0.55
		d.two.position = Vector3(cos(a) * 1.75, 0.35 * sin(a), sin(a) * 1.75)
	if d.has("craft"):
		d.craft.basis = Basis(Vector3.RIGHT, 0.95 - down * 0.6 + 0.10 * sin(t * 0.31)) * Basis(Vector3.BACK, 0.45 - 0.9 * (d.i & 1)) * Basis(Vector3.UP, t * 0.16 + float(d.i) * 2.0)


# ------------------------------------------------------------------ out there
func _asteroids() -> void:
	var g := Geo.new()
	var r := RandomNumberGenerator.new()
	r.seed = 4
	g.sphere(Vector3.ZERO, 1.0, 30, 20)
	# a potato: waves from everywhere, and shorter ones on top of them
	var waves: Array = []
	for k in 21: waves.append([Vector3(r.randfn(), r.randfn(), r.randfn()).normalized() * 1.9 * pow(2.0, k / 7), r.randf() * TAU, 0.085 * pow(0.42, k / 7)])
	var pits: Array = []
	for k in 9: pits.append([Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf_range(0.20, 0.46)])
	for k in g.v.size():
		var p := g.v[k].normalized()
		var s := 0.84
		for w: Array in waves: s += w[2] * sin(p.dot(w[0]) + w[1])
		for q: Array in pits:
			# a bowl, and round it a wall
			var d: float = p.angle_to(q[0]) / q[1]
			if d < 1.6: s += q[1] * (0.34 * (d * d - 0.8) if d < 1.0 else 0.068 * (1.6 - d) / 0.6)
		g.v[k] = p * s
	# and the light falls on it the way it is now
	for k in g.n.size(): g.n[k] = Vector3.ZERO
	for k in range(0, g.idx.size(), 3):
		var f := (g.v[g.idx[k + 2]] - g.v[g.idx[k]]).cross(g.v[g.idx[k + 1]] - g.v[g.idx[k]])
		for j in 3: g.n[g.idx[k + j]] += f
	var seam := {}
	for k in g.n.size():
		var key := g.v[k].snapped(Vector3.ONE * 0.001)
		seam[key] = seam.get(key, Vector3.ZERO) + g.n[k]
	for k in g.n.size(): g.n[k] = (seam[g.v[k].snapped(Vector3.ONE * 0.001)] as Vector3).normalized()
	rocks = _many(g.commit(), 34, Mats.make("rock"))
	for k in 34 * 5: _rock.append(randf())


func finished() -> void:
	for i in BODIES.size() - 1:
		_come(i, lerpf(FROM + 26.0, TO - 4.0, fposmod(i * 0.618, 1.0)), 0.0)


func begin() -> void: pass


## one of every kind, right in front of you, for as long as it takes to look at them
func parade() -> void:
	var n := Node3D.new()
	add_child(n)
	for i: int in [B.SATURN, B.EARTH, B.SIRIUS, B.HALLEY, B.HOLE, B.VOYAGER_1]:
		var d := body(i)
		n.add_child(d.n)
		d.n.position = Vector3(0, 0, -6)
	get_tree().create_timer(0.0).timeout.connect(func() -> void: get_tree().process_frame.connect(n.queue_free, CONNECT_ONE_SHOT))


## you have been to that one: here it comes
func arrive(i: int, _what := 0) -> void:
	for d: Dictionary in bodies:
		if d.i == i: return
	_come(i, NEW, 17.0)
	gust = 1.0


## how much room it needs to either side, with everything that belongs to it
static func _girth(i: int) -> float:
	return SIZE[i] * (2.0 if i == B.SATURN else (1.25 if i in [B.SIRIUS, B.EARTH] else 1.0))


## Nobody flies through anybody else. If there is somebody on this side already, it waits behind
## them: this much further back. (All of them move at the same pace once they have slowed down)
func _behind(i: int, side: float, z: float, v: float) -> float:
	var back := 0.0
	var round_ := TO - FROM
	for q in 24:
		var free := true
		for d: Dictionary in bodies:
			if d.s != side: continue
			var gap := wrapf(z - back + v / SLOWS - float(d.z) - float(d.v) / SLOWS, -0.5 * round_, 0.5 * round_)
			var need := (_girth(i) + _girth(d.i)) * 1.08
			if absf(gap) >= need - 0.01: continue
			back += gap + need
			free = false
		if free: break
	return back


func _come(i: int, z: float, v: float) -> void:
	# on whichever side it does not have to wait, or else where there is more room, where it is
	# going to be when you look
	var near := [99.0, 99.0]
	for d: Dictionary in bodies:
		var k: int = 0 if d.s < 0.0 else 1
		near[k] = minf(near[k], absf(d.z - (z + v * 1.75)))
	var back := [_behind(i, -1.0, z, v), _behind(i, 1.0, z, v)]
	var s := -1.0 if near[0] > near[1] + 0.01 or (absf(near[0] - near[1]) <= 0.01 and here % 2 == 0) else 1.0
	if absf(back[0] - back[1]) > 0.5: s = -1.0 if back[0] < back[1] else 1.0
	var d := body(i)
	d.s = s
	d.z = z - back[0 if s < 0.0 else 1]
	d.v = v
	d.r = SIZE[i]
	d.y = lerpf(-5.0, 0.5, fposmod(i * 0.377 + 0.2, 1.0))
	d.w = fposmod(i * 0.731, 1.0)
	here += 1
	add_child(d.n)
	bodies.append(d)


func cheer() -> void: rush = 11.0


func _place(delta: float, _beat := 0.0) -> void:
	var g := smoothstep(0.0, 1.0, clampf(grow, 0.0, 1.0))
	rush = maxf(rush - delta * (0.4 + rush * 0.28), 0.0)
	var gone := smoothstep(0.0, 1.0, far)
	var small := lerpf(1.0, 0.66, thin)
	for d: Dictionary in bodies:
		d.z += (PACE + float(d.v) + rush) * delta
		d.v *= exp(-delta * SLOWS)
		if d.z > TO: d.z -= TO - FROM
		live(d, t, lean)
		var r: float = float(d.r) * small
		var wide_ := r * (2.0 if d.i == B.SATURN else (1.25 if d.i in [B.SIRIUS, B.EARTH] else 1.0))
		var x := lerpf(7.6, 7.2, thin) + minf(wide_, 5.4) + (1.6 * float(d.w)) * (1.0 - thin)
		# they come out of the dark one behind the other, and spread out
		var z: float = float(d.z) - 95.0 * gone * gone
		var n: Node3D = d.n
		n.position = Vector3(0.45 + float(d.s) * x * lerpf(0.72, 1.0, smoothstep(FROM, -20.0, z)), float(d.y) - 1.2 * thin - 0.02 * minf(z, 0.0) + 0.25 * sin(t * 0.3 + float(d.w) * 9.0), z)
		var fresh := smoothstep(FROM, FROM + 12.0, d.z)
		n.scale = Vector3.ONE * maxf(r * g * fresh * (1.0 - 0.93 * gone), 0.0005)
		n.visible = g * fresh > 0.001 and gone < 0.98
		if d.i == B.HALLEY or d.i == B.HALE_BOPP:
			# tail away from the light
			n.rotation = Vector3(0.0, 0.0 if d.s > 0.0 else PI, 0.0) + Vector3(0.0, 0.95 * float(d.s), -0.35 * float(d.s))
	for k in 34:
		var q := k * 5
		var s := -1.0 if k % 2 == 0 else 1.0
		var z := lerpf(FROM, TO + 3.0, fposmod(_rock[q] + (t * 0.030 + 0.0) * (0.7 + 0.6 * _rock[q + 1]), 1.0)) - 95.0 * gone * gone
		var x := lerpf(8.0, 17.0 - 6.0 * thin, _rock[q + 2])
		var y := lerpf(-7.0, 2.5, _rock[q + 3])
		var r := (0.05 + 0.24 * pow(_rock[q + 4], 3.0)) * g * smoothstep(FROM, FROM + 20.0, z)
		var b := Basis(Vector3(_rock[q] - 0.5, _rock[q + 1] - 0.5, _rock[q + 2] - 0.3).normalized(), t * (0.3 + _rock[q + 3]) + k)
		rocks.set_instance_transform(k, Transform3D(b.scaled(Vector3(1.25, 0.85, 1.0) * maxf(r, 0.0002)), Vector3(0.45 + s * x, y, z)))
