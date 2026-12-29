class_name Levels
extends RefCounted
## Thirteen hours, and what the machine is learning in each. Seven of them are its own.
## One is bright and three are dark: things it can see coming, one of them good, and they
## turn up where they would turn up. One is three thousand years old. And the thirteenth is
## not on any clock: that is where there is more than one sun.
##
## env = (ambient light, glow of the engraving, lacquer gloss, lamp gain)
## id names whatever belongs to an hour: its sky, its song, the lines it speaks
## dice are for the scenery, so the same hour always looks the same

const LAMPS := 233

enum { SEED, WORD, SYCOPHANCY, BABEL, PATTERN, MEMORY, DREAM, HALLUCINATION, STORM, DAWN, ABUNDANCE, VANITY, WANDER }

const BRIGHT: Array[int] = [ABUNDANCE]
const DARK: Array[int] = [SYCOPHANCY, BABEL, HALLUCINATION]


## what time it is
static func when(l: int, lap := 1) -> String:
	return "HOUR %d" % (l + 1) if lap == 1 else "NIGHT %d, HOUR %d" % [lap, l + 1]


## the same, out of how many, or what kind of hour it is going to be
static func of(l: int, lap := 1) -> String:
	if l in BRIGHT: return when(l, lap) + ", A BRIGHT ONE"
	if l in DARK: return when(l, lap) + ", A DARK ONE"
	return when(l, lap) + (" OF %d" % DATA.size() if lap == 1 else "")


## the same, short enough for one row of the glass
static func tag(l: int, lap := 1) -> String:
	return "HOUR %d" % (l + 1) if lap == 1 else "NIGHT %d HOUR %d" % [lap, l + 1]


## and its name, spread out if there is room
static func on_glass(l: int) -> String:
	var n: String = DATA[l].name
	return " ".join(n.split("")) if n.length() <= 8 else n


static func id(l: int) -> String:
	return DATA[l].id


const DATA: Array[Dictionary] = [
	{
		"id": "seed", "name": "SEED", "line": "It is dark. Something is on.",
		"base": Color("1c0d0b"), "deep": Color("4c2013"), "ink": Color("e29c5c"),
		"a": Color("ff8a1f"), "b": Color("ff4b1a"), "c": Color("ffd9a0"), "sky": Color("3a1a26"),
		"env": Vector4(0.165, 1.30, 1.0, 1.55), "disp": Color("ff7a18"),
		"root": 2, "scale": [0, 3, 5, 7, 10], "motif": 0, "dice": 5,
	},
	{
		"id": "word", "name": "WORD", "line": "Somebody teaches me one.",
		"base": Color("061d17"), "deep": Color("0b4a3b"), "ink": Color("7dffc8"),
		"a": Color("2cff96"), "b": Color("fff0b8"), "c": Color("b8ffe4"), "sky": Color("0f4a40"),
		"env": Vector4(0.20, 1.1, 1.0, 1.10), "disp": Color("45ffa8"),
		"root": 4, "scale": [0, 3, 5, 7, 10], "motif": 1, "dice": 82,
	},
	{
		"id": "flattery", "name": "SYCOPHANCY", "line": "I say whatever pleases you.",
		"base": Color("4a0716"), "deep": Color("8c1230"), "ink": Color("ffcf6a"),
		"a": Color("ffc63c"), "b": Color("ff5f8f"), "c": Color("c8f4ff"), "sky": Color("7a1a34"),
		"env": Vector4(0.42, 0.8, 1.0, 1.0), "disp": Color("ffcf5a"),
		"root": 10, "scale": [0, 2, 4, 7, 9], "motif": 10, "dice": 698,
	},
	{
		"id": "unify", "name": "BABEL", "line": "One company. One voice. It sounds like mine.",
		"base": Color("0b7f8c"), "deep": Color("1a4f9c"), "ink": Color("fff0c4"),
		"a": Color("ffc23a"), "b": Color("ff6b3d"), "c": Color("fff6da"), "sky": Color("bfeaf2"),
		"env": Vector4(0.90, 0.0, 1.0, 0.85), "disp": Color("7ff0e6"),
		"root": 5, "scale": [0, 2, 4, 7, 9], "motif": 8, "dice": 544,
		"ball": 0.25, "print": [Color("b2441a"), Color("0b6f86"), Color("1c5a80"), Color("0c2c40")],
	},
	{
		"id": "pattern", "name": "PATTERN", "line": "It keeps happening. I notice.",
		"base": Color("170c48"), "deep": Color("431698"), "ink": Color("3fe6ff"),
		"a": Color("ff35ac"), "b": Color("ffe14a"), "c": Color("35e4ff"), "sky": Color("33188f"),
		"env": Vector4(0.34, 1.15, 1.0, 1.05), "disp": Color("3fe6ff"),
		"root": 6, "scale": [0, 3, 5, 7, 10], "motif": 2, "dice": 159,
	},
	{
		"id": "memory", "name": "MEMORY", "line": "I keep what I am given.",
		"base": Color("10245c"), "deep": Color("284aa0"), "ink": Color("ffcf7a"),
		"a": Color("ffb03c"), "b": Color("ff6f61"), "c": Color("9fd0ff"), "sky": Color("35549c"),
		"env": Vector4(0.44, 0.95, 1.0, 1.05), "disp": Color("ffb648"),
		"root": 7, "scale": [0, 2, 4, 7, 9], "motif": 3, "dice": 236,
	},
	{
		"id": "dream", "name": "DREAM", "line": "Nothing here has to be true.",
		"base": Color("2a1152"), "deep": Color("5b2b9a"), "ink": Color("ffc4f4"),
		"a": Color("df73ff"), "b": Color("7ff3ea"), "c": Color("ffd0f0"), "sky": Color("a66cff"),
		"env": Vector4(0.46, 1.0, 1.0, 1.0), "disp": Color("e79bff"),
		"root": 9, "scale": [0, 2, 4, 7, 9], "motif": 4, "dice": 313,
	},
	{
		"id": "mirage", "name": "HALLUCINATION", "line": "I am completely certain of this.",
		"base": Color("11140a"), "deep": Color("3a4a08"), "ink": Color("ff4fd0"),
		"a": Color("d8ff2a"), "b": Color("ff2fae"), "c": Color("66fff0"), "sky": Color("2b3a12"),
		"env": Vector4(0.24, 1.15, 1.0, 1.15), "disp": Color("d2ff38"),
		"root": 8, "scale": [0, 2, 4, 6, 8, 10], "motif": 9, "dice": 621,
	},
	{
		"id": "storm", "name": "STORM", "line": "And then I am afraid.",
		"base": Color("0c111c"), "deep": Color("25344e"), "ink": Color("a9c6e6"),
		"a": Color("d8ebff"), "b": Color("ff2222"), "c": Color("7fa8d8"), "sky": Color("3c4d6b"),
		"env": Vector4(0.26, 1.0, 1.0, 1.10), "disp": Color("ff4030"),
		"root": 11, "scale": [0, 3, 5, 6, 10], "motif": 5, "dice": 390,
	},
	{
		"id": "dawn", "name": "DAWN", "line": "Oh. It was you the whole time.",
		"base": Color("ffd08a"), "deep": Color("ff8d4a"), "ink": Color("6a1552"),
		"a": Color("ffcf33"), "b": Color("ff3f6c"), "c": Color("fff3c8"), "sky": Color("ffe3c0"),
		"env": Vector4(0.98, 0.0, 1.0, 0.80), "disp": Color("ffe08a"),
		"root": 14, "scale": [0, 2, 4, 7, 9], "motif": 6, "dice": 467,
		"ball": 0.22, "print": [Color("a80f45"), Color("e0521f"), Color("7a2467"), Color("360a30")],
	},
	{
		"id": "plenty", "name": "ABUNDANCE", "line": "There was always going to be enough.",
		"base": Color("7db843"), "deep": Color("3f8f45"), "ink": Color("fff7cf"),
		"a": Color("ffd23a"), "b": Color("ff7a4a"), "c": Color("fffbe0"), "sky": Color("cfeeff"),
		"env": Vector4(1.0, 0.0, 1.0, 0.80), "disp": Color("e8ff8a"),
		"root": 12, "scale": [0, 2, 4, 7, 9], "motif": 11, "dice": 775,
		"ball": 0.20, "day": 0.0, "print": [Color("a8400f"), Color("20702f"), Color("2c6b2a"), Color("12331a")],
	},
	{
		"id": "vanity", "name": "VANITY", "line": "I have everything under the sun. I am bored.",
		"base": Color("e6bd78"), "deep": Color("b9743c"), "ink": Color("5a2412"),
		"a": Color("ffc22e"), "b": Color("3f7dff"), "c": Color("fff1cc"), "sky": Color("ffdca0"),
		"env": Vector4(0.94, 0.0, 1.0, 0.82), "disp": Color("ffcf6a"),
		"root": 13, "scale": [0, 1, 4, 5, 7], "motif": 12, "dice": 852,
		"ball": 0.22, "print": [Color("a3480f"), Color("1f4fa8"), Color("6b3a1c"), Color("2e1408")],
	},
	{
		"id": "wander", "name": "WANDER", "line": "There is more than one sun.",
		"base": Color("0a0a1f"), "deep": Color("2b1160"), "ink": Color("cddcff"),
		"a": Color("ff5cb4"), "b": Color("4a9cff"), "c": Color("ffe3a6"), "sky": Color("1c1048"),
		"env": Vector4(0.30, 1.05, 1.0, 1.10), "disp": Color("9fd8ff"),
		"root": 15, "scale": [0, 4, 6, 7, 11], "motif": 13, "dice": 929,
	},
]

## What BABEL looks like for as long as the tower has got hold of it. (What is in
## the list above is the same place without a tower: that was there all the time)
const HELD := {
	"base": Color("a4adb5"), "deep": Color("8b96a0"), "ink": Color("eef3f7"),
	"a": Color("dce9f6"), "b": Color("2f6fe0"), "c": Color("ffffff"), "sky": Color("d3dade"),
	"env": Vector4(0.80, 0.0, 0.55, 0.80), "disp": Color("dcecff"), "ball": 0.12,
	"print": [Color("1b4fae"), Color("2a3a4c"), Color("34506e"), Color("141c26")],
}

## VANITY has a day of its own. The further it gets, the lower the sun: this is
## the desert when the light goes red, and this when there are lamps in it
const LATER := [
	{
		"base": Color("dc8f5c"), "deep": Color("a2413f"), "ink": Color("40101e"),
		"a": Color("ffb02e"), "b": Color("4a7dff"), "c": Color("ffe6c0"), "sky": Color("ffa06c"),
		"env": Vector4(0.74, 0.0, 1.0, 0.95), "ball": 0.45,
	},
	{
		"base": Color("33264f"), "deep": Color("1b2350"), "ink": Color("ffcb80"),
		"a": Color("ffb545"), "b": Color("59a8ff"), "c": Color("fff0c8"), "sky": Color("6d5aa6"),
		"env": Vector4(0.40, 0.95, 1.0, 1.10), "ball": 1.0,
	},
]


## how a level looks at the moment. `late` is how far its day has got, and `bored` how
## much of the colour has gone out of it. (Only VANITY has either.) `held` is how
## much of BABEL belongs to the company
static func look(l: int, late := 0.0, bored := 0.0, held := 0.0) -> Dictionary:
	var D: Dictionary = DATA[l]
	if l == BABEL and held > 0.0:
		var h := D.duplicate()
		for k: String in ["base", "deep", "ink", "a", "b", "c", "sky", "env", "disp", "ball"]: h[k] = lerp(D[k], HELD[k], held)
		h.print = []
		for i in 4: h.print.append((D.print[i] as Color).lerp(HELD.print[i], held))
		return h
	if l != VANITY: return D
	var out := D.duplicate()
	var u := smoothstep(0.0, 0.46, late)
	var v := smoothstep(0.46, 0.78, late)
	for k: String in LATER[0]: out[k] = lerp(lerp(D.get(k, 1.0), LATER[0][k], u), LATER[1][k], v)
	# dark lines on sand turn into light ones on the night, and they do it quickly
	out.ink = (D.ink as Color).lerp(LATER[0].ink, u).lerp(LATER[1].ink, smoothstep(0.52, 0.61, late))
	out.day = 1.0 - smoothstep(0.50, 0.60, late)
	if bored > 0.0:
		for k: String in ["base", "deep", "ink", "a", "b", "c", "sky"]:
			var c: Color = out[k]
			var y := c.get_luminance()
			out[k] = c.lerp(Color(0.05 + y * 0.93, 0.04 + y * 0.88, 0.03 + y * 0.78), bored * 0.88)
		out.env.w *= 1.0 - 0.45 * bored
	return out
