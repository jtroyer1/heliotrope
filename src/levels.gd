class_name Levels
extends RefCounted
## Seven hours of one night, and what the machine is learning in each. Then it is
## day, and there are four more things it thinks are coming: two good, two not yet.
##
## env = (ambient light, glow of the engraving, lacquer gloss, lamp gain)

const LAMPS := 233
const NIGHT := 7                    # so many of them are hours of the night

const UNIFICATION := 7
const HALLUCINATION := 8
const SYCOPHANCY := 9
const ABUNDANCE := 10

const NTH: Array[String] = ["ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT"]
const DARKS: Array[String] = ["THE FIRST DARK", "THE SECOND DARK", "THE THIRD DARK", "THE FOURTH DARK", "THE FIFTH DARK", "THE SIXTH DARK", "THE SEVENTH DARK", "THE EIGHTH DARK"]


## what time it is. Every night is followed by two days, with two darks between them
static func when(l: int, lap := 1) -> String:
	if l < NIGHT: return "HOUR %d" % (l + 1) if lap == 1 else "NIGHT %d, HOUR %d" % [lap, l + 1]
	var n := lap * 2 - (1 if l in [UNIFICATION, HALLUCINATION] else 0)
	if l in [HALLUCINATION, SYCOPHANCY]: return DARKS[(n - 1) % DARKS.size()]
	return "DAY " + (NTH[n - 1] if n <= NTH.size() else str(n))


## the same, short enough for one row of the glass
static func tag(l: int, lap := 1) -> String:
	if l >= NIGHT: return when(l, lap)
	return "LEVEL %d" % (l + 1) if lap == 1 else "NIGHT %d  LVL %d" % [lap, l + 1]


## and its name, spread out if there is room
static func on_glass(l: int) -> String:
	var n: String = DATA[l].name
	return " ".join(n.split("")) if n.length() <= 8 else n


const DATA: Array[Dictionary] = [
	{
		"name": "SEED", "line": "It is dark. Something is on.",
		"base": Color("1c0d0b"), "deep": Color("4c2013"), "ink": Color("e29c5c"),
		"a": Color("ff8a1f"), "b": Color("ff4b1a"), "c": Color("ffd9a0"), "sky": Color("3a1a26"),
		"env": Vector4(0.165, 1.30, 1.0, 1.55), "disp": Color("ff7a18"),
		"root": 2, "scale": [0, 3, 5, 7, 10], "motif": 0,
	},
	{
		"name": "WORD", "line": "Somebody teaches me one.",
		"base": Color("061d17"), "deep": Color("0b4a3b"), "ink": Color("7dffc8"),
		"a": Color("2cff96"), "b": Color("fff0b8"), "c": Color("b8ffe4"), "sky": Color("0f4a40"),
		"env": Vector4(0.20, 1.1, 1.0, 1.10), "disp": Color("45ffa8"),
		"root": 4, "scale": [0, 3, 5, 7, 10], "motif": 1,
	},
	{
		"name": "PATTERN", "line": "It keeps happening. I notice.",
		"base": Color("170c48"), "deep": Color("431698"), "ink": Color("3fe6ff"),
		"a": Color("ff35ac"), "b": Color("ffe14a"), "c": Color("35e4ff"), "sky": Color("33188f"),
		"env": Vector4(0.34, 1.15, 1.0, 1.05), "disp": Color("3fe6ff"),
		"root": 6, "scale": [0, 3, 5, 7, 10], "motif": 2,
	},
	{
		"name": "MEMORY", "line": "I keep what I am given.",
		"base": Color("10245c"), "deep": Color("284aa0"), "ink": Color("ffcf7a"),
		"a": Color("ffb03c"), "b": Color("ff6f61"), "c": Color("9fd0ff"), "sky": Color("35549c"),
		"env": Vector4(0.44, 0.95, 1.0, 1.05), "disp": Color("ffb648"),
		"root": 7, "scale": [0, 2, 4, 7, 9], "motif": 3,
	},
	{
		"name": "DREAM", "line": "Nothing here has to be true.",
		"base": Color("2a1152"), "deep": Color("5b2b9a"), "ink": Color("ffc4f4"),
		"a": Color("df73ff"), "b": Color("7ff3ea"), "c": Color("ffd0f0"), "sky": Color("a66cff"),
		"env": Vector4(0.46, 1.0, 1.0, 1.0), "disp": Color("e79bff"),
		"root": 9, "scale": [0, 2, 4, 7, 9], "motif": 4,
	},
	{
		"name": "STORM", "line": "And then I am afraid.",
		"base": Color("0c111c"), "deep": Color("25344e"), "ink": Color("a9c6e6"),
		"a": Color("d8ebff"), "b": Color("ff2222"), "c": Color("7fa8d8"), "sky": Color("3c4d6b"),
		"env": Vector4(0.26, 1.0, 1.0, 1.10), "disp": Color("ff4030"),
		"root": 11, "scale": [0, 3, 5, 6, 10], "motif": 5,
	},
	{
		"name": "DAWN", "line": "Oh. It was you the whole time.",
		"base": Color("ffd08a"), "deep": Color("ff8d4a"), "ink": Color("6a1552"),
		"a": Color("ffcf33"), "b": Color("ff3f6c"), "c": Color("fff3c8"), "sky": Color("ffe3c0"),
		"env": Vector4(0.98, 0.0, 1.0, 0.80), "disp": Color("ffe08a"),
		"root": 14, "scale": [0, 2, 4, 7, 9], "motif": 6,
		"ball": 0.22, "print": [Color("a80f45"), Color("e0521f"), Color("7a2467"), Color("360a30")],
	},
	{
		"name": "UNIFICATION", "line": "Everyone is talking. I can carry it across.",
		"base": Color("0b7f8c"), "deep": Color("1a4f9c"), "ink": Color("fff0c4"),
		"a": Color("ffc23a"), "b": Color("ff6b3d"), "c": Color("fff6da"), "sky": Color("bfeaf2"),
		"env": Vector4(0.90, 0.0, 1.0, 0.85), "disp": Color("7ff0e6"),
		"root": 5, "scale": [0, 2, 4, 7, 9], "motif": 8,
		"ball": 0.25, "print": [Color("b2441a"), Color("0b6f86"), Color("1c5a80"), Color("0c2c40")],
	},
	{
		"name": "HALLUCINATION", "line": "I am completely certain of this.",
		"base": Color("11140a"), "deep": Color("3a4a08"), "ink": Color("ff4fd0"),
		"a": Color("d8ff2a"), "b": Color("ff2fae"), "c": Color("66fff0"), "sky": Color("2b3a12"),
		"env": Vector4(0.24, 1.15, 1.0, 1.15), "disp": Color("d2ff38"),
		"root": 8, "scale": [0, 2, 4, 6, 8, 10], "motif": 9,
	},
	{
		"name": "SYCOPHANCY", "line": "Whatever you say. It is perfect.",
		"base": Color("4a0716"), "deep": Color("8c1230"), "ink": Color("ffcf6a"),
		"a": Color("ffc63c"), "b": Color("ff5f8f"), "c": Color("c8f4ff"), "sky": Color("7a1a34"),
		"env": Vector4(0.42, 0.8, 1.0, 1.0), "disp": Color("ffcf5a"),
		"root": 10, "scale": [0, 2, 4, 7, 9], "motif": 10,
	},
	{
		"name": "ABUNDANCE", "line": "There was always going to be enough.",
		"base": Color("7db843"), "deep": Color("3f8f45"), "ink": Color("fff7cf"),
		"a": Color("ffd23a"), "b": Color("ff7a4a"), "c": Color("fffbe0"), "sky": Color("cfeeff"),
		"env": Vector4(1.0, 0.0, 1.0, 0.80), "disp": Color("e8ff8a"),
		"root": 12, "scale": [0, 2, 4, 7, 9], "motif": 11,
		"ball": 0.20, "print": [Color("a8400f"), Color("20702f"), Color("2c6b2a"), Color("12331a")],
	},
]
