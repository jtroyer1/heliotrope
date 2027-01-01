class_name Lamps
extends Node3D
## Every light in the machine.
##
## Lamp colours are computed here once per frame and written to one small
## texture. The printed inserts, the halos in the air and the pools of light on
## walls, ramps and the ball all read that same texture, so a lamp that comes on
## really does light the things around it.

enum M { OFF, ON, BLINK, PULSE, CUE, FLICKER, FAST }

const ROWS := 3
const COLS := 256
# third row of the texture
const GI0 := 0            # general illumination bulbs
const BUMP0 := 40         # bumper lamps
const FLASH0 := 48        # big flashers
const BALL0 := 60         # the light the ball carries
const BEAM0 := 70         # cue beams and moving lights
const FACE0 := 90
const CHAIN0 := 100       # the bulbs along the edge of the case: up the right side, over the top, down the left
const EAR0 := 145         # nine round each ear, the left one first
const CROWN0 := 165       # and a row over the brow

const BUF := Vector2i(288, 432)       # the light buffer, 16 to a unit
const COLD := Color(0.62, 0.78, 1.0)
# How loudly the lamps may celebrate: flashers, ripples, shows, and a lamp that has just been hit.
# 1 is an arcade in 1986. What a lamp is asking for is not turned down by this
const SPARKLE := 0.65
const FLASHERS: Array[Vector2] = [Vector2(-4.7, 20.6), Vector2(4.9, 20.6), Vector2(-3.0, 13.6), Vector2(3.0, 13.6), Vector2(-4.9, 7.2), Vector2(4.9, 7.2), Vector2(0, 16.0), Vector2(0, 4.6)]

var layout: Layout
var time := 0.0
var beat := 0.0

var pal_a := Color.ORANGE
var pal_b := Color.RED
var pal_c := Color.WHITE

var arms := 0.0                # in one hour the lamps that are lit are all white until somebody claims them. 0 .. 1
var arm_col := PackedColorArray()     # eight arms of the spiral, eight people
var arm_on := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var arm_goal := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var spiral := 0.0              # in the last one the flower is a galaxy. 0 .. 1
var whirl := 0.0               # and this is how far round that has gone
var progress := 0.0            # lamps earned toward the next level, 0..233
var shown := 0.0
var heat := PackedFloat32Array()
var ins_mode := PackedInt32Array()
var ins_col := PackedColorArray()
var ins_flash := PackedFloat32Array()
var cast := PackedFloat32Array()     # how much of its light reaches the wood. A lamp that is not there lights nothing
var gi_level := 1.0
var gi_target := 1.0
var bump_flash := PackedFloat32Array([0, 0, 0])
var bump_level := PackedFloat32Array([0.35, 0.35, 0.35])
var flash := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var flash_col := PackedColorArray()
var ripples: Array = []        # [centre, age, speed, width, colour, life]
var shows: Array = []          # [callable(pos, r, a, t) -> Color, age, duration, dim]
var cue_target := Vector2.INF  # the sunflower leans its light toward this
var cue_strength := 0.0
var dark := 0.0
var balls_in: Array = []       # positions of balls, set by the game
var ball_col := Color(1.0, 0.86, 0.62)
var spin := 0.0                # somebody has just given it a push
var owners: Array = []        # whose they are, if anybody cares: 1 yours, 2 somebody else's
var ball_power := 1.0
var beams: Array = []          # [position, colour, power, radius]
var blackout := 0.0
var face_glow := 0.0
var idle_mode := 0             # attract patterns
## how bright each of the small bulbs is, and in what colour. The rules write these every frame
var chain := PackedColorArray()
var ears := PackedColorArray()
var crown := PackedColorArray()

var _data := PackedFloat32Array()
var _img: Image
var tex: ImageTexture
var viewport: SubViewport
var _blobs: MultiMesh
var _halos: MultiMesh
var _fr := PackedFloat32Array()
var _fa := PackedFloat32Array()
var _dyn0 := 0
var _dynh0 := 0


func setup(l: Layout) -> void:
	layout = l
	arm_col.resize(8)
	arm_col.fill(COLD)
	heat.resize(Layout.FIELD_N)
	ins_mode.resize(Layout.Lamp.COUNT)
	ins_col.resize(Layout.Lamp.COUNT)
	ins_flash.resize(Layout.Lamp.COUNT)
	cast.resize(Layout.Lamp.COUNT)
	cast.fill(1.0)
	for i in 8: flash_col.append(Color.WHITE)
	chain.resize(l.chain_pos.size())
	ears.resize(l.ear_pos.size())
	crown.resize(l.crown_pos.size())
	for p in l.field_pos:
		var d := p - Layout.FIELD_C
		_fr.append(d.length())
		_fa.append(atan2(d.y, d.x))
	_data.resize(COLS * ROWS * 4)
	_img = Image.create_empty(COLS, ROWS, false, Image.FORMAT_RGBAF)
	tex = ImageTexture.create_from_image(_img)
	RenderingServer.global_shader_parameter_set("lamp_tex", tex)
	_build_buffer()
	_build_halos()


func _build_buffer() -> void:
	viewport = SubViewport.new()
	viewport.size = BUF
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(viewport)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(BUF)
	viewport.add_child(bg)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	mm.mesh = qm
	var list := []
	for i in Layout.FIELD_N:
		list.append([layout.field_pos[i], 0.95, i, 0, 0.30])
	for i in Layout.Lamp.COUNT:
		if i == Layout.Lamp.EYE_L or i == Layout.Lamp.EYE_R:
			list.append([layout.lamp_pos[i], 2.6, i, 1, 0.8])
		else:
			list.append([layout.lamp_pos[i], 1.7, i, 1, 0.62])
	for i in layout.gi_pos.size():
		list.append([layout.gi_pos[i], 2.5, GI0 + i, 2, 0.75])
	for i in 3:
		list.append([Layout.BUMPERS[i], 3.4, BUMP0 + i, 2, 0.85])
	for i in 8:
		list.append([FLASHERS[i], 7.5, FLASH0 + i, 2, 0.8])
	list.append([Vector2(0, 14.4), 4.0, FACE0, 2, 0.8])
	for i in chain.size():
		list.append([layout.chain_pos[i], 1.5, CHAIN0 + i, 2, 0.45])
	for i in ears.size():
		list.append([Vector2(layout.ear_pos[i].x, layout.ear_pos[i].y), 1.5, EAR0 + i, 2, 0.45])
	for i in crown.size():
		list.append([layout.crown_pos[i], 1.1, CROWN0 + i, 2, 0.40])
	_dyn0 = list.size()
	for i in 4:
		list.append([Vector2(0, -50), 2.7, BALL0 + i, 2, 0.9])
	for i in 12:
		list.append([Vector2(0, -50), 2.4, BEAM0 + i, 2, 0.8])
	mm.instance_count = list.size()
	var k := BUF.x / Layout.MAP.size.x
	for i in list.size():
		var e: Array = list[i]
		mm.set_instance_transform_2d(i, Transform2D(0.0, Vector2.ONE * float(e[1]) * k, 0.0, _to_px(e[0])))
		mm.set_instance_custom_data(i, Color(e[2], e[3], e[4], 0))
	_blobs = mm
	var mi := MultiMeshInstance2D.new()
	mi.multimesh = mm
	mi.texture = _white()
	var mat := ShaderMaterial.new()
	mat.shader = Mats.code("blob")
	mi.material = mat
	viewport.add_child(mi)
	RenderingServer.global_shader_parameter_set("light_buf", viewport.get_texture())


static func _white() -> Texture2D:
	var im := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	return ImageTexture.create_from_image(im)


func _to_px(p: Vector2) -> Vector2:
	return Vector2((p.x - Layout.MAP.position.x) / Layout.MAP.size.x * BUF.x, (Layout.MAP.end.y - p.y) / Layout.MAP.size.y * BUF.y)


func _build_halos() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	mm.mesh = qm
	var list := []
	for i in Layout.FIELD_N:
		list.append([layout.field_pos[i], 0.05, i, 0, 0.34, 0.50])
	for i in Layout.Lamp.COUNT:
		var big := 0.85 if i <= Layout.Lamp.ARROW_YOU else 0.62
		list.append([layout.lamp_pos[i], 0.06, i, 1, big, 0.42])
	for i in layout.gi_pos.size():
		list.append([layout.gi_pos[i], 0.32, GI0 + i, 2, 0.55, 0.7])
	for i in 3:
		list.append([Layout.BUMPERS[i], 0.7, BUMP0 + i, 2, 1.7, 0.42])
	for i in 8:
		list.append([FLASHERS[i], 0.6, FLASH0 + i, 2, 3.4, 0.5])
	for i in chain.size():
		list.append([layout.chain_pos[i], 0.99, CHAIN0 + i, 2, 0.50, 0.75])
	for i in ears.size():
		list.append([Vector2(layout.ear_pos[i].x, layout.ear_pos[i].y), layout.ear_pos[i].z + 0.06, EAR0 + i, 2, 0.46, 0.75])
	for i in crown.size():
		list.append([layout.crown_pos[i], 0.35, CROWN0 + i, 2, 0.40, 0.75])
	_dynh0 = list.size()
	for i in 4:
		list.append([Vector2(0, -50), 0.27, BALL0 + i, 2, -1.40, 0.46])      # less than nothing: behind it, or there is no steel to see
	for i in 12:
		list.append([Vector2(0, -50), 0.4, BEAM0 + i, 2, -1.3, 2.0])      # and so are these
	mm.instance_count = list.size()
	for i in list.size():
		var e: Array = list[i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Geo.w3(e[0], e[1])))
		mm.set_instance_custom_data(i, Color(e[2], e[3], e[4], e[5]))
	_halos = mm
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = Mats.code("halo")
	mat.render_priority = 10
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-10, -3, -28), Vector3(21, 9, 32))
	add_child(mi)


# ------------------------------------------------------------------ public verbs
func set_lamp(i: int, mode: int, c := Color(0, 0, 0, 0)) -> void:
	ins_mode[i] = mode
	ins_col[i] = pal_a if c.a == 0.0 else c


## is this one of the lamps that are asking for something?
func wanted(i: int) -> bool:
	return ins_mode[i] in [M.PULSE, M.CUE, M.FAST]


## one arm of the spiral is somebody's own now; or, without a colour, it is not any more
func arm(q: int, c := Color(0, 0, 0, 0)) -> void:
	arm_goal[q] = 0.0 if c.a == 0.0 else 1.0
	if c.a > 0.0: arm_col[q] = _lin(c)


func pop(i: int, amount := 2.5) -> void:
	ins_flash[i] = maxf(ins_flash[i], amount * SPARKLE)


func ripple(c: Vector2, colr: Color, gain := 1.0, speed := 13.0, width := 0.55, life := 1.1) -> void:
	if ripples.size() > 9:
		ripples.pop_front()
	ripples.append([c, 0.0, speed, width, colr * (gain * SPARKLE), life])


func flash_at(i: int, c: Color, power := 1.0) -> void:
	flash[i] = maxf(flash[i], power * SPARKLE)
	flash_col[i] = c


func flash_all(c: Color, power := 1.0) -> void:
	for i in 8:
		flash_at(i, c, power)


func play_show(fn: Callable, dur: float, dim := 0.8) -> void:
	shows.append([fn, 0.0, dur, dim * SPARKLE])
	if shows.size() > 4:
		shows.pop_front()


func clear_shows() -> void:
	shows.clear()
	ripples.clear()


# --------------------------------------------------------------------- the frame
func _put(row: int, i: int, c: Color, throw := 1.0) -> void:
	var o := (row * COLS + i) * 4
	_data[o] = c.r
	_data[o + 1] = c.g
	_data[o + 2] = c.b
	_data[o + 3] = throw


## one of the small bulbs: what it was told, and whatever is sweeping across the table
func _small(i: int, c: Color, p: Vector2, dim: float, out: float) -> void:
	c = c * (0.35 + 0.65 * dim)
	for rp: Array in ripples:
		var dd := absf(p.distance_to(rp[0]) - rp[1] * rp[2])
		if dd < rp[3]: c += (rp[4] as Color) * ((1.0 - dd / rp[3]) * (1.0 - rp[1] / rp[5]) * 0.7)
	if not shows.is_empty():
		var d := p - Layout.FIELD_C
		for s: Array in shows: c += s[0].call(p, d.length(), atan2(d.y, d.x), s[1]) * (0.8 * SPARKLE)
	_put(2, i, c * out)


static func _lin(c: Color) -> Color:
	return c.srgb_to_linear()


## the colours of a galaxy, from the middle out
static func far_off(q: float) -> Color:
	const AT: Array[Color] = [Color(1.0, 0.66, 0.26), Color(1.0, 0.20, 0.24), Color(0.72, 0.09, 0.86), Color(0.10, 0.22, 1.0), Color(0.04, 0.72, 0.95)]
	var k := clampf(q, 0.0, 0.999) * 4.0
	return AT[int(k)].lerp(AT[int(k) + 1], fposmod(k, 1.0))


func update(delta: float) -> void:
	time += delta
	shown = move_toward(shown, progress, delta * maxf(30.0, absf(progress - shown) * 3.0))
	gi_level = lerpf(gi_level, gi_target, 1.0 - exp(-delta * 7.0))
	blackout = maxf(blackout - delta, 0.0)
	var k := 0
	while k < ripples.size():
		ripples[k][1] += delta
		if ripples[k][1] > ripples[k][5]:
			ripples.remove_at(k)
		else:
			k += 1
	k = 0
	var dim := 1.0
	while k < shows.size():
		shows[k][1] += delta
		if shows[k][1] > shows[k][2]:
			shows.remove_at(k)
		else:
			var e: Array = shows[k]
			var edge := minf(1.0, minf(e[1] * 8.0, (e[2] - e[1]) * 5.0))
			dim *= 1.0 - float(e[3]) * edge
			k += 1

	if arms > 0.0:
		for q in 8: arm_on[q] = move_toward(arm_on[q], arm_goal[q], delta * 1.8)
	if spiral > 0.0: whirl = fposmod(whirl - delta * (0.55 + spin), TAU)
	spin = maxf(spin - delta * (0.5 + spin * 0.6), 0.0)
	var la := _lin(pal_a)
	var lb := _lin(pal_b)
	var lc := _lin(pal_c)
	var cool := exp(-delta * 2.6)
	var nb := balls_in.size()
	var out := 1.0 - minf(blackout * 6.0, 1.0)
	var cue_dir := (cue_target - Layout.FIELD_C) if cue_target != Vector2.INF else Vector2.ZERO
	var cue_a := atan2(cue_dir.y, cue_dir.x)
	for i in Layout.FIELD_N:
		var p := layout.field_pos[i]
		var h := heat[i] * cool
		for b in nb:
			var bp: Vector3 = balls_in[b]
			var d2 := (p.x - bp.x) * (p.x - bp.x) + (p.y - bp.y) * (p.y - bp.y)
			if d2 < 0.8 and bp.z < 0.5:
				h = maxf(h, 1.25 - d2 * 1.2)
		heat[i] = h
		var r := _fr[i]
		var a := _fa[i]
		var c := Color(0, 0, 0)
		# lamps you have earned stay lit, spiralling out from the middle
		if i < shown:
			var tw := 0.62 + 0.14 * sin(time * 2.1 - r * 2.6 + (i % 13) * 0.483) + 0.20 * beat * (1.0 - r / 3.4)
			var newest := clampf(1.0 - (shown - i) * 0.12, 0.0, 1.0)
			var own := la.lerp(lb, clampf(r / Layout.FIELD_R, 0.0, 1.0) * 0.65)
			if arms > 0.0:
				var q := i & 7
				own = own.lerp(COLD.lerp(arm_col[q], arm_on[q]) * (1.0 + 0.6 * arm_on[q]), arms)
			c = own * (tw + newest * 1.4)
			if spiral > 0.0:
				# gold in the middle, blue at the ends, and the arms go round
				var q := r / Layout.FIELD_R
				var arm := 0.5 + 0.5 * cos(2.0 * (a - whirl) - 5.6 * log(q + 0.16))
				c = c.lerp(far_off(q) * ((0.16 + 1.25 * arm * arm + 1.1 * maxf(1.0 - q * 3.4, 0.0)) * (0.8 + 0.25 * beat) + newest * 1.2), spiral)
		else:
			c = lc * 0.012
		c += Color(1.0, 0.80, 0.52) * (h * h * 1.1)
		# the seeds stream toward whatever wants hitting
		if cue_strength > 0.0:
			var da := absf(angle_difference(a, cue_a))
			if da < 0.62:
				var wv := fposmod(r * 0.62 - time * 1.9 + absf(da) * 0.9, 1.0)
				c += lc * (pow(wv, 5.0) * (1.0 - da / 0.62) * 1.9 * cue_strength)
		c = c * dim
		for rp: Array in ripples:
			var dd := absf(p.distance_to(rp[0]) - rp[1] * rp[2])
			if dd < rp[3]:
				c += (rp[4] as Color) * ((1.0 - dd / rp[3]) * (1.0 - rp[1] / rp[5]))
		for s: Array in shows:
			c += s[0].call(p, r, a, s[1]) * SPARKLE
		_put(0, i, c * out)

	for i in Layout.Lamp.COUNT:
		var p := layout.lamp_pos[i]
		var c := _lin(ins_col[i])
		var lv := 0.0
		match ins_mode[i]:
			M.ON: lv = 0.95
			# these two swell and fade, and never three times in a second: that is where it starts to hurt
			M.BLINK: lv = 0.20 + 0.90 * smoothstep(-0.7, 0.7, sin(time * TAU * 1.6))
			M.FAST: lv = 0.15 + 1.15 * smoothstep(-0.6, 0.6, sin(time * TAU * 2.8))
			M.PULSE: lv = 0.35 + 0.75 * (0.5 + 0.5 * sin(time * 4.0 + p.x))
			M.CUE: lv = 0.35 + 1.6 * pow(1.0 - fposmod(time * 1.55, 1.0), 2.0)
			M.FLICKER: lv = 0.55 + 0.35 * sin(time * 13.0 + i) * sin(time * 7.3)
		ins_flash[i] *= exp(-delta * 5.0)
		c = c * lv * (0.35 + 0.65 * dim) + (c + Color(0.4, 0.4, 0.4)) * ins_flash[i]
		var d := p - Layout.FIELD_C
		for rp: Array in ripples:
			var dd := absf(p.distance_to(rp[0]) - rp[1] * rp[2])
			if dd < rp[3]:
				c += (rp[4] as Color) * ((1.0 - dd / rp[3]) * (1.0 - rp[1] / rp[5]) * 0.8)
		if not shows.is_empty():
			var rr := d.length()
			var aa := atan2(d.y, d.x)
			for s: Array in shows:
				c += s[0].call(p, rr, aa, s[1]) * SPARKLE
		_put(1, i, c * out, cast[i])

	for i in layout.gi_pos.size():
		var p := layout.gi_pos[i]
		var c := la.lerp(lc, 0.55 if i % 2 == 0 else 0.15) * (0.60 * gi_level * (0.86 + 0.14 * beat)) * (0.4 + 0.6 * dim)
		for rp: Array in ripples:
			var dd := absf(p.distance_to(rp[0]) - rp[1] * rp[2])
			if dd < 0.9:
				c += (rp[4] as Color) * ((1.0 - dd / 0.9) * (1.0 - rp[1] / rp[5]) * 0.8)
		if not shows.is_empty():
			var d := p - Layout.FIELD_C
			for s: Array in shows:
				c += s[0].call(p, d.length(), atan2(d.y, d.x), s[1]) * (0.8 * SPARKLE)
		_put(2, GI0 + i, c * out)
	for i in chain.size(): _small(CHAIN0 + i, chain[i], layout.chain_pos[i], dim, out)
	for i in ears.size(): _small(EAR0 + i, ears[i], Vector2(layout.ear_pos[i].x, layout.ear_pos[i].y), dim, out)
	for i in crown.size(): _small(CROWN0 + i, crown[i], layout.crown_pos[i], dim, out)
	for i in 3:
		bump_flash[i] *= exp(-delta * 8.0)
		_put(2, BUMP0 + i, (la.lerp(lb, i * 0.35) * bump_level[i] * (0.8 + 0.3 * beat) + (la + Color(0.35, 0.3, 0.25)) * bump_flash[i] * 1.6 * SPARKLE) * out)
	for i in 8:
		flash[i] *= exp(-delta * 6.0)
		_put(2, FLASH0 + i, _lin(flash_col[i]) * flash[i] * 1.3)
	face_glow = maxf(face_glow - delta * 1.5, 0.0)
	_put(2, FACE0, lc * (0.10 * gi_level + face_glow * 0.8) * out)
	var k2 := BUF.x / Layout.MAP.size.x
	for i in 4:
		if i < nb:
			var bp: Vector3 = balls_in[i]
			var pos := Vector2(bp.x, bp.y)
			var own: int = owners[i] if i < owners.size() else 0
			var cast_ := _lin(ball_col if own == 0 else (pal_a if own == 1 else pal_b))
			_put(2, BALL0 + i, cast_ * (ball_power if own < 2 else maxf(ball_power, 0.7) * 1.5) * (1.0 + 0.25 * beat))
			_blobs.set_instance_transform_2d(_dyn0 + i, Transform2D(0.0, Vector2.ONE * (2.6 + bp.z) * k2, 0.0, _to_px(pos)))
			_halos.set_instance_transform(_dynh0 + i, Transform3D(Basis.IDENTITY, Geo.w3(pos, bp.z + 0.27)))
		else:
			_put(2, BALL0 + i, Color(0, 0, 0))
	for i in 12:
		if i < beams.size():
			var bm: Array = beams[i]
			_put(2, BEAM0 + i, _lin(bm[1]) * float(bm[2]))
			_blobs.set_instance_transform_2d(_dyn0 + 4 + i, Transform2D(0.0, Vector2.ONE * float(bm[3]) * k2, 0.0, _to_px(bm[0])))
			_halos.set_instance_transform(_dynh0 + 4 + i, Transform3D(Basis.IDENTITY, Geo.w3(bm[0], bm[4] if bm.size() > 4 else 0.3)))
		else:
			_put(2, BEAM0 + i, Color(0, 0, 0))

	_img.set_data(COLS, ROWS, false, Image.FORMAT_RGBAF, _data.to_byte_array())
	tex.update(_img)
