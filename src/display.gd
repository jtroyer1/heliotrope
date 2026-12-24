class_name Display
extends ColorRect
## The glass: 2 rows of 16 characters, 16 segments each, like the ones we grew up under.
##
## Segments take a moment to warm and longer to fade, so words leave a ghost of
## themselves behind.

enum Fx { CUT, TYPE, SPLIT, NOISE, FLASH, SWEEP }

const COLS := 16
const N := 18
const FONT := {
	"A": 0b0000001111001111, "B": 0b0100101000111111, "C": 0b0000000011110011, "D": 0b0100100000111111,
	"E": 0b0000001111110011, "F": 0b0000001111000011, "G": 0b0000001011111011, "H": 0b0000001111001100,
	"I": 0b0100100000110011, "J": 0b0000000001111100, "K": 0b1001000111000000, "L": 0b0000000011110000,
	"M": 0b0001010011001100, "N": 0b1000010011001100, "O": 0b0000000011111111, "P": 0b0000001111000111,
	"Q": 0b1000000011111111, "R": 0b1000001111000111, "S": 0b0000001110111011, "T": 0b0100100000000011,
	"U": 0b0000000011111100, "V": 0b0011000011000000, "W": 0b1010000011001100, "X": 0b1011010000000000,
	"Y": 0b0101010000000000, "Z": 0b0011000000110011,
	"0": 0b0011000011111111, "1": 0b0100100000110001, "2": 0b0000001101110111, "3": 0b0000001000111111,
	"4": 0b0000001110001100, "5": 0b0000001110111011, "6": 0b0000001111111011, "7": 0b0000000000001111,
	"8": 0b0000001111111111, "9": 0b0000001110111111,
	"-": 0b0000001100000000, "+": 0b0100101100000000, "*": 0b1111111100000000, "/": 0b0011000000000000,
	"\\": 0b1000010000000000, "?": 0b0100001000000111, "!": 0b0100100000000000, "'": 0b0000100000000000,
	"\"": 0b0000100010000000, "(": 0b1001000000000000, ")": 0b0010010000000000, "<": 0b1001000000000000,
	">": 0b0010010000000000, "=": 0b0000001100110000, "_": 0b0000000000110000, "&": 0b1000110101110001,
	"%": 0b0011001010001000, "$": 0b0100101110111011, "|": 0b0100100000000000, "#": 0b0100101100111100,
	"~": 0b0010001100000000, "^": 0b1010000000000000, "@": 0b0000101011110111,
}

var tint := Color.ORANGE
var tint_goal := Color.ORANGE
var dim := 1.0

var _v := PackedFloat32Array()
var _goal := PackedByteArray()
var _img: Image
var _tex: ImageTexture
var _bytes := PackedByteArray()
var _cimg: Image
var _ctex: ImageTexture
var _t := 0.0

var _base := ["", ""]
var _msg := ["", ""]
var _left := 0.0
var _prio := -1
var _fx := Fx.CUT
var _age := 0.0
var _shown := ["", ""]                # row texts currently being drawn (already padded)
var _scroll := [0, 0]


func _init() -> void:
	_v.resize(COLS * 2 * N)
	_goal.resize(COLS * 2 * N)
	_bytes.resize(COLS * 2 * N)
	_img = Image.create_empty(COLS, 2 * N, false, Image.FORMAT_R8)
	_tex = ImageTexture.create_from_image(_img)
	_cimg = Image.create_empty(COLS, 2, false, Image.FORMAT_R8)
	_ctex = ImageTexture.create_from_image(_cimg)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	material = Mats.make("segments", {"segs": _tex, "cells": _ctex})


## where the glass hangs, in pixels
func place(r: Rect2) -> void:
	position = r.position
	size = r.size
	var mx := r.size.y * 0.13
	var my := r.size.y * 0.115
	var gap := r.size.y * 0.075
	var m: ShaderMaterial = material
	m.set_shader_parameter("size", r.size)
	m.set_shader_parameter("inner", Vector4(mx, my, r.size.x - mx * 2.0, r.size.y - my * 2.0))
	m.set_shader_parameter("gap", gap)


## the width that suits a given height, so that characters keep their shape
static func width_for(h: float) -> float:
	var row := (h * (1.0 - 0.23) - h * 0.075) * 0.5
	return row / 1.62 * 16.0 * 1.06 + h * 0.26


# ------------------------------------------------------------------------- words
## what it says when nothing more important is happening
func base(a: String, b: String) -> void:
	_base[0] = a
	_base[1] = b


## interrupt. Higher prio wins; the same prio replaces
func say(a: String, b: String, secs := 1.8, prio := 1, fx := Fx.TYPE) -> void:
	if _left > 0.0 and prio < _prio:
		return
	_msg = [a, b]
	var long := maxi(len_of(a), len_of(b))
	_left = maxf(secs, (long + 6) / 9.0 if long > COLS else 0.0)
	_prio = prio
	_fx = fx
	_age = 0.0


func clear() -> void:
	_left = 0.0
	_prio = -1


func busy(prio := 1) -> bool:
	return _left > 0.0 and _prio >= prio


static func len_of(s: String) -> int:
	var n := 0
	for c in s:
		if c != "." and c != ",": n += 1
	return n


static func commas(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if v < 0 else "") + s + out


## a left part and a right part, pushed to the edges of the glass
static func spread(l: String, r: String) -> String:
	return l + " ".repeat(maxi(COLS - len_of(l) - len_of(r), 1)) + r


# ------------------------------------------------------------------------- frame
func update(delta: float) -> void:
	_t += delta
	_age += delta
	var from_msg := _left > 0.0
	if from_msg:
		_left -= delta
		if _left <= 0.0:
			_prio = -1
			from_msg = false
	_goal.fill(0)
	for r in 2:
		_row(r, _msg[r] if from_msg else _base[r], from_msg)
	var up := 1.0 - exp(-delta * 55.0)
	var down := 1.0 - exp(-delta * 13.0)
	var hum := 0.97 + 0.03 * sin(_t * 47.0)
	var mist := PackedByteArray()
	mist.resize(COLS * 2)
	for c in COLS:
		for r in 2:
			var sum := 0.0
			for s in N:
				var i := (r * N + s) * COLS + c
				var g := _goal[i] / 255.0
				_v[i] += (g - _v[i]) * (up if g > _v[i] else down)
				sum += _v[i]
				_bytes[i] = int(clampf(_v[i] * hum * dim, 0.0, 1.0) * 170.0)
			mist[r * COLS + c] = int(clampf(sum * 0.13, 0.0, 1.0) * 255.0 * dim)
	_img.set_data(COLS, 2 * N, false, Image.FORMAT_R8, _bytes)
	_tex.update(_img)
	_cimg.set_data(COLS, 2, false, Image.FORMAT_R8, mist)
	_ctex.update(_cimg)
	tint = tint.lerp(tint_goal, 1.0 - exp(-delta * 5.0))
	(material as ShaderMaterial).set_shader_parameter("tint", tint)


func _row(r: int, s: String, fx: bool) -> void:
	# split into cells; a point or comma belongs to the character before it
	var ch: Array[String] = []
	var dot := PackedByteArray()
	for c in s:
		if (c == "." or c == ",") and not ch.is_empty() and dot[dot.size() - 1] == 0:
			dot[dot.size() - 1] = 1 if c == "." else 2
		else:
			ch.append(c)
			dot.append(0)
	var n := ch.size()
	var off := 0
	if n <= COLS:
		off = (COLS - n) / 2 if n < COLS else 0
	else:
		off = COLS - 3 - int(_age * 9.0)     # too long: let it walk past
	if fx and _fx == Fx.FLASH and fposmod(_age * 7.0, 1.0) > 0.62:
		return
	for c in COLS:
		var k := c - off
		var bits := 0
		var d := 0
		if k >= 0 and k < n:
			bits = FONT.get(ch[k], 0)
			d = dot[k]
			if ch[k] == "!" or ch[k] == "?": d = maxi(d, 1)
			if ch[k] == "!": bits = 0b0000100000000000 | 0b0100000000000000
		if fx and n <= COLS:
			match _fx:
				Fx.TYPE:
					var at := _age * 42.0
					if c > at: bits = 0; d = 0
					elif c > at - 1.0: bits = 0b1111111111111111
				Fx.SPLIT:
					if absf(c - 7.5) > _age * 36.0: bits = 0; d = 0
				Fx.NOISE:
					var w := 0.10 + 0.42 * fposmod(sin(c * 12.9898 + r * 78.2) * 43758.5, 1.0)
					if _age < w: bits = randi() & 0xffff
				Fx.SWEEP:
					var at := _age * 34.0 - 2.0
					if c > at: bits = 0; d = 0
					if absf(c - at) < 1.2: bits = 0b0011000000000000
		for i in 16:
			if bits & (1 << i): _goal[(r * N + i) * COLS + c] = 255
		if d > 0: _goal[(r * N + 16) * COLS + c] = 255
		if d > 1: _goal[(r * N + 17) * COLS + c] = 255
