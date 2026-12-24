extends SceneTree
## Look at the real game at chosen moments, without waiting for them.
##   godot --path . --script tests/watch.gd -- --test --auto --level=0 at=3,8,15 out=/tmp/x size=1280x720 seed=3
## Game time between pictures is stepped without drawing, so it is quick.

var a := {"at": "3", "out": "/tmp/watch", "seed": "1", "size": "1280x720", "say": "0", "do": ""}
var main: Node

func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2 and not s.begins_with("--"): a[kv[0]] = kv[1]
	_go()

func _go() -> void:
	await process_frame
	seed(int(a.seed))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.up: await process_frame
	main.set_process(false)
	main.game.rng.seed = int(a.seed)
	main.game.pilot._rng.seed = int(a.seed)
	var t := 0.0
	var dt := 1.0 / 60.0
	var k := 0
	for w in (a.at as String).split(","):
		while t < float(w):
			main._process(dt)
			t += dt
			if a.has("rise") and t >= float(a.rise):
				a.erase("rise")
				main.game.field = 233.0
				main.game._full = true
			if a.has("call") and t >= float((a.call as String).get_slice(":", 0)):
				main.game.call((a.call as String).get_slice(":", 1))
				a.erase("call")
			if a.has("act") and t >= float((a.act as String).get_slice(":", 0)):
				main._act((a.act as String).get_slice(":", 1))
				a.erase("act")
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s_%d.png" % [a.out, k])
		var g: Game = main.game
		print("%d  t=%.1f  st=%s level=%d field=%d cue=%s glass=[%s|%s] balls=%d" % [k, t, Game.St.keys()[g.st], g.level + 1, int(g.field), g.cue.status() if g.cue else "-", g.out._msg[0] if g.out._left > 0 else g.out._base[0], g.out._msg[1] if g.out._left > 0 else g.out._base[1], g.sim.balls.size()])
		k += 1
	quit()
