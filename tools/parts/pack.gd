extends SceneTree
## Things that were modelled (tools/parts/*.py) come in as numbers. This makes meshes of them:
##
##    godot --headless --path . --script tools/parts/pack.gd -- numbers.bin assets/parts/yes_man.res
##
## A resource with nothing in it but its meta: parts, a mesh for everything that moves by itself, and
## where, the point each of them turns about. In the meshes, colour and how much light gets to a place
## are in COLOR; how glossy it is and whether it is metal, in UV. UV2 is for whoever wears a mask.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[0], FileAccess.READ)
	var out := Resource.new()
	var parts := {}
	var where := {}
	for i in f.get_32():
		var name := f.get_pascal_string()
		var at := Vector3(f.get_float(), f.get_float(), f.get_float())
		var n := f.get_32()
		var k := f.get_32()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
		arr[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
		arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
		arr[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n * 8).to_vector2_array()
		arr[Mesh.ARRAY_INDEX] = f.get_buffer(k * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		parts[name] = m
		where[name] = at
	out.set_meta("parts", parts)
	out.set_meta("where", where)
	print("saved ", a[1], " ", error_string(ResourceSaver.save(out, a[1], ResourceSaver.FLAG_COMPRESS)), "  ", where)
	quit()
