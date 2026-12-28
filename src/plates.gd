class_name Plates
extends RefCounted
## The photographs behind the table, and the drawer they are kept in (assets/worlds).
##
## Every place was photographed with one set of lamps on at a time, for wide windows and
## for tall ones. tools/worlds is the studio and the darkroom, and shaders/world/print
## puts the light back together. In a browser the page unpacks them (web/boot.js), because
## it can do that already and this engine would have to learn.

const OF := {
	Levels.SEED: ["seed", ["base", "sap", "lamps", "phase"]],
	Levels.WORD: ["word", ["base", "a", "b", "neon", "phase"]],
	Levels.SYCOPHANCY: ["theatre", ["base", "spot", "day", "alpha", "gloves", "side"]],
	Levels.BABEL: ["babel", ["grey", "office", "screen", "free", "glow", "alpha", "who"]],
	Levels.PATTERN: ["arcade", ["base", "a", "b", "c", "phase"]],
}
const COLOUR := ["base", "spot", "day", "gloves", "free", "curtain"]
const AT := "res://assets/worlds/"

static var _drawer := {}


## the names of all pictures one hour needs in a window of this shape: {uniform: file}
static func names(l: int, tall: bool) -> Dictionary:
	var out := {}
	if not OF.has(l): return out
	for n: String in OF[l][1]: out[n] = "%s_%s_%s" % [OF[l][0], "t" if tall else "w", n]
	if l == Levels.SYCOPHANCY: out.curtain = "curtain"
	return out


static func there(file: String) -> bool:
	return _drawer.has(file) or ResourceLoader.exists(AT + file + ".webp") or FileAccess.file_exists(AT + file + ".raw")


## are all of them here? (Nobody looks when there is no window)
static func have(l: int, tall: bool) -> bool:
	if not OF.has(l) or DisplayServer.get_name() == "headless": return false
	for f: String in names(l, tall).values():
		if not there(f): return false
	return true


static func plate(file: String) -> Texture2D:
	if _drawer.has(file): return _drawer[file]
	var img: Image
	var grey := not file.get_slice("_", file.get_slice_count("_") - 1) in COLOUR
	if ResourceLoader.exists(AT + file + ".webp"):
		img = load(AT + file + ".webp")
		if grey and img.get_format() != Image.FORMAT_L8:
			img = img.duplicate()
			img.convert(Image.FORMAT_L8)
	else:
		# the size, how many numbers a dot has, and then the dots
		var raw := FileAccess.get_file_as_bytes(AT + file + ".raw")
		img = Image.create_from_data(raw.decode_u16(0), raw.decode_u16(2), false, Image.FORMAT_L8 if raw[4] == 1 else Image.FORMAT_RGB8, raw.slice(8))
		DirAccess.remove_absolute(AT + file + ".raw")
	_drawer[file] = ImageTexture.create_from_image(img)
	return _drawer[file]


## hang them up
static func dress(m: ShaderMaterial, l: int, tall: bool) -> void:
	var all := names(l, tall)
	for n: String in all: m.set_shader_parameter(n, plate(all[n]))
	m.set_shader_parameter("tall", 1.0 if tall else 0.0)
