class_name Orrery
extends Node3D
## Everything there is, small enough to hit. One of these hangs over every target, every
## ramp and every way round. When you have been to it, it leaves, and comes past the
## window at something more like its real size.

const B := Cosmos.B
var things: Array = []           # {n, at, r, up, gone, call}
var t := 0.0
var call := 0.0                  # they would like to be found
var _wires: MeshInstance3D


func _init() -> void:
	# each of the planets on its own wire, bolted down behind the target it stands for
	var g := Geo.new()
	g.tint = Color(0, 0, 0.6)
	for i in 8:
		var y: float = Layout.HELLO_Y[i] if i < 5 else Layout.YOU_Y[i - 5]
		var s := -1.0 if i < 5 else 1.0
		var r: float = [0.23, 0.29, 0.31, 0.25, 0.44, 0.34, 0.33, 0.33][i]
		var at := Vector2(5.62 * s, [12.65, 11.45, 10.20, 9.00, 7.65, 12.05, 10.55, 9.20][i])
		var h: float = 2.05
		var foot := Geo.w3(Vector2(5.22 * s, y), 0.55)
		var top := Geo.w3(at, h)
		var pts := PackedVector3Array()
		for k in 9: pts.append(foot.lerp(top, smoothstep(0.0, 1.0, k / 8.0)) * Vector3(1, 0, 1) + Vector3(0, lerpf(foot.y, top.y - r * 0.8, pow(k / 8.0, 0.8)), 0))
		g.tube(pts, 0.021, 5)
		_hang(i, top, r)
	var m := MeshInstance3D.new()
	m.mesh = g.commit()
	m.material_override = Mats.make("solid", {"gloss": 2.0})
	add_child(m)
	_wires = m
	_hang(B.SUN, Geo.w3(Vector2(0.0, 19.95), 1.75), 0.42)
	for s: float in [-1.0, 1.0]:
		_hang(B.HALLEY if s < 0.0 else B.HALE_BOPP, Geo.w3(Vector2(2.9 * s, 12.30), 1.25), 0.23)
		_hang(B.VOYAGER_1 if s < 0.0 else B.VOYAGER_2, Geo.w3(Vector2(4.66 * s, 14.1), 1.95), 0.50)


func _hang(i: int, at: Vector3, r: float) -> void:
	var d := Cosmos.body(i, true)
	d.at = at
	d.r = r
	d.gone = -1.0
	if i == B.HALLEY or i == B.HALE_BOPP:
		d.n.rotation = Vector3(0.0, PI * 0.5, 0.0) + Vector3(0.0, 0.16 if i == B.HALLEY else -0.16, 0.0)
	add_child(d.n)
	things.append(d)


func leave(i: int) -> void:
	for d: Dictionary in things:
		if d.i == i and d.gone < 0.0: d.gone = 0.0


func update(delta: float, grow: float, beat: float, down: float) -> void:
	t += delta
	_wires.scale = Vector3(1.0, maxf(smoothstep(0.0, 0.7, grow), 0.001), 1.0)
	for k in things.size():
		var d: Dictionary = things[k]
		var n: Node3D = d.n
		if d.gone > 1.0:
			n.visible = false
			continue
		Cosmos.live(d, t * 1.8, down)
		var u := smoothstep(0.0, 1.0, clampf(grow * 2.0 - k * 0.07, 0.0, 1.0))
		var s: float = float(d.r) * u * (1.0 + 0.05 * beat + 0.16 * call * maxf(sin(t * 5.0), 0.0))
		var p: Vector3 = d.at + Vector3(0, 0.055 * sin(t * 1.6 + k * 1.9) + 0.5 * (1.0 - u), 0)
		var g: float = d.gone
		if g >= 0.0:
			# up, out over the side of the machine, and off
			d.gone = g + delta * 0.85
			var out := signf(p.x) if absf(p.x) > 0.5 else 1.0
			p += Vector3(out * 9.0 * g * g, 5.5 * g - 3.0 * g * g, -13.0 * g * g)
			s *= (1.0 + 1.5 * sin(minf(g * 1.6, 1.0) * PI * 0.5)) * smoothstep(1.0, 0.7, g)
		n.position = p
		n.scale = Vector3.ONE * maxf(s, 0.0005)
		n.visible = s > 0.001
