class_name Valley
extends Photograph
## Seven houses, and no two of them would agree about roofs. Everybody is given light first, and
## then bread, and then time; what they do with it is in the picture (tools/worlds/valley.py).

## where they stand, across and down, and how far round them the sun comes through (the same
## numbers as in shaders/world/print/plenty.gdshader)
const HOUSE := [
	[Vector2(0.095, 0.865), Vector2(0.080, 0.130), Vector2(0.248, 0.135), Vector2(0.768, 0.140), Vector2(0.918, 0.130), Vector2(0.775, 0.530), Vector2(0.890, 0.755)],
	[Vector2(0.085, 0.640), Vector2(0.105, 0.465), Vector2(0.345, 0.295), Vector2(0.530, 0.280), Vector2(0.715, 0.295), Vector2(0.925, 0.420), Vector2(0.930, 0.630)],
]

var gifts := PackedFloat32Array()        # seven times light, seven times bread, seven times time
var want := PackedFloat32Array()


func _init() -> void:
	gifts.resize(21)
	want.resize(21)


func begin() -> void:
	super()
	want.fill(0.0)


func finished() -> void:
	super()
	want.fill(1.0)


func arrive(i: int, what := 0) -> void: want[clampi(what, 0, 2) * 7 + i % 7] = 1.0


## so much of all that (for somebody who is only looking)
func so_far(u: float) -> void:
	for k in 21: want[k] = 1.0 if u > 0.04 + 0.044 * k else 0.0


func _spot(i: int, tall: bool) -> Vector2: return HOUSE[1 if tall else 0][i % 7]


func update(delta: float, beat: float) -> void:
	super(delta, beat)
	for k in 21: gifts[k] = move_toward(gifts[k], want[k], delta * (1.1 if want[k] > 0.5 else 1.6))
