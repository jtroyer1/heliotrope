class_name WorldProps
extends Node3D
## Whatever there is around the table besides the view: this is what every hour can be
## asked, and most of them have nothing to add to the view. Some do (Visions, Desert, Cosmos),
## and some have a photograph to look after (Photograph).

var level := 0
var grow := 0.0
var grow_goal := 1.0
var rise := 0.0
var t := 0.0
var look_at := Vector2.ZERO
var gust := 0.0
var late := 0.0                # how much of the day has gone, in the one place that has a day
var bored := 0.0
var far := 0.0                 # how far behind all this has been left
var thin := 0.0                # 1 on a phone held upright: there is no room beside the table, only behind it
var away := 0.0                # 1 while nobody is playing, and you are looking at the view
var wide := 1.778              # and otherwise, how much room there is
var goal := 0.0                # how much of it has been built, or how many have been helped
var have := 0.0


func setup(l: int) -> void:
	level = l
	_place(0.0)


## some hours have more to build than these do
static func of(l: int) -> WorldProps:
	if Plates.OF.has(l): return Photograph.new()
	if l == Levels.VANITY: return Desert.new()
	if l == Levels.WANDER: return Cosmos.new()
	return Visions.new() if l == Levels.ABUNDANCE else WorldProps.new()


## something out there turns out not to have been worth keeping
func crumble() -> void: pass


## and somebody out there is glad they came
func cheer() -> void: pass


## [where, how bright] of whatever out there is close enough to light the table
func lights() -> Array: return []


## how it looks when it is done, and before it is begun
func finished() -> void: pass
func begin() -> void: pass


## a place out there that something can be sent to
func window(_i: int) -> Vector3:
	return to_global(Vector3(10.0, 5.0, -30.0))


## and it has got there
func arrive(_i: int, _what := 0) -> void: pass
func take(_i: int) -> void: pass


func _mi(mesh: Mesh, mat: Material, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func update(delta: float, beat: float) -> void:
	t += delta
	grow = move_toward(grow, grow_goal, delta * 0.8)
	gust = maxf(gust - delta, 0.0)
	_place(delta, beat)


func _place(_delta: float, _beat := 0.0) -> void: pass
