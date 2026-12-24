class_name Governor
extends RefCounted
## Keeps the ball smooth on slow machines by drawing the 3D picture at a lower
## resolution. The words are always drawn at full size.
##
## It only acts on evidence: if a step down does not make frames come faster,
## the picture was not the problem, and the step is taken back.

const STEPS := [[1.0, Viewport.MSAA_4X], [0.84, Viewport.MSAA_4X], [0.72, Viewport.MSAA_2X], [0.60, Viewport.MSAA_2X], [0.50, Viewport.MSAA_DISABLED]]
const LATE := 1.0 / 51.0             # slower than this is worth fixing
const LOOK := 50                     # frames to look at before deciding

var view: Viewport
var step := 0
var most := 3.0e6                    # more 3D pixels than this are wasted on a table
var _seen: Array[float] = []
var _before := 0.0                   # what frames cost before the last step
var _wait := 30                      # frames to ignore after a change
var _settled := false


func _init(v: Viewport, web: bool) -> void:
	view = v
	most = 2.8e6 if web else 6.0e6
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	apply()


func apply() -> void:
	var s := view.get_visible_rect().size
	var cap := minf(1.0, sqrt(most / maxf(s.x * s.y, 1.0)))
	view.scaling_3d_scale = clampf(cap * float(STEPS[step][0]), 0.35, 1.0)
	view.msaa_3d = STEPS[step][1]


func frame(delta: float) -> void:
	if _settled or delta > 0.4: return
	if _wait > 0:
		_wait -= 1
		return
	_seen.append(delta)
	if _seen.size() < LOOK: return
	# the middle of the pack: one hitch is not a slow machine
	_seen.sort()
	var each := 0.0
	var cut := LOOK / 5
	for i in range(cut, LOOK - cut): each += _seen[i] / (LOOK - 2 * cut)
	_seen.clear()
	if _before > 0.0 and each > _before * 0.93:
		# that did not help: something else is holding things up
		step -= 1
		_settled = true
		apply()
		return
	_before = 0.0
	if each > LATE:
		if step >= STEPS.size() - 1:
			_settled = true
			return
		_before = each
		step += 1
		_wait = 12
		apply()
