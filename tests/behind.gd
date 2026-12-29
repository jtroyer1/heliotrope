extends SceneTree
## The picture behind the table is not drawn where the table hides it (World.Wall). Does anybody ever see that there
## is nothing there? Each moment is drawn twice, before a pink wall and before a green one. Whatever is different in
## the two pictures is a hole.
##   godot --path . --audio-driver Dummy --script tests/behind.gd -- --test [title] [only=6,7,8]     (needs a display)
var main: Node
var worst := 0
func _initialize() -> void: _go()

func shot(c: Color) -> Image:
	RenderingServer.set_default_clear_color(c)
	for i in 2: await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func check(what: String) -> void:
	Engine.time_scale = 0.0
	var a: Image = await shot(Color(1, 0, 1))
	var b: Image = await shot(Color(0, 1, 0))
	Engine.time_scale = 1.0
	var da := a.get_data()
	var db := b.get_data()
	var n := 0
	var at := Vector2i(-1, -1)
	var bpp := da.size() / (a.get_width() * a.get_height())
	if da != db:
		for i in range(0, da.size(), bpp):
			if absi(da[i] - db[i]) + absi(da[i + 1] - db[i + 1]) + absi(da[i + 2] - db[i + 2]) > 6:
				n += 1
				at = Vector2i((i / bpp) % a.get_width(), i / bpp / a.get_width())
	var w: World = main.stage.world
	var hidden := 0.0
	var g: PackedVector2Array = w.rects[0].gap
	for i in g.size():
		var p := g[i].clamp(Vector2.ZERO, Vector2.ONE)
		var q := g[(i + 1) % g.size()].clamp(Vector2.ZERO, Vector2.ONE)
		hidden += (p.x * q.y - q.x * p.y) * 0.5
	print("%-20s %5d wrong %s  about %d %% left out" % [what, n, at if n > 0 else "", roundi(absf(hidden) * 100.0)])
	if n > worst: worst = n


func _go() -> void:
	await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.up: await process_frame
	main.set_process(false)
	var g: Game = main.game
	var only := PackedStringArray()
	var title := OS.get_cmdline_user_args().has("title")
	for a in OS.get_cmdline_user_args(): if a.begins_with("only="): only = a.trim_prefix("only=").split(",")
	if only.is_empty() and not title: for l in Levels.DATA.size(): only.append(str(l))
	if title:
		for k in 8:
			for i in 100: main._process(1.0 / 60.0)
			await check("title %d" % k)
	g.auto = true
	for ls: String in only:
		var l := int(ls)
		g.start(l)
		for k in 6:
			for i in 97: main._process(1.0 / 60.0)
			if k == 4:
				main.stage.rig.shake = 1.0
				for i in 3: main._process(1.0 / 60.0)
			await check("%s %d" % [Levels.DATA[l].name, k])
	print("at worst %d pixels" % worst)
	quit()
