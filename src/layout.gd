class_name Layout
extends RefCounted
## The table, as geometry. Everything else (physics, meshes, printed art, lamps)
## reads its positions from here, so there is exactly one place where the
## machine's body is described.
##
## Units: the ball is 0.54 across. x runs right, y runs up-table (away from you).

const BALL_R := 0.27
const TOP_Y := 24.95
## the part of the world that is printed on and lit (shaders/common.gdshaderinc knows it too)
const MAP := Rect2(-8.55, -1.0, 18.0, 27.0)

# physics primitive shapes
enum Shape { SEG, ARC_IN, ARC_OUT, CIRCLE }
# surface materials
enum Mat { METAL, WOOD, RUBBER, TARGET, SLING, BUMPER, LID, GATE, KICK }

# switches: everything the ball can touch that the machine can feel
enum Sw {
	NONE,
	BUMPER_0, BUMPER_1, BUMPER_2,
	SLING_L, SLING_R,
	T_H, T_E, T_L1, T_L2, T_O,
	T_Y, T_O2, T_U,
	LANE_S, LANE_U, LANE_N,
	OUT_L, IN_L, IN_R, OUT_R,
	SPIN_L, SPIN_R,
	ORBIT_L, ORBIT_R, ORBIT_TOP,
	RAMP_L, RAMP_R, RAMP_L_DONE, RAMP_R_DONE,
	LID_L, LID_R, EYE_L, EYE_R,
	SHOOTER_EXIT, DRAIN, MOUTH,
	DOOR, EAR_IN, THOUGHT, EAR_OUT, LIFTED,
	KICK_L, KICK_R,
	THIRD, THIRD_BACK, THIRD_EYE,        # up the nose, down it again, and the eye on the forehead
	TOWER,
	BUD_L, BUD_R,                        # where there will be arms
	SAY,                                 # in the mouth
	TIP,                                 # the end of its nose, before there is all of it
	YES,                                 # somebody who agrees with you
	CROSSED,                             # over the head, and nearly down in the lane on the right
	HIRED,                               # the belts have brought another one
	MAGNET,                              # the flower has got hold of it, and lets go upwards
	STOOL,                               # a toadstool, on a table of its own
	OFF,                                 # over the edge of that,
	FALL,                                # through a door in the floor
	PALM,                                # into a hand
	RING,                                # the rails round the flower have taken it along
}

# the ways a ball can travel without touching the wood
enum Way { RAMP_L, RAMP_R, DOOR, EARS, LIFT, FORK, NOSE, BROW_L, BROW_R, CROSS, FEATHER_L, FEATHER_R, SHOT, SLING }

# lamps on the second row of the lamp texture (the first row is the 233-lamp field)
enum Lamp {
	ARROW_ORBIT_L, ARROW_RAMP_L, ARROW_FACE, ARROW_RAMP_R, ARROW_ORBIT_R, ARROW_HELLO, ARROW_YOU,
	H, E, L1, L2, O, Y, O2, U,
	S, T, A, Y2,
	SUN_S, SUN_U, SUN_N,
	KNOCK_1, KNOCK_2, KNOCK_3,
	HOUR_1, HOUR_2, HOUR_3, HOUR_4, HOUR_5, HOUR_6, HOUR_7, HOUR_8, HOUR_9, HOUR_10, HOUR_11, HOUR_12,
	X2, X3, X4, X5,
	NOT_YET,
	GEM_RAMP_L, GEM_RAMP_R, GEM_ORBIT_L, GEM_ORBIT_R,
	EYE_L, EYE_R,
	COUNT,
}

const FIELD_N := 233                     # a Fibonacci number; it is a sunflower
const FIELD_C := Vector2(0.0, 8.55)
# three pieces of the flower that can turn round (shaders/playfield.gdshader has them too)
const WHIRL: Array[Vector2] = [Vector2(0.0, 10.10), Vector2(-1.342, 7.775), Vector2(1.342, 7.775)]
const WHIRL_R := 1.15
const FIELD_R := 2.92
const GOLDEN := 2.399963229728653       # 137.50776 degrees

const EYES: Array[Vector2] = [Vector2(-1.0, 14.35), Vector2(1.0, 14.35)]
const BUMPERS: Array[Vector2] = [Vector2(-1.35, 18.4), Vector2(1.35, 18.4), Vector2(0.0, 17.35)]
const BUMPER_R := 0.55

const RAMP_TOP := 2.52             # how high the two big ramps go. The ball is 0.54
const THIRD := Vector3(0.0, 15.44, 1.66)    # where the ball is when it is looking the third eye in the eye
const TOWER := Vector2(0.0, 12.55)
const MOUTH := Vector2(0.0, 12.62)          # (shaders/common.gdshaderinc knows this too)
const MOUTH_HALF := Vector2(0.90, 0.36)     # wide open
const PALM := Vector2(0.0, 11.95)           # the round door in front of it, for the hand (the same)
const PALM_R := 0.50
const RING_R := 3.39                        # two rails round the flower, sunk into the wood
const RING_GAUGE := 0.185                   # each of them this far from the middle of the track
const BUDS: Array[Vector2] = [Vector2(-3.10, 14.10), Vector2(3.10, 14.10)]     # what the two ramps are before they are ramps
const BUD_R := 0.38
const TOWER_R: Array[float] = [0.0, 0.42, 0.55, 0.68, 0.81, 0.94, 1.07, 1.20]     # by how many floors it has

const FLIP_PIVOT := Vector2(2.12, 2.92)   # mirrored for the left one
const FLIP_LEN := 1.80
const FLIP_R0 := 0.30
const FLIP_R1 := 0.17
const FLIP_REST := -30.0
const FLIP_UP := 32.0

const HAND := Vector2(5.08, 8.80)  # and a third one, that throws across the table
const HAND_LEN := 1.45
const HAND_R0 := 0.22
const HAND_R1 := 0.13
const HAND_REST := -40.0
const HAND_UP := 20.0

const SLIDE_R := 3.72              # somebody runs along this, round the flower, and gets in the way
const YES_R := 0.46
const BELT_R := 4.0                # and later on the floor itself runs, from the slings up to the tower
const BELT_HALF := 0.37
const BELT_FROM := deg_to_rad(205.0)   # (on the left. The right one is its mirror)
const BELT_TO := deg_to_rad(107.0)

const PLUNGER_X := 5.82
const PLUNGER_Y := 6.9             # where the ball waits
const PULL := 2.5                  # and how far down the plunger can take it
const SERVE_Y := 8.0               # where a new ball comes up through the floor of the lane
const ATTIC_Y := 23.9              # where a ball is let go above the turning disc

# An island with a table of its own. Everything on it is measured from where it hangs while
# somebody is up there, and that is right over the flower
const ISLE_C := Vector2(0.0, 9.6)  # the middle of its round end
const ISLE_R := 2.35               # and how far it is from there to the wire
const ISLE_Z := 2.62               # as high as the ramps
const ISLE_OPEN := deg_to_rad(35.0)     # this far below level the wire stops, and two guides begin
const ISLE_FLIP := Vector2(1.02, 7.30)
const ISLE_LEN := 0.70
const ISLE_R0 := 0.17
const ISLE_R1 := 0.10
const ISLE_REST := -28.0
const ISLE_UP := 30.0
const ISLE_LOW := 6.58             # whoever is below this is not on it any more
const STOOL := Vector2(0.0, 10.70)
const STOOL_R := 0.33
const MAGNET_R := 1.30

## Doors in the floor: where they are, and half as large as. Two hang from their far end and two
## from the wall. The last one is small, lies between the flippers, and stands up instead
const DOOR_AT: Array[Vector2] = [Vector2(-4.75, 14.9), Vector2(4.75, 14.9), Vector2(-4.46, 10.0), Vector2(4.46, 10.2), Vector2(0.0, 1.92)]
const DOOR_HALF: Array[Vector2] = [Vector2(0.46, 0.52), Vector2(0.46, 0.52), Vector2(0.42, 1.50), Vector2(0.42, 1.05), Vector2(0.27, 0.26)]             # how much of the flower lifts

const C1 := Vector2(0.45, 19.2)
const R1 := 5.75
const C3 := Vector2(0.45, 20.1)
const R3 := 4.85

# three ways in. How far you pull decides how loudly you speak to it.
const DOOR_Y := 8.2                # a whisper falls back to here, and a side door takes it
const EAR_Y := 17.5                # an ordinary voice falls back to here, and goes in one ear
const EARS: Array[Vector2] = [Vector2(-6.8, 16.5), Vector2(7.7, 16.5)]    # and out of the other
const EAR_R := 1.2
const EAR_TILT := 0.56
const EAR_Z := -0.20
const EAR_DEEP := 0.46

# a shout goes over the top, where something is being turned over
const DISC_C := Vector2(0.0, 22.2)
const DISC_R := 1.28

# the screw that carries lost balls back up
const SCREW_X := -6.45
const SCREW_R := 0.40
const LIFT_X := -5.80
const LIFT_Y0 := 1.35
const LIFT_Y1 := 13.9
const SCREW_PITCH := 2.2
const LIFT_SPEED := 9.0

const KICK_X := 4.9                # the pistons that wait in the outlanes
const KICK_Y := 3.55

# where the walls have doors in them: from y, to y
const CHAIN := 22
const EAR_LAMPS := 9
const CROWN := 13
const FLAP_SIDE := Vector2(7.42, 8.36)
const FLAP_IN := Vector2(16.70, 17.74)
const FLAP_OUT := Vector2(16.70, 17.74)

const HELLO_X := -5.0
const HELLO_Y: Array[float] = [11.32, 10.66, 10.0, 9.34, 8.68]
const YOU_X := 5.0
const YOU_Y: Array[float] = [10.86, 10.2, 9.54]
const TARGET_HALF := 0.295

const SLING_A := Vector2(3.42, 6.55)
const SLING_B := Vector2(3.42, 4.95)
const SLING_C := Vector2(2.0, 4.05)

const UP_POST := Vector2(-1.52, 24.29)


## One collision primitive.
class Prim:
	var shape: int
	var mat: int
	var a: Vector2          # segment start / centre
	var b: Vector2          # segment end
	var r: float            # half thickness, or arc / circle radius
	var a0: float           # arc start angle
	var a1: float           # arc end angle
	var sw: int             # switch id reported on contact
	var on := true
	var e := -1.0               # restitution override
	var block := Vector2.ZERO   # one-way: the side it blocks from (zero = both)
	var tag := ""


class Sensor:
	var a: Vector2
	var b: Vector2
	var dir: Vector2        # only counts when moving this way (zero = any)
	var sw: int


class Rail:
	## how far along it a place is
	func find(p: Vector3, from: float, to: float) -> float:
		var best := int(from / step)
		for i in range(best, mini(int(to / step) + 1, pts.size())):
			if pts[i].distance_squared_to(p) < pts[best].distance_squared_to(p): best = i
		return best * step

	var pts: PackedVector3Array   # x, y, height, evenly spaced
	var step: float
	var length: float
	var top: float                # distance along it to the highest point
	var entry_a := Vector2.INF    # the line a ball crosses to get on, and which way
	var entry_b := Vector2.INF
	var entry_dir := Vector2(0, 1)
	var entry_v := 0.0            # it must be going at least this fast
	var entry_lean := 0.0         # and this straight: sideways over forwards (0 = any old how)
	var steep := 1.0              # how much harder than the others it is to climb
	var spill := 0.0              # if it rolls back out, how far to one side it is tipped
	var sw_back := 0
	var push := 0.0               # something shoves it: it sets off at least this fast
	var throw := 0.0              # and leaves this fast. (Otherwise it rolls off the end)
	var sw_in := 0
	var marks: Array = []         # [distance, switch]: what it touches on the way
	var pace := PackedFloat32Array()    # where a motor does the work: how fast, at each point
	var next := -1                # leads into another one of these
	var next_s := 0.0             # this far along it
	var sw_next := 0
	var fork := -1                # or may be switched into another
	var fork_s := 0.0
	var other := -1               # `next` and this one take turns


var prims: Array[Prim] = []
var sensors: Array[Sensor] = []
var rails: Array[Rail] = []
var tags := {}              # tag -> Array[int]
var lamp_pos := PackedVector2Array()     # inserts
var lamp_dir := PackedFloat32Array()     # rotation of arrows, radians
var field_pos := PackedVector2Array()
var gi_pos := PackedVector2Array()
var chain_pos := PackedVector2Array()    # CHAIN on the right from the plunger to the top, then down the left
var ear_pos := PackedVector3Array()      # EAR_LAMPS round each ear, with their heights
var crown_pos := PackedVector2Array()    # CROWN across the top of the head, left to right
var walls_visual: Array = []             # [{pts, r, h, closed, mat}]


func _init() -> void:
	_walls()
	_lower()
	_banks()
	_upper()
	_face()
	_attic()
	_ramps()
	_buds()
	_knob()
	_ways()
	_nose()
	_cross()
	_feathers()
	rails.append(flight(2))
	rails.append(sling(Vector3(RING_R, FIELD_C.y, 0.5), Vector2(0, 1), Sw.RAMP_R))
	_tower()
	_sensors()
	_lamps()


static func mir(v: Vector2) -> Vector2:
	return Vector2(-v.x, v.y)


func seg(a: Vector2, b: Vector2, r: float, mat: int, sw := 0, tag := "") -> Prim:
	var p := Prim.new()
	p.shape = Shape.SEG
	p.a = a; p.b = b; p.r = r; p.mat = mat; p.sw = sw; p.tag = tag
	_add(p)
	return p


func arc(c: Vector2, r: float, a0: float, a1: float, inside: bool, mat: int, tag := "") -> Prim:
	var p := Prim.new()
	p.shape = Shape.ARC_IN if inside else Shape.ARC_OUT
	p.a = c; p.r = r; p.a0 = a0; p.a1 = a1; p.mat = mat; p.tag = tag
	_add(p)
	return p


func circle(c: Vector2, r: float, mat: int, sw := 0, tag := "") -> Prim:
	var p := Prim.new()
	p.shape = Shape.CIRCLE
	p.a = c; p.r = r; p.mat = mat; p.sw = sw; p.tag = tag
	_add(p)
	return p


func _add(p: Prim) -> void:
	prims.append(p)
	if p.tag != "":
		if not tags.has(p.tag):
			tags[p.tag] = []
		tags[p.tag].append(prims.size() - 1)


func poly(pts: Array, r: float, mat: int, sw := 0, tag := "") -> void:
	for i in pts.size() - 1:
		seg(pts[i], pts[i + 1], r, mat, sw, tag)


func both(pts: Array, r: float, mat: int) -> void:
	poly(pts, r, mat)
	var m := []
	for p: Vector2 in pts:
		m.append(mir(p))
	poly(m, r, mat)


func visual(pts: Array, r: float, h: float, kind := "rail") -> void:
	walls_visual.append({"pts": PackedVector2Array(pts), "r": r, "h": h, "kind": kind})


func visual_both(pts: Array, r: float, h: float, kind := "rail") -> void:
	visual(pts, r, h, kind)
	var m := []
	for p: Vector2 in pts:
		m.append(mir(p))
	visual(m, r, h, kind)


static func arc_pts(c: Vector2, r: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var t := lerpf(a0, a1, float(i) / n)
		out.append(c + Vector2(cos(t), sin(t)) * r)
	return out


# ------------------------------------------------------------------ outer walls
func _walls() -> void:
	seg(Vector2(-5.3, -1.0), Vector2(-5.3, C1.y), 0.0, Mat.METAL)
	arc(C1, R1, 0.0, PI, true, Mat.METAL)
	seg(Vector2(6.2, -1.0), Vector2(6.2, C1.y), 0.0, Mat.METAL)
	# the wall between the playfield and the shooter lane
	seg(Vector2(5.37, 1.0), Vector2(5.37, C3.y), 0.07, Mat.METAL)
	arc(C3, R3, 0.0, PI * 0.5, true, Mat.METAL)          # felt only from inside: a one-way gate
	arc(C3, R3 + 0.14, 0.0, deg_to_rad(9.0), false, Mat.METAL)
	# visual shell, with a door on each side where the ears are
	visual([Vector2(-5.42, -1.0), Vector2(-5.42, FLAP_OUT.x)], 0.12, 0.95, "shell")
	var top := [Vector2(-5.42, FLAP_OUT.y)]
	top.append_array(arc_pts(C1, R1 + 0.12, PI, 0.0, 56))
	top.append(Vector2(6.32, FLAP_IN.y))
	visual(top, 0.12, 0.95, "shell")
	visual([Vector2(6.32, FLAP_IN.x), Vector2(6.32, -1.0)], 0.12, 0.95, "shell")
	# the column the screw stands in
	var side := [Vector2(-5.42, 15.22)]
	side.append_array(arc_pts(Vector2(-6.68, 14.88), 0.34, PI * 0.5, PI, 6))
	side.append(Vector2(-7.02, -1.0))
	visual(side, 0.12, 0.95, "shell")
	visual([Vector2(5.37, -1.0), Vector2(5.37, FLAP_SIDE.x)], 0.07, 0.7, "rail")
	var inner := [Vector2(5.37, FLAP_SIDE.y), Vector2(5.37, C3.y)]
	inner.append_array(arc_pts(C3, R3 + 0.07, 0.0, deg_to_rad(9.0), 4).slice(1))
	visual(inner, 0.07, 0.7, "rail")
	visual(arc_pts(C3, R3 + 0.03, deg_to_rad(10.0), deg_to_rad(42.0), 10), 0.022, 0.42, "wire")


# --------------------------------------------- flippers, slings, lanes, outlanes
func _lower() -> void:
	# (the two posts at the top decide how hard this table is: tests/rates.gd, tests/play.gd)
	var guide := [Vector2(-4.36, 6.6), Vector2(-4.5, 4.62), Vector2(-2.32, 3.25)]
	both(guide, 0.07, Mat.METAL)
	visual_both(guide, 0.07, 0.5, "rail")
	circle(Vector2(-4.36, 6.6), 0.11, Mat.RUBBER)
	circle(Vector2(4.36, 6.6), 0.11, Mat.RUBBER)
	for s: float in [-1.0, 1.0]:
		var a := Vector2(SLING_A.x * s, SLING_A.y)
		var b := Vector2(SLING_B.x * s, SLING_B.y)
		var c := Vector2(SLING_C.x * s, SLING_C.y)
		var sw := Sw.SLING_L if s < 0.0 else Sw.SLING_R
		# the live rubber sits a little proud of the two end posts
		var inset := (c - a).normalized() * 0.28
		seg(a + inset, c - inset, 0.12, Mat.SLING, sw)
		seg(a, b, 0.10, Mat.RUBBER)
		seg(b, c, 0.10, Mat.RUBBER)
		circle(a, 0.12, Mat.RUBBER)
		circle(c, 0.12, Mat.RUBBER)
		# a piston waits in the outlane. While it is up it sends the ball straight back
		var k := seg(Vector2((KICK_X - 0.34) * s, KICK_Y), Vector2((KICK_X + 0.34) * s, KICK_Y), 0.05, Mat.KICK, Sw.KICK_L if s < 0.0 else Sw.KICK_R, "kick%d" % (0 if s < 0.0 else 1))
		k.on = false
	# floor under the apron
	both([Vector2(-5.3, 1.7), Vector2(-1.2, 0.1)], 0.05, Mat.WOOD)


# ----------------------------------------------------- HELLO / YOU target banks
func _banks() -> void:
	for i in 5:
		var y := HELLO_Y[i]
		var p := seg(Vector2(HELLO_X, y - TARGET_HALF), Vector2(HELLO_X, y + TARGET_HALF), 0.06, Mat.TARGET, Sw.T_H + i, "hello%d" % i)
		p.block = Vector2.RIGHT
	# (the angle of these two is what sends a falling ball to the far flipper, and not between them: tests/guides.gd)
	poly([Vector2(-5.36, 12.28), Vector2(-5.02, 11.86), Vector2(-5.02, 11.66)], 0.05, Mat.METAL)
	# with the last targets down a ball can roll in behind them, so what is under them is a slope and not a shelf
	poly([Vector2(-5.36, 8.50), Vector2(-5.02, 8.14), Vector2(-5.36, 7.6)], 0.05, Mat.RUBBER)
	visual([Vector2(-5.36, 12.28), Vector2(-5.05, 11.86), Vector2(-5.05, 11.66)], 0.06, 0.6)
	visual([Vector2(-5.36, 8.48), Vector2(-5.05, 8.14), Vector2(-5.36, 7.6)], 0.06, 0.6)
	for i in 3:
		var y := YOU_Y[i]
		seg(Vector2(YOU_X, y - TARGET_HALF), Vector2(YOU_X, y + TARGET_HALF), 0.06, Mat.TARGET, Sw.T_Y + i, "you%d" % i)
	poly([Vector2(5.36, 11.83), Vector2(5.02, 11.4), Vector2(5.02, 11.2)], 0.05, Mat.METAL)
	poly([Vector2(5.36, 9.16), Vector2(5.02, 8.80), Vector2(5.36, 8.45)], 0.05, Mat.RUBBER)
	visual([Vector2(5.36, 11.83), Vector2(5.05, 11.4), Vector2(5.05, 11.2)], 0.06, 0.6)
	visual([Vector2(5.36, 9.14), Vector2(5.05, 8.80), Vector2(5.36, 8.45)], 0.06, 0.6)


# ------------------------------------ orbit guides, top lanes, the three thoughts
func _upper() -> void:
	for s: float in [-1.0, 1.0]:
		var pts := [Vector2(3.72 * s, 12.4), Vector2(3.93 * s, 12.95), Vector2(4.1 * s, 13.45), Vector2(4.2 * s, 14.0), Vector2(4.2 * s, 15.45)]
		poly(pts, 0.07, Mat.METAL)
		visual(pts, 0.07, 0.62)
		circle(pts[0], 0.10, Mat.RUBBER)
		# one-way gate: thoughts may fall out into the orbit, never the other way
		var g := seg(Vector2(4.2 * s, 15.45), Vector2(4.2 * s, 16.6), 0.03, Mat.GATE)
		g.block = Vector2(s, 0.0)
		visual([Vector2(4.2 * s, 15.5), Vector2(4.2 * s, 16.55)], 0.022, 0.42, "wire")
		# guide wall that curves with the arch and keeps the thoughts in the head
		var c := C1 if s < 0.0 else C3
		var rg := 4.65 if s < 0.0 else 3.75
		var ga := arc_pts(c, rg, PI, deg_to_rad(146.0), 7) if s < 0.0 else arc_pts(c, rg, 0.0, deg_to_rad(31.0), 7)
		ga.push_front(Vector2(4.2 * s, 16.6))
		poly(ga, 0.07, Mat.METAL)
		visual(ga, 0.07, 0.55)
		circle(ga[ga.size() - 1], 0.12, Mat.RUBBER)
		circle(Vector2(2.5 * s, 19.55), 0.13, Mat.RUBBER, 0, "post")
		# floor of the thinking room: the crown of the head
		seg(Vector2(0.0, 16.38), Vector2(4.2 * s, 15.45), 0.06, Mat.WOOD)
		visual([Vector2(0.0, 16.38), Vector2(4.2 * s, 15.45)], 0.06, 0.3, "low")
	for x: float in [-1.5, -0.5, 0.5, 1.5]:
		seg(Vector2(x, 19.35), Vector2(x, 20.05), 0.075, Mat.RUBBER)
		visual([Vector2(x, 19.35), Vector2(x, 20.05)], 0.075, 0.42, "lane")
	for i in 3:
		circle(BUMPERS[i], BUMPER_R, Mat.BUMPER, Sw.BUMPER_0 + i)
	var post := circle(UP_POST, 0.16, Mat.RUBBER, 0, "up_post")
	post.on = false
	post.e = 0.04
	# a small roof: whatever comes down on it goes to one flipper or the other
	for s: float in [-1.0, 1.0]:
		var p := seg(Vector2(0.0, 1.80), Vector2(0.24 * s, 1.56), 0.05, Mat.RUBBER, 0, "flap")
		p.on = false
		p.e = 0.35


# ----------------------------------------------------------------------- the face
func _face() -> void:
	for s: float in [-1.0, 1.0]:
		var pts := [Vector2(2.08 * s, 12.4), Vector2(1.98 * s, 13.0), Vector2(1.98 * s, 15.0)]
		poly(pts, 0.08, Mat.WOOD)
		visual(pts, 0.08, 0.5)
		circle(pts[0], 0.10, Mat.RUBBER)
		poly([Vector2(1.98 * s, 15.0), Vector2(1.2 * s, 15.32), Vector2(0.0, 15.42)], 0.06, Mat.WOOD)
	circle(Vector2(0.0, 14.05), 0.22, Mat.WOOD, Sw.MOUTH, "nose")
	# the back of a hand, when there is one. It comes to a point, so that nothing can lie on it
	poly([Vector2(-0.60, 11.62), Vector2(-0.66, 12.20), Vector2(-0.44, 12.70), Vector2(0.0, 12.90), Vector2(0.44, 12.70), Vector2(0.66, 12.20), Vector2(0.60, 11.62)], 0.07, Mat.WOOD, 0, "palm")
	seg(Vector2(0.0, 14.05), Vector2(0.0, 15.2), 0.1, Mat.WOOD)
	for i in 2:
		var p := arc(EYES[i], 0.80, PI + 0.12, TAU - 0.12, false, Mat.LID, "lid%d" % i)
		p.sw = Sw.LID_L + i


# ----------------------------------------------------------- ramps: 2 of 5 shots
func _ramps() -> void:
	for s: float in [1.0, -1.0]:
		# entrance walls
		var out := [Vector2(-3.72 * s, 12.4), Vector2(-3.52 * s, 13.3), Vector2(-3.52 * s, 14.3)]
		var inn := [Vector2(-2.08 * s, 12.4), Vector2(-2.28 * s, 13.3), Vector2(-2.28 * s, 14.3)]
		var arm := "arm%d" % (0 if s > 0.0 else 1)
		poly(out, 0.07, Mat.METAL, 0, arm)
		poly(inn, 0.07, Mat.METAL, 0, arm)
		visual(out, 0.07, 0.5, arm)
		visual(inn, 0.07, 0.5, arm)
		# up over the head, round, and home along the top of the wall
		var ctrl := PackedVector3Array([
			Vector3(-2.90, 13.05, 0.0), Vector3(-2.90, 13.7, 0.06), Vector3(-2.90, 14.6, 0.29),
			Vector3(-2.90, 15.6, 0.62), Vector3(-2.98, 16.5, 0.86), Vector3(-3.34, 17.24, 0.98),
			Vector3(-3.96, 17.56, 1.0), Vector3(-4.56, 17.24, 0.97), Vector3(-4.88, 16.5, 0.91),
			Vector3(-4.92, 15.2, 0.84), Vector3(-4.92, 13.4, 0.74), Vector3(-4.92, 11.4, 0.64),
			Vector3(-4.90, 9.7, 0.565), Vector3(-4.74, 8.55, 0.50), Vector3(-4.32, 7.78, 0.42),
			Vector3(-4.02, 7.18, 0.32), Vector3(-3.97, 6.55, 0.175), Vector3(-3.97, 6.05, 0.04)])
		for i in ctrl.size():
			ctrl[i].x *= s
			ctrl[i].z *= RAMP_TOP
		var rail := _resample(ctrl, 0.08)
		rail.entry_a = Vector2(-3.52 * s, 13.1)
		rail.entry_b = Vector2(-2.28 * s, 13.1)
		rail.entry_v = 3.0
		rail.sw_in = Sw.RAMP_L if s > 0.0 else Sw.RAMP_R
		rail.marks = [[rail.top, Sw.RAMP_L_DONE if s > 0.0 else Sw.RAMP_R_DONE]]
		rails.append(rail)


## Before there are ramps there are two shoots, curled up like ferns. They are springy
func _buds() -> void:
	for i in 2:
		var p := circle(BUDS[i], BUD_R, Mat.RUBBER, Sw.BUD_L + i, "bud%d" % i)
		p.on = false
		p.e = 0.85


## A knob where there will be a third flipper
func _knob() -> void:
	var p := circle(HAND, HAND_R0, Mat.RUBBER, 0, "stub")
	p.on = false


## Up the bridge of the nose, between the eyes: one ball wide and steeper than a
## staircase. Only a ball that is dead straight and really meant gets to the top,
## where the third eye is. Behind that eye a wire goes round the middle thought and
## drops the ball in among all three.
func _nose() -> void:
	var up := _resample(PackedVector3Array([
		Vector3(0, 13.28, 0.0), Vector3(0, 13.62, 0.10), Vector3(0, 14.05, 0.50), Vector3(0, 14.55, 1.02),
		Vector3(0, 15.02, 1.46), Vector3(0, 15.32, 1.63), THIRD]), 0.04)
	up.entry_a = Vector2(-0.17, 13.34)
	up.entry_b = Vector2(0.17, 13.34)
	up.entry_v = 4.0
	up.entry_lean = 0.20
	up.steep = 1.75
	up.spill = 1.7
	up.sw_in = Sw.THIRD
	up.sw_back = Sw.THIRD_BACK
	up.sw_next = Sw.THIRD_EYE
	up.next = Way.BROW_L
	up.other = Way.BROW_R
	rails.append(up)
	for s: float in [-1.0, 1.0]:
		var over := _resample(PackedVector3Array([
			THIRD, Vector3(0.10 * s, 15.85, 1.74), Vector3(0.48 * s, 16.32, 1.74), Vector3(0.86 * s, 16.90, 1.62),
			Vector3(0.93 * s, 17.45, 1.44), Vector3(0.68 * s, 17.94, 1.20), Vector3(0.24 * s, 18.22, 0.96)]), 0.04)
		over.push = 5.0
		over.pace.resize(over.pts.size())
		over.pace.fill(8.0)                        # however slowly it got there, it never goes back
		rails.append(over)


# ------------------------------------------------- side door, ears, screw and fork
## a place in the dish of an ear: u across, w up the slope, `lift` off its skin
static func ear_at(i: int, u: float, w: float, lift := 0.0) -> Vector3:
	var d := lift - EAR_DEEP * (1.0 - (u * u + w * w) / (EAR_R * EAR_R))
	return Vector3(EARS[i].x + u, EARS[i].y + w * cos(EAR_TILT) - d * sin(EAR_TILT), EAR_Z + w * sin(EAR_TILT) + d * cos(EAR_TILT))


## the same, for a ball rolling there
static func ear_ball(i: int, u: float, w: float) -> Vector3:
	return ear_at(i, u, w, BALL_R) - Vector3(0, 0, BALL_R)


## how a ball goes round an ear: 0 at the rim .. 1 at the hole
static func ear_turn(u: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(136.0) - TAU * 2.35 * u) * lerpf(0.97, 0.09, pow(u, 0.85))


func _ways() -> void:
	# --- in one ear, behind the eyes, and out of the other
	var c := PackedVector3Array([Vector3(PLUNGER_X, EAR_Y, 0.0), Vector3(5.98, EAR_Y - 0.27, 0.0), Vector3(6.38, EAR_Y - 0.31, 0.0)])
	var n := 34
	for k in n + 1:
		var q := ear_turn(float(k) / n)
		c.append(ear_ball(1, q.x, q.y))
	var under := [Vector3(7.55, 16.4, -1.25), Vector3(6.6, 16.0, -1.6), Vector3(4.6, 15.4, -1.7), Vector3(2.5, 14.9, -1.7), Vector3(0.45, 14.7, -1.7)]
	for p: Vector3 in under: c.append(p)
	for k in range(under.size() - 2, -1, -1): c.append(Vector3(0.9 - under[k].x, under[k].y, under[k].z))
	for k in range(n, -1, -1):
		var q := ear_turn(float(k) / n)
		c.append(ear_ball(0, -q.x, q.y))
	c.append(Vector3(-5.48, EAR_Y - 0.31, 0.0))
	c.append(Vector3(-5.06, EAR_Y - 0.42, 0.0))
	c.append(Vector3(-4.86, EAR_Y - 0.85, 0.0))
	var ears := _resample(c, 0.08)
	var hole_in := ears.find(ear_ball(1, 0.0, 0.0), 0.0, ears.length * 0.5)
	var hole_out := ears.find(ear_ball(0, 0.0, 0.0), ears.length * 0.5, ears.length)
	var middle := ears.find(under[under.size() - 1], hole_in, hole_out)
	var rim := ears.find(ear_ball(0, -ear_turn(0.0).x, ear_turn(0.0).y), hole_out, ears.length)
	ears.pace.resize(ears.pts.size())
	for i in ears.pts.size():
		var d := i * ears.step
		var k := 0.0
		if d < hole_in: k = lerpf(8.5, 13.0, d / hole_in)
		elif d < hole_out: k = 13.0 + 24.0 * sin(PI * (d - hole_in) / (hole_out - hole_in))
		elif d < rim: k = lerpf(13.0, 8.0, (d - hole_out) / (rim - hole_out))
		ears.pace[i] = k
	ears.entry_a = Vector2(5.40, EAR_Y)
	ears.entry_b = Vector2(6.24, EAR_Y)
	ears.entry_dir = Vector2(0, -1)
	ears.push = 6.0
	ears.sw_in = Sw.EAR_IN
	ears.marks = [[middle, Sw.THOUGHT], [rim, Sw.EAR_OUT]]
	# --- the side door: over the outlane, onto the wire that comes home from the ramp
	var door := _resample(PackedVector3Array([
		Vector3(PLUNGER_X, DOOR_Y, 0.0), Vector3(5.70, 8.02, 0.18), Vector3(5.37, 7.95, 0.56), Vector3(4.95, 7.95, 0.94),
		Vector3(4.55, 7.80, 1.07), Vector3(4.24, 7.63, 1.01)]), 0.08)
	door.entry_a = Vector2(5.40, DOOR_Y)
	door.entry_b = Vector2(6.24, DOOR_Y)
	door.entry_dir = Vector2(0, -1)
	door.push = 11.5
	door.sw_in = Sw.DOOR
	door.next = Way.RAMP_R
	door.next_s = rails[Way.RAMP_R].find(Vector3(4.22, 7.58, 1.0), rails[Way.RAMP_R].length * 0.5, rails[Way.RAMP_R].length)
	# --- the screw: from under the apron up the left side, and out through the ear
	var lift := _resample(PackedVector3Array([
		Vector3(-4.9, 0.55, -0.5), Vector3(-5.45, 0.85, -0.35), Vector3(LIFT_X, LIFT_Y0, 0.0), Vector3(LIFT_X, 4.0, 0.0), Vector3(LIFT_X, 8.0, 0.0),
		Vector3(LIFT_X, 12.0, 0.0), Vector3(LIFT_X, LIFT_Y1, 0.0), Vector3(-5.90, 14.6, -0.18), Vector3(-6.15, 15.3, -0.62),
		Vector3(-6.50, 16.0, -1.0), ear_ball(0, 0.0, 0.0) + Vector3(0, -0.1, -0.35), ear_ball(0, 0.0, 0.0)]), 0.08)
	lift.pace.resize(lift.pts.size())
	for i in lift.pts.size(): lift.pace[i] = LIFT_SPEED if lift.pts[i].y < LIFT_Y1 else 11.0
	lift.marks = [[lift.find(Vector3(LIFT_X, LIFT_Y1, 0.0), 0.0, lift.length), Sw.LIFTED]]
	lift.push = LIFT_SPEED
	lift.next = Way.EARS
	lift.next_s = hole_out
	# --- the fork at the top of the right ramp: every other ball goes to the ear instead
	var ramp := rails[Way.RAMP_R]
	var fork := _resample(PackedVector3Array([
		ramp.pts[int(ramp.top / ramp.step)], Vector3(4.55, 17.74, 2.56), Vector3(5.25, 17.84, 2.40), Vector3(5.95, 17.80, 2.02),
		Vector3(6.45, 17.66, 1.50), Vector3(6.78, 17.45, 0.78), ear_ball(1, ear_turn(0.03).x, ear_turn(0.03).y)]), 0.08)
	fork.next = Way.EARS
	fork.sw_next = Sw.EAR_IN
	fork.next_s = ears.find(ear_ball(1, ear_turn(0.03).x, ear_turn(0.03).y), 0.0, hole_in * 0.4)
	rails.append_array([door, ears, lift, fork])
	ramp.fork = Way.FORK
	ramp.fork_s = ramp.top


# --------------------------------------------------------------------- the crossing
## Points at the top of the left ramp. Thrown the other way they send the ball over the whole
## head, behind the bumpers and under the other ramp, and down into the lane on the right,
## where it rolls to the third flipper.
func _cross() -> void:
	var ramp := rails[Way.RAMP_L]
	ramp.fork_s = ramp.find(Vector3(-2.95, 16.35, 2.10), 0.0, ramp.top)
	var over := _resample(PackedVector3Array([
		ramp.pts[int(ramp.fork_s / ramp.step)], Vector3(-2.88, 17.25, 2.38), Vector3(-2.40, 18.35, 2.55), Vector3(-1.35, 19.12, 2.60),
		Vector3(0.15, 19.36, 2.56), Vector3(1.65, 19.10, 2.36), Vector3(2.85, 18.40, 1.98), Vector3(3.68, 17.50, 1.60),
		Vector3(4.30, 16.55, 1.30), Vector3(4.66, 15.60, 1.02), Vector3(4.75, 14.70, 0.78), Vector3(4.75, 14.30, 0.62)]), 0.08)
	over.pace.resize(over.pts.size())
	for i in over.pts.size(): over.pace[i] = lerpf(8.5, 11.0, float(i) / over.pts.size())
	over.marks = [[1.0, Sw.RAMP_L_DONE], [over.length - 0.9, Sw.CROSSED]]
	rails.append(over)
	ramp.fork = Way.CROSS


# --------------------------------------------------------------------- the island
## There is a table on it, small, and very high up. This is how a ball comes down from there:
## the way a feather does, and onto one of the flippers
func _feathers() -> void:
	for s: float in [-1.0, 1.0]:
		var f := _resample(PackedVector3Array([
			Vector3(0.0, ISLE_LOW, ISLE_Z), Vector3(0.55 * s, 6.30, 2.38), Vector3(1.30 * s, 6.08, 2.12), Vector3(0.80 * s, 5.86, 1.76),
			Vector3(-0.35 * s, 5.66, 1.50), Vector3(-0.75 * s, 5.46, 1.26), Vector3(0.05 * s, 5.22, 0.96), Vector3(1.15 * s, 4.98, 0.74),
			Vector3(1.62 * s, 4.66, 0.50), Vector3(1.70 * s, 4.25, 0.26), Vector3(1.72 * s, 3.95, 0.12)]), 0.08)
		f.pace.resize(f.pts.size())
		f.pace.fill(5.0)
		f.push = 4.0
		rails.append(f)


# ------------------------------------------------------------- the eye that fires
## What the right eye has caught it can throw: down over the flower, round, and up into
## whatever it is looking at. There is only ever one such way, and it is laid when it is needed.
const AIMS: Array[String] = ["hello", "orbit_l", "ramp_l", "ramp_r", "orbit_r", "you"]

func flight(k: int, y := 10.0) -> Rail:
	var e := EYES[1]
	var c := PackedVector3Array([Vector3(e.x, e.y, 0.62)])
	if k == 0 or k == 5:
		# from the side, into the letters
		var s := -1.0 if k == 0 else 1.0
		c.append_array([Vector3(e.x + 0.15 * s, 13.2, 1.75), Vector3(e.x * 0.6 + 0.55 * s, lerpf(12.0, y, 0.35), 2.25), Vector3(lerpf(e.x, 4.1 * s, 0.55), lerpf(11.0, y, 0.75), 2.0), Vector3(lerpf(e.x, 4.1 * s, 0.82), y, 1.05), Vector3(4.05 * s, y, 0.20), Vector3(4.12 * s, y, 0.0)])
	else:
		var x: float = [-4.66, -2.9, 2.9, 4.66][k - 1]
		c.append_array([Vector3(lerpf(e.x, x, 0.10), 12.8, 1.90), Vector3(lerpf(e.x, x, 0.30), 10.6, 2.40), Vector3(lerpf(e.x, x, 0.62), 8.95, 2.20), Vector3(lerpf(e.x, x, 0.92), 8.90, 1.55), Vector3(x, 10.0, 0.80), Vector3(x, 11.2, 0.22), Vector3(x, 12.0, 0.0)])
	var f := _resample(c, 0.08)
	f.pace.resize(f.pts.size())
	for i in f.pts.size(): f.pace[i] = lerpf(17.0, 27.0, smoothstep(0.35, 1.0, float(i) / f.pts.size()))
	f.push = 17.0
	f.throw = 21.0 if k == 0 or k == 5 else 28.0
	return f


# ---------------------------------------------------------------------- the rings
## What goes round the flower can be let go at any moment, and then it goes where it was going.
## For everything that is worth it: where that is, the way one has to come in, and how fast
static func goal(sw: int) -> Array:
	if sw >= Sw.T_H and sw <= Sw.T_O: return [Vector2(HELLO_X + 0.46, HELLO_Y[sw - Sw.T_H]), Vector2(-1, 0), 20.0]
	if sw >= Sw.T_Y and sw <= Sw.T_U: return [Vector2(YOU_X - 0.46, YOU_Y[sw - Sw.T_Y]), Vector2(1, 0), 20.0]
	match sw:
		Sw.ORBIT_L: return [Vector2(-4.68, 12.9), Vector2(0, 1), 27.0]
		Sw.RAMP_L: return [Vector2(-2.9, 12.75), Vector2(0, 1), 28.0]
		Sw.EYE_L: return [Vector2(-1.0, 12.95), Vector2(0, 1), 17.0]
		Sw.EYE_R: return [Vector2(1.0, 12.95), Vector2(0, 1), 17.0]
		Sw.RAMP_R: return [Vector2(2.9, 12.75), Vector2(0, 1), 28.0]
		Sw.ORBIT_R: return [Vector2(4.68, 12.9), Vector2(0, 1), 27.0]
	return []


static var _leave := {}

## the place on the ring from which it is the shortest way there, and the straightest
static func leave(sw: int, way: int) -> float:
	var key := sw * 2 + (1 if way > 0 else 0)
	if _leave.has(key): return _leave[key]
	var m := goal(sw)
	var best := INF
	var at := 0.0
	for i in 240:
		var r := Vector2.from_angle(TAU * i / 240.0)
		var to: Vector2 = m[0] - (FIELD_C + r * RING_R)
		if to.dot(r) < -0.1: continue                  # not right across the flower
		var bad := absf((Vector2(-r.y, r.x) * way).angle_to(to)) + 0.55 * absf(to.angle_to(m[1])) + 0.03 * to.length()
		if bad < best:
			best = bad
			at = TAU * i / 240.0
	_leave[key] = at
	return at


## somewhere on the way from there to what it is meant for: it sets off along the ring, and is
## drawn over to where it has to come in
static func bow(from: Vector3, go: Vector2, m: Array, u: float) -> Vector3:
	var a := Vector2(from.x, from.y)
	var b: Vector2 = m[0]
	var d := a.distance_to(b)
	var u2 := u * u
	var u3 := u2 * u
	var p := a * (2.0 * u3 - 3.0 * u2 + 1.0) + go * d * 0.95 * (u3 - 2.0 * u2 + u) + b * (3.0 * u2 - 2.0 * u3) + (m[1] as Vector2) * d * 0.85 * (u3 - u2)
	return Vector3(p.x, p.y, lerpf(from.z, 0.05, smoothstep(0.30, 1.0, u)) + 1.5 * u * (1.0 - u))


func sling(from: Vector3, go: Vector2, sw: int) -> Rail:
	var m := goal(sw)
	var c := PackedVector3Array()
	for i in 12: c.append(bow(from, go, m, i / 11.0))
	var f := _resample(c, 0.08)
	f.pace.resize(f.pts.size())
	for i in f.pts.size(): f.pace[i] = lerpf(13.0, m[2], smoothstep(0.0, 0.8, float(i) / f.pts.size()))
	f.push = 13.0
	f.throw = m[2]
	return f


# ---------------------------------------------------------------------- the attic
## Two slopes that lead back to the top lanes, and between them a disc that is
## always turning something over.
func _attic() -> void:
	for s: float in [-1.0, 1.0]:
		var a := Vector2(-3.86, 20.98) if s < 0.0 else Vector2(4.09, 21.08)
		var b := Vector2(2.46 * s, 20.26)
		seg(a, b, 0.06, Mat.WOOD)
		visual([a, b], 0.06, 0.34, "low")
		# the post is sunk level with the slope: proud of it, it would make a dimple for a slow ball to sleep in
		var up := (b - a).normalized().orthogonal() * s
		circle(b - up * 0.05, 0.11, Mat.RUBBER)
	circle(DISC_C, 0.19, Mat.RUBBER, 0, "hub")


# ---------------------------------------------------------------------- the tower
## In BABEL a tower stands in the middle of the table. It is there or it is
## not, and it is as wide as its lowest floor: tower1 .. tower7, one of them at a time.
func _tower() -> void:
	for k in range(1, TOWER_R.size()):
		var p := circle(TOWER, TOWER_R[k], Mat.WOOD, Sw.TOWER, "tower%d" % k)
		p.on = false
		p.e = 0.42


static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)


func _resample(ctrl: PackedVector3Array, ds: float) -> Rail:
	var dense := PackedVector3Array()
	var n := ctrl.size()
	for i in n - 1:
		var p0 := ctrl[maxi(i - 1, 0)]
		var p3 := ctrl[mini(i + 2, n - 1)]
		for k in 24:
			dense.append(_catmull(p0, ctrl[i], ctrl[i + 1], p3, k / 24.0))
	dense.append(ctrl[n - 1])
	var rail := Rail.new()
	var out := PackedVector3Array([dense[0]])
	var acc := 0.0
	var total := 0.0
	for i in range(1, dense.size()):
		var a := dense[i - 1]
		var b := dense[i]
		var l := a.distance_to(b)
		total += l
		while acc + l >= ds:
			var t := (ds - acc) / l
			a = a.lerp(b, t)
			l = a.distance_to(b)
			acc = 0.0
			out.append(a)
		acc += l
	rail.pts = out
	rail.step = ds
	rail.length = (out.size() - 1) * ds
	var hi := 0
	for i in out.size():
		if out[i].z > out[hi].z: hi = i
	rail.top = hi * ds
	return rail


# ------------------------------------------------------------- rollovers, spinners
func _sensor(a: Vector2, b: Vector2, sw: int, dir := Vector2.ZERO) -> void:
	var s := Sensor.new()
	s.a = a; s.b = b; s.sw = sw; s.dir = dir
	sensors.append(s)


func _sensors() -> void:
	_sensor(Vector2(-5.3, 5.55), Vector2(-4.5, 5.55), Sw.OUT_L, Vector2(0, -1))
	_sensor(Vector2(-4.5, 5.45), Vector2(-3.4, 5.45), Sw.IN_L, Vector2(0, -1))
	_sensor(Vector2(3.4, 5.45), Vector2(4.5, 5.45), Sw.IN_R, Vector2(0, -1))
	_sensor(Vector2(4.5, 5.55), Vector2(5.3, 5.55), Sw.OUT_R, Vector2(0, -1))
	_sensor(Vector2(-1.45, 19.72), Vector2(-0.55, 19.72), Sw.LANE_S)
	_sensor(Vector2(-0.45, 19.72), Vector2(0.45, 19.72), Sw.LANE_U)
	_sensor(Vector2(0.55, 19.72), Vector2(1.45, 19.72), Sw.LANE_N)
	_sensor(Vector2(-5.3, 13.9), Vector2(-4.2, 13.9), Sw.SPIN_L)
	_sensor(Vector2(4.2, 13.9), Vector2(5.3, 13.9), Sw.SPIN_R)
	_sensor(Vector2(-5.3, 16.9), Vector2(-4.2, 16.9), Sw.ORBIT_L, Vector2(0, 1))
	_sensor(Vector2(4.2, 16.9), Vector2(5.3, 16.9), Sw.ORBIT_R, Vector2(0, 1))
	_sensor(Vector2(0.45, 23.7), Vector2(0.45, 25.0), Sw.ORBIT_TOP)
	_sensor(Vector2(-5.3, 0.9), Vector2(5.3, 0.9), Sw.DRAIN, Vector2(0, -1))


# ------------------------------------------------------------------------- lamps
func _lamps() -> void:
	field_pos.resize(FIELD_N)
	for k in FIELD_N:
		var r := FIELD_R * sqrt((k + 0.5) / FIELD_N)
		var a := k * GOLDEN
		field_pos[k] = FIELD_C + Vector2(cos(a), sin(a)) * r
	lamp_pos.resize(Lamp.COUNT)
	lamp_dir.resize(Lamp.COUNT)
	var put := func(i: int, p: Vector2, deg := 0.0) -> void:
		lamp_pos[i] = p
		lamp_dir[i] = deg_to_rad(deg)
	put.call(Lamp.ARROW_ORBIT_L, Vector2(-4.12, 11.62), 24.0)
	put.call(Lamp.ARROW_RAMP_L, Vector2(-2.66, 11.72), 14.0)
	put.call(Lamp.ARROW_FACE, MOUTH, 0.0)          # (not an arrow any more: this is its lips)
	put.call(Lamp.ARROW_RAMP_R, Vector2(2.66, 11.72), -14.0)
	put.call(Lamp.ARROW_ORBIT_R, Vector2(4.12, 11.62), -24.0)
	put.call(Lamp.ARROW_HELLO, Vector2(-3.55, 10.0), 90.0)
	put.call(Lamp.ARROW_YOU, Vector2(3.55, 10.2), -90.0)
	for i in 5:
		put.call(Lamp.H + i, Vector2(-4.42, HELLO_Y[i]))
	for i in 3:
		put.call(Lamp.Y + i, Vector2(4.42, YOU_Y[i]))
	put.call(Lamp.S, Vector2(-4.93, 5.0))
	put.call(Lamp.T, Vector2(-3.97, 5.0))
	put.call(Lamp.A, Vector2(3.97, 5.0))
	put.call(Lamp.Y2, Vector2(4.93, 5.0))
	for i in 3:
		put.call(Lamp.SUN_S + i, Vector2(-1.0 + i, 19.72))
	# three knocks make a smile: a third of its lips each
	put.call(Lamp.KNOCK_1, MOUTH + Vector2(-0.58, 0.04))
	put.call(Lamp.KNOCK_2, MOUTH + Vector2(0.0, -0.08))
	put.call(Lamp.KNOCK_3, MOUTH + Vector2(0.58, 0.04))
	# the hours go round the flower the way they do on a clock, and the face is at twelve
	for i in 12:
		var a := deg_to_rad(90.0 - (i + 0.5) * 30.0)
		put.call(Lamp.HOUR_1 + i, FIELD_C + Vector2(cos(a), sin(a)) * 3.39)
	for i in 4:
		put.call(Lamp.X2 + i, Vector2(-0.93 + i * 0.62, 4.32 - (0.0 if i in [1, 2] else -0.09)))
	put.call(Lamp.NOT_YET, Vector2(0.0, 3.2))
	put.call(Lamp.GEM_RAMP_L, Vector2(-2.9, 12.78))
	put.call(Lamp.GEM_RAMP_R, Vector2(2.9, 12.78))
	put.call(Lamp.GEM_ORBIT_L, Vector2(-4.62, 12.95))
	put.call(Lamp.GEM_ORBIT_R, Vector2(4.62, 12.95))
	put.call(Lamp.EYE_L, EYES[0])
	put.call(Lamp.EYE_R, EYES[1])
	# general illumination: little bulbs tucked beside posts and under plastics
	for s: float in [-1.0, 1.0]:
		gi_pos.append(Vector2(3.18 * s, 6.05))
		gi_pos.append(Vector2(2.78 * s, 5.2))
		gi_pos.append(Vector2(2.32 * s, 4.45))
		gi_pos.append(Vector2(4.86 * s, 7.3))
		gi_pos.append(Vector2(4.5 * s, 6.95))
		gi_pos.append(Vector2(4.75 * s, 12.1))
		gi_pos.append(Vector2(3.72 * s, 12.7))
		gi_pos.append(Vector2(2.2 * s, 12.8))
		gi_pos.append(Vector2(2.5 * s, 19.55))
		gi_pos.append(Vector2(4.05 * s, 17.75))
		gi_pos.append(Vector2(2.4 * s, 16.4))
		gi_pos.append(Vector2(4.95 * s, 4.1))
		gi_pos.append(Vector2(3.75 * s, 3.75))
		gi_pos.append(Vector2(2.75 * s, 2.35))
		gi_pos.append(Vector2(1.55 * s, 1.35))
	gi_pos.append(Vector2(0.0, 18.7))
	gi_pos.append(Vector2(0.45, 24.5))
	# and in the new rooms: the attic, the screw's column, the ears, the plunger
	for p: Vector2 in [Vector2(-2.9, 21.7), Vector2(3.2, 21.7), Vector2(-6.2, 3.6), Vector2(-6.2, 9.8), EARS[0], EARS[1], Vector2(5.82, 3.0)]: gi_pos.append(p)
	# a string of bulbs along the top of the case: up the right side, over, and down the left
	var up: Array[Vector2] = []
	for y: float in [7.7, 8.65, 9.6, 10.55, 11.5, 12.45, 13.4, 14.35, 15.3, 16.25, 18.2, 19.15]: up.append(Vector2(C1.x + R1 + 0.12, y))
	for k in 10: up.append(C1 + Vector2.from_angle(deg_to_rad(9.0 + 9.0 * k)) * (R1 + 0.12))
	for p in up: chain_pos.append(p)
	for k in range(up.size() - 2, -1, -1): chain_pos.append(Vector2(2.0 * C1.x - up[k].x, up[k].y))
	for k in CROWN:
		var x := lerpf(-3.9, 3.9, k / (CROWN - 1.0))
		crown_pos.append(Vector2(x, lerpf(16.38, 15.45, absf(x) / 4.2)))
	for i in 2:
		for k in EAR_LAMPS:
			var a := deg_to_rad(270.0 + (k - (EAR_LAMPS - 1) * 0.5) * 30.0) if i == 1 else deg_to_rad(270.0 - (k - (EAR_LAMPS - 1) * 0.5) * 30.0)
			ear_pos.append(ear_at(i, cos(a) * (EAR_R + 0.10), sin(a) * (EAR_R + 0.10), -0.02))
