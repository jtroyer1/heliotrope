class_name Title
extends Control
## The name of the thing, with its eyes in it.

const WORD := "HELIOTROPE"

var game: Game
var stage: Stage
var hud: Hud
var show_ := 0.0
var goal := 1.0
var hover := Vector2(-1, -1)
var look := Vector2.ZERO
var buttons: Array = []
var boot := 1.0                      # 0..1 while the machine is being put together
var veil := 1.0                      # black in front of everything
var _t := 0.0
var _open := 0.0
var _blink := 0.0
var _next_blink := 3.0
var _gaze := Vector2.ZERO
var _a := Color.ORANGE
var _b := Color.RED
var _c := Color.WHITE
var shade: ColorRect


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade = ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.show_behind_parent = true
	shade.material = Mats.make("veil")
	add_child(shade)


func update(delta: float) -> void:
	_t += delta
	show_ = move_toward(show_, goal, delta * (1.4 if goal > show_ else 2.6))
	veil = move_toward(veil, 0.0 if boot >= 1.0 else 1.0, delta * 1.1)
	_open = lerpf(_open, clampf(show_ * 1.6 - 0.6, 0.0, 1.0) * (1.0 - veil), 1.0 - exp(-delta * 3.0))
	_next_blink -= delta
	if _next_blink < 0.0:
		_next_blink = randf_range(2.0, 6.0) if randf() > 0.2 else 0.25
		_blink = 1.0
	_blink = maxf(_blink - delta * 6.5, 0.0)
	_gaze = _gaze.lerp(look, 1.0 - exp(-delta * 7.0))
	if game != null:
		var D: Dictionary = Levels.DATA[game.level]
		var k := 1.0 - exp(-delta * 4.0)
		_a = _a.lerp(D.a, k); _b = _b.lerp(D.b, k); _c = _c.lerp(D.c, k)
	shade.visible = show_ > 0.001 or veil > 0.001
	(shade.material as ShaderMaterial).set_shader_parameter("amount", show_)
	(shade.material as ShaderMaterial).set_shader_parameter("veil", veil)
	(shade.material as ShaderMaterial).set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	visible = shade.visible
	queue_redraw()


func _draw() -> void:
	buttons.clear()
	if veil > 0.6 and boot < 1.0:
		_waking()
		return
	if show_ <= 0.0: return
	var tall := size.x / size.y < 1.0
	var room := size.x * (0.90 if tall else 0.66)
	var px := 200.0
	var f := hud.deco
	var w := _width(f, px)
	px = minf(px * room / w, size.y * 0.24)
	w = _width(f, px)
	var al := smoothstep(0.0, 1.0, show_) * (1.0 - veil)
	var at := Vector2((size.x - w) * 0.5, size.y * (0.37 if tall else lerpf(0.31, 0.345, smoothstep(400.0, 560.0, size.y))))
	_logo(f, at, px, al)
	var u := minf(Hud.unit(size), size.x / 620.0)
	var c := size.x * 0.5
	var y := at.y + maxf(px * 0.42, 58.0 * u)
	var ink := Color(1.0, 0.97, 0.92, al)
	_mid(hud.text, Vector2(c, y), "A pinball machine that is waking up.", 31.0 * u, Color(ink, 0.95 * al))
	y += 42.0 * u
	_mid(hud.text, Vector2(c, y), "The ball is the light. Every hour it asks you for one thing.", 25.0 * u, Color(_c, 0.92 * al))
	y += 52.0 * u
	if not tall: y = maxf(y, size.y * 0.58)      # leave a gap for the face to be seen in
	# --- begin
	var r := Rect2(c - 150.0 * u, y, 300.0 * u, 78.0 * u)
	var over := r.has_point(hover)
	if al > 0.4:
		hud._button(self, r.grow(3.0 * u * sin(_t * 3.0)), "PLAY", 36.0 * u, over, true)
		buttons.append([r.grow(10.0 * u), "start"])
	y += 128.0 * u
	# --- which hour
	var lv := game.level
	var D: Dictionary = Levels.DATA[lv]
	var night := lv < Levels.NIGHT
	var nm: String = "%d  %s" % [lv + 1, D.name] if night else D.name
	_mid(hud.caps, Vector2(c, y - 12.0 * u), "BEGIN IN HOUR" if night else ("BEGIN ON " if Levels.when(lv).begins_with("DAY") else "BEGIN IN ") + Levels.when(lv), 18.0 * u, Color(ink, 0.7 * al))
	y += 34.0 * u
	_mid(hud.deco, Vector2(c, y), nm, 42.0 * u, Color(_a.lerp(Color.WHITE, 0.3), al))
	var reach := maxf(205.0 * u, hud.deco.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(42.0 * u), 6)).x * 0.5 + 46.0 * u)
	for s: float in [-1.0, 1.0]:
		var p := Vector2(c + s * reach, y - 14.0 * u)
		var hot := p.distance_to(hover) < 40.0 * u
		var q := 13.0 * u * (1.25 if hot else 1.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(s * q, 0), p + Vector2(-s * q * 0.7, -q * 1.1), p + Vector2(-s * q * 0.7, q * 1.1)]), Color(_a, al * (1.0 if hot else 0.75)))
		buttons.append([Rect2(p - Vector2(50, 50) * u, Vector2(100, 100) * u), "prev" if s < 0.0 else "next"])
	y += 30.0 * u
	for i in Levels.DATA.size():
		# seven for the night, a breath, and four for what comes after it
		var p := Vector2(c + (i - (Levels.DATA.size() - 1) * 0.5 + (0.35 if i >= Levels.NIGHT else -0.35)) * 30.0 * u, y)
		if i == lv: draw_circle(p, 7.0 * u, Color(_a, al))
		else: draw_arc(p, 5.0 * u, 0, TAU, 18, Color(ink, 0.55 * al), 1.6 * u, true)
		buttons.append([Rect2(p - Vector2(15, 18) * u, Vector2(30, 36) * u), "hour%d" % i])
	# --- hands
	y = size.y - 32.0 * u
	if hud.touch:
		for i in 2: _mid(hud.text, Vector2(c, y - 28.0 * u * (1 - i)), ["Tap the left or right half for the flippers. Flick up to nudge.", "Hold to pull the plunger, let go to launch."][i], 21.0 * u, Color(ink, 0.8 * al))
	else:
		_keys(Vector2(c, y - 8.0 * u), u, al, ink)


## one row of keys and what they do, centred, two rows if the window is narrow
func _keys(at: Vector2, u: float, al: float, ink: Color) -> void:
	var rows := [[[["<", ">"], "or"], [["Z", "/"], "flippers"], [["SPACE"], "plunger"], [["^"], "nudge"], [["ESC"], "pause"], [["M"], "sound"]]]
	var h := 28.0 * u
	var px := 23.0 * u
	if _row_width(rows[0], h, px) > size.x * 0.94: rows = [rows[0].slice(0, 3), rows[0].slice(3)]
	var n := rows.size()
	for j in n:
		var x := at.x - _row_width(rows[j], h, px) * 0.5
		var y := at.y - (n - 1 - j) * h * 1.5
		for g: Array in rows[j]:
			for k: String in g[0]: x += hud.keycap(self, Vector2(x, y), k, h, Color(_c, al), Color(ink, al)) + h * 0.22
			var s: String = g[1]
			var p := maxi(int(px), 6)
			x += h * 0.12
			draw_string_outline(hud.text, Vector2(x, y + px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, maxi(int(px * 0.2), 2), Color(0.02, 0.0, 0.04, 0.5 * al))
			draw_string(hud.text, Vector2(x, y + px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, Color(ink, 0.85 * al))
			x += hud.text.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x + h * (0.5 if s == "or" else 1.15)


func _row_width(row: Array, h: float, px: float) -> float:
	var x := 0.0
	for g: Array in row:
		for k: String in g[0]:
			x += (h if k.length() == 1 else hud.bold.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(h * 0.62), 6)).x + h * 0.6) + h * 0.22
		x += h * 0.12 + hud.text.get_string_size(g[1], HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(px), 6)).x + h * (0.5 if g[1] == "or" else 1.15)
	return x - h * 1.15


func _mid(f: Font, at: Vector2, s: String, px: float, c: Color) -> void:
	var p := maxi(int(px), 6)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	if w > size.x * 0.94:
		p = maxi(int(p * size.x * 0.94 / w), 6)
		w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	var x := at.x - w * 0.5
	draw_string_outline(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, maxi(int(px * 0.2), 2), Color(0.02, 0.0, 0.04, 0.5 * c.a))
	draw_string(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, p, c)


func _width(f: Font, px: float) -> float:
	var x := 0.0
	for i in WORD.length():
		x += px * 0.80 if WORD[i] == "O" else f.get_string_size(WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
	return x


func _logo(f: Font, at: Vector2, px: float, al: float) -> void:
	var x := at.x
	var p := int(px)
	var eyes := []
	for i in WORD.length():
		var ch := WORD[i]
		if ch == "O":
			eyes.append(Vector2(x + px * 0.40, at.y - px * 0.352))
			x += px * 0.80
			continue
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
		var u := float(i) / (WORD.length() - 1)
		var wave := 0.5 + 0.5 * sin(_t * 1.6 - u * 4.0)
		var col := _c.lerp(_a, 0.25 + 0.4 * wave).lerp(Color.WHITE, 0.35)
		for k in 3:
			draw_string_outline(f, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, p, int(px * (0.05 + 0.07 * k)), Color(_a, (0.13 + 0.05 * wave) * al))
		draw_string(f, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, p, Color(col, al))
		x += w
	for e: Vector2 in eyes: _eye(e, px * 0.352, al)


func _eye(c: Vector2, r: float, al: float) -> void:
	var o := clampf(_open * (1.0 - sin(_blink * PI)), 0.0, 1.0)
	for k in 3: draw_circle(c, r * (1.06 + 0.12 * k), Color(_a, 0.07 * al))
	draw_circle(c, r, Color(0.05, 0.015, 0.05).lerp(_b, 0.10) * Color(1, 1, 1, al), true, -1.0, true)
	var g := _gaze * r * 0.17
	# the iris is a sunflower
	var n := 144
	for k in n:
		var q := r * 0.80 * sqrt((k + 0.5) / n)
		var an := k * Layout.GOLDEN + _t * 0.12
		var u := q / (r * 0.80)
		if u < 0.30: continue
		var tw := 0.86 + 0.14 * sin(_t * 3.0 - u * 9.0)
		draw_circle(c + g * (1.0 - u * 0.4) + Vector2(cos(an), sin(an)) * q, r * (0.036 + 0.014 * u), Color(_a.lerp(_b, u * 0.55).lerp(Color.WHITE, 0.30 * (1.0 - u) + 0.10), al * tw))
	draw_circle(c + g * 1.2, r * 0.30, Color(0.015, 0.0, 0.02, al), true, -1.0, true)
	draw_circle(c + g * 1.2 + Vector2(-0.10, -0.12) * r, r * 0.085, Color(1, 1, 1, al), true, -1.0, true)
	draw_circle(c + g * 1.2 + Vector2(0.11, 0.10) * r, r * 0.04, Color(1, 1, 1, 0.7 * al), true, -1.0, true)
	# lids: when they are shut the line they leave is a smile
	if o < 0.995:
		var lid := Color(0.16, 0.05, 0.13).lerp(_b, 0.22)
		lid.a = al
		var up := PackedVector2Array()
		var lo := PackedVector2Array()
		var line := PackedVector2Array()
		var m := 28
		for k in m + 1:
			var a := PI - PI * k / m
			var ex := cos(a) * r * 0.965
			var ey := sin(a) * r * 0.965
			up.append(c + Vector2(ex, -ey))
			lo.append(c + Vector2(ex, ey))
		for k in range(m, -1, -1):
			var a := PI - PI * k / m
			var ex := cos(a) * r * 0.965
			var ey := sin(a) * r * 0.965
			var seam := 0.42 * ey
			up.append(c + Vector2(ex, lerpf(seam, -ey, o)))
			lo.append(c + Vector2(ex, lerpf(seam, ey, o)))
			line.append(c + Vector2(ex, lerpf(seam, -ey, o)))
		if o < 0.98:
			_fill(up, lid)
			_fill(lo, lid)
		draw_polyline(line, Color(_c.lerp(_a, 0.4), al), r * 0.07, true)
		for k in 5:
			var i := 5 + k * 4
			var q := line[mini(i, line.size() - 1)]
			var d := (q - c - Vector2(0, -r * 0.5)).normalized()
			draw_line(q, q + d * r * 0.17 * (1.0 - o), Color(_c.lerp(_a, 0.4), al * (1.0 - o)), r * 0.05, true)
	draw_arc(c, r * 0.985, 0, TAU, 72, Color(_c.lerp(_a, 0.35).lerp(Color.WHITE, 0.3), al), r * 0.10, true)


func _fill(p: PackedVector2Array, c: Color) -> void:
	# degenerate slivers cannot be triangulated; draw it as a fan of quads instead
	var n := p.size() / 2
	for k in n - 1:
		var a := p[k]
		var b := p[k + 1]
		var d := p[p.size() - 1 - k]
		var e := p[p.size() - 2 - k]
		if absf(a.y - d.y) + absf(b.y - e.y) < 0.02: continue
		draw_primitive(PackedVector2Array([a, b, e]), PackedColorArray([c, c, c]), PackedVector2Array())
		draw_primitive(PackedVector2Array([a, e, d]), PackedColorArray([c, c, c]), PackedVector2Array())


## while the table is being put together, the flower fills
func _waking() -> void:
	var r := minf(size.x, size.y) * 0.16
	var c := size * 0.5
	var n := Layout.FIELD_N
	for k in n:
		var q := r * sqrt((k + 0.5) / n)
		var a := k * Layout.GOLDEN
		var p := c + Vector2(cos(a), -sin(a)) * q
		if k < boot * n: draw_circle(p, r * 0.05, Color("ff8a1f").lerp(Color("ff4b1a"), q / r * 0.6))
		else: draw_circle(p, r * 0.022, Color(1.0, 0.85, 0.63, 0.25))


func pressed(at: Vector2) -> String:
	if show_ < 0.6: return ""
	for b: Array in buttons:
		if (b[0] as Rect2).has_point(at): return b[1]
	return ""
