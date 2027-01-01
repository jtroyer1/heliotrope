extends Node
## Puts the machine together, plugs in the hands and switches it on.

const PICK := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL]

var stage: Stage
var snd: Sound
var game: Game
var glass: Display
var hud: Hud
var title: Title
var store: Store
var args := {}
var up := false                      # everything has been built
var paused := false
var gov: Governor
var _fingers := {}
var _size := Vector2.ZERO
var _page: JavaScriptObject = null
var _by_touch := false               # the page says this is a phone or a tablet
var _down := {}                      # where each finger landed, and when
var _axis := [false, false]


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("HelioPage")
		_by_touch = _page != null and bool(_page.touch)
	store = Store.new()
	store.temporary = args.has("test")
	store.open()
	var front := CanvasLayer.new()
	add_child(front)
	hud = Hud.new()
	hud.touch = _by_touch or args.has("touch")
	title = Title.new()
	title.hud = hud
	title.boot = 0.0
	glass = Display.new()
	glass.visible = false
	hud.visible = false
	front.add_child(glass)
	front.add_child(hud)
	front.add_child(title)
	_boot()


## one thing per frame, so the picture never freezes while it wakes
func _boot() -> void:
	var n := Levels.DATA.size()
	var total := 4.0 + 2.0 * n
	var done := 0.0
	var tick := func() -> void:
		title.boot = minf(done / total, 0.99)
		if _page != null: _page.progress(title.boot)
	await get_tree().process_frame
	await get_tree().process_frame
	stage = Stage.new()
	add_child(stage)
	move_child(stage, 0)
	stage.setup()
	# somebody who has asked their computer for less movement gets less movement
	stage.rig.still = args.has("calm") or (bool(_page.still) if _page != null else DisplayServer.accessibility_should_reduce_animation() == 1)
	done += 2.0; tick.call()
	await get_tree().process_frame
	snd = Sound.new()
	add_child(snd)
	snd.setup()
	if store.muted: snd.set_muted(true)
	done += 1.0; tick.call()
	await get_tree().process_frame
	for l in n:
		stage.build(l)
		done += 1.0; tick.call()
		await get_tree().process_frame
	stage.props = stage._sets[0]
	stage.around = stage._rounds[0]
	stage.show_level(0)
	Plates.dry = true
	# from the last to the first: the one that is still standing afterwards is the bare one
	for l in range(n - 1, -1, -1):
		stage.rehearse(l)
		stage.point_at([Vector2.ZERO])
		stage.beacons[0][0].visible = true
		stage.sim.balls.clear()
		var b := stage.sim.add_ball(Vector2(0, 6), Vector2.ZERO)
		stage.view.trails[b.id] = range(4).map(func(k: int) -> Array: return [Geo.w3(Vector2(0, 6 + k), 0.3), 0.0])
		stage.update(0.016, Vector2(0, 6), false)
		done += 1.0; tick.call()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	stage.sim.balls.clear()
	stage.point_at([])
	stage.beacons[0][0].visible = false
	stage.moons[0][2] = 0.0
	for i in n: stage._park(stage._sets[i], stage._rounds[i])
	Plates.dry = false
	stage.show_level(0)
	game = Game.new()
	game.setup(stage, snd, glass, store)
	hud.game = game
	hud.stage = stage
	hud.out = glass
	hud._pal = [Levels.DATA[0].a, Levels.DATA[0].b, Levels.DATA[0].c]
	title.game = game
	title.stage = stage
	glass.visible = true
	hud.visible = true
	game.attract(true)
	# whatever is behind the table should be there when the lights go on, unless it takes all night
	stage.world.tall = World.is_tall(get_viewport().get_visible_rect().size)
	var since := Time.get_ticks_msec()
	while Plates.OF.has(game.level) and not Plates.have(game.level, stage.world.tall) and Time.get_ticks_msec() - since < 4000 and DisplayServer.get_name() != "headless":
		Plates.keep(stage.world.near(), stage.world.tall)
		await get_tree().process_frame
	title.boot = 1.0
	up = true
	if not args.has("test"): gov = Governor.new(get_viewport(), OS.has_feature("web"))
	if args.has("auto"): game.auto = true
	if args.has("level"): game.start(int(args.level))
	if args.has("seed"): game.rng.seed = int(args.seed)
	if _page != null: _page.ready()


func _process(delta: float) -> void:
	if up and gov != null: gov.frame(delta)
	delta = minf(delta, 0.1)
	if not up:
		title.update(delta)
		return
	_place()
	if not paused:
		game.update(delta)
		stage.beat = snd.pulse() * 0.65        # it nods along; it does not throb
		var at := game.focus()
		stage.update(delta, at, not game.sim.balls.is_empty())
		glass.update(delta)
	snd.update(delta)
	hud.update(delta)
	title.goal = 1.0 if game.st == Game.St.ATTRACT else 0.0
	var f := game.focus()
	var from := title.hover if title.hover.x >= 0.0 and title.hover != Vector2.ZERO else stage.rig.cam.unproject_position(Geo.w3(f))
	title.look = ((from - Vector2(title.size.x * 0.5, title.size.y * 0.36)) / (title.size * 0.35)).limit_length(1.0)
	title.update(delta)


func _place() -> void:
	var s := get_viewport().get_visible_rect().size
	if s == _size: return
	_size = s
	if gov != null: gov.apply()
	var tall := s.x / s.y < 0.8
	var h := s.y * (0.118 if not tall else 0.112)
	var w := Display.width_for(h)
	# on a phone the glass shares its row with the pause button
	var room := s.x * 0.96 if not tall else s.x - Hud.pause_size(s) * 1.5 - 12.0
	if w > room:
		h *= room / w
		w = room
	# centred over the arch rather than over the window
	stage.rig.fit(s)
	stage.rig.cam.transform = stage.rig.base
	var cx := stage.rig.cam.unproject_position(Geo.w3(Vector2(0.45, 24.0))).x
	cx = clampf(cx, w * 0.5 + 4.0, s.x - w * 0.5 - 4.0)
	if tall: cx = minf(cx, 6.0 + room - w * 0.5)
	glass.place(Rect2(cx - w * 0.5, s.y * (0.014 if not tall else 0.03), w, h))


# ------------------------------------------------------------------------- hands
func _unhandled_input(e: InputEvent) -> void:
	if not up: return
	if e is InputEventKey:
		if not e.echo: _key(e)
	elif e is InputEventMouseMotion:
		title.hover = e.position
		hud.hover = e.position
	elif e is InputEventMouseButton:
		if e.device == InputEvent.DEVICE_ID_EMULATION: return
		_mouse(e)
	elif e is InputEventScreenTouch:
		_touch(e)
	elif e is InputEventScreenDrag:
		_swipe(e)
	elif e is InputEventJoypadButton:
		_pad(e)
	elif e is InputEventJoypadMotion:
		_stick(e)


func _key(e: InputEventKey) -> void:
	var k := e.physical_keycode if e.physical_keycode != 0 else e.keycode
	var on := e.pressed
	var g := game
	if on and k == KEY_M: _act("mute"); return
	if on and (k == KEY_F or k == KEY_F11) and _page == null:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if on and k == KEY_ESCAPE or (on and k == KEY_P and g.st != Game.St.NAME):
		if g.st != Game.St.ATTRACT: _act("resume" if paused else "pause")
		return
	if paused:
		if on and k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: _act("resume")
		if on and k == KEY_R: _act("again")
		if on and k == KEY_T: _act("title")
		return
	var is_left := k in [KEY_LEFT, KEY_Z, KEY_A] or (k == KEY_SHIFT and e.location != KEY_LOCATION_RIGHT)
	var is_right := k in [KEY_RIGHT, KEY_SLASH, KEY_D, KEY_APOSTROPHE] or (k == KEY_SHIFT and e.location == KEY_LOCATION_RIGHT)
	var is_go := k in [KEY_SPACE, KEY_DOWN, KEY_ENTER, KEY_KP_ENTER, KEY_S]
	if not on:
		# letting go counts wherever you are, so nothing is ever left held down
		if is_left: g.left = false
		elif is_right: g.right = false
		elif is_go: g.pull = false
		return
	if g.st == Game.St.NAME:
		if k == KEY_LEFT: g.name_move(-1)
		elif k == KEY_RIGHT: g.name_move(1)
		elif k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_DOWN]: g.name_next()
		elif k == KEY_BACKSPACE: g.name_back()
		elif e.unicode > 0: g.name_type(char(e.unicode))
		return
	if g.st == Game.St.ATTRACT:
		if is_left: g.title_pick(-1)
		elif is_right: g.title_pick(1)
		elif is_go:
			_act("start")
			g.pull = true          # still holding it? Then you are already holding the plunger
		elif k in PICK: _act("hour%d" % PICK.find(k))
		return
	if is_left: g.left = true
	elif is_right: g.right = true
	elif is_go: g.pull = true
	elif k in [KEY_UP, KEY_W]: g.nudge(g.rng.randf_range(-0.35, 0.35))
	elif k == KEY_Q: g.nudge(1.0)
	elif k == KEY_E: g.nudge(-1.0)


func _act(what: String) -> void:
	match what:
		"start":
			title.goal = 0.0
			hud.help = 1.0
			game.start(game.level)
		"prev": game.title_pick(-1)
		"next": game.title_pick(1)
		"mute":
			snd.set_muted(not snd.muted)
			store.muted = snd.muted
			store.save()
		"pause":
			paused = true
			hud.paused = true
			for n in Sound.LOOPS: snd.loop(n, 0.0)
			snd.pause(true)
			game.left = false; game.right = false; game.pull = false
			game.let_down()
		"resume": _unpause()
		"again":
			_unpause()
			game.start(game.start_level)
		"title":
			_unpause()
			game.attract()
		"name-": game.name_move(-1)
		"name+": game.name_move(1)
		"name>": game.name_next()
		_:
			if what.begins_with("hour"):
				game.title_pick(int(what.substr(4)) - game.level)


func _unpause() -> void:
	paused = false
	hud.paused = false
	snd.pause(false)


## is a press on the table a hand on the plunger, rather than on a flipper?
func _at_plunger() -> bool:
	return game.st in [Game.St.PLUNGE, Game.St.BONUS, Game.St.OVER]


func _mouse(e: InputEventMouseButton) -> void:
	title.hover = e.position
	hud.hover = e.position
	if not e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			game.left = false
			game.pull = false
		elif e.button_index == MOUSE_BUTTON_RIGHT: game.right = false
		return
	if e.button_index == MOUSE_BUTTON_LEFT:
		var b := title.pressed(e.position) if game.st == Game.St.ATTRACT else hud.pressed(e.position)
		if b != "":
			_act("resume" if b == "pause" and paused else b)
			if b == "start": game.pull = true
			return
	if paused or game.st == Game.St.ATTRACT or game.st == Game.St.NAME: return
	if e.button_index == MOUSE_BUTTON_LEFT:
		if _at_plunger(): game.pull = true
		else: game.left = true
	elif e.button_index == MOUSE_BUTTON_RIGHT:
		game.right = true


func _touch(e: InputEventScreenTouch) -> void:
	hud.touch = true
	title.hover = Vector2(-1, -1)
	hud.hover = Vector2(-1, -1)
	if e.pressed:
		var b := title.pressed(e.position) if game.st == Game.St.ATTRACT else hud.pressed(e.position)
		if b != "":
			_act("resume" if b == "pause" and paused else b)
			if b != "start": return
			_fingers[e.index] = "pull"
		else:
			if paused or game.st == Game.St.ATTRACT or game.st == Game.St.NAME: return
			_down[e.index] = [e.position, Time.get_ticks_msec()]
			_fingers[e.index] = "pull" if _at_plunger() else ("left" if e.position.x < _size.x * 0.5 else "right")
	else:
		_fingers.erase(e.index)
		_down.erase(e.index)
	var v := _fingers.values()
	game.left = "left" in v
	game.right = "right" in v
	game.pull = "pull" in v


## a quick flick upward shoves the machine
func _swipe(e: InputEventScreenDrag) -> void:
	if not _down.has(e.index) or paused or game.st != Game.St.PLAY: return
	var go: Vector2 = e.position - _down[e.index][0]
	if Time.get_ticks_msec() - int(_down[e.index][1]) > 320:
		_down.erase(e.index)
	elif go.y < -minf(_size.x, _size.y) * 0.13:
		_down.erase(e.index)
		game.nudge(clampf(go.x / -go.y, -1.0, 1.0))


## The shoulders flip, A pulls the plunger, Y shoves the machine, and nothing else on the gamepad does anything
## to the table. The cross and START are for the title, the names and the pause.
func _means(pad: int, b: int) -> String:
	if _page != null and not Input.is_joy_known(pad):
		# The browser does not know this one either, so all there is to go by is numbers. There are two usual ways
		# to count: the one with room for a C and a Z between the letters goes up to fifteen or more
		var it: JavaScriptObject = _page.pad(pad)
		if it != null and int(it.buttons.length) >= 15:
			return {0: "go", 4: "tilt", 6: "left", 7: "right", 8: "left", 9: "right", 11: "start"}.get(b, "")
		return {0: "go", 1: "go", 2: "go", 3: "tilt", 4: "left", 5: "right", 6: "left", 7: "right", 9: "start"}.get(b, "")
	match b:
		JOY_BUTTON_LEFT_SHOULDER: return "left"
		JOY_BUTTON_RIGHT_SHOULDER: return "right"
		JOY_BUTTON_DPAD_LEFT: return "prev"
		JOY_BUTTON_DPAD_RIGHT: return "next"
		JOY_BUTTON_START: return "start"
		JOY_BUTTON_A: return "go"
		JOY_BUTTON_Y: return "tilt"
		# Nintendo prints A where the others have B, and Y where they have X
		JOY_BUTTON_B: return "go" if _nintendo(pad) else ""
		JOY_BUTTON_X: return "tilt" if _nintendo(pad) else ""
	return ""


func _nintendo(pad: int) -> bool:
	var nm := Input.get_joy_name(pad)
	if _page != null:                      # to the engine every gamepad in a browser has the same name
		var it: JavaScriptObject = _page.pad(pad)
		if it != null: nm = str(it.id)
	nm = nm.to_lower()
	return ["nintendo", "switch", "joy-con", "pro controller", "057e"].any(func(s: String) -> bool: return s in nm)


func _pad(e: InputEventJoypadButton) -> void:
	_do(_means(e.device, e.button_index), e.pressed)


func _do(what: String, on: bool) -> void:
	var g := game
	if not on:
		match what:
			"left": g.left = false
			"right": g.right = false
			"go": g.pull = false
		return
	if what == "start":
		if g.st == Game.St.ATTRACT: _act("start")
		else: _act("resume" if paused else "pause")
		return
	if paused:
		if what == "go": _act("resume")
		return
	match g.st:
		Game.St.ATTRACT:
			match what:
				"left", "prev": g.title_pick(-1)
				"right", "next": g.title_pick(1)
				"go":
					_act("start")
					g.pull = true
		Game.St.NAME:
			match what:
				"left", "prev": g.name_move(-1)
				"right", "next": g.name_move(1)
				"go": g.name_next()
		_:
			match what:
				"left": g.left = true
				"right": g.right = true
				"go": g.pull = true
				"tilt": g.nudge(g.rng.randf_range(-0.4, 0.4))


## the triggers are the lower pair of shoulders
func _stick(e: InputEventJoypadMotion) -> void:
	if e.axis != JOY_AXIS_TRIGGER_LEFT and e.axis != JOY_AXIS_TRIGGER_RIGHT: return
	if _page != null and not Input.is_joy_known(e.device): return      # these numbers could be a stick
	var i := 0 if e.axis == JOY_AXIS_TRIGGER_LEFT else 1
	var on := e.axis_value > 0.35
	if on == _axis[i]: return
	_axis[i] = on
	_do("left" if i == 0 else "right", on)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and up and not args.has("test"):
		game.left = false; game.right = false; game.pull = false
		_fingers.clear()
		if game.st in [Game.St.PLAY, Game.St.PLUNGE] and not paused and not game.auto: _act("pause")
