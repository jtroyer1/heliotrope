extends SceneTree
## Close-ups of the ball in every hour: is it the brightest thing on the table?
var out := "/tmp/ballcam"
func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("out="): out = s.substr(4)
	_go()
func _go() -> void:
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.up: await process_frame
	main.set_process(false)
	var g: Game = main.game
	var sheet := Image.create_empty(4 * 420, 2 * 420, false, Image.FORMAT_RGB8)
	for l in Levels.DATA.size():
		g.auto = true
		g.start(l)
		for i in 60 * 5: main._process(1.0 / 60.0)
		g.forget("ball")
		for b in g.sim.balls.duplicate(): g.sim.remove_ball(b)
		g.st = Game.St.PLAY
		var spot: Vector2 = [Vector2(-3.4, 10.6), Vector2(2.6, 11.4), Vector2(0.9, 8.0), Vector2(-2.2, 6.2)][l % 4]
		g.sim.add_ball(spot + Vector2(0.9, 1.5), Vector2(-5.4, -9.0))
		for i in 10: main._process(1.0 / 60.0)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var b: Sim.Ball = g.sim.balls[0]
		var c: Vector2 = main.stage.rig.cam.unproject_position(Geo.w3(b.p, 0.27))
		var r := Rect2i(int(c.x) - 105, int(c.y) - 105, 210, 210)
		var cut := img.get_region(r)
		cut.resize(420, 420, Image.INTERPOLATE_CUBIC)
		sheet.blit_rect(cut, Rect2i(0, 0, 420, 420), Vector2i((l % 4) * 420, (l / 4) * 420))
	sheet.save_png(out + ".png")
	quit()
