class_name Babylon
extends RefCounted
## Everybody who works there. Each of them has something that is no use to the company
## whatsoever, and has never mentioned it.

## what they say when they get out, the same in English, what the card says about it, the
## colour they turn out to have, what the company makes of it, and what the card says then
const PEOPLE := [
	["CRIO ABEJAS", "I KEEP BEES", "Somebody got out, and keeps bees. (That was Spanish.)", Color("ffb91f"), "WE VALUE BEES", "The bees belong to the company now."],
	["J'AIME LA PLUIE", "I LIKE THE RAIN", "Somebody got out, and likes the rain. (That was French.)", Color("3f8fff"), "WE VALUE RAIN", "The rain belongs to the company now."],
	["CANTO MALE", "I SING BADLY", "Somebody got out, and sings badly. (That was Italian.)", Color("ff4636"), "WE VALUE SINGING", "The singing belongs to the company now."],
	["EU FACO PIPAS", "I MAKE KITES", "Somebody got out, and makes kites. (That was Portuguese.)", Color("35c56e"), "WE VALUE KITES", "The kites belong to the company now."],
	["KUJIRA GA SUKI", "I LIKE WHALES", "Somebody got out, and likes whales. (That was Japanese.)", Color("1fb0c9"), "WE VALUE WHALES", "The whales belong to the company now."],
	["I PAINT DOORS", "NOT FOR MONEY", "Somebody got out, and paints doors. Nobody pays for that.", Color("ff4fa8"), "WE VALUE DOORS", "The doors belong to the company now."],
	["WO YANG JINYU", "I KEEP GOLDFISH", "Somebody got out, and keeps goldfish. (That was Chinese.)", Color("ff7d1f"), "WE VALUE FISH", "The goldfish belong to the company now."],
	["AGAC DIKERIM", "I PLANT TREES", "Somebody got out, and plants trees. (That was Turkish.)", Color("86cf3e"), "WE VALUE TREES", "The trees belong to the company now."],
]
## the first one says it in English, so that you know what is going on. The last one only
## gets out when there is nothing left to get out of
const ORDER: Array[int] = [5, 0, 4, 1, 6, 2, 7, 3]
const LAWN := ["8ccf45", "2a5fd0", "7a1f3a", "f0d27a", "1c6fb0", "ffe08a", "34c3c0", "5fb23a"]


static func ink(hex: String) -> Color:
	return Color(hex).srgb_to_linear()


## one block. There is only one
static func block() -> Mesh:
	var g := Geo.new()
	var x := 1.36
	var z := 1.12
	var deep := 9.0
	var q := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, kind: float, wide := 1.0) -> void:
		g.quad(g.vert(a, n, Vector2(0, 0), Vector2(kind, 0)), g.vert(b, n, Vector2(wide, 0), Vector2(kind, 0)), g.vert(c, n, Vector2(wide, 1), Vector2(kind, 0)), g.vert(d, n, Vector2(0, 1), Vector2(kind, 0)))
	q.call(Vector3(-x, -deep, z), Vector3(x, -deep, z), Vector3(x, 0, z), Vector3(-x, 0, z), Vector3.BACK, 0.0)
	q.call(Vector3(x, -deep, z), Vector3(x, -deep, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3.RIGHT, 0.0, 0.83)
	q.call(Vector3(-x, -deep, -z), Vector3(-x, -deep, z), Vector3(-x, 0, z), Vector3(-x, 0, -z), Vector3.LEFT, 0.0, 0.83)
	q.call(Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-x, 0, -z), Vector3.UP, 1.0)
	for e: Array in [[Vector3(0, 0, z), Vector3(x * 2 + 0.10, 0.14, 0.10)], [Vector3(0, 0, -z), Vector3(x * 2 + 0.10, 0.14, 0.10)], [Vector3(x, 0, 0), Vector3(0.10, 0.14, z * 2)], [Vector3(-x, 0, 0), Vector3(0.10, 0.14, z * 2)]]:
		var from := g.v.size()
		Visions.box(g, e[0] + Vector3(0, -0.05, 0), e[1])
		for k in range(from, g.v.size()): g.uv2[k] = Vector2(2, 0)
	return g.commit()


## a desk, a screen, and three walls that come up to your chin
static func desk() -> Mesh:
	var g := Geo.new()
	g.tint = ink("a9b2ba")
	Visions.box(g, Vector3(0, 0, -0.62), Vector3(1.90, 0.86, 0.07))
	for s: float in [-1.0, 1.0]: Visions.box(g, Vector3(0.95 * s, 0, 0.0), Vector3(0.07, 0.86, 1.30))
	g.tint = ink("e4e9ed")
	Visions.box(g, Vector3(0, 0.40, -0.18), Vector3(1.30, 0.06, 0.52))
	for s: float in [-1.0, 1.0]: Visions.box(g, Vector3(0.58 * s, 0, -0.18), Vector3(0.06, 0.40, 0.46))
	g.tint = ink("39434e")
	Visions.box(g, Vector3(0, 0.46, -0.30), Vector3(0.10, 0.10, 0.08))
	Visions.box(g, Vector3(0, 0.53, -0.30), Vector3(0.62, 0.40, 0.05))
	return g.commit()


## and somebody in front of it
static func clerk() -> Mesh:
	var g := Geo.new()
	_body(g, ink("6d7883"), ink("c3cad0"), ink("4b545e"))
	for s: float in [-1.0, 1.0]: g.tube(PackedVector3Array([Vector3(0.13 * s, 0.46, -0.02), Vector3(0.20 * s, 0.34, -0.20), Vector3(0.12 * s, 0.42, -0.36)]), 0.045, 6)
	return g.commit()


static func _body(g: Geo, coat: Color, skin: Color, hair: Color) -> void:
	g.tint = coat
	g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.25, 0.0), Vector2(0.22, 0.34), Vector2(0.13, 0.58), Vector2(0.001, 0.62)]), 14)
	g.tint = skin
	g.sphere(Vector3(0, 0.76, 0), 0.165, 14, 10)
	g.tint = hair
	g.sphere(Vector3(0, 0.81, -0.035 if coat != ink("6d7883") else 0.035), 0.172, 14, 9, Vector3(1.02, 0.90, 1.0))
	g.tint = coat


## the same person, five minutes later
static func person(i: int) -> Mesh:
	var g := Geo.new()
	var coat: Color = [ink("fff4d8"), ink("ffd23a"), ink("fffaf0"), ink("ff7a4a"), ink("ff5a6e"), ink("3a6fe0"), ink("8a4fd0"), ink("d2563f")][i]
	var skin: Color = [ink("d8a070"), ink("f0c8a0"), ink("e8b48a"), ink("6e4226"), ink("f4d4b4"), ink("5a3420"), ink("eec49a"), ink("c98a5a")][i]
	var hair: Color = [ink("3a2a20"), ink("b8642a"), ink("2a1c18"), ink("141014"), ink("1a1414"), ink("0e0c0e"), ink("d9dde2"), ink("4a2f20")][i]
	_body(g, coat, skin, hair)
	g.tint = coat
	for s: float in [-1.0, 1.0]: g.tube(PackedVector3Array([Vector3(0.13 * s, 0.48, 0), Vector3(0.32 * s, 0.70, 0.05), Vector3(0.36 * s, 0.98, 0.08)]), 0.045, 6)
	return g.commit()


## what they had all along. Every one of these does something, and none of it is work
static func thing(i: int) -> Mesh:
	var g := Geo.new()
	match i:
		0:  # straw, round and round, and a small door
			g.tint = ink("8a5a34")
			Visions.box(g, Vector3(0, 0, 0), Vector3(1.10, 0.20, 0.95))
			for k in 10:
				var u := k / 9.0
				var r := 0.66 * sqrt(1.0 - pow(u * 0.96, 2.4))
				g.tint = ink("f2a91c").lerp(ink("ffd766"), 0.5 * (k % 2))
				g.torus(Vector3(0, 0.30 + 0.135 * k, 0), r, 0.088, 20, 6)
			g.tint = ink("ffd766")
			g.sphere(Vector3(0, 0.95, 0), 0.50, 16, 9, Vector3(1.0, 1.25, 1.0))
			g.tint = ink("2a1408")
			g.sphere(Vector3(0, 0.44, 0.64), 0.17, 12, 8, Vector3(1.0, 1.1, 0.55))
		1:  # an umbrella, and something to use it against
			g.tint = ink("e9f2ff")
			for p: Vector3 in [Vector3(-0.62, 2.62, 0), Vector3(-0.20, 2.86, 0.06), Vector3(0.28, 2.80, -0.04), Vector3(0.66, 2.60, 0.04), Vector3(0.02, 2.56, 0.12)]:
				g.sphere(p, 0.40, 14, 9, Vector3(1.0, 0.86, 0.86))
			for k in 8:
				var a0 := TAU * k / 8.0
				g.tint = ink("2f7dff") if k % 2 == 0 else ink("ffffff")
				var rim := []
				for q in 3:
					var a := a0 + TAU / 8.0 * q / 2.0
					var d := Vector3(cos(a), 0, sin(a))
					var dip := 0.05 if q == 1 else 0.0
					rim.append([g.vert(Vector3(0, 1.86, 0), Vector3.UP), g.vert(d * 0.48 + Vector3(0, 1.72, 0), (d + Vector3.UP * 1.2).normalized()), g.vert(d * (0.86 - dip) + Vector3(0, 1.38 + dip, 0), (d * 1.4 + Vector3.UP).normalized())])
				for q in 2:
					g.tri(rim[q][0], rim[q][1], rim[q + 1][1])
					g.quad(rim[q][1], rim[q + 1][1], rim[q + 1][2], rim[q][2])
			g.tint = ink("7a4a26")
			g.tube(PackedVector3Array([Vector3(0, 1.96, 0), Vector3(0, 0.86, 0), Vector3(0.06, 0.76, 0), Vector3(0.14, 0.80, 0)]), 0.030, 7)
		2:  # a box, and an enormous amount of trumpet
			g.tint = ink("9a4a22")
			Visions.box(g, Vector3(0, 0, 0), Vector3(0.95, 0.42, 0.85))
			g.tint = ink("d08a3a")
			Visions.box(g, Vector3(0, 0.42, 0), Vector3(1.05, 0.06, 0.95))
			g.tint = ink("1a1418")
			g.lathe(Vector3(0, 0.49, 0.02), PackedVector2Array([Vector2(0.38, 0.0), Vector2(0.38, 0.03), Vector2(0.10, 0.035)]), 24)
			g.tint = ink("ffd23a")
			g.lathe(Vector3(0, 0.525, 0.02), PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.001, 0.004)]), 14)
			var from := g.v.size()
			g.tint = ink("ff4636")
			g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.08, 0.40), Vector2(0.17, 0.74), Vector2(0.36, 0.98), Vector2(0.72, 1.14)]), 24)
			g.tint = ink("ffe08a")
			g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.70, 1.15), Vector2(0.34, 1.00), Vector2(0.15, 0.76), Vector2(0.06, 0.42), Vector2(0.001, 0.38)]), 24)
			g.torus(Vector3(0, 1.14, 0), 0.72, 0.035, 28, 6)
			var b := Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.80)
			for k in range(from, g.v.size()):
				g.v[k] = b * g.v[k] + Vector3(-0.08, 0.92, -0.42)
				g.n[k] = b * g.n[k]
			g.tint = ink("d08a3a")
			g.tube(PackedVector3Array([Vector3(0.10, 0.52, 0.10), Vector3(0.06, 0.70, -0.12), Vector3(-0.06, 0.94, -0.40)]), 0.045, 7)
		3:  # paper, sticks, string: the ones that are not finished
			g.tint = ink("b8864a")
			Visions.box(g, Vector3(0, 0, -0.1), Vector3(1.25, 0.46, 0.62))
			for k in 4:
				var c := Vector3(-0.45 + 0.30 * k, 0.86 + 0.05 * (k % 2), -0.36 + 0.10 * k)
				g.tint = [ink("ff4636"), ink("ffd23a"), ink("2f7dff"), ink("fffaf0")][k]
				var n := Vector3(0.1 * (k - 1.5), 0.25, 1.0).normalized()
				g.quad(g.vert(c + Vector3(0, -0.42, 0), n), g.vert(c + Vector3(0.30, 0.08, 0), n), g.vert(c + Vector3(0, 0.40, 0), n), g.vert(c + Vector3(-0.30, 0.08, 0), n))
		4:  # it only needs one roof to swim over
			g.tint = ink("7a4a26")
			g.tube(PackedVector3Array([Vector3(-0.55, 0.0, 0.2), Vector3(0.0, 0.10, 0.25), Vector3(0.55, 0.0, 0.2)]), 0.09, 7)
			for s: float in [-1.0, 1.0]:
				g.tint = ink("f2dcb0")
				g.sphere(Vector3(0.62 * s, 0.10, -0.10), 0.20, 10, 7, Vector3(1.2, 0.5, 0.9))
		5:  # nobody ordered it
			g.tint = ink("fffaf0")
			for s: float in [-1.0, 1.0]: Visions.box(g, Vector3(0.62 * s, 0, 0), Vector3(0.16, 2.02, 0.18))
			Visions.box(g, Vector3(0, 1.98, 0), Vector3(1.52, 0.18, 0.22))
			g.tint = ink("8a6cf0")
			Visions.box(g, Vector3(0, -0.02, 0.10), Vector3(1.70, 0.08, 0.60))
			for k in 3:   # and the paint it was done with
				g.tint = [ink("ffd23a"), ink("ff4fa8"), ink("2fd0b0")][k]
				g.lathe(Vector3(-1.02 + 0.05 * k, 0, 0.42 - 0.34 * k), PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.13, 0.24), Vector2(0.001, 0.25)]), 12)
		6:  # a stand; the rest of it is water
			g.tint = ink("8a5a34")
			g.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.44, 0.10), Vector2(0.16, 0.16), Vector2(0.14, 0.34), Vector2(0.52, 0.42), Vector2(0.52, 0.48), Vector2(0.001, 0.50)]), 20)
			for k in 5:
				g.tint = ink("ffe9b0").lerp(ink("c98a5a"), 0.25 * (k % 3))
				g.sphere(Vector3(0.26 * cos(k * 2.4), 0.66, 0.26 * sin(k * 2.4)), 0.10, 8, 6)
			g.tint = ink("3fae4a")
			for k in 3: g.tube(PackedVector3Array([Vector3(-0.22 + 0.05 * k, 0.62, -0.12), Vector3(-0.28 + 0.12 * k, 0.92, -0.14), Vector3(-0.20 + 0.10 * k, 1.20 - 0.10 * k, -0.10)]), 0.035, 6)
		7:  # the first one
			g.tint = ink("7a4a26")
			g.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0.05, 0.55, 0), Vector3(-0.03, 1.15, 0)]), 0.15, 9, 0.62)
			g.tube(PackedVector3Array([Vector3(0.03, 0.75, 0), Vector3(0.42, 1.18, 0.05)]), 0.07, 7, 0.6)
			for k in 11:
				var a := k * 2.399963
				var r := 0.66 * sqrt((k + 0.5) / 11.0)
				g.tint = ink("3f9a45").lerp(ink("a6dc4a"), 0.5 * (k % 3))
				g.sphere(Vector3(cos(a) * r, 1.62 + 0.36 * (1.0 - r), sin(a) * r * 0.85), 0.42, 12, 8)
			for k in 12:
				var a := k * 2.399963 + 0.7
				var y := 1.22 + 0.075 * k
				var r := 0.98 * sqrt(maxf(1.0 - pow((y - 1.68) / 0.72, 2.0), 0.05))
				g.tint = ink("ff3f3a")
				g.sphere(Vector3(cos(a) * r, y, sin(a) * r * 0.88), 0.095, 9, 7)
	return g.commit()


## the parts that will not keep still
static func bee() -> Mesh:
	var g := Geo.new()
	g.tint = ink("ffc21f")
	g.sphere(Vector3.ZERO, 0.085, 10, 7, Vector3(1.45, 1.0, 1.0))
	g.tint = ink("1c1206")
	for x: float in [-0.045, 0.035]: g.torus(Vector3(x, 0, 0), 0.078, 0.020, 12, 5, Vector3.RIGHT)
	g.tint = ink("ffffff")
	for s: float in [-1.0, 1.0]: g.sphere(Vector3(-0.01, 0.10, 0.07 * s), 0.07, 8, 5, Vector3(0.8, 0.25, 1.1))
	return g.commit()


static func drop() -> Mesh:
	var g := Geo.new()
	g.tint = ink("bfe0ff")
	g.tube(PackedVector3Array([Vector3(0, -0.11, 0), Vector3(0, 0.11, 0)]), 0.020, 5)
	return g.commit()


static func note() -> Mesh:
	var g := Geo.new()
	g.tint = ink("ffd23a")
	g.sphere(Vector3(-0.09, 0, 0), 0.10, 10, 7, Vector3(1.2, 0.85, 0.6))
	g.tube(PackedVector3Array([Vector3(0.02, 0, 0), Vector3(0.02, 0.42, 0), Vector3(0.18, 0.30, 0)]), 0.026, 5)
	return g.commit()


static func fish() -> Mesh:
	var g := Geo.new()
	g.tint = ink("ff6a12")
	g.sphere(Vector3.ZERO, 0.17, 14, 9, Vector3(1.45, 0.95, 0.62))
	g.tint = ink("ffa040")
	for s: float in [-1.0, 1.0]: g.tri(g.vert(Vector3(-0.20, 0, 0), Vector3.BACK), g.vert(Vector3(-0.46, 0.20 * s, 0.06), Vector3.BACK), g.vert(Vector3(-0.40, 0.02 * s, 0.0), Vector3.BACK))
	g.tri(g.vert(Vector3(0.08, 0.14, 0), Vector3.BACK), g.vert(Vector3(-0.14, 0.13, 0), Vector3.BACK), g.vert(Vector3(-0.08, 0.28, 0), Vector3.BACK))
	g.tint = ink("120a08")
	for s: float in [-1.0, 1.0]: g.sphere(Vector3(0.15, 0.04, 0.085 * s), 0.028, 7, 5)
	return g.commit()


## painted by somebody who was not thinking about the price
static func door() -> Mesh:
	var g := Geo.new()
	g.tint = ink("ff4fa8")
	Visions.box(g, Vector3(0.52, 0.02, 0), Vector3(1.04, 1.94, 0.07))
	for s: float in [-1.0, 1.0]:
		var z := 0.040 * s
		var nn := Vector3(0, 0, s)
		# a sun coming up over two hills, and under it whatever was left in the tins
		g.tint = ink("ffd23a")
		for k in 14:
			var a := PI * k / 14.0
			var b := PI * (k + 1) / 14.0
			g.tri(g.vert(Vector3(0.52, 1.18, z), nn), g.vert(Vector3(0.52 + cos(a) * 0.30, 1.18 + sin(a) * 0.30, z), nn), g.vert(Vector3(0.52 + cos(b) * 0.30, 1.18 + sin(b) * 0.30, z), nn))
			if k % 2 == 0: g.tri(g.vert(Vector3(0.52 + cos(a) * 0.35, 1.18 + sin(a) * 0.35, z), nn), g.vert(Vector3(0.52 + cos((a + b) * 0.5) * 0.48, 1.18 + sin((a + b) * 0.5) * 0.48, z), nn), g.vert(Vector3(0.52 + cos(b) * 0.35, 1.18 + sin(b) * 0.35, z), nn))
		for k in 5:
			g.tint = [ink("2fd0b0"), ink("2f7dff"), ink("fffaf0"), ink("8a6cf0"), ink("ff7d1f")][k]
			var y := 1.16 - 0.21 * k
			var pts := []
			for q in 9:
				var u := q / 8.0
				pts.append([g.vert(Vector3(0.07 + 0.90 * u, y + 0.045 * sin(u * 9.0 + k * 1.7), z * (1.0 + 0.02 * k)), nn), g.vert(Vector3(0.07 + 0.90 * u, y - 0.24, z * (1.0 + 0.02 * k)), nn)])
			for q in 8: g.quad(pts[q][0], pts[q + 1][0], pts[q + 1][1], pts[q][1])
		g.tint = ink("fff1b0")
		g.sphere(Vector3(0.92, 0.98, 0.09 * s), 0.055, 9, 6)
	return g.commit()


static func whale() -> Mesh:
	var g := Geo.new()
	var nu := 26
	var nv := 16
	var rows := []
	for i in nu + 1:
		var u := float(i) / nu
		var r := 0.52 * pow(sin(PI * pow(u, 0.80)), 0.72) * (0.32 + 0.68 * smoothstep(0.0, 0.55, u))
		r = maxf(r, 0.04 * (1.0 - u) + 0.008)
		var row := []
		for j in nv + 1:
			var a := TAU * j / nv
			g.tint = ink("eaf6ff") if sin(a) < -0.42 and u > 0.30 else ink("1b62c4").lerp(ink("3fb4e6"), clampf(0.5 - 0.5 * sin(a), 0.0, 1.0))
			row.append(g.vert(Vector3((u - 0.5) * 3.4, sin(a) * r * (0.82 if sin(a) > 0.0 else 0.95), cos(a) * r), Vector3(0, sin(a), cos(a))))
		rows.append(row)
	for i in nu:
		for j in nv: g.quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])
	g.tint = ink("1b62c4")
	for s: float in [-1.0, 1.0]:
		g.petal(Vector3(-1.64, 0, 0), Vector2(-0.55, 0.83 * s).normalized(), 0.80, 0.46, 0.05, 0.05, 1.0, 4, 6)
		g.petal(Vector3(0.60, -0.16, -0.40 * s), Vector2(-0.45, 0.9 * s).normalized(), 0.95, 0.34, -0.28, -0.14, 1.0, 4, 6)
	g.tint = ink("0c1420")
	for s: float in [-1.0, 1.0]: g.sphere(Vector3(1.12, -0.02, 0.37 * s), 0.045, 8, 6)
	return g.commit()
