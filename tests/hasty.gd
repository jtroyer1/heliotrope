extends SceneTree
## Somebody in a hurry: picks an hour and presses play before the colours have
## finished turning. Whatever they do, five seconds later the lamps, the glass and
## the props must belong to the hour on the panel.
##   godot --path . --resolution 320x180 --script tests/hasty.gd -- --test [part=0/3]

func _initialize() -> void: _go()

func _off(a: Color, b: Color) -> bool: return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.03

func _go() -> void:
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.up: await process_frame
	main.set_process(false)
	var g: Game = main.game
	var bad := 0
	var n := 0
	var part := [0, 1]                 # only every so many-th of them, so that several can run side by side
	var turn := 0
	for s in OS.get_cmdline_user_args(): if s.begins_with("part="): part = [int(s.substr(5).get_slice("/", 0)), int(s.get_slice("/", 1))]
	for wait: int in [0, 1, 4, 12, 30, 50, 70]:            # frames between the last pick and PLAY
		for picks: int in [1, 2, 3, 5, -1, -2]:               # to the right, or to the left from the first to the last
			for how: String in ["start", "again", "title"]:
				turn += 1
				if turn % part[1] != part[0]: continue
				g.attract()
				for i in 40: main._process(1.0 / 60.0)
				for i in absi(picks):
					g.title_pick(signi(picks))
					main._process(1.0 / 60.0)
				for i in wait: main._process(1.0 / 60.0)
				main._act("start")
				if how == "again":
					for i in wait: main._process(1.0 / 60.0)
					main._act("again")
				elif how == "title":
					for i in wait: main._process(1.0 / 60.0)
					main._act("title")
				for i in 300: main._process(1.0 / 60.0)
				var s: Stage = main.stage
				# the hour of the company is as grey as its tower is tall, and nobody has touched the tower yet
				var D := Levels.look(g.level, 0.0, 0.0, s.held)
				var standing := g.level != Levels.BABEL or how == "title" or (s.held == 1.0 and s.tower.floors == ToyTower.FLOORS)
				n += 1
				var strays := []
				for i in Levels.DATA.size():
					if i != g.level and (s._sets[i].visible or s._rounds[i].visible): strays.append(i + 1)
				if not strays.is_empty() or not s.props.visible or not s.around.visible:
					bad += 1
					print("STRAYS after %d frames, %d picks, %s: hour %d still shows things from %s" % [wait, picks, how, g.level + 1, strays])
				elif _off(g.lamps.pal_a, D.a) or _off(g.lamps.pal_c, D.c) or s.level != g.level or s.turning() or s.props != s._sets[g.level] or _off(g.out.tint_goal, D.disp) or not standing:
					bad += 1
					print("WRONG after %d frames, %d picks, %s: hour %d, lamps %s, want %s" % [wait, picks, how, g.level + 1, g.lamps.pal_a.to_html(false), (D.a as Color).to_html(false)])
	print("hasty: %d tries, %d wrong" % [n, bad])
	quit(1 if bad else 0)
