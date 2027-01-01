class_name World
extends Node3D
## The place behind the table, hung on the far wall. Some hours are painted by a shader,
## small and soft. The others are photographs (Plates), as large as the window.

## The wall a picture is thrown on. Where the table stands there is none: nobody would ever see it,
## and on a phone that is most of the window
class Wall extends Control:
	const ROWS := 36
	static var blank: ImageTexture
	var gap := PackedVector2Array()             # the corners of what stands in front of it, in parts of the window

	func leave_out(corners: PackedVector2Array) -> void:
		if corners.size() == gap.size():
			var far := 0.0
			for i in gap.size(): far = maxf(far, gap[i].distance_squared_to(corners[i]))
			if far < 1.0e-7: return
		gap = corners
		queue_redraw()

	## one line of it: hidden from here to there
	func _hidden(y: float) -> Vector2:
		var from := INF
		var to := -INF
		for i in gap.size():
			var p := gap[i]
			var q := gap[(i + 1) % gap.size()]
			if (p.y <= y) == (q.y <= y): continue
			var x := lerpf(p.x, q.x, (y - p.y) / (q.y - p.y))
			from = minf(from, x)
			to = maxf(to, x)
		return Vector2(from, to)

	func _draw() -> void:
		if blank == null:
			var i := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
			i.fill(Color.WHITE)
			blank = ImageTexture.create_from_image(i)
		var above := _hidden(0.0)
		for k in ROWS:
			# the edges are straight, so whatever is hidden at the top and at the bottom of a row is hidden in between
			var below := _hidden((k + 1.0) / ROWS)
			var from := clampf(maxf(above.x, below.x), 0.0, 1.0)
			var to := clampf(minf(above.y, below.y), 0.0, 1.0)
			if to - from < 0.02: _paper(0.0, 1.0, k)
			else:
				_paper(0.0, from, k)
				_paper(to, 1.0, k)
			above = below

	func _paper(from: float, to: float, k: int) -> void:
		if to <= from: return
		var r := Rect2(from, float(k) / ROWS, to - from, 1.0 / ROWS)
		draw_texture_rect_region(blank, Rect2(r.position * size, r.size * size), r, Color.WHITE, false, false)


var views: Array[SubViewport] = []
var rects: Array[Wall] = []
var mats: Array[ShaderMaterial] = []
var quad: MeshInstance3D
var quad_mat: ShaderMaterial
var level := PackedInt32Array([-1, -1])
var rise := 0.0
var flash := 0.0
var late := 0.0                # one of them goes from noon to night while you are in it
var bored := 0.0
var asp := 1.778               # the shape of the window
var floors := 0.0              # how much of a tower there is in BABEL
var kept := 0                  # how many lamps MEMORY has across the water
var roll := 0.0                # and how far a ship leans over in the STORM
var held := 0.0                # and who won, when it is on its way out
var whirl := 0.0               # somebody has given the galaxy a push
var far := 0.0                 # and this is how far away it is
var turn := 0.0                # how far round it has gone
var gentle := false            # somebody would rather it did not spin much
var scale_px := 0.5
var lean := Vector2.ZERO       # where the eye is, compared with where it sits
var guests: Photograph         # who has been let out of BABEL, and how loudly they clap
var tall := false
var browsing := false          # somebody is looking through the hours, forwards and backwards
var _rise := 0.0
var _walk := 0.0


func setup() -> void:
	for i in 2:
		var v := SubViewport.new()
		v.size = Vector2i(640, 360)
		v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(v)
		var r := Wall.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.add_child(r)
		views.append(v)
		rects.append(r)
		mats.append(null)
	quad = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	quad.mesh = q
	quad_mat = Mats.make("backdrop")
	quad.material_override = quad_mat
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.extra_cull_margin = 1000.0
	quad_mat.set_shader_parameter("tex0", views[0].get_texture())
	quad_mat.set_shader_parameter("tex1", views[1].get_texture())
	add_child(quad)


static func is_tall(size: Vector2) -> bool:
	return size.x / size.y < 1.25


static func material(l: int, upright := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if Plates.have(l, upright):
		m.shader = Mats.code("world/print/" + Levels.id(l))
		Plates.dress(m, l, upright)
		m.set_meta("plates", true)
	else: m.shader = Mats.code("world/" + Levels.id(l))
	var L: Dictionary = Levels.DATA[l]
	m.set_shader_parameter("noise_tex", Mats.t("res://assets/art/noise.png"))
	if l in [Levels.WORD, Levels.BABEL]:
		m.set_shader_parameter("hello_tex", Mats.t("res://assets/art/hello.png"))
	if l == Levels.WANDER:
		m.set_shader_parameter("galaxy_tex", Mats.t("res://assets/art/galaxy.png"))
	for k: Array in [["c_base", "base"], ["c_deep", "deep"], ["c_ink", "ink"], ["c_a", "a"], ["c_b", "b"], ["c_c", "c"], ["c_sky", "sky"]]:
		m.set_shader_parameter(k[0], L[k[1]])
	return m


## slot 0 is the world you are in, slot 1 the one that is arriving
func set_level(slot: int, l: int) -> void:
	level[slot] = l
	if l < 0:
		views[slot].render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	mats[slot] = material(l, tall)
	rects[slot].material = mats[slot]
	views[slot].render_target_update_mode = SubViewport.UPDATE_ALWAYS


## a ring on the table, as seen from here
func _on_screen(cam: Camera3D, ring: Vector4, size: Vector2) -> Vector4:
	var at := Geo.w3(Vector2(ring.x, ring.y))
	var c := cam.unproject_position(at) / size
	var e := cam.unproject_position(at + Vector3(1, 0, 0)) / size
	return Vector4(c.x, c.y, ring.z * absf(e.x - c.x) * size.x / size.y if ring.z > 0.0 else -1.0, ring.w)


## the hours it would be good to have pictures of
func near() -> Array:
	var n := Levels.DATA.size()
	var at := level[1] if level[1] >= 0 else level[0]
	var out: Array = []
	for l: int in [level[0], level[1], posmod(at + 1, n)] + ([posmod(at - 1, n)] if browsing else []):
		if l >= 0 and not l in out: out.append(l)
	return out


## the new world has arrived: it is simply the world now
func settle() -> void:
	set_level(0, level[1])
	set_level(1, -1)


## `wipe` is the ring between two hours, and `zone` the one between a company and everybody else
func update(delta: float, cam: Camera3D, wipe: Vector4, zone := Vector4.ZERO) -> void:
	var size := get_viewport().get_visible_rect().size
	var fine := minf(get_viewport().scaling_3d_scale, 2048.0 / maxf(size.x, size.y))          # sharper than the table is would be a waste
	for i in 2:
		var want := Vector2i(size * scale_px).clamp(Vector2i(160, 160), Vector2i(1100, 1100))
		if Plates.OF.has(level[i]): want = Vector2i(size * fine)
		if want != views[i].size: views[i].size = want
	if is_tall(size) != tall:
		# somebody has turned the phone round
		tall = not tall
		for i in 2:
			if Plates.OF.has(level[i]): set_level(i, level[i])
	Plates.keep(near(), tall)
	# a picture can be a little late
	for i in 2:
		if not Plates.dry and Plates.OF.has(level[i]) and not mats[i].has_meta("plates") and Plates.have(level[i], tall): set_level(i, level[i])
	_walk += delta * (0.05 if gentle else 0.16 + 0.22 * _rise + 1.6 * flash)
	flash = maxf(flash - delta * 2.0, 0.0)
	whirl = maxf(whirl - delta * (0.6 + whirl * 0.55), 0.0)
	turn = fposmod(turn + delta * (0.025 if gentle else 0.11 + 0.06 * _rise + 0.10 * whirl), TAU)
	_rise = lerpf(_rise, rise, 1.0 - exp(-delta * 1.2))
	asp = size.x / size.y
	for i in 2:
		if mats[i] != null:
			mats[i].set_shader_parameter("aspect", asp)
			mats[i].set_shader_parameter("rise", _rise if i == 0 else 0.0)
			mats[i].set_shader_parameter("flash", flash * 0.6)
			if Plates.OF.has(level[i]):
				mats[i].set_shader_parameter("lean", lean)
				if level[i] == Levels.PATTERN: mats[i].set_shader_parameter("walked", _walk)
				elif level[i] == Levels.MEMORY: mats[i].set_shader_parameter("kept", float(kept))
				elif level[i] == Levels.STORM: mats[i].set_shader_parameter("roll", roll)
				if guests != null:
					var g := guests.has
					if guests.level == level[i] and level[i] == Levels.BABEL:
						mats[i].set_shader_parameter("out_a", Vector4(g[0], g[1], g[2], g[3]))
						mats[i].set_shader_parameter("out_b", Vector4(g[4], g[5], g[6], g[7]))
					if guests is Valley and level[i] == Levels.ABUNDANCE: mats[i].set_shader_parameter("gifts", (guests as Valley).gifts)
					if guests is Palace and level[i] == Levels.VANITY:
						var p := guests as Palace
						for k: Array in [["state", p.state], ["feet", p.feet], ["seat", p.seat], ["lion", p.lion], ["clap", p.clap]]: mats[i].set_shader_parameter(k[0], k[1])
					if level[i] == Levels.SYCOPHANCY: mats[i].set_shader_parameter("clap", guests.clap)
			if level[i] == Levels.VANITY:
				mats[i].set_shader_parameter("late", late)
				mats[i].set_shader_parameter("bored", bored)
			elif level[i] == Levels.WANDER:
				mats[i].set_shader_parameter("turn", turn)
				mats[i].set_shader_parameter("far", far if i == 0 else 0.0)
			elif level[i] == Levels.BABEL:
				mats[i].set_shader_parameter("floors", floors)
				mats[i].set_shader_parameter("zone", _on_screen(cam, zone, size) if zone.z != 0.0 else Vector4(0.5, 0.5, -1.0 if i == 0 and held > 0.5 else 9.0, 0.0))
	# keep the wall square to the camera and larger than the view
	var d := cam.far * 0.92
	var h := 2.0 * d * tan(deg_to_rad(cam.fov) * 0.5) * 1.1
	quad.global_transform = cam.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3(h * asp, h, 1.0)), Vector3(0, 0, -d))
	quad_mat.set_shader_parameter("ring", _on_screen(cam, wipe, size))
	quad_mat.set_shader_parameter("aspect", asp)
	# where the machine stands in front of it, from wherever the camera is sitting
	var near := maxf(0.5, 4.0 - cam.global_position.z)          # (a point behind the lens has no place on it)
	var tl := cam.unproject_position(Geo.w3(Vector2(-5.9, 18.6), 0.9)) / size
	var tr := cam.unproject_position(Geo.w3(Vector2(6.8, 18.6), 0.9)) / size
	var bl := cam.unproject_position(Geo.w3(Vector2(-6.7, near), 0.9)) / size
	var br := cam.unproject_position(Geo.w3(Vector2(7.0, near), 0.9)) / size
	var top := cam.unproject_position(Geo.w3(Vector2(0.45, 25.0), 0.9)) / size
	var low := lerpf(tr.x - tl.x, br.x - bl.x, (1.0 - tl.y) / maxf(bl.y - tl.y, 0.05))
	quad_mat.set_shader_parameter("body", Vector4((tl.x + tr.x) * 0.5, (tr.x - tl.x) * 0.5, low * 0.5, top.y))
	# (when one world becomes another the picture bends, and then all of it is needed)
	var board := PackedVector2Array()
	if level[1] < 0 and wipe.w == 0.0:
		var low_y := maxf(-0.7, near - 0.5)
		board.append(cam.unproject_position(Geo.w3(Vector2(-6.4, low_y))) / size)
		board.append(cam.unproject_position(Geo.w3(Vector2(5.95, low_y))) / size)
		for k in 9: board.append(cam.unproject_position(Geo.w3(Vector2(0.45, 19.2) + Vector2.from_angle(PI * k / 8.0) * 5.4)) / size)
	for i in 2: rects[i].leave_out(board)
	quad_mat.set_shader_parameter("shoulder", tl.y)
