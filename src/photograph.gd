class_name Photograph
extends WorldProps
## The surroundings of an hour that has a photograph behind it (Plates). There is nothing
## here to build. It only remembers who has been let out, and how delighted everybody is.

## where in the picture each of the eight lives: across and down, wide and tall
const DOOR := [
	[Vector2(0.19, 0.66), Vector2(0.81, 0.64), Vector2(0.085, 0.79), Vector2(0.70, 0.24), Vector2(0.21, 0.26), Vector2(0.92, 0.74), Vector2(0.085, 0.53), Vector2(0.81, 0.50)],
	[Vector2(0.25, 0.25), Vector2(0.72, 0.35), Vector2(0.06, 0.36), Vector2(0.74, 0.13), Vector2(0.27, 0.13), Vector2(0.94, 0.22), Vector2(0.06, 0.58), Vector2(0.94, 0.46)],
]

var has := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var out := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var clap := 0.0


func setup(l: int) -> void:
	level = l


func finished() -> void:
	goal = Tower.STOREYS
	out.fill(1.0)
	has.fill(1.0)


func begin() -> void:
	goal = 0.0
	out.fill(0.0)
	has.fill(0.0)


func cheer() -> void: clap = 1.0


func arrive(i: int, _what := 0) -> void: out[i] = 1.0
func take(i: int) -> void: out[i] = 0.0


func _spot(i: int, tall: bool) -> Vector2: return DOOR[1 if tall else 0][i % 8]


## a point in the air in front of whoever lives there
func window(i: int) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var size := get_viewport().get_visible_rect().size
	var tall := World.is_tall(size)
	var q := _spot(i, tall)
	var a := size.x / size.y
	if tall: q.y *= a / 0.8
	elif a < 1.7778: q.x = (q.x - 0.5) * 1.7778 / a + 0.5
	else: q.y = (q.y - 0.36) * a / 1.7778 + 0.36
	return cam.project_position(q * size, 46.0)


func update(delta: float, _beat: float) -> void:
	t += delta
	grow = move_toward(grow, grow_goal, delta * 0.7)
	if gust > 0.0: clap = 1.0
	gust = 0.0
	clap = maxf(clap - delta * 0.6, 0.0)
	for i in 8: has[i] = move_toward(has[i], out[i], delta * (1.6 if out[i] > 0.5 else 2.6))
