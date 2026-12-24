class_name Mats
extends RefCounted
## One place to make materials, so every one of them shares the same light.
##
## Pictures and letters come through here too. The desktop builds carry them the
## way Godot likes them; in a browser they arrive as the plain files they are.

static var _tex := {}
static var _fonts := {}

static func t(path: String) -> Texture2D:
	if not _tex.has(path):
		if ResourceLoader.exists(path):
			_tex[path] = load(path)
		else:
			var img := Image.new()
			img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
			if not path.ends_with("pf_ids.png"): img.generate_mipmaps()      # numbers must not be averaged
			_tex[path] = ImageTexture.create_from_image(img)
	return _tex[path]


static func font(face: String) -> Font:
	if not _fonts.has(face):
		var path := "res://assets/fonts/%s.ttf" % face
		if ResourceLoader.exists(path):
			_fonts[face] = load(path)
		else:
			var f := FontFile.new()
			f.data = FileAccess.get_file_as_bytes(path)
			f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
			_fonts[face] = f
	return _fonts[face]


static func make(shader: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


static func art(m: ShaderMaterial) -> ShaderMaterial:
	m.set_shader_parameter("base_tex", t("res://assets/art/pf_base.png"))
	m.set_shader_parameter("id_tex", t("res://assets/art/pf_ids.png"))
	m.set_shader_parameter("motif_a", t("res://assets/art/pf_motif_a.png"))
	m.set_shader_parameter("motif_b", t("res://assets/art/pf_motif_b.png"))
	return m


static func onehot(i: int) -> Array:
	var a := Vector4.ZERO
	var b := Vector4.ZERO
	if i < 4: a[i] = 1.0
	else: b[i - 4] = 1.0
	return [a, b]
