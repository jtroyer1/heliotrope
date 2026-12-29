class_name Plates
extends RefCounted
## The photographs behind the table, and the drawer they are kept in (assets/worlds).
##
## Every place was photographed with one set of lamps on at a time, for wide windows and
## for tall ones. tools/worlds is the studio and the darkroom, and shaders/world/print
## puts the light back together. In a browser the page unpacks them (web/boot.js), because
## it can do that already and this engine would have to learn.
##
## All of them together are larger than most telephones would like. So the drawer only holds
## the hour you are in and the ones next to it, and somebody fetches the rest in time.

const OF := {
	Levels.SEED: ["seed", ["base", "sap", "lamps", "phase"]],
	Levels.WORD: ["word", ["base", "a", "b", "neon", "phase"]],
	Levels.SYCOPHANCY: ["theatre", ["base", "spot", "day", "alpha", "gloves", "side"]],
	Levels.BABEL: ["babel", ["grey", "office", "screen", "free", "glow", "alpha", "who"]],
	Levels.PATTERN: ["arcade", ["base", "a", "b", "c", "phase"]],
	Levels.MEMORY: ["lake", ["base", "near", "far", "home", "fly", "wave"]],
	Levels.HALLUCINATION: ["stairs", ["key", "rim", "lamp", "keyb", "rimb", "lampb", "which"]],
	Levels.STORM: ["sea", ["key", "rim", "zapl", "zapr", "lamp", "cover", "wave"]],
	Levels.DAWN: ["field", ["day", "sun", "you", "alpha", "base", "dawn", "when", "mist"]],
	Levels.ABUNDANCE: ["valley", ["base", "sun", "lamp", "alpha", "mist", "things", "shine", "who"]],
	Levels.DREAM: ["clouds", ["key", "rim", "air", "cover", "things", "shine", "there", "moon", "disc"]],
	Levels.VANITY: ["palace", ["bare", "whose", "walk"]],
}
## a graphics card can look at sixteen pictures at once, and one place has more than that.
## Those of one size are kept in a pile
const PILES := {
	Levels.VANITY: {
		"both": ["base", "things"],
		"strips": ["sun", "dusk", "alpha", "shine", "gloam", "lamp"],
		"half_": ["mist", "mistb", "bsun", "bdusk"],
		"steps": ["noon", "low", "own", "there"],
	},
}
const COLOUR := ["base", "spot", "day", "gloves", "free", "curtain", "things", "bare", "whose", "walk"]
const AT := "res://assets/worlds/"

static var dry := false              # this is only a rehearsal: anything will do for a picture
static var _drawer := {}
static var _sheets := {}             # for a pile that is not complete yet
static var _asked := {}              # when somebody was sent for it
static var _told := ""               # what the page was asked for, and when
static var _when := 0


## the names of all pictures one hour needs in a window of this shape: {uniform: [files]}
static func names(l: int, tall: bool) -> Dictionary:
	var out := {}
	if not OF.has(l): return out
	var of := "%s_%s_" % [OF[l][0], "t" if tall else "w"]
	for n: String in OF[l][1]: out[n] = [of + n]
	for n: String in PILES.get(l, {}): out[n] = PILES[l][n].map(func(k: String) -> String: return of + k)
	if l == Levels.SYCOPHANCY: out.curtain = ["curtain"]
	return out


static func _key(files: Array) -> String: return files[0] if files.size() == 1 else files[0] + "+"
static func _is_colour(file: String) -> bool: return file.get_slice("_", file.get_slice_count("_") - 1) in COLOUR


## are all of them here? (Nobody looks when there is no window)
static func have(l: int, tall: bool) -> bool:
	if not OF.has(l) or DisplayServer.get_name() == "headless": return false
	if dry: return true
	for f: Array in names(l, tall).values():
		if not _drawer.has(_key(f)): return false
	return true


## Every frame: these hours are near. Sends for what is missing, hangs up one thing at a time so
## that nobody notices, and puts away what nobody needs any more
static func keep(hours: Array, tall: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	var want := {}
	for l: int in hours:
		for f: Array in names(l, tall).values(): want[_key(f)] = [f, l]
	for k: String in _drawer.keys():
		if not want.has(k): _drawer.erase(k)
	for k: String in _sheets.keys():
		if not want.values().any(func(w: Array) -> bool: return k in w[0]): _sheets.erase(k)
	if OS.has_feature("web"): _ask(want, "%s %s" % [hours, tall])
	for k: String in want:
		if _drawer.has(k): continue
		var all := true
		for f: String in want[k][0]:
			if _sheets.has(f): continue
			var img := _fetch(f)
			all = all and img != null
			if img == null: continue
			_sheets[f] = img
			if all and f == want[k][0][-1]: break
			return
		if not all: continue
		var pile: Array[Image] = []
		for f: String in want[k][0]:
			pile.append(_sheets[f])
			_sheets.erase(f)
		if pile.size() == 1: _drawer[k] = ImageTexture.create_from_image(pile[0])
		else:
			var a := Texture2DArray.new()
			a.create_from_images(pile)
			_drawer[k] = a
		return


## In a browser the page unfolds them, one after the other. It is told what is missing when that
## is something new, and again if nothing has come for a while
static func _ask(want: Dictionary, what: String) -> void:
	var now := Time.get_ticks_msec()
	if what == _told and now - _when < 12000: return
	var missing := PackedStringArray()
	for k: String in want:
		if _drawer.has(k): continue
		for f: String in want[k][0]:
			if not _sheets.has(f) and not FileAccess.file_exists(AT + f + ".raw"): missing.append(f)
	if what != _told: _sweep(want)
	elif missing.is_empty(): return
	_told = what
	_when = now
	var page := JavaScriptBridge.get_interface("HelioPage")
	if page != null: page.want(",".join(missing))


## whatever was unfolded for somebody who has left again
static func _sweep(want: Dictionary) -> void:
	var wanted := []
	for w: Array in want.values(): wanted += w[0]
	if not DirAccess.dir_exists_absolute(AT): return
	for f in DirAccess.get_files_at(AT):
		if f.ends_with(".raw") and not f.trim_suffix(".raw") in wanted: DirAccess.remove_absolute(AT + f)


## the picture, if it has arrived; if not, somebody is on the way
static func _fetch(file: String) -> Image:
	var path := AT + file + ".webp"
	if ResourceLoader.exists(path):
		if not _asked.has(file):
			_asked[file] = 0
			ResourceLoader.load_threaded_request(path)
			return null
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return null
		_asked.erase(file)
		var img: Image = ResourceLoader.load_threaded_get(path)
		var form := Image.FORMAT_RGB8 if _is_colour(file) else Image.FORMAT_L8
		if img != null and img.get_format() != form:
			img = img.duplicate()
			img.convert(form)
		return img
	# the size, how many numbers a dot has, and then the dots
	path = AT + file + ".raw"
	if FileAccess.file_exists(path):
		var raw := FileAccess.get_file_as_bytes(path)
		DirAccess.remove_absolute(path)
		_when = Time.get_ticks_msec()
		return Image.create_from_data(raw.decode_u16(0), raw.decode_u16(2), false, Image.FORMAT_L8 if raw[4] == 1 else Image.FORMAT_RGB8, raw.slice(8))
	return null


static func _blank(files: Array) -> Texture:
	var pile: Array[Image] = []
	for f: String in files: pile.append(Image.create_empty(4, 4, false, Image.FORMAT_RGB8 if _is_colour(f) else Image.FORMAT_L8))
	if pile.size() == 1: return ImageTexture.create_from_image(pile[0])
	var a := Texture2DArray.new()
	a.create_from_images(pile)
	return a


## hang them up
static func dress(m: ShaderMaterial, l: int, tall: bool) -> void:
	var all := names(l, tall)
	for n: String in all: m.set_shader_parameter(n, _blank(all[n]) if dry else _drawer[_key(all[n])])
	m.set_shader_parameter("tall", 1.0 if tall else 0.0)
