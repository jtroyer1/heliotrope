class_name Palace
extends Photograph
## Where the last hour of the clock is. Everything a king could think of is here, in gold, looking
## at the table with its back to the sand. It is the sand that will still be here.
##
## There are eight places to sit, and nobody in them. Whoever comes in over the ridge brings a
## lamp, because by then it is getting late, and where they sit down something begins to grow.
## The sand, the lions and the people are in the pictures (tools/worlds/palace.py). This only
## remembers who has got how far.

const PLACES := 8
const PACE := 3.1                # metres a second. They have seen a light
const NEAR := 13.0               # and this is where one first notices them
const STRIDE := 1.56             # two steps

## how high the picture is, one metre away from the eye, and its shape: the wide one and the tall one
const LENS := [Vector2(0.7677, 1.77778), Vector2(0.9755, 0.8)]
## the lions, the carpets, and the way somebody comes: across, down, and how many metres away
const LIONS := [
	[Vector3(0.06, 0.655, 23.3), Vector3(0.942, 0.66, 24.6), Vector3(0.208, 0.59, 34.2), Vector3(0.8, 0.579, 30.8), Vector3(0.045, 0.487, 41.2), Vector3(0.957, 0.48, 37.1), Vector3(0.266, 0.427, 64.5), Vector3(0.738, 0.429, 66.8)],
	[Vector3(0.08, 0.759, 18.9), Vector3(0.92, 0.759, 19), Vector3(0.072, 0.609, 32.9), Vector3(0.928, 0.601, 30), Vector3(0.07, 0.469, 57.8), Vector3(0.93, 0.469, 58.3), Vector3(0.235, 0.388, 111.2), Vector3(0.77, 0.386, 100.7)],
]
const LARGE := [[1.0, 1.0, 0.98, 0.98, 1.12, 1.12, 1.36, 1.36], [0.86, 0.86, 0.86, 0.86, 0.98, 0.98, 1.10, 1.10]]
const SEATS := [
	[Vector3(0.122, 0.945, 18.8), Vector3(0.872, 0.945, 19.1), Vector3(0.118, 0.64, 37.1), Vector3(0.886, 0.64, 33.8), Vector3(0.188, 0.545, 45.1), Vector3(0.82, 0.545, 50.9), Vector3(0.112, 0.468, 60.9), Vector3(0.892, 0.468, 59.4)],
	[Vector3(0.085, 0.605, 40.7), Vector3(0.915, 0.605, 37.6), Vector3(0.105, 0.79, 23.5), Vector3(0.895, 0.79, 23.5), Vector3(0.15, 0.458, 73), Vector3(0.85, 0.458, 84), Vector3(0.055, 0.425, 105.4), Vector3(0.945, 0.425, 90.7)],
]
const WAYS := [
	[
		[0.068, 0.409, 64.8, 0.065, 0.465, 60.4, 0.061, 0.476, 55.9, 0.059, 0.481, 51.5, 0.065, 0.502, 47.3, 0.088, 0.555, 43.6, 0.123, 0.594, 40.3, 0.167, 0.64, 37.1, 0.212, 0.698, 33.5, 0.221, 0.74, 29, 0.164, 0.792, 23.9, 0.136, 0.935, 19.1],
		[0.93, 0.467, 65.1, 0.919, 0.462, 61.4, 0.906, 0.473, 57.6, 0.891, 0.507, 53.9, 0.875, 0.549, 50, 0.863, 0.572, 46, 0.853, 0.564, 41.8, 0.848, 0.6, 37.5, 0.844, 0.648, 33, 0.845, 0.719, 28.6, 0.854, 0.812, 24, 0.859, 0.935, 19.4],
		[0.077, 0.414, 82.6, 0.063, 0.391, 77.9, 0.047, 0.389, 73.1, 0.033, 0.398, 68.4, 0.027, 0.405, 64, 0.031, 0.421, 59.9, 0.041, 0.458, 56.1, 0.056, 0.481, 52.5, 0.071, 0.478, 48.7, 0.093, 0.546, 45.1, 0.118, 0.571, 41.5, 0.125, 0.637, 37.4],
		[0.925, 0.439, 79.8, 0.923, 0.45, 75.6, 0.92, 0.46, 71.5, 0.917, 0.467, 67.3, 0.917, 0.46, 62.8, 0.927, 0.471, 58.2, 0.949, 0.492, 53.4, 0.968, 0.527, 48.7, 0.958, 0.565, 44.6, 0.929, 0.545, 41.4, 0.889, 0.57, 38.2, 0.878, 0.637, 34.1],
		[0.116, 0.416, 91.1, 0.126, 0.421, 87.3, 0.137, 0.422, 83.6, 0.148, 0.426, 79.8, 0.159, 0.433, 75.8, 0.166, 0.441, 71.6, 0.164, 0.45, 67, 0.157, 0.465, 62.4, 0.156, 0.489, 57.8, 0.167, 0.516, 53.7, 0.184, 0.528, 49.8, 0.193, 0.543, 45.4],
		[0.884, 0.384, 96.9, 0.896, 0.402, 91.8, 0.911, 0.416, 86.7, 0.92, 0.434, 81.9, 0.913, 0.444, 77.6, 0.891, 0.451, 74.4, 0.862, 0.458, 71.6, 0.83, 0.46, 68.8, 0.799, 0.481, 65.6, 0.786, 0.494, 61.3, 0.807, 0.514, 56.2, 0.815, 0.543, 51.2],
		[0.084, 0.374, 106.9, 0.086, 0.378, 102.7, 0.087, 0.393, 98.5, 0.09, 0.406, 94.3, 0.095, 0.414, 90.1, 0.104, 0.42, 86.3, 0.118, 0.421, 82.8, 0.134, 0.425, 79.2, 0.147, 0.433, 75.4, 0.146, 0.442, 70.9, 0.125, 0.452, 65.9, 0.116, 0.467, 61.2],
		[0.919, 0.344, 105.4, 0.913, 0.364, 101.6, 0.906, 0.38, 97.8, 0.899, 0.396, 93.9, 0.893, 0.406, 89.9, 0.89, 0.42, 85.7, 0.894, 0.434, 81.2, 0.9, 0.446, 76.6, 0.903, 0.458, 72.1, 0.898, 0.465, 68, 0.889, 0.459, 64.1, 0.888, 0.467, 59.7],
	],
	[
		[-0.019, 0.492, 61.3, 0.006, 0.506, 59.9, 0.034, 0.513, 58.4, 0.063, 0.517, 57, 0.093, 0.522, 55.5, 0.121, 0.534, 53.9, 0.141, 0.555, 52.1, 0.144, 0.562, 49.9, 0.126, 0.566, 47.6, 0.095, 0.57, 45.3, 0.078, 0.59, 43, 0.094, 0.603, 41],
		[1.019, 0.477, 65.9, 1.002, 0.489, 63.7, 0.986, 0.504, 61.4, 0.972, 0.513, 58.9, 0.96, 0.521, 56.4, 0.951, 0.532, 53.9, 0.942, 0.554, 51.2, 0.933, 0.569, 48.6, 0.927, 0.581, 46, 0.924, 0.585, 43.2, 0.919, 0.585, 40.5, 0.905, 0.603, 37.9],
		[-0.02, 0.717, 30.5, -0.006, 0.722, 30, 0.011, 0.728, 29.4, 0.026, 0.731, 28.9, 0.044, 0.733, 28.4, 0.062, 0.73, 27.8, 0.078, 0.731, 27.2, 0.095, 0.736, 26.6, 0.112, 0.746, 26, 0.123, 0.756, 25.4, 0.123, 0.769, 24.6, 0.121, 0.784, 23.8],
		[1.018, 0.698, 29.3, 1.002, 0.702, 29, 0.983, 0.708, 28.5, 0.964, 0.714, 28.1, 0.947, 0.719, 27.8, 0.928, 0.726, 27.3, 0.909, 0.733, 26.8, 0.892, 0.741, 26.3, 0.88, 0.749, 25.9, 0.87, 0.759, 25.2, 0.875, 0.771, 24.5, 0.879, 0.784, 23.8],
		[-0.007, 0.419, 113, 0.01, 0.424, 109.8, 0.03, 0.424, 106.6, 0.05, 0.427, 103.4, 0.07, 0.428, 99.9, 0.083, 0.43, 96.3, 0.086, 0.434, 92.3, 0.084, 0.435, 88.1, 0.089, 0.436, 84.1, 0.11, 0.441, 80.5, 0.138, 0.45, 77.2, 0.155, 0.457, 73.3],
		[1.012, 0.356, 116.9, 1.021, 0.343, 113, 1.018, 0.358, 109.5, 0.999, 0.376, 106.6, 0.971, 0.388, 104.3, 0.938, 0.396, 102.3, 0.903, 0.399, 100.2, 0.868, 0.409, 98.1, 0.838, 0.42, 95.5, 0.831, 0.434, 91.9, 0.852, 0.449, 88, 0.846, 0.458, 84.3],
		[-0.02, 0.388, 135.3, -0.013, 0.392, 132.7, -0.003, 0.397, 130.1, 0.009, 0.398, 127.6, 0.024, 0.394, 125.2, 0.04, 0.399, 123, 0.055, 0.403, 120.7, 0.069, 0.407, 118.2, 0.075, 0.412, 115.2, 0.067, 0.418, 112, 0.054, 0.422, 108.7, 0.059, 0.425, 105.7],
		[0.995, 0.351, 117.1, 0.989, 0.337, 114.9, 0.986, 0.347, 112.4, 0.986, 0.36, 109.9, 0.987, 0.374, 107.3, 0.988, 0.386, 104.7, 0.986, 0.395, 102.3, 0.978, 0.401, 100, 0.968, 0.404, 97.8, 0.956, 0.409, 95.7, 0.945, 0.422, 93.5, 0.941, 0.425, 91],
	],
]
## which side of the table a lamp shines on, once somebody has put it down
const SHINES: Array[Vector2] = [Vector2(-7.0, 4.5), Vector2(7.6, 5.2), Vector2(-7.0, 9.4), Vector2(7.6, 10.2), Vector2(-7.0, 14.2), Vector2(7.6, 15.0), Vector2(-6.6, 18.6), Vector2(7.2, 19.2)]

## for the picture (shaders/world/print/vanity.gdshader)
var state := PackedVector4Array()       # how much of a lion has gone; who has sat down; how far they have walked; can they be seen
var feet := PackedVector4Array()        # where somebody walks: across, down, how long a metre is there, how far away
var seat := PackedVector4Array()        # where they will sit, and which step they are on
var lion := PackedVector4Array()

var _sand := PackedFloat32Array()       # which lions would rather be sand
var _here := PackedFloat32Array()       # who has been asked in
var _left := PackedFloat32Array()       # and how many metres they still have to go
var _spent := 0
var _paths := [[], []]                  # for both pictures, how far along each point of a way is


func _init() -> void:
	for a: PackedVector4Array in [state, feet, seat, lion]: a.resize(PLACES)
	for a: PackedFloat32Array in [_sand, _here, _left]: a.resize(PLACES)
	for k in 2:
		for i in PLACES:
			var w: Array = WAYS[k][i]
			var at := PackedFloat32Array([0.0])
			for j in range(1, w.size() / 3): at.append(at[-1] + _ground(k, w, j).distance_to(_ground(k, w, j - 1)))
			_paths[k].append(at)


## where on the ground that is, in metres
func _ground(k: int, w: Array, j: int) -> Vector2:
	return Vector2((w[j * 3] - 0.5) * LENS[k].x * LENS[k].y * w[j * 3 + 2], w[j * 3 + 2])


func setup(l: int) -> void:
	super(l)
	finished()


## as it will be when it is done: everybody has come, and nobody minds about the lions
func finished() -> void:
	super()
	_spent = PLACES
	_sand.fill(1.0)
	_here.fill(1.0)
	_left.fill(0.0)
	for i in PLACES: state[i] = Vector4(1.0, 1.0, 1.0, 0.0)


func begin() -> void:
	super()
	_spent = 0
	_sand.fill(0.0)
	_here.fill(0.0)
	for i in PLACES: state[i] = Vector4(minf(state[i].x, 0.6), 0.0, 0.0, 0.0)


func arrive(i: int, _what := 0) -> void:
	if i >= PLACES or _here[i] > 0.5: return
	_here[i] = 1.0
	_left[i] = minf(NEAR, _paths[_way()][i][-1])


func take(i: int) -> void: _here[i % PLACES] = 0.0


## a king's lion is worth exactly what it is made of
func crumble() -> void:
	if _spent >= PLACES: return
	_sand[_spent] = 1.0
	_spent += 1


## so much of all that (for somebody who is only looking)
func so_far(u: float) -> void:
	for i in PLACES:
		_sand[i] = 1.0 if u > 0.10 + 0.09 * i else 0.0
		if u > 0.22 + 0.07 * i: arrive(i)
		else: take(i)


## where there is a lamp beside the table, and how bright it is
func lights() -> Array:
	var out := []
	for i in PLACES:
		if state[i].y > 0.05: out.append([SHINES[i], smoothstep(0.05, 0.25, state[i].y)])
	return out


func _way() -> int: return 1 if World.is_tall(get_viewport().get_visible_rect().size) else 0


## how far along they are, `left` metres before they sit down: across, down, how far away
func _on_the_way(k: int, i: int, left: float) -> Vector3:
	var at: PackedFloat32Array = _paths[k][i]
	var w: Array = WAYS[k][i]
	var s := clampf(at[-1] - left, 0.0, at[-1])
	var j := clampi(at.bsearch(s), 1, at.size() - 1)
	var u := inverse_lerp(at[j - 1], at[j], s) if at[j] > at[j - 1] else 1.0
	var o := j * 3 - 3
	return Vector3(w[o], w[o + 1], w[o + 2]).lerp(Vector3(w[o + 3], w[o + 4], w[o + 5]), u)


func _spot(i: int, tall: bool) -> Vector2:
	var p := _on_the_way(1 if tall else 0, i % PLACES, NEAR)
	return Vector2(p.x, p.y - 1.0 / (LENS[1 if tall else 0].x * p.z))


func update(delta: float, beat: float) -> void:
	super(delta, beat)
	var k := _way()
	var one: float = LENS[k].x
	for i in PLACES:
		var s := state[i]
		s.x = move_toward(s.x, _sand[i], delta * (0.42 if _sand[i] > 0.5 else 1.4))
		var long: float = _paths[k][i][-1]
		if _here[i] < 0.5:
			s.y = move_toward(s.y, 0.0, delta * 1.6)
			s.z = s.y
			s.w = move_toward(s.w, 0.0, delta * 2.5)
		elif _left[i] > 0.0:
			_left[i] = maxf(_left[i] - PACE * delta * smoothstep(-0.5, 1.2, _left[i]), 0.0)
			if _left[i] < 0.05: _left[i] = 0.0
			s.w = move_toward(s.w, 1.0, delta * 2.2)
			s.z = minf(s.z + delta * 1.4, 1.0 - _left[i] / long)
		else:
			# first a carpet; and then the carpet is in the middle of something
			s.y = move_toward(s.y, 1.0, delta * (0.40 if s.y < 0.16 else 0.26))
			s.z = 1.0
			if s.y > 0.10: s.w = move_toward(s.w, 0.0, delta * 3.0)
		state[i] = s
		var p := _on_the_way(k, i, _left[i])
		feet[i] = Vector4(p.x, p.y, 1.0 / (one * p.z), p.z)
		var c: Vector3 = SEATS[k][i]
		seat[i] = Vector4(c.x, c.y, 1.0 / (one * c.z), float(int(fposmod((long - _left[i]) / STRIDE * 6.0, 6.0))))
		c = LIONS[k][i]
		lion[i] = Vector4(c.x, c.y, LARGE[k][i] / (one * c.z), 0.0)
