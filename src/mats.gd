class_name Mats
extends RefCounted
## One place to make materials, so every one of them shares the same light.
##
## Pictures and letters come through here too. The desktop builds carry them the
## way Godot likes them; in a browser they arrive as the plain files they are.

static var _tex := {}
static var _codes := {}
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


## A shader takes a moment to be made ready. Whoever has gone to that trouble once keeps it:
## otherwise it would be thrown away with the last thing that was painted with it, and the
## night would stumble at every change of hour
static func code(shader: String) -> Shader:
	if not _codes.has(shader): _codes[shader] = load("res://shaders/%s.gdshader" % shader)
	return _codes[shader]


static func make(shader: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = code(shader)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


static func art(m: ShaderMaterial) -> ShaderMaterial:
	m.set_shader_parameter("base_tex", t("res://assets/art/pf_base.png"))
	m.set_shader_parameter("id_tex", t("res://assets/art/pf_ids.png"))
	m.set_shader_parameter("motif_a", t("res://assets/art/pf_motif_a.png"))
	m.set_shader_parameter("motif_b", t("res://assets/art/pf_motif_b.png"))
	m.set_shader_parameter("motif_c", t("res://assets/art/pf_motif_c.png"))
	m.set_shader_parameter("motif_d", t("res://assets/art/pf_motif_d.png"))
	return m


## which channel of which picture holds an engraving. (The eighth is not one: it is gold dust,
## for all of them. The thirteenth has a picture to itself)
static func onehot(i: int) -> Array:
	var out := [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	out[i / 4][i % 4] = 1.0
	return out
