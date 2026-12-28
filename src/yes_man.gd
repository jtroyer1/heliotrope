class_name YesMan
extends Node3D
## Somebody from the audience has got a job. He runs along a slot round the flower, throws
## himself in front of whatever is on its way to the truth, and tells you it was a great shot.
##
## Where he is, is up to the physics (Sim.Mover). This is what he looks like doing it: he rubs
## his hands, he nods, he spreads his gloves and leans into it. When he is hit he goes down
## through the floor and leaves his hat, so that you can see where he will be back.

var want := false                 # he works here
var floored := 0.0                # seconds until he is up again
var standing := 0.0               # 0 under the floor .. 1 all of him
var alarm := 0.0                  # something is on its way: 0 .. 1
var glad := 0.0                   # clapping, and fading
var look := Vector2.ZERO
var slot := 0.0                   # how much of the slot is open

var _m: Sim.Mover
var _who: Node3D                  # everything but the hat
var _head: Node3D
var _hat: Node3D
var _arms: Array[Node3D] = []     # his left, his right, as you see them: right, left
var _mat: ShaderMaterial
var _neck := Vector3.ZERO
var _t := 0.0
var _flash := 0.0
var _spin := 0.0
var _keen := 0.0                  # how wide his arms are
var _lean := 0.0
var _hat_y := 0.0                 # over where it belongs
var _hat_v := 0.0
var _flat := 0.0                  # it is that kind of hat
var _turn := Vector2.ZERO


func setup(sim: Sim) -> void:
	_m = sim.mover
	var kit: Resource = load("res://assets/parts/yes_man.res")
	var parts: Dictionary = kit.get_meta("parts")
	var where: Dictionary = kit.get_meta("where")
	_mat = Mats.make("figure")
	_who = Node3D.new()
	add_child(_who)
	for k: String in ["base", "body"]: _mi(parts[k], _who)
	_head = Node3D.new()
	_neck = Vector3(0, 0.80, 0)
	_head.position = _neck
	_who.add_child(_head)
	_mi(parts["head"], _head).position = -_neck
	for k: String in ["arm_r", "arm_l"]:
		var n := Node3D.new()
		n.position = where[k]
		_who.add_child(n)
		_mi(parts[k], n)
		_arms.append(n)
	_hat = Node3D.new()
	add_child(_hat)
	_mi(parts["hat"], _hat)
	_neck = where["hat"]
	visible = false


func _mi(mesh: Mesh, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func arrive() -> void:
	want = true
	floored = 0.0


func leave() -> void:
	want = false


## is there anybody to run into
func up() -> bool: return want and floored <= 0.0 and standing > 0.6


func knock(secs: float) -> void:
	floored = secs
	_flash = 1.0
	_hat_v = 7.5
	glad = 1.0


func clear() -> void:
	want = false
	floored = 0.0
	standing = 0.0
	slot = 0.0
	visible = false


func update(delta: float) -> void:
	slot = move_toward(slot, 1.0 if want else 0.0, delta / 0.9)
	var goal := 1.0 if want and floored <= 0.0 and slot > 0.35 else 0.0
	if floored > 0.0: floored = maxf(floored - delta, 0.0)
	standing = move_toward(standing, goal, delta / (0.34 if goal > 0.0 else 0.26))
	_m.on = up()
	visible = standing > 0.0 or floored > 0.0 or want and slot > 0.3
	if not visible: return
	_t += delta
	position = Geo.w3(Layout.FIELD_C + Vector2.from_angle(_m.a) * Layout.SLIDE_R)
	alarm = move_toward(alarm, 0.0, delta * 3.0)
	glad = move_toward(glad, 0.0, delta * 0.6)
	_flash = move_toward(_flash, 0.0, delta * 3.5)
	_mat.set_shader_parameter("flash", _flash)
	# up out of the floor, a little too far, and back
	var s := standing
	var y := lerpf(-2.0, 0.0, 1.0 - pow(1.0 - s, 2.6)) + 0.26 * sin(PI * s) * (1.0 if goal > 0.0 else 0.3)
	_who.visible = s > 0.02
	_spin = move_toward(_spin, 0.0 if goal > 0.0 else 1.0, delta * 2.4)
	_who.position.y = y
	# he leans into it
	var speed := _m.om * Layout.SLIDE_R if _m.on else 0.0
	var side := Vector2.from_angle(_m.a + PI * 0.5) * speed
	_lean = lerpf(_lean, clampf(-side.x * 0.055, -0.55, 0.55), 1.0 - exp(-delta * 14.0))
	var bow := clampf(side.y * 0.03, -0.30, 0.30)
	_who.rotation = Vector3(-bow + 0.05 * sin(_t * 2.3), _spin * _spin * TAU * 1.5, _lean + 0.03 * sin(_t * 1.7))
	# he never takes his eyes off you. (They are shut)
	var d := look - Layout.FIELD_C - Vector2.from_angle(_m.a) * Layout.SLIDE_R
	_turn = _turn.lerp(Vector2(clampf(d.x * 0.14, -0.7, 0.7), clampf(d.y * 0.05, -0.25, 0.2)), 1.0 - exp(-delta * 7.0))
	var nod := 0.16 * absf(sin(_t * 5.2)) * (1.0 - alarm) + 0.05
	_head.rotation = Vector3(nod - _turn.y * 0.6 - 0.10, _turn.x, 0.07 * sin(_t * 2.9))
	# rubbing his hands .. or clapping them .. or spreading them as wide as they go
	_keen = lerpf(_keen, maxf(alarm, 1.0 - s), 1.0 - exp(-delta * 16.0))
	var rub := 1.12 + 0.07 * sin(_t * 9.0)
	var clap := 0.86 + 0.42 * sin(_t * 26.0)
	var in_ := lerpf(lerpf(rub, clap, clampf(glad * 2.0, 0.0, 1.0)), 0.10, _keen)
	var lift := lerpf(lerpf(-0.10 + 0.10 * sin(_t * 9.0 + 1.0), 0.18, clampf(glad * 2.0, 0.0, 1.0)), 0.42 + 0.10 * sin(_t * 17.0), _keen)
	for i in 2:
		var q := 1.0 if i == 0 else -1.0
		_arms[i].basis = Basis(Vector3.UP, -in_ * q) * Basis(Vector3.BACK, (lift + (0.05 * sin(_t * 9.0) * q if _keen < 0.5 else 0.0)) * q)
	# the hat goes up when he goes down, and lies there until he is under it again
	var on_him := (_who.transform * _head.transform) * Transform3D(Basis(Vector3.BACK, -0.13), _neck - Vector3(0, 0.80, 0))
	if floored > 0.0 or s < 0.9 and _hat_y > on_him.origin.y + 0.02 and want:
		_hat_v -= 26.0 * delta
		_hat_y += _hat_v * delta
		var floor_ := maxf(0.03, on_him.origin.y if s > 0.05 else 0.03)
		if _hat_y <= floor_:
			_hat_y = floor_
			if _hat_v < -3.0: _flat = 1.0
			_hat_v = 0.0
		_hat.transform = Transform3D(Basis(Vector3.UP, _t * 1.3) if _hat_y > 0.05 else Basis(Vector3.UP, 0.4), Vector3(0, _hat_y, 0))
	else:
		_hat_y = on_him.origin.y
		_hat_v = 0.0
		_hat.transform = on_him
	if floored < 0.45: _flat = move_toward(_flat, 0.0, delta * 9.0)
	_hat.scale = Vector3(1.0, lerpf(1.0, 0.14, _flat), 1.0)
	_hat.visible = s > 0.02 or floored > 0.0
