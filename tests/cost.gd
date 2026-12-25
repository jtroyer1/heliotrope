extends SceneTree
## What each part of the picture costs (software renderer: only the ratios mean anything).
##   godot --path . --script tests/cost.gd -- --test [only=7,8,9,10]
var main: Node
func _initialize() -> void: _go()

func frames(n: int) -> float:
	await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec()
	for i in n:
		main._process(1.0 / 60.0)
		await RenderingServer.frame_post_draw
	return (Time.get_ticks_usec() - t) / 1000.0 / n

func _go() -> void:
	await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.up: await process_frame
	main.set_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var g: Game = main.game
	g.auto = true
	var s: Stage = main.stage
	print("level      all  -world  -around  -props  -table  -halos  -lightbuf  -hud    logic")
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args(): if a.begins_with("only="): only = a.trim_prefix("only=").split(",")
	for l in Levels.DATA.size():
		if only.size() > 0 and not str(l) in only: continue
		g.start(l)
		for i in 60 * 6: main._process(1.0 / 60.0)
		var row := "%-8s" % Levels.DATA[l].name
		var all: float = await frames(8)
		row += "%6.0f" % all
		for what: String in ["world", "around", "props", "view", "halos", "light", "hud"]:
			var n: Node
			match what:
				"world": n = s.world
				"around": n = s.around
				"props": n = s.props
				"view": n = s.view
				"hud": n = main.hud.get_parent()
			if what == "halos":
				for c in s.lamps.get_children(): if c is MultiMeshInstance3D: c.visible = false
			elif what == "light":
				for c in s.lamps.get_children(): if c is SubViewport: c.render_target_update_mode = SubViewport.UPDATE_DISABLED
			else: n.visible = false
			var ms: float = await frames(6)
			row += "%8.0f" % (all - ms)
			if what == "halos":
				for c in s.lamps.get_children(): if c is MultiMeshInstance3D: c.visible = true
			elif what == "light":
				for c in s.lamps.get_children(): if c is SubViewport: c.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			else: n.visible = true
		var t := Time.get_ticks_usec()
		for i in 60: main._process(1.0 / 60.0)
		row += "%9.2f" % ((Time.get_ticks_usec() - t) / 60000.0)
		row += "   draws %d  prims %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
		print(row)
	quit()
