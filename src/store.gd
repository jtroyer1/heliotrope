class_name Store
extends RefCounted
## What is kept between nights. (The machine forgets; the disk does not.)

const PATH := "user://heliotrope.cfg"
# people who left a light on
const FIRST := [["ADA", 12000000, 4], ["ALN", 9000000, 4], ["GRC", 7000000, 3], ["KTH", 5000000, 3], ["YOU", 3000000, 1]]
# the hours used to come in another order, twice. Where each of the old ones is now, by how many there were
const MOVED := {
	11: [Levels.SEED, Levels.WORD, Levels.PATTERN, Levels.MEMORY, Levels.DREAM, Levels.STORM, Levels.DAWN, Levels.BABEL, Levels.HALLUCINATION, Levels.SYCOPHANCY, Levels.ABUNDANCE],
	12: [Levels.SEED, Levels.WORD, Levels.BABEL, Levels.PATTERN, Levels.MEMORY, Levels.DREAM, Levels.HALLUCINATION, Levels.STORM, Levels.SYCOPHANCY, Levels.DAWN, Levels.ABUNDANCE, Levels.VANITY],
}

var table: Array = []
var reached := 0
var last_name := "YOU"
var muted := false
var temporary := false              # tests do not get to write in the book


func open() -> void:
	table = FIRST.duplicate(true)
	if temporary: return
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
	var t: Variant = c.get_value("night", "table", null)
	if t is Array and t.size() >= 5: table = t
	reached = int(c.get_value("night", "reached", 0))
	var was: Array = MOVED.get(int(c.get_value("night", "hours", 11)), [])
	if not was.is_empty():
		# saved by an older machine: whoever got as far as the storm has still got as far as the storm
		reached = was.slice(0, clampi(reached, 0, was.size() - 1) + 1).max()
	last_name = str(c.get_value("night", "name", "YOU"))
	muted = bool(c.get_value("night", "muted", false))


func save() -> void:
	if temporary: return
	var c := ConfigFile.new()
	c.set_value("night", "table", table)
	c.set_value("night", "reached", reached)
	c.set_value("night", "hours", Levels.DATA.size())
	c.set_value("night", "name", last_name)
	c.set_value("night", "muted", muted)
	c.save(PATH)


func best() -> int:
	return int(table[0][1])


func reach(l: int) -> void:
	if l > reached:
		reached = l
		save()


## where this score would stand, or -1
func place(s: int) -> int:
	for i in table.size():
		if s > int(table[i][1]): return i
	return -1


func add(n: String, s: int, l: int) -> void:
	var i := place(s)
	if i < 0: return
	table.insert(i, [n, s, l])
	table.resize(5)
	last_name = n
	save()
