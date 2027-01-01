class_name Stage
extends Node3D
## The table, the room around it and the light on both.
##
## It knows how to look like any hour of the night and how to turn from one into
## the next. It knows nothing about rules or points.

signal turned(level: int)
signal dropped(how_hard: float)              # what was standing on the floor that went

const C := Layout.FIELD_C
const FAR := 100.0
# how far the colour has come back out from under the tower, by how many floors are standing
const RING: Array[float] = [40.0, 21.5, 16.5, 12.5, 9.0, 6.0, 3.3, -0.4]

var lay: Layout
var sim: Sim
var growth: Growth                           # how much of the machine there is yet
var lamps: Lamps
var view: TableView
var face: Face
var mouth: Mouth
var third: ThirdEye                          # on the forehead. Do not believe everything it shows you
var yes: YesMan                              # somebody who gets in the way
var gun: Gaze                                # the right eye, when it has got something in it
var eye_on := Vector2.INF                    # and then it does not look at the ball
var hatches: Hatches                         # doors in the floor
var palm: Palm                               # somebody who gives everything away
var rings: Rings                             # round the flower, and whatever they are carrying
var signs: Array = []                        # arrows in the air: [node, material, power, goal, position]
var genuine := -1                            # one of them is there. The others only look like it
var isle: Isle                               # a piece of ground that has come loose
var tower: ToyTower                          # and in one hour this stands in front of all of it
var rig: CameraRig
var world: World
var props: PropSet
var around: WorldProps
var level := 0
var beat := 0.0
var beacons: Array = []                 # [node, material, power, goal, position]
var moons: Array = []                   # [node, material, scale, goal]
var flights: Flights
var dark := 0.0                         # the storm's tide, 0..1
var storm_flash := 0.0
# things that are wrong with what it sees, 0 .. 1. The dark hours set these
var swim := 0.0                         # the engraving will not keep still
var stray := 0.0                        # its eyes wander off
var ghost := 0.0                        # there is a second ball, and it is not there
var fault := 0.0                        # strips of the table are not where they should be
var love := 0.0                         # it only has eyes for you
var bored := 0.0                        # it has everything, and the colour is going out of it
var late := 0.0                         # how much of the day has gone by, in VANITY
var heel := 0.0                         # the whole table leans over like a ship, this far
var spin := 0.0                         # how fast three pieces of the flower ought to turn, and which way round
var _heel := 0.0
var _round := 0.0                       # how far round they are
var _whither := 1.0
var far := 0.0                          # it has turned round, and home is a long way off
var _far := 0.0
var _ails := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _gold := 0.0                             # how much of it was gold a moment ago
var _hot := 0.0                              # and whether that is still running
var _seen := Vector2.ZERO               # how late and how bored the colours were mixed for
var _belt := 0.0                        # how much of the floor runs
var _ran := 0.0                         # and how far it has
var held := 0.0                         # how much of BABEL the tower has got hold of
var _ring := FAR
var _warm := 0.0                        # the edge of that is hot while it moves
var _ghost: MeshInstance3D
var _ghost_mat: ShaderMaterial

var _sets: Array[PropSet] = []
var _rounds: Array[WorldProps] = []
var _old_props: PropSet
var _old_around: WorldProps
var _wipe := Vector4(C.x, C.y, FAR, 0.0)
var _turning := false
var _next := 0
var _t := 0.0


func setup() -> void:
	lay = Layout.new()
	sim = Sim.new(lay)
	growth = Growth.new(sim)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.008, 0.016)
	# It changes nothing, but now every shader is made for a picture that is finished afterwards.
	# Otherwise all of them would have to be made again when the Governor draws a smaller one
	e.adjustment_enabled = true
	we.environment = e
	add_child(we)
	lamps = Lamps.new()
	add_child(lamps)
	lamps.setup(lay)
	view = TableView.new()
	add_child(view)
	view.setup(lay, sim, lamps, growth)
	face = Face.new()
	add_child(face)
	mouth = Mouth.new()
	add_child(mouth)
	mouth.setup(view.mat_field)
	third = ThirdEye.new()
	add_child(third)
	third.setup(lay, face.mat_line, view.mat_metal, view.mat_shell)
	tower = ToyTower.new()
	add_child(tower)
	tower.changed.connect(func(n: int) -> void:
		for k in range(1, ToyTower.FLOORS + 1): sim.set_tag("tower%d" % k, k == n))
	yes = YesMan.new()
	add_child(yes)
	yes.setup(sim)
	isle = Isle.new()
	add_child(isle)
	isle.setup(sim, view)
	rig = CameraRig.new()
	add_child(rig)
	world = World.new()
	add_child(world)
	world.setup()
	gun = Gaze.new()
	add_child(gun)
	gun.setup(view.mat_metal, face.mat_line)
	hatches = Hatches.new()
	add_child(hatches)
	hatches.setup(view.mat_field)
	palm = Palm.new()
	add_child(palm)
	palm.setup(view)
	rings = Rings.new()
	add_child(rings)
	rings.setup(view)
	_beacons()
	_moons()
	_signs()
	flights = Flights.new()
	add_child(flights)
	var sm := SphereMesh.new()
	sm.radius = Layout.BALL_R
	sm.height = Layout.BALL_R * 2.0
	_ghost_mat = Mats.make("ghost")
	_ghost = MeshInstance3D.new()
	_ghost.mesh = sm
	_ghost.material_override = _ghost_mat
	_ghost.visible = false
	add_child(_ghost)


## well again
func calm() -> void:
	hatches.calm()
	palm.calm()
	rings.calm()
	gun.goal = 0.0
	eye_on = Vector2.INF
	sign_at([], -1)
	swim = 0.0; stray = 0.0; ghost = 0.0; fault = 0.0; love = 0.0; bored = 0.0; late = 0.0; far = 0.0
	heel = 0.0; spin = 0.0


## Everything a level needs is built once, up front, so that turning into it
## later never makes the ball stutter.
func build(l: int) -> void:
	var p := PropSet.new()
	add_child(p)
	p.setup(l)
	_sets.append(p)
	var a := WorldProps.of(l)
	add_child(a)
	a.setup(l)
	_rounds.append(a)
	_park(p, a)


func _park(p: PropSet, a: WorldProps) -> void:
	p.grow = 0.0
	p.grow_goal = 0.0
	p.visible = false
	a.grow = 0.0
	a.grow_goal = 0.0
	a.visible = false


## the shader compiler wants to have seen each thing once before we need it
func rehearse(l: int) -> void:
	for i in _sets.size():
		_sets[i].visible = i == l
		_rounds[i].visible = i == l
		if i == l:
			_sets[i].grow = 1.0; _sets[i].grow_goal = 1.0
			_rounds[i].grow = 1.0; _rounds[i].grow_goal = 1.0
			_sets[i].kick.fill(1.0)              # then the lightning is sure to strike
			_sets[i].update(0.016, 0.0, Vector2.ZERO)
			_sets[i].kick.fill(0.0)
			_rounds[i].update(0.016, 0.0)
	world.set_level(0, l)
	# and the sky that is painted, for as long as the photographs of it are on their way
	Plates.dry = false
	world.set_level(1, l)
	Plates.dry = true
	_ghost.visible = l == Levels.HALLUCINATION
	if l == Levels.BABEL:
		tower.build(ToyTower.FLOORS, 0.0)
		for i in 9: tower.update(0.05)
		tower.knock(Vector2.ZERO)
	elif tower.busy(): tower.clear()
	if l == Levels.SYCOPHANCY:
		yes.arrive()
		for i in 40: yes.update(0.05)
	elif yes.visible: yes.clear()
	# whatever grows is there, and what only comes now and then comes now
	growth.be(l, 1, true)
	for k in 4: hatches.open[k] = 0.6 if l == Levels.HALLUCINATION else 0.0
	for k in signs.size():
		signs[k][2] = 1.0 if l == Levels.HALLUCINATION else 0.0
		signs[k][4] = Vector2(1.5 * k - 3.0, 9.0)
	isle.up = 1.0 if l == Levels.DREAM else 0.0
	gun.loaded = 1.0 if l == Levels.DAWN else 0.0
	palm.up = 1.0 if l == Levels.ABUNDANCE else 0.0
	rings.up = 1.0 if l == Levels.WANDER else 0.0
	moons[0][2] = 1.0
	if _rounds[l] is Cosmos: (_rounds[l] as Cosmos).parade()
	flights.seeds(lay.field_pos, 1, Vector3(0, 2, 0), Color.WHITE, Color.WHITE)


## the colours of a level, as they are just now
func look(l: int) -> Dictionary:
	return Levels.look(l, _ails[6], _ails[5], held if l == level else 0.0)


## in VANITY the light changes while you play
func _hours_pass() -> void:
	var now := Vector2(_ails[6], _ails[5])
	if now.distance_to(_seen) < 0.004: return
	_seen = now
	if level == Levels.VANITY:
		_palette(0, look(level))
		if not _turning:
			_palette(1, look(level))
			_lamp_colours(level)
	elif _turning and _next == Levels.VANITY: _palette(1, look(_next))


func _palette(slot: int, L: Dictionary) -> void:
	for k: Array in [["base", "base"], ["deep", "deep"], ["line", "ink"], ["a", "a"], ["b", "b"], ["sky", "sky"], ["env", "env"]]:
		RenderingServer.global_shader_parameter_set("p_%s%d" % [k[0], slot], L[k[1]])


func _lamp_colours(l: int) -> void:
	var L := look(l)
	lamps.pal_a = L.a; lamps.pal_b = L.b; lamps.pal_c = L.c
	lamps.ball_power = L.get("ball", 1.0)


## be this level, now
func show_level(l: int) -> void:
	for i in _sets.size():
		if i != l: _park(_sets[i], _rounds[i])
	level = l
	_next = l
	_turning = false
	props = _sets[l]
	around = _rounds[l]
	props.visible = true
	props.grow = 1.0
	props.grow_goal = 1.0
	around.visible = true
	around.grow = 1.0
	around.grow_goal = 1.0
	if l == Levels.BABEL: around.begin()
	else:
		around.finished()
		tower.clear()
	if l != Levels.SYCOPHANCY: yes.clear()
	_ring = FAR
	held = 0.0
	_rest(l)
	_lamp_colours(l)
	world.set_level(0, l)
	world.set_level(1, -1)
	_wipe = Vector4(C.x, C.y, FAR, 0.0)
	_awake(l)


## its colours, everywhere. BABEL has two sets of them, and a ring in between
func _rest(l: int) -> void:
	var D := look(l)
	if l == Levels.BABEL:
		D = Levels.DATA[l]
		_palette(0, Levels.HELD)
	else: _palette(0, D)
	_palette(1, D)
	view.set_motif(TableView.COMPANY if l == Levels.BABEL else int(D.motif), D.motif)


## become the next one, from the middle of the sunflower outward
func turn_to(l: int) -> void:
	if _turning:
		_settle()
	if l == level:
		return
	_next = l
	_turning = true
	_old_props = props
	_old_around = around
	_old_props.grow_goal = 0.0
	_old_around.grow_goal = 0.0
	# whichever way it went in BABEL, that is what the next one has to deal with
	var taken := level == Levels.BABEL and _ring < 9.0
	_palette(0, Levels.HELD if taken else (Levels.DATA[level] if level == Levels.BABEL else look(level)))
	_palette(1, Levels.DATA[l] if l == Levels.BABEL else look(l))
	view.set_motif(TableView.COMPANY if taken else int(Levels.DATA[level].motif), Levels.DATA[l].motif)
	world.held = 1.0 if taken else 0.0
	if level == Levels.BABEL: tower.leave()
	yes.leave()
	world.set_level(1, l)
	_wipe = Vector4(C.x, C.y, -0.3, 1.0)


func _settle() -> void:
	if not _turning:
		return
	_turning = false
	level = _next
	if level != Levels.VANITY:
		_ails[5] = 0.0
		_ails[6] = 0.0
	_far = 0.0
	_swap_props()
	# everything from any other hour goes, even if this one was overtaken on the way in
	for i in _sets.size():
		if i != level: _park(_sets[i], _rounds[i])
	_ring = FAR
	held = 0.0
	_rest(level)
	_lamp_colours(level)                 # the ring may not have got that far
	world.settle()
	_wipe = Vector4(C.x, C.y, FAR, 0.0)
	turned.emit(level)


func _swap_props() -> void:
	if props == _sets[_next]:
		return
	props = _sets[_next]
	around = _rounds[_next]
	props.visible = true
	props.grow = 0.0
	props.grow_goal = 1.0
	props.energy = PackedFloat32Array([0.3, 0.3, 0.3])
	around.visible = true
	around.grow = 0.0
	around.grow_goal = 1.0
	around.begin()
	_awake(_next)


## its petals open a little further every hour, and once it is day they stay open
func _awake(l: int) -> void:
	var u := minf(l / float(Levels.DAWN), 1.0)
	face.bloom_goal = 0.25 + 0.96 * u
	face.wake_goal = 0.1 + 0.84 * u


## Whatever the tower has got hold of is grey. The colour comes back out from under it, and
## that is a ring, like everything that happens to this machine
func _hold(delta: float) -> void:
	var goal := RING[tower.floors]
	var was := _ring
	if _ring > 60.0 and goal < 40.0: _ring = 40.0
	_ring = move_toward(_ring, goal, delta * maxf(2.6, absf(goal - _ring) * 2.6))
	_warm = move_toward(_warm, 1.0 if absf(_ring - was) > 0.012 else 0.22, delta * 3.0)
	var T := Layout.TOWER
	_wipe = Vector4(T.x, T.y, _ring if _ring < 39.9 else FAR, _warm)
	var h := move_toward(held, tower.floors / float(ToyTower.FLOORS), delta * 1.1)
	if absf(h - held) > 0.0001:
		held = h
		_lamp_colours(level)


## In BABEL the floor runs, and everything on it ends up at the tower. It slows down with
## every floor that goes, and stands still when there is nothing left to feed
func _belts(delta: float) -> void:
	var there := level == Levels.BABEL and not _turning and tower.standing > 0.0
	_belt = move_toward(_belt, 1.0 if there else 0.0, delta * (0.8 if there else 1.4))
	var pull := smoothstep(0.0, 0.75, tower.floors / float(ToyTower.FLOORS)) if there and _belt >= 1.0 else 0.0
	sim.belt = move_toward(sim.belt, pull, delta * 0.9)
	_ran += sim.belt * Sim.BELT_SPEED * delta
	view.mat_field.set_shader_parameter("belts", Vector4(smoothstep(0.0, 1.0, _belt), fposmod(_ran, 98.0 * 0.115), sim.belt, 0.0))


## Three discs in the flower. They stop where the flower is whole again
func _discs(delta: float) -> void:
	var want := spin if growth.has(Growth.DISCS) else 0.0
	sim.whirl = move_toward(sim.whirl, want, delta * (12.0 if want != 0.0 else 6.0))
	if absf(sim.whirl) > 0.1: _whither = signf(sim.whirl)
	_round = fposmod(_round + sim.whirl * delta, TAU)
	if want == 0.0 and absf(sim.whirl) < 2.2:
		sim.whirl = 0.0
		_round = fposmod(_round + _whither * minf(fposmod(-_round * _whither, TAU) * 2.6, 2.2) * delta, TAU)
	view.mat_field.set_shader_parameter("whirl", Vector4(_round, growth.at[Growth.DISCS], absf(sim.whirl) * 0.026, _whither))
	# and the ship they are on. What stays level is the horizon
	_heel = lerpf(_heel, 0.0 if rig.still else heel, 1.0 - exp(-delta * 5.0))
	rig.roll = _heel * 0.42
	world.roll = -_heel * 0.95


func turning() -> bool:
	return _turning


# ------------------------------------------------------------------- the pointers
func _beacons() -> void:
	var g := Geo.new()
	var n := 28
	var h := 3.4
	for j in 2:
		for i in n + 1:
			var a := TAU * i / n
			var d := Vector3(cos(a), 0, sin(a))
			g.vert(d * (0.46 if j == 0 else 0.62) + Vector3(0, h * j, 0), d, Vector2(float(i) / n, j))
	for i in n:
		g.quad(i, i + 1, n + 1 + i + 1, n + 1 + i)
	var mesh := g.commit()
	for k in 6:
		var m := Mats.make("beacon", {"seed": k * 0.37})
		m.render_priority = 8
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		beacons.append([mi, m, 0.0, 0.0, Vector2.ZERO])


func _signs() -> void:
	var g := Geo.new()
	var arrow := PackedVector2Array([Vector2(0.0, -0.52), Vector2(0.47, -0.02), Vector2(0.17, -0.02), Vector2(0.17, 0.50), Vector2(-0.17, 0.50), Vector2(-0.17, -0.02), Vector2(-0.47, -0.02)])
	g.slab(arrow, 0.0, 0.085, 0.030)
	var half := g.commit()
	for k in 3:
		var m := Mats.make("sign", {"seed": k * 3.1})
		var n := Node3D.new()
		n.visible = false
		for s in 2:
			# the back of it is the front of it
			var mi := MeshInstance3D.new()
			mi.mesh = half
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.rotation = Vector3(PI * 0.5, PI * s, 0.0)
			n.add_child(mi)
		add_child(n)
		signs.append([n, m, 0.0, 0.0, Vector2.ZERO])


## where arrows should hang, how untrue each of them is, and which one is not
func sign_at(spots: Array, real: int, lies := []) -> void:
	genuine = real
	for k in signs.size():
		var s: Array = signs[k]
		if k < spots.size() and spots[k] != Vector2.INF:
			if s[4] != spots[k] and s[2] > 0.02: s[3] = 0.0            # gone first, and there afterwards
			else:
				s[4] = spots[k]
				s[3] = 1.0
				s[1].set_shader_parameter("fake", lies[k] if k < lies.size() else 0.0)
		else: s[3] = 0.0


## where columns of light should stand: an array of table positions, and how untrue each of them is
func point_at(spots: Array, lies := []) -> void:
	for k in beacons.size():
		var b: Array = beacons[k]
		var here: Vector2 = b[4]
		if k < spots.size() and spots[k] != Vector2.INF:
			if here != spots[k] and b[2] > 0.02:
				b[3] = 0.0           # fade out first, then move
			else:
				b[4] = spots[k]
				b[3] = 1.0
				b[1].set_shader_parameter("fake", lies[k] if k < lies.size() else 0.0)
		else:
			b[3] = 0.0


func _moons() -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.36
	sm.height = 0.72
	sm.radial_segments = 28
	sm.rings = 14
	for k in 8:
		# one whole month: a sliver, half, full, and back again
		var m := Mats.make("moon", {"phase": 1.0 - absf(k - 4) / 4.0, "wane": 1.0 if k > 4 else 0.0, "seed": k * 1.7})
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		moons.append([mi, m, 0.0, 0.0])


# ------------------------------------------------------------------------ frame
func update(delta: float, look: Vector2, has_ball: bool) -> void:
	_t += delta
	if _turning:
		var was := _wipe.z
		_wipe.z += delta * (2.2 + maxf(_wipe.z, 0.0) * 1.9)
		_wipe.w = clampf(1.35 - _wipe.z * 0.022, 0.25, 1.0)
		if was < 3.4 and _wipe.z >= 3.4:
			_lamp_colours(_next)
		if was < 9.0 and _wipe.z >= 9.0:
			# the ring has reached the bumpers: the old props are gone, the new ones come up
			var op := _old_props
			_swap_props()
			_old_props = op
		if _wipe.z > 50.0:
			_settle()
	elif level == Levels.BABEL: _hold(delta)
	lamps.arms = move_toward(lamps.arms, 1.0 if level == Levels.BABEL and not _turning else 0.0, delta * 1.6)
	lamps.spiral = move_toward(lamps.spiral, 1.0 if level == Levels.WANDER and not _turning else 0.0, delta * 1.2)
	RenderingServer.global_shader_parameter_set("wipe", _wipe)
	var gold := growth.at[Growth.GOLD]
	_hot = move_toward(_hot, 1.0 if gold > _gold else 0.0, delta * 2.0)          # it only runs while there is more of it coming
	_gold = gold
	RenderingServer.global_shader_parameter_set("gilt", Vector3(gold, _ails[5] if level == Levels.VANITY else 0.0, _hot))
	storm_flash = maxf(storm_flash - delta * 3.2, 0.0)
	RenderingServer.global_shader_parameter_set("pulse", Vector4(beat, 0.0, mouth.voice, storm_flash * storm_flash * 0.6))
	view.mat_field.set_shader_parameter("dark", dark)
	var want := [swim, stray, ghost, fault, love, bored, late]
	# whoever has asked for things to keep still gets the lies without the seasickness
	if rig.still: want = [0.0, stray, ghost, fault * 0.3, love, bored, late]
	world.gentle = rig.still
	if rig.still and around is Cosmos: (around as Cosmos).rush = minf((around as Cosmos).rush, 1.0)
	for i in 7: _ails[i] = move_toward(_ails[i], want[i], delta * [0.6, 0.6, 2.5, 1.2, 0.5, 0.7, 0.14][i])
	_hours_pass()
	world.bored = _ails[5]
	world.late = _ails[6]
	around.late = _ails[6]
	around.bored = _ails[5]
	_far = move_toward(_far, far, delta * 0.22)
	world.far = _far
	around.far = _far
	view.mat_field.set_shader_parameter("swim", _ails[0])
	view.mat_field.set_shader_parameter("fault", _ails[3])
	face.stray = _ails[1]
	face.love = _ails[4]
	_ghost.visible = _ails[2] > 0.01 and not sim.balls.is_empty()
	if _ghost.visible:
		# the same ball, on the other side of a mirror that is not there either
		var b := sim.balls[0]
		_ghost.position = Geo.w3(Vector2(clampf(-b.p.x, -4.9, 4.9), b.p.y), b.z + Layout.BALL_R)
		_ghost_mat.set_shader_parameter("power", _ails[2] * (0.8 + 0.2 * sin(_t * 19.0)))
	lamps.beat = beat
	growth.update(delta)
	view.works.opened = smoothstep(0.0, 1.0, growth.at[Growth.EARS])
	view.works.crossed = growth.at[Growth.POINTS]
	view.works.tubed = growth.at[Growth.TUBE]
	view.update(delta)
	face.look_at = look if eye_on == Vector2.INF else eye_on
	for i in 2: face.brow_goal[i] = 1.0 if sim.flippers[i].pressed else 0.0
	face.update(delta, beat)
	third.gone = clampf(tower.standing, 0.0, 1.0)
	third.grown = growth.at[Growth.NOSE]
	mouth.grown = growth.at[Growth.MOUTH]
	mouth.gone = third.gone
	mouth.door = palm.door
	mouth.near = 0.0
	if mouth.goal > 0.0:
		for b in sim.balls:
			if b.mode == Sim.Mode.FREE: mouth.near = maxf(mouth.near, 1.0 - clampf((b.p.distance_to(Layout.MOUTH) - 0.7) / 1.9, 0.0, 1.0))
	mouth.update(delta)
	third.update(delta, beat, look, face.wake)
	isle.grown = growth.at[Growth.ISLAND]
	isle.update(delta)
	# whatever hangs over the table takes the light away from it
	view.mat_field.set_shader_parameter("isle", Vector4(isle.position.x, -isle.position.z, 2.75 * isle.scale.x, smoothstep(0.1, 0.9, isle.up)))
	yes.look = Vector2(look.x, look.y)
	yes.update(delta)
	view.mat_field.set_shader_parameter("slide", Vector4(sim.mover.p.x, sim.mover.p.y, 0.44 * smoothstep(0.0, 0.3, yes.standing) if yes.standing < 1.0 else 0.44, yes.slot))
	_belts(delta)
	_discs(delta)
	var thud := tower.update(delta)
	if thud > 0.0:
		rig.shake = maxf(rig.shake, 0.42 * thud)
		dropped.emit(thud)
	view.mat_field.set_shader_parameter("tower", Vector4(Layout.TOWER.x, Layout.TOWER.y, Layout.TOWER_R[mini(ceili(tower.standing), ToyTower.FLOORS)] * minf(tower.standing, 1.0), tower.standing * ToyTower.H))
	for p: PropSet in ([props, _old_props] if _old_props != null and _old_props != props else [props]):
		p.down = asin(clampf(rig.cam.global_basis.z.y, -1.0, 1.0))
		p.update(delta, beat, look)
		if p.grow <= 0.0 and p.grow_goal <= 0.0: p.visible = false
	for a: WorldProps in ([around, _old_around] if _old_around != null and _old_around != around else [around]):
		a.look_at = look
		a.thin = 1.0 if rig.pitch > 50.0 else 0.0
		a.wide = world.asp
		if a is Cosmos: a.lean = asin(clampf(rig.cam.global_basis.z.y, -1.0, 1.0))
		a.away = lerpf(a.away, 0.0 if rig.seat == CameraRig.Seat.PLAY else 1.0, 1.0 - exp(-delta * 3.0))
		a.update(delta, beat)
		if a.grow <= 0.0 and a.grow_goal <= 0.0: a.visible = false
	for b: Array in beacons:
		b[2] = move_toward(b[2], b[3], delta * 4.5)
		var mi: MeshInstance3D = b[0]
		mi.visible = b[2] > 0.01
		if mi.visible:
			mi.position = Geo.w3(b[4], 0.02)
			b[1].set_shader_parameter("power", b[2] * (0.85 + 0.25 * beat))
	hatches.update(delta)
	palm.grown = growth.at[Growth.GIVER]
	palm.lip = mouth.open
	palm.update(delta)
	gun.grown = growth.at[Growth.CANNON]
	var by_day := level >= Levels.DAWN and level <= Levels.VANITY
	gun.hot = lamps.pal_b if by_day else lamps.pal_c
	gun.cold = lamps.pal_c if by_day else lamps.pal_b
	gun.update(delta, rig.cam)
	rings.grown = growth.at[Growth.RINGS]
	rings.ice = lamps.pal_c if by_day else lamps.pal_b
	rings.update(delta, rig.cam)
	view.mat_field.set_shader_parameter("sawn", growth.at[Growth.TRAPS])
	for i in 2: view.flat[i] = 1.0 if sim.folded[i] else 0.0
	var real := Vector4.ZERO
	for k in signs.size():
		var s: Array = signs[k]
		s[2] = move_toward(s[2], s[3], delta * 5.0)
		var n: Node3D = s[0]
		n.visible = s[2] > 0.01
		if not n.visible: continue
		var round := _t * 1.7 + k * 1.1
		n.position = Geo.w3(s[4], 1.62 + 0.09 * sin(_t * 2.3 + k * 2.0))
		n.scale = Vector3.ONE * 1.18
		n.rotation.y = round
		s[1].set_shader_parameter("power", s[2])
		if k == genuine: real = Vector4(s[4].x, s[4].y, s[2], round)
	view.mat_field.set_shader_parameter("real", real)
	for m: Array in moons:
		m[2] = move_toward(m[2], m[3], delta * 2.6)
		var mi: MeshInstance3D = m[0]
		mi.visible = m[2] > 0.01
		mi.scale = Vector3.ONE * maxf(m[2], 0.01) * isle.scale.x
	lamps.update(delta)
	rig.update(delta, look, has_ball)
	flights.update(delta, rig.cam)
	world.floors = tower.standing
	world.guests = around as Photograph
	world.lean = rig.lean
	world.update(delta, rig.cam, _wipe if _turning else Vector4(C.x, C.y, -1.0, 0.0), _wipe if level == Levels.BABEL and not _turning else Vector4.ZERO)
