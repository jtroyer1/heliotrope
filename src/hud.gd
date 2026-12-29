class_name Hud
extends Control
## The words around the table: what hour it is, what the machine is asking for,
## how far the flower has opened. Everything is drawn by hand each frame.

var game: Game
var stage: Stage
var out: Display
var touch := false                   # somebody is using fingers
var help := 1.0                      # how visible the key hints are
var paused := false
var buttons: Array = []              # [rect, id] of whatever can be pressed right now
var hover := Vector2(-1, -1)

var deco: Font                       # Limelight
var text: FontVariation              # Jost, regular
var bold: FontVariation
var caps: FontVariation              # Jost, wide
var _pal := [Color.WHITE, Color.WHITE, Color.WHITE]
var _t := 0.0
var _score := 0.0
var _hot := 0.0
var _last_done := 0
var _pip := 0.0
var _fade := 0.0
var _flower := 0.0
const VEIL := { Levels.SYCOPHANCY: 0.84, Levels.WANDER: 0.48, Levels.ABUNDANCE: 0.46, Levels.VANITY: 0.40 }     # how dark it has to be behind the words
var _day := 0.0                      # 1 when the world is bright and the words are printed on it
var _suns := 0.0                   # out there, suns pass behind the words: they need more dark round each letter, and less everywhere else
var _ink := Color(1.0, 0.97, 0.92)
var shade: ColorRect


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco = Mats.font("Limelight")
	var j: Font = Mats.font("Jost")
	text = _vary(j, 400, 0)
	bold = _vary(j, 600, 0)
	caps = _vary(j, 500, 3)
	shade = ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.show_behind_parent = true
	shade.material = Mats.make("margins")
	add_child(shade)


static func _vary(f: Font, w: int, sp: int) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = f
	v.variation_opentype = {"weight": w}    # ("wght" is quietly ignored)
	v.spacing_glyph = sp
	v.spacing_space = sp * 2                # words set wide need wider gaps
	return v


## how much room there is beside the table, in pixels
func side_room() -> Vector2:
	var a := minf(stage.rig.from_play(Geo.w3(Vector2(-7.2, 8.0), 0.8)).x, stage.rig.from_play(Geo.w3(Vector2(-8.05, 16.5), 0.0)).x)
	var b := maxf(stage.rig.from_play(Geo.w3(Vector2(6.5, 8.0), 0.8)).x, stage.rig.from_play(Geo.w3(Vector2(8.95, 16.5), 0.0)).x)
	return Vector2(a, size.x - b)


func portrait() -> bool:
	return size.x / size.y < 1.12


func update(delta: float) -> void:
	_t += delta
	var sp := maxi(1, roundi(2.8 * unit(size)))
	if sp != caps.spacing_glyph:
		caps.spacing_glyph = sp
		caps.spacing_space = sp * 2
	var D := stage.look(game.level)
	var by_day: float = D.get("day", 1.0 if D.has("print") else 0.0)
	var goal: Array = D.print if by_day > 0.5 else [D.a, D.b, D.c, Color(1.0, 0.97, 0.92)]
	var k := 1.0 - exp(-delta * 5.0)
	for i in 3: _pal[i] = (_pal[i] as Color).lerp(goal[i], k)
	_ink = _ink.lerp(goal[3], k)
	_day = lerpf(_day, by_day, k)
	_suns = lerpf(_suns, 1.0 if game.level == Levels.WANDER else 0.0, k)
	_shadow()
	_hot = maxf(_hot - delta * 3.0, 0.0)
	_pip = maxf(_pip - delta * 2.0, 0.0)
	if absf(game.score - _score) > 1.0: _hot = maxf(_hot, 0.5)
	_score = game.score if absf(game.score - _score) < 50.0 else lerpf(_score, game.score, 1.0 - exp(-delta * 14.0))
	var d := game.cue.done if game.cue != null else 0
	if d != _last_done:
		_last_done = d
		_pip = 1.0
	_flower = lerpf(_flower, game.field, 1.0 - exp(-delta * 8.0))
	var on := game.st != Game.St.ATTRACT
	_fade = move_toward(_fade, 1.0 if on else 0.0, delta * 2.0)
	if game.st == Game.St.PLAY and game.ball_no > 1: help = maxf(help - delta * 0.3, 0.0)
	queue_redraw()


func _shadow() -> void:
	var m: ShaderMaterial = shade.material
	shade.visible = _fade > 0.0
	if not shade.visible: return
	if portrait():
		var under := (out.position.y + out.size.y) / size.y
		m.set_shader_parameter("from", under)
		m.set_shader_parameter("corner", under + lerpf(0.24, 0.32, _day) * size.x / size.y)
		m.set_shader_parameter("left", lerpf(0.36, 0.44, _day))
		m.set_shader_parameter("right", lerpf(0.26, 0.34, _day))
	else:
		var room := side_room()
		m.set_shader_parameter("corner", 0.0)
		m.set_shader_parameter("left", clampf(room.x / size.x * 1.15, 0.05, 0.45))
		m.set_shader_parameter("right", clampf(room.y / size.x * 1.15, 0.05, 0.45))
	var D := stage.look(game.level)
	m.set_shader_parameter("tint", Color((D.base as Color).lerp(Color.BLACK, 0.6)).lerp(Color("fff1d2"), _day))
	m.set_shader_parameter("strength", lerpf(VEIL.get(game.level, 0.66), 0.80 if portrait() else (0.42 if game.level == Levels.VANITY else 0.62), _day) * _fade * (1.0 - stage.rig.away))


# ----------------------------------------------------------------------- helpers
func _put(f: Font, at: Vector2, s: String, px: float, c: Color, align := 0, glow := 0.0) -> float:
	var p := maxi(int(px), 6)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	var x := at.x - (w * 0.5 if align == 1 else (w if align == 2 else 0.0))
	c.a *= _fade
	if glow > 0.0:
		var g := c
		g.a *= 0.10 * glow
		for k in 3: draw_string_outline(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, int(px * (0.10 + 0.13 * k)), g)
	# a dark breath behind the letters (a pale one by day), so they can sit on any world
	var halo := Color(0.02, 0.01, 0.04, lerpf(0.42, 0.72, _suns) * c.a * c.a).lerp(Color(1.0, 0.95, 0.84, 0.55 * c.a), _day)
	if _suns > 0.01: draw_string_outline(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, maxi(int(px * 0.42), 6), Color(halo, halo.a * 0.45 * _suns))
	draw_string_outline(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, maxi(int(px * 0.16), 2), halo)
	draw_string(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, c)
	return w


## the largest size at which a string still fits
func _fit(f: Font, s: String, px: float, room: float) -> float:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(px), 1)).x
	return px if w <= room else px * room / w


func _wrap(f: Font, at: Vector2, s: String, px: float, c: Color, room: float, align := 0) -> float:
	var line := ""
	var y := at.y
	for w in s.split(" "):
		var tryit := w if line == "" else line + " " + w
		if f.get_string_size(tryit, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x > room and line != "":
			_put(f, Vector2(at.x, y), line, px, c, align)
			y += px * 1.32
			line = w
		else:
			line = tryit
	_put(f, Vector2(at.x, y), line, px, c, align)
	return y + px * 1.32


func _pips(at: Vector2, r: float, align := 0) -> void:
	var c := game.cue
	if c == null: return
	var m := c.marks()
	var gap := r * 3.1
	var w: float = gap * (m[1] - 1)
	var x: float = at.x + r if align == 0 else at.x - r - w
	for i: int in m[1]:
		var p := Vector2(x + gap * i, at.y)
		var dot := c.mark(i)
		var on: bool = dot[0]
		var col: Color = dot[1] if dot.size() > 1 else (_pal[0] if on else _pal[2])
		if on:
			var big := 1.0 + (_pip * 0.9 if i == m[0] - 1 and dot.size() < 2 else 0.0)
			draw_circle(p, r * 2.1 * big, Color(col, 0.16 * _fade))
			draw_circle(p, r * big, Color(col.lerp(Color.WHITE, 0.25 * (1.0 - _day)), _fade))
		else:
			var a := 0.55 + (0.35 * sin(_t * 5.0) if i == m[0] and dot.size() < 2 else 0.0)
			draw_arc(p, r * 0.86, 0, TAU, 20, Color(col, a * _fade), maxf(r * 0.28, 1.0), true)


## the flower, small
func _seeds(at: Vector2, r: float) -> void:
	var n := Layout.FIELD_N
	var far := stage.lamps.spiral
	for k in n:
		var q := r * sqrt((k + 0.5) / n)
		var a := k * Layout.GOLDEN
		var p := at + Vector2(cos(a), -sin(a)) * q
		if k < _flower:
			var col := (_pal[0] as Color).lerp(_pal[1], k / float(n) * 0.65)
			if far > 0.0: col = col.lerp(Lamps.far_off(q / r).lerp(Color.WHITE, 0.22), far)
			draw_circle(p, r * 0.052, Color(col, _fade))
		else:
			draw_circle(p, r * 0.026, Color(_pal[2], 0.32 * _fade))


# -------------------------------------------------------------------------- frame
func _draw() -> void:
	buttons.clear()
	if game == null: return
	# the small print is for the play seat: from anywhere else, just look
	var was := _fade
	_fade *= 1.0 - smoothstep(0.0, 0.5, stage.rig.away)
	if _fade > 0.0:
		if portrait(): _tall()
		else: _wide()
	_fade = was
	if game.card > 0.0 and game.st != Game.St.ATTRACT: _card()
	if game.st == Game.St.NAME and game._name_k < 3: _name_card()
	if game.st != Game.St.ATTRACT:
		_pause_button()
	if paused: _pause_card()


## a thousandth of the window's height, but never so small that words disappear:
## a phone held sideways is only 390 points tall
static func unit(win: Vector2) -> float:
	return maxf(win.y / 1000.0, minf(win.y / 760.0, 0.52))


func _wide() -> void:
	var u := unit(size)
	var room := side_room()
	var m := 46.0 * u
	var lw := minf(room.x - m * 1.7, 430.0 * u)
	var rw := minf(room.y - m * 1.7, 430.0 * u)
	if lw < 120.0 * u:
		_tall()
		return
	var D: Dictionary = Levels.DATA[game.level]
	var a: Color = _pal[0]
	var c: Color = _pal[2]
	var ink := _ink
	# --- left: what hour it is, and what it wants
	var x := m
	var top := minf(250.0 * u, size.y * 0.25 + 4.0)
	var y := top
	var when := Levels.when(game.level, game.lap) + (" OF %d" % Levels.DATA.size() if game.lap == 1 else "")
	_put(caps, Vector2(x, y), when, minf(_fit(caps, "NIGHT 2, HOUR 13", 24.0 * u, lw), _fit(caps, when, 24.0 * u, lw)), c)
	var nm: String = game.hour_name()
	var np := _fit(deco, nm, 92.0 * u, lw)
	y += np * 0.92
	_put(deco, Vector2(x - 2.0 * u, y), nm, np, ink.lerp(a, 0.25), 0, 1.0 - _day)
	y += 38.0 * u
	var said: PackedStringArray = [D.line]
	if _fit(text, D.line, 24.0 * u, lw * 0.86) < 24.0 * u: said = (D.line as String).replace(". ", ".|").split("|")   # a breath where there is one
	for s in said:
		_put(text, Vector2(x, y), s, _fit(text, s, 24.0 * u, lw), Color(c, 0.95))
		y += 31.0 * u
	y += 3.0 * u
	if game.wizard:
		y = _wrap(bold, Vector2(x, y + 26.0 * u), "EVERY SHOT IS A JACKPOT", 34.0 * u, a, lw)
		y = _wrap(text, Vector2(x, y), "It is morning. Keep them all in the air.", 25.0 * u, Color(ink, 0.86), lw)
	elif game.cue != null:
		draw_line(Vector2(x, y), Vector2(x + 64.0 * u, y), Color(a, 0.9 * _fade), maxf(3.0 * u, 1.5), true)
		y += 50.0 * u
		var ap := _fit(bold, game.cue.ask, 37.0 * u, lw)
		_put(bold, Vector2(x, y), game.cue.ask, ap, a.lerp(Color.WHITE, (0.15 + 0.5 * _pip) * (1.0 - _day)), 0, 0.7 * (1.0 - _day))
		y += 36.0 * u
		y = _wrap(text, Vector2(x, y), game.cue.how, 24.0 * u, Color(ink, 0.86), lw)
		_pips(Vector2(x, y + 8.0 * u), _fit(text, "", 8.0 * u, lw) * (0.78 if game.cue.marks()[1] > 7 else 1.0))
		y += 40.0 * u
	# --- the flower, as large as there is room for
	var fr := clampf((size.y - y) * 0.5 - 13.0 * u, 30.0 * u, minf(78.0 * u, lw * 0.26))
	var fy := minf(maxf(y + fr + 36.0 * u, size.y * 0.65), size.y - fr - 14.0 * u)
	_seeds(Vector2(x + fr, fy), fr)
	_put(bold, Vector2(x + fr * 2.0 + 24.0 * u, fy + 4.0 * u), "%d" % int(_flower + 0.5), 54.0 * u, ink, 0, 0.5 * (1.0 - _day))
	_put(text, Vector2(x + fr * 2.0 + 25.0 * u, fy + 36.0 * u), "of 233 lamps", _fit(text, "of 233 lamps", 24.0 * u, lw - fr * 2.0 - 25.0 * u), Color(ink, 0.8))
	# --- right: the numbers
	x = size.x - m
	y = top
	_put(caps, Vector2(x + caps.spacing_glyph, y), "SCORE", 24.0 * u, c, 2)
	var sc := Display.commas(int(_score))
	var sp := _fit(bold, sc, 62.0 * u, rw)
	y += maxf(sp, 44.0 * u) * 1.05
	_put(bold, Vector2(x, y), sc, sp, ink.lerp(a, 0.2 + 0.5 * _hot), 2, (0.6 + _hot) * (1.0 - _day))
	y += 62.0 * u
	_put(caps, Vector2(x + caps.spacing_glyph, y), "BALL", 24.0 * u, c, 2)
	y += 34.0 * u
	for i in Game.BALLS + game.extras:
		var p := Vector2(x - 13.0 * u - 36.0 * u * i, y)
		var k := Game.BALLS + game.extras - 1 - i
		var here := k == game.ball_no - 1
		if k < game.ball_no - 1: draw_arc(p, 11.0 * u, 0, TAU, 24, Color(ink, 0.4 * _fade), 2.0 * u, true)
		else:
			if here: draw_circle(p, 20.0 * u, Color(a, 0.22 * _fade))
			draw_circle(p, 12.0 * u, Color((a if here else ink) , (1.0 if here else 0.75) * _fade))
	y += 66.0 * u
	_put(caps, Vector2(x + caps.spacing_glyph, y), "BONUS", 24.0 * u, c, 2)
	y += 40.0 * u
	_put(bold, Vector2(x, y), "%d\u00d7" % game.mult, 40.0 * u, ink, 2)
	y += 62.0 * u
	_put(caps, Vector2(x + caps.spacing_glyph, y), "BEST", 24.0 * u, c, 2)
	y += 34.0 * u
	_put(text, Vector2(x, y), Display.commas(maxi(game.store.best(), game.score)), _fit(text, "88,888,888", 30.0 * u, rw), Color(ink, 0.9), 2)
	# --- how to play, until you know
	var hy := size.y - 236.0 * u
	if help > 0.0 and not touch and hy > y + 40.0 * u:
		for row: Array in [["<", "Z", "left flipper"], [">", "/", "right flipper"], ["SPACE", "", "hold, let go"], ["^", "", "nudge"], ["ESC", "", "pause"]]:
			var kx := x - 158.0 * u
			for k: String in [row[1], row[0]]:
				if k != "": kx -= keycap(self, Vector2(kx, hy - 8.0 * u), k, 27.0 * u, Color(c, help * _fade), Color(ink, help * _fade), 2) + 7.0 * u
			_put(text, Vector2(x - 146.0 * u, hy), row[2], 23.0 * u, Color(ink, 0.85 * help), 0)
			hy += 37.0 * u


func _tall() -> void:
	# everything goes in the two corners the arch leaves free
	var u := size.x / 720.0
	if not portrait(): u = size.y / 1000.0
	var a: Color = _pal[0]
	var c: Color = _pal[2]
	var ink := _ink
	var m := 20.0 * u
	var top := out.position.y + out.size.y + 30.0 * u
	var D: Dictionary = Levels.DATA[game.level]
	var nm: String = game.hour_name()
	_put(caps, Vector2(m, top), Levels.when(game.level), _fit(caps, Levels.when(game.level), 19.0 * u, 190.0 * u), c)
	_put(deco, Vector2(m, top + 38.0 * u), nm, _fit(deco, nm, 38.0 * u, 190.0 * u), ink.lerp(a, 0.25), 0, 0.8 * (1.0 - _day))
	if game.cue != null:
		var y := _wrap(bold, Vector2(m, top + 68.0 * u), game.cue.ask, 21.0 * u, a.lerp(Color.WHITE, (0.2 + 0.5 * _pip) * (1.0 - _day)), 150.0 * u)
		_pips(Vector2(m, y - 6.0 * u), 5.0 * u * (0.8 if game.cue.marks()[1] > 7 else 1.0))
	var x := size.x - m
	_put(caps, Vector2(x + caps.spacing_glyph, top), "BALL %d" % mini(game.ball_no, 3), 19.0 * u, c, 2)
	_put(bold, Vector2(x, top + 30.0 * u), "%d/233" % int(_flower + 0.5), 26.0 * u, ink, 2, 0.5 * (1.0 - _day))
	if game.mult > 1: _put(bold, Vector2(x, top + 58.0 * u), "%d\u00d7 bonus" % game.mult, 20.0 * u, a, 2)


func _band(c: Vector2, hh: float, up: float, low: float, a: float) -> void:
	# a band of night, so that anything can be read over anything
	var dark := Color(0.02, 0.005, 0.03, 0.66 * a)
	var none := Color(dark, 0.0)
	var w := maxf(size.x * 0.5, 700.0 * size.y / 1000.0)
	for s: float in [-1.0, 1.0]:
		var x0 := c.x
		var x1 := c.x + w * s
		var xs := [x0, x0 + (x1 - x0) * 0.45, x1]
		var ys := [c.y - hh, c.y - hh * up, c.y + hh * low, c.y + hh]
		var al := [[0.0, 0.0, 0.0], [1.0, 0.85, 0.0], [1.0, 0.85, 0.0], [0.0, 0.0, 0.0]]
		for j in 3:
			for i in 2:
				draw_polygon(PackedVector2Array([Vector2(xs[i], ys[j]), Vector2(xs[i + 1], ys[j]), Vector2(xs[i + 1], ys[j + 1]), Vector2(xs[i], ys[j + 1])]),
					PackedColorArray([none.lerp(dark, al[j][i]), none.lerp(dark, al[j][i + 1]), none.lerp(dark, al[j + 1][i + 1]), none.lerp(dark, al[j + 1][i])]))


## things that deserve to be said properly: the name of a new hour, the last words
func _card() -> void:
	var t := game.card_for - game.card
	var al := smoothstep(0.0, 0.35, t) * smoothstep(0.0, 0.40, game.card)
	var D: Dictionary = Levels.DATA[game.level]
	# under the middle of the table; lower when the face has come close, so it can be seen
	var c := stage.rig.from_play(Geo.w3(Vector2(0.0, 6.2), 0.5))
	c.y += size.y * 0.035 * stage.rig.away
	c.y = lerpf(c.y, size.y * (0.76 if portrait() else 0.80), stage.rig.close)
	var u := minf(size.y / 1000.0, size.x / 640.0)
	var cream := Color(1.0, 0.97, 0.92)
	var day := _day
	_day = 0.0
	if game.card_name == "":
		# only a sentence
		var room := size.x * 0.88
		var lp := _fit(deco, game.card_line, 62.0 * u, room)
		var hw := deco.get_string_size(game.card_line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(lp)).x * 0.5 + size.x * 0.05
		c.x = clampf(c.x, hw, maxf(size.x - hw, hw))
		_band(c, 150.0 * u, 0.35, 0.35, al)
		_put(deco, c + Vector2(0, lp * 0.34), game.card_line, lp, Color(cream.lerp(D.a, 0.15), al), 1, 0.8)
		_day = day
		return
	var nm := game.card_name
	var room := minf(size.x * 0.88, 900.0 * u)
	var px := _fit(deco, nm, 168.0 * u, room)
	var total := deco.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
	var half := total * 0.5 + size.x * 0.05
	c.x = clampf(c.x, half, maxf(size.x - half, half))
	_band(c, 210.0 * u, 0.2, 0.45, al)
	_put(caps, c + Vector2(0, -px * 0.62 - 18.0 * u), game.card_top, 27.0 * u, Color(D.c, al), 1)
	# letters arrive from the middle outward
	var x := c.x - total * 0.5
	var n := nm.length()
	for i in n:
		var ch := nm[i]
		var lag := absf(i - (n - 1) * 0.5) * 0.07
		var k := clampf((t - lag) / 0.30, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)
		var hot := maxf(1.0 - (t - lag) * 1.6, 0.0)
		var col := cream.lerp(D.a, 0.28).lerp(Color.WHITE, hot * 0.8)
		if k > 0.0: _put(deco, Vector2(x, c.y + px * 0.10 + (1.0 - e) * 46.0 * u), ch, px, Color(col, al * e), 0, 0.8 + hot * 2.0)
		x += deco.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
	var at := c + Vector2(0, px * 0.10 + 54.0 * u)
	var ink := Color(cream, al * smoothstep(0.5, 0.9, t))
	var small := _fit(text, game.card_line, 33.0 * u, size.x * 0.9)
	if small > 27.0 * u: _put(text, at, game.card_line, small, ink, 1)
	else:
		# too much for one line on a phone: two, of about the same length
		small = 29.0 * u
		var long := text.get_string_size(game.card_line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(small)).x
		_wrap(text, at, game.card_line, small, ink, minf(long / ceilf(long / (size.x * 0.88)) * 1.10, size.x * 0.92), 1)
	_day = day


## three letters, by keys, buttons or typing
func _name_card() -> void:
	var u := minf(unit(size), size.x / 640.0)
	# under the face, so that it can watch
	var c := Vector2(size.x * 0.5, lerpf(size.y * 0.56, minf(size.y * 0.75, size.y - (196.0 if touch else 246.0) * u), stage.rig.close))
	var D: Dictionary = Levels.DATA[game.level]
	var cream := Color(1.0, 0.97, 0.92)
	var day := _day
	_day = 0.0
	_band(c, 330.0 * u, lerpf(0.72, 0.45, stage.rig.close), 0.8, 1.25)
	_put(text, c + Vector2(0, -178.0 * u), "I will not remember. Leave your name.", _fit(text, "I will not remember. Leave your name.", 32.0 * u, size.x * 0.9), Color(D.c, 0.95), 1)
	_put(bold, c + Vector2(0, -130.0 * u), Display.commas(game.score), 40.0 * u, Color(cream, 0.95), 1)
	var gap := 128.0 * u
	for i in 3:
		var at := c + Vector2((i - 1) * gap, 52.0 * u)
		var here := i == game._name_k
		var ch := Game.ABC[game._name[i]] if i <= game._name_k else ""
		if ch != "": _put(deco, at, ch, 150.0 * u, Color((D.a as Color).lerp(Color.WHITE, 0.35) if here else cream, 1.0), 1, 1.4 if here else 0.5)
		var lit := 1.0 if here and fposmod(_t * 2.0, 1.0) < 0.6 else 0.35
		draw_line(at + Vector2(-46.0 * u, 26.0 * u), at + Vector2(46.0 * u, 26.0 * u), Color(D.a, lit), maxf(5.0 * u, 2.0), true)
	for s: float in [-1.0, 1.0]:
		var p := c + Vector2(s * gap * 1.95, 6.0 * u)
		var hot := p.distance_to(hover) < 50.0 * u
		var q := 24.0 * u * (1.2 if hot else 1.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(s * q, 0), p + Vector2(-s * q * 0.7, -q * 1.1), p + Vector2(-s * q * 0.7, q * 1.1)]), Color(D.a, 1.0 if hot else 0.8))
		buttons.append([Rect2(p - Vector2(60, 60) * u, Vector2(120, 120) * u), "name-" if s < 0.0 else "name+"])
	var b := Rect2(c.x - 110.0 * u, c.y + 118.0 * u, 220.0 * u, 66.0 * u)
	_button(self, b, "NEXT" if game._name_k < 2 else "DONE", 28.0 * u, b.has_point(hover), true)
	buttons.append([b, "name>"])
	if not touch: _put(text, c + Vector2(0, 228.0 * u), "Arrows change the letter. Space moves on. Or just type.", _fit(text, "Arrows change the letter. Space moves on. Or just type.", 24.0 * u, size.x * 0.86), Color(cream, 0.8), 1)
	_day = day


static func pause_size(win: Vector2) -> float:
	return clampf(minf(win.x, win.y) * 0.052, 30.0, 58.0)


func _pause_button() -> void:
	var s := pause_size(size)
	var r := Rect2(size.x - s - s * 0.35, s * 0.35, s, s)
	if size.x / size.y < 0.8 and out != null: r.position = Vector2(size.x - s * 1.18, out.position.y + out.size.y * 0.5 - s * 0.5)
	var over := r.grow(8).has_point(hover)
	var c := Color(_ink, (0.85 if over or paused else 0.45) * _fade)
	if paused: c = Color(1, 1, 1, 0.85)
	draw_rect(Rect2(r.position + Vector2(s * 0.30, s * 0.22), Vector2(s * 0.13, s * 0.56)), c)
	draw_rect(Rect2(r.position + Vector2(s * 0.57, s * 0.22), Vector2(s * 0.13, s * 0.56)), c)
	buttons.append([r.grow(s * 0.35), "pause"])


func _pause_card() -> void:
	var day := _day
	_day = 0.0
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.0, 0.03, 0.72))
	var u := minf(maxf(size.y / 1000.0, minf(size.y / 620.0, 0.62)), size.x / 560.0)
	var c := size * 0.5
	_put(deco, c + Vector2(0, -190.0 * u), "PAUSED", 96.0 * u, Color(1, 0.97, 0.92), 1, 1.0)
	_put(text, c + Vector2(0, -140.0 * u), "I can wait.", 30.0 * u, Color(Levels.DATA[game.level].c, 0.9), 1)
	var y := c.y - 60.0 * u
	for b: Array in [["RESUME", "resume"], ["SOUND  " + ("OFF" if game.snd.muted else "ON"), "mute"], ["START AGAIN", "again"], ["TITLE SCREEN", "title"]]:
		var r := Rect2(c.x - 190.0 * u, y, 380.0 * u, 66.0 * u)
		var over := r.has_point(hover)
		_button(self, r, b[0], 28.0 * u, over)
		buttons.append([r, b[1]])
		y += 82.0 * u
	_day = day


## a key, drawn. Arrows are shapes, not letters: not every font has them
func keycap(on: CanvasItem, at: Vector2, s: String, h: float, edge: Color, ink: Color, align := 0) -> float:
	var p := maxi(int(h * 0.62), 6)
	var arrow := s in ["<", ">", "^"]
	var w := h if arrow or s.length() == 1 else bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x + h * 0.6
	var r := Rect2(at.x - (w if align == 2 else (w * 0.5 if align == 1 else 0.0)), at.y - h * 0.5, w, h)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(h * 0.24))
	sb.bg_color = Color(edge, 0.13 * edge.a)
	sb.border_color = Color(edge, 0.8 * edge.a)
	sb.set_border_width_all(maxi(int(h * 0.055), 1))
	sb.border_width_bottom = maxi(int(h * 0.11), 1)
	sb.anti_aliasing_size = 1.0
	on.draw_style_box(sb, r)
	var c := r.get_center() + Vector2(0, -h * 0.02)
	if arrow:
		var d: Vector2 = {"<": Vector2.LEFT, ">": Vector2.RIGHT, "^": Vector2.UP}[s]
		var n := Vector2(-d.y, d.x)
		var q := h * 0.24
		on.draw_line(c - d * q, c + d * q * 0.8, ink, maxf(h * 0.085, 1.0), true)
		on.draw_polyline(PackedVector2Array([c + d * q * 0.15 + n * q * 0.75, c + d * q, c + d * q * 0.15 - n * q * 0.75]), ink, maxf(h * 0.085, 1.0), true)
	else:
		var tw := bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
		on.draw_string(bold, Vector2(c.x - tw * 0.5, c.y + p * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, ink)
	return w


func _button(on: CanvasItem, r: Rect2, s: String, px: float, over: bool, strong := false) -> void:
	var a: Color = _pal[0]
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(r.size.y * 0.5))
	sb.bg_color = Color(a, 0.95) if strong else Color(a.lerp(Color.BLACK, 0.65), 0.85 if over else 0.55)
	if strong and over: sb.bg_color = a.lerp(Color.WHITE, 0.35)
	sb.border_color = Color(a, 0.9)
	sb.set_border_width_all(0 if strong else maxi(int(r.size.y * 0.03), 1))
	sb.anti_aliasing_size = 1.0
	on.draw_style_box(sb, r)
	var p := int(px)
	var w := bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	var col := Color(0.06, 0.01, 0.08) if strong and sb.bg_color.get_luminance() > 0.3 else Color(1.0, 0.97, 0.92)
	on.draw_string(bold, Vector2(r.position.x + (r.size.x - w) * 0.5, r.position.y + r.size.y * 0.5 + px * 0.355), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, col)


func pressed(at: Vector2) -> String:
	for b: Array in buttons:
		if (b[0] as Rect2).has_point(at): return b[1]
	return ""
