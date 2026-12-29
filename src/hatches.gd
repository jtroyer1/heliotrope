class_name Hatches
extends Node3D
## Doors in the floor. Somebody has sawn them into the wood overnight (Growth.TRAPS); the doors
## themselves are pieces of the playfield, which knows how far each hangs open (`doors`). Here is
## what is underneath, and the small one between the flippers that stands up instead of down.

const DEEP := 1.55

var goal: Array[bool] = [false, false, false, false, false]
var open := PackedFloat32Array([0, 0, 0, 0, 0])          # 0 shut .. 1 hanging straight down
var _v := PackedFloat32Array([0, 0, 0, 0, 0])
var _shut := PackedFloat32Array([0, 0, 0, 0, 0])         # so long until it falls shut by itself
var _pits: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _field: ShaderMaterial


func setup(field: ShaderMaterial) -> void:
	_field = field
	for k in 4:
		var h := Layout.DOOR_HALF[k]
		var g := Geo.new()
		var rim := [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]
		for i in 4:
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[(i + 1) % 4]
			var n := Geo.w3(-(a + b).normalized())
			var rows := []
			for j in 9:
				var d := j / 8.0
				# it gets narrower on the way down, and so looks deeper than it is
				var q := 1.0 - 0.30 * d
				rows.append([g.vert(Geo.w3(a * q, -DEEP * d), n, Vector2(i, d)), g.vert(Geo.w3(b * q, -DEEP * d), n, Vector2(i + 1, d))])
			for j in 8: g.quad(rows[j][0], rows[j][1], rows[j + 1][1], rows[j + 1][0])
		var far: Array[int] = []
		for a: Vector2 in rim: far.append(g.vert(Geo.w3(a * 0.70, -DEEP), Vector3.UP, Vector2(0.0, 2.0), a / minf(h.x, h.y)))
		g.quad(far[0], far[1], far[2], far[3])
		var mat := Mats.make("pit")
		var m := MeshInstance3D.new()
		m.mesh = g.commit()
		m.material_override = mat
		m.position = Geo.w3(Layout.DOOR_AT[k])
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_pits.append(m)
		_mats.append(mat)


## down it goes, and up again after so many seconds
func drop(k: int, secs := 0.5) -> void:
	_shut[k] = maxf(_shut[k], secs)
	goal[k] = true


func calm() -> void:
	for k in 5:
		goal[k] = false
		_shut[k] = 0.0


func update(delta: float) -> void:
	for k in 5:
		if _shut[k] > 0.0:
			_shut[k] -= delta
			if _shut[k] <= 0.0: goal[k] = false
		if goal[k] or open[k] > 0.0:
			# it falls open and bangs against its stop, and is pulled up again more slowly
			if goal[k]: _v[k] += delta * (62.0 if k < 4 else 30.0)
			else: _v[k] -= delta * 26.0
			open[k] += _v[k] * delta
			if open[k] > 1.0:
				open[k] = 1.0
				_v[k] = -_v[k] * 0.28
			elif open[k] < 0.0:
				open[k] = 0.0
				_v[k] = 0.0
		if k < 4:
			_pits[k].visible = open[k] > 0.0
			if open[k] > 0.0: _mats[k].set_shader_parameter("power", smoothstep(0.0, 0.5, open[k]))
	_field.set_shader_parameter("doors", Vector4(open[0], open[1], open[2], open[3]))
	_field.set_shader_parameter("flap", open[4])
