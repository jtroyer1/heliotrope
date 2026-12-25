extends SceneTree
## Look-dev: build the table, pretend a moment of play, save pictures.
##   godot --path . --script tests/look.gd -- out=/tmp/a.png level=0 frames=40 progress=120

var a := {"out": "/tmp/look.png", "level": "0", "frames": "50", "progress": "90", "ball": "1.2,10.5"}
var lay: Layout
var sim: Sim
var lamps: Lamps
var view: TableView
var rig: CameraRig
var face: Face
var props: PropSet
var world: World
var around: WorldProps
var n := 0

func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2: a[kv[0]] = kv[1]
	lay = Layout.new()
	sim = Sim.new(lay)
	lamps = Lamps.new()
	root.add_child(lamps)
	lamps.setup(lay)
	view = TableView.new()
	root.add_child(view)
	view.setup(lay, sim, lamps)
	face = Face.new()
	root.add_child(face)
	props = PropSet.new()
	root.add_child(props)
	props.setup(int(a.level))
	props.grow = 1.0
	face.bloom_goal = 0.25 + mini(int(a.level), 6) * 0.16
	face.wake_goal = 0.1 + mini(int(a.level), 6) * 0.14
	if a.has("open"):
		for i in 2: face.open_goal[i] = float(a.open)
	rig = CameraRig.new()
	root.add_child(rig)
	world = World.new()
	root.add_child(world)
	world.setup()
	around = WorldProps.of(int(a.level))
	root.add_child(around)
	around.setup(int(a.level))
	around.grow = 1.0
	around.rise = float(a.progress) / 233.0
	around.t = float(a.get("t", "3.0"))
	world.set_level(0, int(a.level))
	world.rise = float(a.progress) / 233.0
	world._rise = world.rise
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.008, 0.016)
	we.environment = e
	root.add_child(we)
	var L: Dictionary = Levels.DATA[int(a.level)]
	for i in 2:
		RenderingServer.global_shader_parameter_set("p_base%d" % i, L.base)
		RenderingServer.global_shader_parameter_set("p_deep%d" % i, L.deep)
		RenderingServer.global_shader_parameter_set("p_line%d" % i, L.ink)
		RenderingServer.global_shader_parameter_set("p_a%d" % i, L.a)
		RenderingServer.global_shader_parameter_set("p_b%d" % i, L.b)
		RenderingServer.global_shader_parameter_set("p_sky%d" % i, L.sky)
		RenderingServer.global_shader_parameter_set("p_env%d" % i, L.env)
	view.set_motif(L.motif, L.motif)
	lamps.pal_a = L.a; lamps.pal_b = L.b; lamps.pal_c = L.c
	lamps.progress = float(a.progress)
	lamps.shown = lamps.progress
	for i in Layout.Lamp.COUNT:
		lamps.set_lamp(i, Lamps.M.ON if (i * 7) % 3 != 0 else Lamps.M.OFF, L.a if i % 2 == 0 else L.b)
	var bp := (a.ball as String).split(",")
	var b := sim.add_ball(Vector2(float(bp[0]), float(bp[1])), Vector2(6, 9))

func _process(delta: float) -> bool:
	n += 1
	sim.step(1.0 / 60.0) if n > 20 else null
	view.update(1.0 / 60.0)
	lamps.update(1.0 / 60.0)
	face.look_at = sim.balls[0].p
	face.update(1.0 / 60.0, 0.0)
	props.energy = PackedFloat32Array([0.9, 0.5, 0.2])
	props.update(1.0 / 60.0, 0.0, sim.balls[0].p)
	rig.update(1.0 / 60.0, sim.balls[0].p, true)
	if a.has("zoom"):
		var z := (a.zoom as String).split(",")
		var at := Vector3(float(z[0]), 0.5, -float(z[1]))
		rig.cam.look_at_from_position(at + Vector3(0, float(z[2]) * 0.72, float(z[2]) * 0.72), at)
	around.look_at = sim.balls[0].p
	around.update(1.0 / 60.0, 0.0)
	world.update(1.0 / 60.0, rig.cam, Vector4(0, 8.55, -1, 0))
	if a.has("bare"): view.visible = false; props.visible = false; face.visible = false; lamps.visible = false
	if n == int(a.frames):
		root.get_texture().get_image().save_png(a.out)
		print("saved ", a.out, "  dist ", rig.dist)
		return true
	return false
