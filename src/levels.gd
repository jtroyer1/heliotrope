class_name Levels
extends RefCounted
## Seven hours of one night, and what the machine is learning in each.
##
## env = (ambient light, glow of the engraving, lacquer gloss, lamp gain)

const LAMPS := 233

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
]
