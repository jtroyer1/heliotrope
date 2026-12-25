extends SceneTree
## Writes the table layout to JSON so the art generator prints everything
## exactly where the physics thinks it is.
func _init() -> void:
	var l := Layout.new()
	var v := func(a) -> Array:
		var o := []
		for p in a: o.append([p.x, p.y])
		return o
	var d := {
		"field": v.call(l.field_pos), "field_c": [Layout.FIELD_C.x, Layout.FIELD_C.y], "field_r": Layout.FIELD_R,
		"lamps": {}, "gi": v.call(l.gi_pos), "walls": [], "posts": [], "bumpers": v.call(Layout.BUMPERS),
		"eyes": v.call(Layout.EYES), "slings": [], "rails": [], "ways": Layout.Way.keys(),
		"disc_c": [Layout.DISC_C.x, Layout.DISC_C.y], "disc_r": Layout.DISC_R,
	}
	for i in Layout.Lamp.COUNT:
		d.lamps[Layout.Lamp.keys()[i]] = {"i": i, "p": [l.lamp_pos[i].x, l.lamp_pos[i].y], "dir": l.lamp_dir[i]}
	for w in l.walls_visual:
		d.walls.append({"pts": v.call(w.pts), "r": w.r, "h": w.h, "kind": w.kind})
	for p in l.prims:
		if p.shape == Layout.Shape.CIRCLE and p.mat != Layout.Mat.BUMPER and p.tag != "up_post" and not p.tag.begins_with("tower"):
			d.posts.append([p.a.x, p.a.y, p.r])
	for r in l.rails:
		var o := []
		for q in r.pts: o.append([q.x, q.y, q.z])
		d.rails.append(o)
	d.slings = [[Layout.SLING_A.x, Layout.SLING_A.y], [Layout.SLING_B.x, Layout.SLING_B.y], [Layout.SLING_C.x, Layout.SLING_C.y]]
	var f := FileAccess.open("res://tools/layout.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	quit()
