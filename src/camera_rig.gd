class_name CameraRig
extends Node3D
## Finds, for any window shape, the seat from which the whole table fits, then
## breathes a little. While nobody is holding a flipper it may get up and look around.

enum Seat {
	PLAY,       # above the flippers, everything in view
	LOW,        # chin on the glass, looking up the table at the place behind it
	FACE,       # leaning in, to hear what it says
	BROW,       # and closer still, eye to eye to eye
}

var cam: Camera3D
var pitch := 50.0
var fov := 33.0
var look := Vector2(0.45, 10.6)
var dist := 30.0
var base := Transform3D.IDENTITY
var shake := 0.0
var roll := 0.0               # the floor it stands on is not level
var push := 0.0             # 0 play seat .. 1 leaning in
var push_goal := 0.0
var bump := Vector2.ZERO    # somebody shoved the cabinet
var sway := Vector2.ZERO
var lean := Vector2.ZERO            # how far the eye has moved from its seat, for whatever is a long way off
var still := false          # this person has asked for things not to swoop about
var seat := Seat.PLAY
var away := 0.0             # 0 in the play seat .. 1 in another
var close := 0.0            # .. 1 leaning in on the face
var override := Transform3D.IDENTITY
var override_w := 0.0
var _seats: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY]
var _at := Transform3D.IDENTITY      # where the head is, before it breathes
var _from := Transform3D.IDENTITY
var _from_away := 0.0
var _from_close := 0.0
var _go := 1.0              # how far along the way to `seat`
var _secs := 1.0
var _sat := 0.0             # seconds since it set off for here
var _t := 0.0
var _size := Vector2.ZERO
## fractions of the window the table may use: left, top, right, bottom
var frame := Rect2(0.02, 0.02, 0.96, 0.96)
var thin := 0.0                 # 1 for a phone held upright


func _ready() -> void:
	cam = Camera3D.new()
	cam.near = 0.5
	cam.far = 200.0
	add_child(cam)
	cam.current = true


func fit(size: Vector2) -> void:
	_size = size
	var aspect := size.x / size.y
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	if aspect < 0.8:
		pitch = 58.0
		fov = 44.0
		frame = Rect2(0.0, 0.17, 1.0, 0.83)
	else:
		pitch = 40.0
		fov = 40.0
		frame = Rect2(0.02, 0.150, 0.96, 0.862)
	cam.fov = fov
	var pts := []
	for p: Vector2 in [Vector2(-7.15, 0.2), Vector2(6.5, 0.2), Vector2(5.9, -1.75), Vector2(-7.15, 15.3), Vector2(6.5, 19.2), Vector2(-5.6, 19.2), Vector2(0.45, 25.2), Vector2(-3.8, 23.6), Vector2(4.6, 23.6)]:
		pts.append(Geo.w3(p, 0.5))
	for i in 2:
		for a: float in [0.0, 0.8, 2.34, PI]:
			var q := Layout.ear_at(i, cos(a) * 1.28, sin(a) * 1.28)
			pts.append(Vector3(q.x, q.z, -q.y))
	var b := Basis(Vector3.RIGHT, deg_to_rad(-pitch))
	# the view frustum is a pyramid: solve the seat directly in camera space
	var ty := tan(deg_to_rad(fov) * 0.5)
	var tx := ty * aspect
	var x0 := (frame.position.x * 2.0 - 1.0) * tx
	var x1 := ((frame.position.x + frame.size.x) * 2.0 - 1.0) * tx
	var y1 := (1.0 - frame.position.y * 2.0) * ty
	var y0 := (1.0 - (frame.position.y + frame.size.y) * 2.0) * ty
	var best := 0.0
	var inv := b.inverse()
	var cp := Vector3.ZERO
	# smallest distance at which some lateral / vertical offset fits everything
	var lo := 5.0
	var hi := 160.0
	for it in 40:
		var mid := (lo + hi) * 0.5
		var ok := true
		var ax0 := -INF; var ax1 := INF; var ay0 := -INF; var ay1 := INF
		for p: Vector3 in pts:
			var q := inv * p
			var z := mid - q.z
			if z < 1.0:
				ok = false
				break
			# need x0 <= (q.x - cx)/z <= x1
			ax1 = minf(ax1, q.x - x0 * z)
			ax0 = maxf(ax0, q.x - x1 * z)
			ay1 = minf(ay1, q.y - y0 * z)
			ay0 = maxf(ay0, q.y - y1 * z)
		if ok and ax0 <= ax1 and ay0 <= ay1:
			hi = mid
			cp = Vector3((ax0 + ax1) * 0.5, (ay0 + ay1) * 0.5, mid)
			best = mid
		else:
			lo = mid
	dist = best
	base = Transform3D(b, b * cp)
	_seats[Seat.PLAY] = base
	thin = clampf((1.45 - aspect) / 0.85, 0.0, 1.0)
	_seats[Seat.LOW] = _look(Vector2(0.45, 11.0), 0.6, lerpf(9.4, 23.0, thin), maxf(17.2, 6.4 / tx), lerpf(0.10, 0.48, thin) * ty)
	_seats[Seat.FACE] = _look(Vector2(0.0, 14.6), 0.6, 36.0, maxf(8.6, 3.9 / tx), lerpf(-0.26, 0.0, thin) * ty)
	_seats[Seat.BROW] = _look(Vector2(0.0, 15.7), 1.9, lerpf(33.0, 40.0, thin), maxf(8.2, 2.7 / tx), lerpf(0.10, 0.16, thin) * ty)
	if _go >= 1.0: _at = _seats[seat]


## stand `d` away from a point on the table, looking down at it by `down` degrees;
## `up` stands taller without looking further down, so the table sits lower in the window
static func _look(p: Vector2, z: float, down: float, d: float, up := 0.0) -> Transform3D:
	var b := Basis(Vector3.RIGHT, deg_to_rad(-down))
	return Transform3D(b, Geo.w3(p, z) + b.z * d + b.y * up * d)


## go and sit somewhere else
func go(to: Seat, secs := 1.2) -> void:
	if to == seat or still: return
	_from = _at
	_from_away = away
	_from_close = close
	seat = to
	_go = 0.0
	_sat = 0.0
	_secs = maxf(secs, 0.01)


## at once, for when nobody saw it move
func sit(where: Seat) -> void:
	if still: where = Seat.PLAY
	seat = where
	_go = 1.0
	_at = _seats[where]
	away = 0.0 if where == Seat.PLAY else 1.0
	close = 1.0 if where == Seat.FACE else 0.0


## where a point would be on the screen, seen from the play seat, wherever the head is now
func from_play(p: Vector3) -> Vector2:
	var size := _size if _size != Vector2.ZERO else Vector2(1600, 900)
	var q := base.affine_inverse() * p
	var k := -q.z * tan(deg_to_rad(fov) * 0.5)
	return Vector2(0.5 + 0.5 * q.x / (k * size.x / size.y), 0.5 - 0.5 * q.y / k) * size


func update(delta: float, ball: Vector2, has_ball: bool) -> void:
	_t += delta
	var size := get_viewport().get_visible_rect().size
	if size != _size:
		fit(size)
	var want := Vector2.ZERO
	if has_ball:
		want = Vector2(clampf(ball.x / 5.0, -1.0, 1.0) * 0.22, clampf((ball.y - 10.0) / 10.0, -1.0, 1.0) * 0.32)
	sway = sway.lerp(want, 1.0 - exp(-delta * 2.2))
	shake = maxf(shake - delta * 2.4, 0.0) if not still else 0.0
	bump = bump.lerp(Vector2.ZERO, 1.0 - exp(-delta * 9.0))
	_sat += delta
	_go = minf(_go + delta / _secs, 1.0)
	var e := _go * _go * _go * (_go * (_go * 6.0 - 15.0) + 10.0)
	_at = _from.interpolate_with(_seats[seat], e) if _go < 1.0 else _seats[seat]
	away = lerpf(_from_away, 0.0 if seat == Seat.PLAY else 1.0, e)
	close = lerpf(_from_close, 1.0 if seat == Seat.FACE else 0.0, e)
	var tr := _at
	var fwd := -tr.basis.z
	var near := 1.0 - away
	tr.origin += tr.basis.x * (sway.x * near + sin(_t * 0.31) * 0.05) + tr.basis.y * (sway.y * 0.6 * near + sin(_t * 0.23) * 0.04)
	tr.origin += fwd * push * dist * 0.16 * near - tr.basis.x * bump.x * 0.28 - tr.basis.y * bump.y * 0.2
	if away > 0.0:
		# never quite still: past the slingshots, slowly
		tr.origin -= tr.basis.x * away * cos(_sat * 0.5) * lerpf(1.0, 0.3, close)
	if shake > 0.0:
		var s := shake * shake * 0.35
		tr.origin += Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0) * s
		tr.basis = tr.basis.rotated(fwd, sin(_t * 61.0) * s * 0.02)
	if roll != 0.0: tr.basis = tr.basis.rotated(fwd, -roll)
	# what is far away moves less than the table does, and the other way
	var off := tr.origin - _at.origin
	lean = lean.lerp(Vector2(off.dot(tr.basis.x), -off.dot(tr.basis.y)) * 0.011, 1.0 - exp(-delta * 8.0)).clampf(-0.016, 0.016)
	if override_w > 0.0:
		tr = tr.interpolate_with(override, smoothstep(0.0, 1.0, override_w))
	cam.transform = tr
