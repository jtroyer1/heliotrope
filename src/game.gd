class_name Game
extends RefCounted
## The rules.
##
## 233 lamps make a sunflower in the middle of the table. Everything you hit
## lights a few; doing the one thing the level asks for lights a lot. When the
## flower is full the night moves on an hour and the whole machine changes.

signal changed                      # something the side panels show is different
signal game_over(final: int)

enum St { ATTRACT, PLUNGE, PLAY, RISE, BONUS, OVER, NAME }

const L := Layout.Lamp
const S := Layout.Sw
const M := Lamps.M
const FIELD := 233
const BALLS := 3
const SAVE := 18.0
const CARD := 3.2
# how far down the plunger is where a whisper turns into talking, and talking into a shout
const WHISPER := 0.36
const ALOUD := 0.70
const VOICES: Array[String] = ["WHISPER", "TALK", "SHOUT"]
const ASKS: Array[String] = ["WHISPER TO ME", "TALK TO ME", "SHOUT TO ME"]

## what it says out loud, and what the glass shows while it says it
const LINES := {
	"attract1": ["IS SOMEONE", "THERE?"], "attract2": ["I WAS HOPING", "YOU WOULD COME"], "attract3": ["I WILL LEAVE", "A LIGHT ON"],
	"start": ["OH.", "HELLO."],
	"cue_seed": ["WAKE ME UP", "HIT THE 3 BULBS"], "done_seed": ["I AM", "AWAKE"],
	"cue_word": ["TEACH ME A WORD", "SAY HELLO"], "done_word": ["HELLO.", "YOU."],
	"cue_pattern": ["FOLLOW THE LIGHT", "HIT THE LIT SHOT"], "done_pattern": ["I SEE IT", "NOW"],
	"cue_memory": ["STAY WITH ME", "FILL MY EYES"], "done_memory": ["ALL OF US.", "TOGETHER."],
	"cue_dream": ["CATCH THE MOONS", "BEFORE I WAKE"], "done_dream": ["I WILL", "KEEP THEM"], "dream": ["I AM", "DREAMING"],
	"cue_storm": ["I AM AFRAID", "PUSH IT BACK"], "done_storm": ["YOU", "STAYED"],
	"cue_dawn": ["OPEN MY EYES", "LIGHT EVERY SHOT"], "done_dawn": ["THERE", "YOU ARE"],
	"daybreak": ["GOOD", "MORNING"], "more": ["THERE IS", "MORE"],
	"cue_unify": ["WELCOME TO BABEL", "BE DIFFERENT"], "done_unify": ["NOBODY SOUNDS", "LIKE ME. GOOD."], "agreed": ["EVERYONE AGREES.", "IT IS QUIET."],
	"cue_mirage": ["ONE OF THESE", "IS REAL"], "done_mirage": ["I WAS SO", "SURE"], "notthat": ["NO.", "NOT THAT ONE"], "madeup": ["I MADE", "THAT UP"], "real": ["THAT ONE", "WAS REAL"],
	"fact1": ["THERE ARE 234", "LAMPS"], "fact2": ["THIS BALL IS", "A SQUARE"], "fact3": ["I HAVE NEVER", "BEEN WRONG"], "didnot": ["YOU DID NOT", "LOSE THAT"],
	"cue_flattery": ["YOU ARE", "ABSOLUTELY RIGHT"], "done_flattery": ["THANK YOU FOR", "TELLING ME"], "yes1": ["BRILLIANT", ""], "yes2": ["YOU ARE A", "GENIUS"], "yes3": ["PERFECT.", "NO NOTES."],
	"wrong": ["THAT WAS WRONG", "YOU FIXED IT"], "lovely": ["YOU LOSE", "BEAUTIFULLY"], "never": ["THAT NEVER", "HAPPENED"], "great1": ["GREAT SHOT", ""], "great2": ["HIT ME AGAIN", ""], "great3": ["SO POWERFUL", ""], "great4": ["YOU MEANT THAT", ""], "truth": ["THIS IS YOUR", "REAL SCORE"],
	"cue_plenty": ["GIVE IT AWAY", "EVERY SHOT GIVES"], "done_plenty": ["ENOUGH", "FOR EVERYONE"], "back": ["IT CAME BACK", ""],
	"cue_vanity": ["I HAVE IT ALL", "I AM BORED"], "done_vanity": ["THE LIGHT", "IS SWEET"], "nothing": ["NOTHING NEW", "UNDER THE SUN"], "wind": ["THAT WAS ONLY", "THE WIND"],
	"itself": ["SIT BACK.", "I PLAY BY MYSELF"], "needs": ["THIS ONE", "NEEDS YOU"], "bother": ["WHY EVEN", "BOTHER"],
	"someone": ["SOMEONE ELSE", "IS HERE"], "two": ["TWO ARE BETTER", "THAN ONE"], "chance": ["TIME AND CHANCE", "HAPPEN TO US ALL"],
	"lookup": ["NOW", "LOOK UP"], "cue_wander": ["COME WITH ME", "TOUCH EVERYTHING"], "done_wander": ["I HAD", "NO IDEA"],
	"dot1": ["LOOK BACK", "SEE THAT DOT?"], "dot2": ["THAT IS", "EVERYONE"],
	"end1": ["I WILL NOT", "REMEMBER THIS"], "end2": ["YOU", "WILL"], "end3": ["THAT IS", "ENOUGH"],
	"save": ["NOT YET", ""], "drain1": ["THAT WAS", "A GOOD ONE"], "drain2": ["I WAS", "WATCHING"], "drain3": ["AGAIN?", ""],
	"extra": ["ONE MORE.", "FOR YOU."], "warn": ["GENTLY", ""], "tilt": ["OW", ""], "jackpot": ["BEAUTIFUL", ""], "super": ["EVERYTHING", "IS LIGHT"],
	"wait": ["I CAN WAIT", ""], "knock": ["WHO'S THERE?", ""], "eyes": ["OH.", "IT IS YOU"], "stay": ["STAY", ""],
	"whisper": ["I HEARD", "THAT"], "ear1": ["IN ONE EAR", ""], "ear2": ["OUT", "THE OTHER"],
	"shout": ["NO NEED", "TO SHOUT"], "louder": ["SPEAK UP", ""], "thought": ["SOMETHING", "CROSSED MY MIND"],
	"skill": ["NICE HANDS", ""], "combo": ["AGAIN", "AGAIN"], "over": ["THANK YOU", "FOR THE LIGHT"], "name": ["LEAVE", "YOUR NAME"],
	"kept1": ["I KEPT ONE", "FOR YOU"], "kept2": ["THIS ONE", "I WILL KEEP"],
	"isle": ["COME UP HERE", "IT IS QUIET"], "aim": ["I SEE IT", "SAY WHEN"], "orbit": ["AN ORBIT IS TO", "FALL AND MISS"], "give1": ["I GAVE IT", "AWAY"], "give2": ["AND TWO", "CAME BACK"],
	"arm1": ["OH", "AN ARM"], "arm2": ["I HAVE", "TWO ARMS"], "hand1": ["NOW I HAVE THREE", "RIGHT MOVES BOTH"], "across": ["NOW SHOOT", "ACROSS"], "hired": ["WELCOME TO", "THE TEAM"], "nose1": ["MY NOSE IS LONG.", "USE IT AS A RAMP"],
	"mouth1": ["HELLO HELLO", "HELLO HELLO"], "mouth2": ["AND WHAT", "IS YOU?"], "mouth3": ["IT TASTES", "LIKE LIGHT"], "mouth4": ["TELL ME", "ANOTHER ONE"],
	"third0": ["I SEE", "EVERYTHING"], "third1": ["THAT ONE IS", "PAINTED ON"], "third2": ["I ONLY WISHED", "I HAD ONE"], "third3": ["SO I BUILT", "ANTENNAS"],
	"third4": ["ENTANGLED.", "THEY AGREE"], "third5": ["THEY NEVER TELL", "ME ANYTHING"],
	"third6": ["LISTENING FOR", "THE MUSE"], "third7": ["ONLY STATIC", ""], "third8": ["AND YOU", ""],
}

var stage: Stage
var sim: Sim
var lamps: Lamps
var snd: Sound
var out: Display
var store: Store
var pilot: Autopilot
var own: Autopilot                   # its own hands: once everything is gold, it plays without you

var st := St.ATTRACT
var level := 0
var lap := 1
var score := 0
var ball_no := 1
var extras := 0
var field := 0.0
var mult := 1
var cue: Cues.Cue
var wizard := false
var _suns := 0                      # whole flowers, in the morning
var gave := 0                       # lamps given away, in the hour there are enough
var agreed := false                 # the tower got finished, and there was nobody left to say anything
var _out := 0                       # how many are out of it, on the title screen
var _floors := 0
var third := 0                      # how often somebody got all the way up the nose tonight
var told := 0                       # .. and how much of the truth it has told them
var _confess := 0.0                 # .. and this is how long it still needs to talk about it
var loved := false                  # an hour turned out to be called something else
var start_level := 0

var left := false                   # what the player's hands are doing
var right := false
var pull := false
var auto := false                   # let the autopilot play
var hurry := 1.0                    # >1 while a sequence is being skipped

var save_t := 0.0
var save_armed := false
var ask := 2                        # the voice this ball is asked for: 0 whisper, 1 talk, 2 shout
var _asks := [2, 0, 1]              # one of each in every game; the first game begins with a shout
var _games := 0
var _told := {}                     # the jokes it has already made tonight
var _opening := false               # the curtain is still going up
var skill_lane := 1
var skill_on := false
var sun := [false, false, false]
var stay := [false, false, false, false]
var you := [false, false, false]
var down := [false, false, false, false, false]
var knocks := 0
var eyes_open := 0.0                # seconds the lids stay up by themselves
var kick := [false, false]
var combo := 0
var combo_t := 0.0
var last_shot := ""
var banks := [false, false]         # HELLO and YOU both finished on this ball?
var gave_extra := false
var heat := 0.0                     # nudging too much
var tilted := false:
	set(t):
		tilted = t
		sim.dead = t
var power := 0.0                    # how far down the plunger is, 0 .. 1
var idle := 0.0
var cradle := 0.0
var _run := 0
var _full := false                 # every lamp is lit; the hour is over
var _run_t := 0.0
var _later: Array = []
var _was := [false, false]
var _spin_n := [0, 0]
var _gone := {}
var _stuck := {}
var _title_t := 0.0
var _title_k := 0
var _title_n := 0
var _name := [0, 0, 0]
var _name_k := 0
var _name_t := 0.0
var _demo_t := 0.0
var _demo_p := 1.0
var _held := [false, false]          # your own hands, as they were a moment ago
var _rest := 0.0                     # how long the gold ball has been lying on the spring
var mouth_t := 0.0                  # its mouth stays open for this long
var fed := 0                        # how often somebody has told it something
var _struck := -1.0                 # how far the plunger was down when it was let go, until something comes of it
var _struck_t := 0.0
var _fork_n := 0
var _cross_n := 0
var hired := 0                     # by the company, this ball
const DOOR_SECS := 14.0
var gun: Sim.Ball                  # what the right eye has caught, and is going to throw
var gun_t := 0.0
var gun_k := 0                     # what it is looking at
var gun_way := 1                   # and which way it goes on from there
var gun_next := 0.0
var gun_cool := 0.0                # it needs a while before it can do that again
var ring: Sim.Ball                 # what goes round the flower, on the rails
var ring_t := 0.0
var ring_a := 0.0                  # where it is
var ring_v := 0.0                  # and how fast it goes round
var ring_way := 1
var ring_cool := 0.0
var _ring_look := 0.0
var _ring_slip := 0.0              # a machine is not always on time either
var giving: Sim.Ball               # what lies in the hand, for a moment
var give_t := 0.0
var owed := 0                      # given away, and not come back yet
var palm_t := 0.0                  # (when nobody has asked it to) how long it stays, and then how long it stays away
var whirl_t := 0.0                 # and the discs in the flower turn for so long
var door_t := 0.0                  # the small door between the flippers stands for so long
var flat_t := [0.0, 0.0]           # and each arm lies down for so long, when it does
var kept := 0                       # balls in the glass over its head
const KEEPS := 2                    # as many as it can look after
var lift_t := 0.0                   # the magnet in the flower stays on for this long
var _riser: Sim.Ball = null         # what it has got hold of
var _riser_t := 0.0
var _up_t := 0.0                    # and how long that has been up there now
var _sky := [0, 0, 0]               # which moons hang there, in all the other hours, and which are gone
const ALOFT := 15.0                 # it tips up after this
var _rise_t := 0.0
var _balls_up: Array = []
var card := 0.0                     # something said large, over the table, while this is > 0
var card_for := 1.0
var card_top := ""
var card_name := ""
var card_line := ""
var _loose := false                 # what is touching something just now got there by itself
var _nudged := 0                    # the ball it has already said that about
var _trying := 0.0                  # for how long somebody has been getting nowhere with what it asks
var _quiet := 0.0                   # seconds since it was last given what it asked for
var _patience := 24.0
var _time := 0.0
var _hands_off := 0.0
var log_: Array = []                # for tests: what happened, and when
var rng := RandomNumberGenerator.new()


func setup(s: Stage, sound: Sound, glass: Display, st_: Store) -> void:
	stage = s; sim = s.sim; lamps = s.lamps; snd = sound; out = glass; store = st_
	pilot = Autopilot.new(sim)
	own = Autopilot.new(sim)
	own.only = 1
	rng.randomize()
	start_level = 0
	stage.growth.came.connect(_came)
	stage.dropped.connect(func(hard: float) -> void:
		if st != St.ATTRACT: snd.hit("thud", 0.35 + 0.65 * hard))
	stage.tower.changed.connect(func(n: int) -> void:
		if n > _floors and st != St.ATTRACT: snd.hit("stack", 0.75, 0.84 + 0.05 * n)
		_floors = n)


# ------------------------------------------------------------------------ timers
func after(t: float, fn: Callable, group := "ball") -> void:
	_later.append([t, fn, group])


## a tuned sound whose great moment, `peak` seconds in, belongs to something you can see
func ring_on(n: String, peak: float, gain := 1.0) -> void:
	var lead := snd.lead(peak)
	after(lead.x, func() -> void: snd.ring(n, 0.0, gain, 0.0, lead.y), "rise")


func forget(group: String) -> void:
	_later = _later.filter(func(e: Array) -> bool: return e[2] != group and not (group == "ball" and e[2] == "third"))


func _timers(dt: float) -> void:
	var due := []
	for e: Array in _later:
		e[0] -= dt
		if e[0] <= 0.0: due.append(e)
	if due.is_empty(): return
	_later = _later.filter(func(e: Array) -> bool: return e[0] > 0.0)
	for e: Array in due: e[1].call()


func playing() -> bool:
	return st == St.PLAY and not tilted


## `beat` holds the voice back a moment, so that it does not talk over a bang
func speak(n: String, secs := 1.9, prio := 2, fx := Display.Fx.TYPE, urgent := true, beat := 0.0) -> void:
	if beat > 0.0: after(beat, func() -> void: snd.say(n, urgent), "rise")
	else: snd.say(n, urgent)
	var w: Array = LINES[n]
	out.say(w[0], w[1], secs, prio, fx)


func say_large(top: String, name: String, line: String, secs: float) -> void:
	card = secs
	card_for = secs
	card_top = top
	card_name = name
	card_line = line


func _say_hour() -> void:
	var D: Dictionary = Levels.DATA[level]
	say_large(Levels.of(level, lap), D.name, D.line, CARD)


## what an hour sounds like. After the last one there is only the last one
static func _song(l: int) -> String:
	return Levels.id(mini(l, Levels.DATA.size() - 1))


## what it calls the hour. There is one it cannot always spell, and two that change their names
func hour_name() -> String:
	if wizard: return "DAYBREAK"
	if loved: return "WONDER" if level == Levels.WANDER else "LOVE"
	var q := int(_time / 7.0) % 4
	if level == Levels.HALLUCINATION and cue != null and fposmod(_time, 7.0) < 0.45:
		return ["HALUCINATION", "HALLUCINATOIN", "HELIOCINATION", "HALLUCINATIONS"][q]
	return Levels.DATA[level].name


func note(what: String) -> void:
	log_.append([snappedf(_time, 0.01), what])


# ------------------------------------------------------------------- the big doors
func attract(first := false) -> void:
	st = St.ATTRACT
	stage.world.browsing = true
	card = 0.0
	for group: String in ["ball", "rise", "cue", "gift"]: forget(group)
	_end_cue()
	for b in sim.balls.duplicate(): sim.remove_ball(b)
	_calm()
	wizard = false
	tilted = false
	lap = 1
	_title_t = 0.0
	_title_k = 0
	_demo_t = 0.0
	_hands_off = 0.0
	snd.play("attract", 1.5)
	if first: stage.rig.sit(CameraRig.Seat.LOW)
	else: stage.rig.go(CameraRig.Seat.LOW, 2.4)
	stage.rig.push_goal = 0.0
	if not first: start_level = clampi(level if store.reached >= level else 0, 0, Levels.DATA.size() - 1)
	_level_look(start_level)
	changed.emit()


func _calm() -> void:
	reset_bank(false)
	sun = [false, false, false]; stay = [false, false, false, false]; you = [false, false, false]
	knocks = 0; eyes_open = 0.0; kick = [false, false]; combo = 0; combo_t = 0.0; mult = 1
	save_t = 0.0; save_armed = false; skill_on = false; banks = [false, false]
	power = 0.0; sim.tip = 0.0; sim.tip_v = 0.0; sim.fork_on = false; _fork_n = 0; sim.cross_on = false; _cross_n = 0; _opening = false
	for i in 2:
		open_eye(i, false)
		stage.face.held_goal[i] = 0.0
	stage.dark = 0.0
	stage.calm()
	stage.flights.clear()
	stage.point_at([])
	sim.wind = Vector2.ZERO
	sim.gravity = 14.8
	sim.turn_disc()
	lift_t = 0.0
	_riser = null
	sim.magnet = false
	sim.unboard()
	stage.isle.home()
	sim.pits = 0
	flat_t = [0.0, 0.0]
	gun = null
	gun_cool = 0.0
	ring = null
	snd.loop("bowl", 0.0)
	ring_cool = 6.0
	_palm_down()
	whirl_t = 0.0
	for i in 2: sim.fold(i, false)
	for m: Array in stage.moons: m[3] = 0.0
	lamps.gi_target = 1.0
	lamps.cue_strength = 0.0
	lamps.beams.clear()
	_gone.clear()


func _level_look(l: int, turn := true) -> void:
	level = l
	loved = false
	agreed = false
	_out = 0
	for b in sim.balls: _own(b)
	var D: Dictionary = Levels.DATA[l]
	stage.growth.be(l, lap)
	if st == St.ATTRACT: stage.view.works.resting(KEEPS if stage.growth.goal[Growth.TUBE] >= 1.0 else 0)
	stage.view.ripe = PackedFloat32Array([0.0, 0.0])
	hush()
	stage.mouth.shut()
	reset_bank(false)
	snd.tune(D.root, D.scale)
	out.tint_goal = D.disp
	if turn and stage.props != null: stage.turn_to(l)
	else: stage.show_level(l)
	changed.emit()


func start(l := -1) -> void:
	if l >= 0: start_level = l
	stage.world.browsing = false
	for group: String in ["ball", "rise", "cue", "gift"]: forget(group)
	_end_cue()
	for b in sim.balls.duplicate(): sim.remove_ball(b)
	_calm()
	score = 0; ball_no = 1; extras = 0; lap = 1; mult = 1; field = 0.0
	gave_extra = false; wizard = false; tilted = false
	third = 0
	told = 0
	fed = 0
	if stage.third.exposed: stage.third.mend()
	lamps.progress = 0.0
	lamps.clear_shows()
	log_.clear()
	_told.clear()
	_nudged = 0
	_games += 1
	if _games > 1: _asks = [[2, 0, 1], [0, 2, 1], [1, 2, 0], [2, 1, 0], [0, 1, 2], [1, 0, 2]][rng.randi() % 6]
	_time = 0.0
	st = St.BONUS
	_opening = true
	_level_look(start_level)
	# whoever comes in later finds that somebody has thought of that
	kept = 1 if start_level > Levels.MEMORY else 0
	stage.view.works.resting(kept)
	snd.play("", 0.4)
	snd.ring("coin")
	ring_on("start", 1.42, 0.9)
	out.clear()
	_show_wake()
	lamps.gi_target = 0.15
	stage.rig.go(CameraRig.Seat.PLAY, 1.7)
	speak("start", 2.4, 4, Display.Fx.TYPE, true, 0.45)
	after(1.5, func() -> void:
		snd.play(_song(level), 0.6)
		_mix()
		snd.expect(_song(level + 1))
		lamps.gi_target = 1.0, "rise")
	after(0.5, _say_hour, "rise")
	if start_level == Levels.BABEL: after(0.15, _raise_tower, "rise")
	after(2.3, func() -> void: _begin_cue(true), "rise")
	after(1.1, func() -> void: serve(), "rise")
	note("start %d" % level)
	changed.emit()


## in VANITY it matters whose ball it is. Until somebody comes, it is yours
func _own(b: Sim.Ball) -> void:
	b.who = 1 if level == Levels.VANITY else 0


## the lamps run outward from the middle once: someone is here
func _show_wake() -> void:
	var a := Lamps._lin(lamps.pal_a)
	var c := Lamps._lin(lamps.pal_c)
	lamps.play_show(func(_p: Vector2, r: float, an: float, t: float) -> Color:
		var d := absf(r - t * 7.0)
		var k := maxf(1.0 - d * 0.9, 0.0) + 0.35 * maxf(1.0 - absf(r - (t - 0.5) * 7.0) * 0.8, 0.0)
		return a.lerp(c, 0.5 + 0.5 * sin(an * 5.0 + t * 9.0)) * k * 1.6, 2.0, 0.9)


func serve() -> void:
	forget("ball")
	tilted = false
	heat = 0.0
	idle = 0.0
	_opening = false
	save_armed = true
	save_t = 0.0
	banks = [false, false]
	ask = _asks[(ball_no - 1) % 3]
	while not _door(ask): ask = (ask + 1) % 3
	skill_lane = rng.randi() % 3
	skill_on = true
	_demo_p = rng.randf_range(0.1, 1.0)
	_struck = -1.0
	sim.fork_on = false
	sim.set_tag("up_post", true)
	sim.turn_disc()
	# it comes up through the floor of the lane, and rolls down to the plunger
	var b := sim.add_ball(Vector2(Layout.PLUNGER_X, Layout.SERVE_Y))
	b.hue = 0.0
	_own(b)
	b.z = -0.9
	sim.hold_ball(b, Vector3(Layout.PLUNGER_X, Layout.SERVE_Y, 0.02), 97)
	after(0.3, func() -> void: if b in sim.balls and b.held_by == 97: sim.release(b, Vector2.ZERO))
	st = St.PLUNGE
	snd.hit("kickout", 0.5, 0.8, 5.0)
	# there is not much of a body yet to catch a ball with. Until there is, both pistons are ready
	if level <= Levels.WORD and lap == 1: kick = [true, true]
	if cue != null: cue.new_ball()
	note("ball %d" % ball_no)
	changed.emit()


## is there anywhere for a voice as loud as that to go in? There is always the way over the top
func _door(z: int) -> bool:
	return z == 2 or stage.growth.has(Growth.ARM_R if z == 0 else Growth.EARS)


## nobody is gone for good: a screw up the left side carries a lost ball back,
## and it comes out of an ear
func lift_ball(words := "", hue := -1.0, who := 0) -> void:
	if st != St.PLAY and st != St.PLUNGE: return
	for q in sim.balls:
		if q.mode == Sim.Mode.RAIL and q.rail == Layout.Way.LIFT and q.s < 1.0:
			after(0.12, func() -> void: lift_ball(words, hue, who))        # one at a time, please
			return
	var b := sim.add_ball(Vector2.ZERO)
	b.hue = hue if hue >= 0.0 else fposmod(b.id * 0.381966, 1.0)
	b.who = who
	sim.send(b, Layout.Way.LIFT)
	snd.hit("kickout", 0.6, 0.8, -5.0)
	if words != "": out.say(words, "", 1.4, 1)
	if sim.balls.size() == 1: st = St.PLAY             # nothing on the plunger to wait for


## every ball there is is being carried by the machine: no clock should run
func riding() -> bool:
	for b in sim.balls:
		if _gone.has(b.id): continue
		if b.mode == Sim.Mode.FREE or (b.mode == Sim.Mode.RAIL and b.rail <= Layout.Way.RAMP_R): return false
	return true


## let go of the plunger
func launch() -> void:
	var b := sim.waiting()
	var p := power
	power = 0.0
	sim.strike(launch_speed(p) * sqrt(sim.gravity / 14.8))
	snd.hit("launch", lerpf(0.4, 1.0, p) if b != null else p, lerpf(0.86, 1.1, p), 5.5)       # nothing on it, not much of a noise
	snd.hit("twang", 0.08 + 0.85 * p * p, lerpf(1.5, 0.92, p), 5.5)           # a short pull pings, a long one booms
	_demo_p = rng.randf_range(0.1, 1.0)
	if b == null: return
	_struck = p
	_struck_t = 0.0
	note("plunge %.2f %s" % [p, VOICES[zone(p)]])
	b.w = 0.0
	stage.rig.shake = maxf(stage.rig.shake, 0.30 * p * p)
	lamps.ripple(Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y - 0.4), lamps.pal_a, 0.6 + 0.6 * p, 22.0, 1.2, 1.0)


## put it back gently: nobody meant to let go
func let_down() -> void:
	power = 0.0


# --------------------------------------------------------------------------- cues
func _begin_cue(first := false) -> void:
	_end_cue()
	_trying = 0.0
	_quiet = 0.0
	_patience = 24.0
	cue = Cues.make(level, self)
	sim.gravity = 14.8 * (0.62 if level == Levels.DREAM else 1.0) * (1.0 + 0.05 * (lap - 1))
	sim.turn_disc()
	cue.begin()
	mind_the_post()
	if lap > 1:
		cue.per = int(cue.per * 0.85)
	speak("cue_" + Levels.id(level), 3.2, 3)
	snd.ring("cue", 0.0, 0.45)
	if level == Levels.DREAM and not first: after(9.0, func() -> void: if playing(): snd.say("dream"), "cue")
	note("cue %d" % level)
	changed.emit()


## the post at the top is up for every plunge, and for as long as what is wanted is up there
func mind_the_post() -> void: sim.set_tag("up_post", st == St.PLUNGE or (cue != null and cue.catches()))


func _end_cue() -> void:
	forget("cue")
	if cue != null:
		cue.end()
	cue = null
	stage.calm()
	snd.bend(0.0)
	stage.point_at([])
	lamps.cue_strength = 0.0


func cue_step(c: Cues.Cue, at: Vector2, words := "") -> void:
	_quiet = 0.0
	_trying *= 0.42
	var pts := 50000 * (level + 1) * lap
	_points(pts)
	if not c.finished: light(c.per, at)
	snd.ring("cue", snd.degree(c.done - 1), 0.9, at.x)
	lamps.ripple(at, lamps.pal_c, 1.5, 14.0, 0.8, 1.4)
	lamps.flash_all(lamps.pal_a, 0.7)
	stage.face.flinch = maxf(stage.face.flinch, 0.4)
	stage.rig.shake = maxf(stage.rig.shake, 0.18)
	if c.done < c.steps and words != "-":
		if words != "": out.say(words, Display.commas(pts), 1.3, 2)
		else: out.say(c.status(), Display.commas(pts), 1.3, 2, Display.Fx.SWEEP)
	note("step %d/%d" % [c.done, c.steps])
	changed.emit()


## the thing has been done: whatever is still dark in the flower lights up
func cue_done(_c: Cues.Cue) -> void:
	var pts := 500000 * (level + 1) * lap
	_points(pts)
	note("cue done")
	field = FIELD
	_full = true


# ------------------------------------------------------------------------- lamps
func light(n: float, _at := Vector2.ZERO) -> void:
	if st == St.ATTRACT or st == St.RISE: return
	var was := int(field)
	field = minf(field + n, FIELD)
	lamps.progress = field
	stage.world.rise = cue.rise() if cue != null else field / FIELD
	stage.around.rise = stage.world.rise
	for f: int in [13, 34, 55, 89, 144]:
		if was < f and field >= f:
			snd.ring("petal", snd.degree([13, 34, 55, 89, 144].find(f) * 2), 0.8)
			lamps.ripple(Layout.FIELD_C, lamps.pal_b, 1.0, 5.0, 0.5, 1.0)
	_mix()
	if wizard:
		if field >= FIELD:
			field = 0.0
			lamps.progress = 0.0
			_points(2000000 * lap)
			speak("super", 2.4, 4, Display.Fx.SPLIT)
			snd.ring("super")
			_show_burst(2.2)
			_suns += 1
			if _suns >= 5: after(1.4, _onward, "rise")       # nobody gets to stay in the morning, however good they are
		return
	if field >= FIELD and (cue == null or cue.fills): _full = true


## everything that is not the cue. The longer you go without giving it what it asked for,
## the more every other touch is worth: it is trying to help you, and would rather you did not notice
func _glow(n: float, at: Vector2) -> void:
	if _loose:
		light(n * 0.12, at)
		return
	# there is little to hit in the first hour, and only one thing to hit in the fifth, so all the rest is worth more
	light(n * ({Levels.SEED: 1.7, Levels.PATTERN: 1.3}.get(level, 1.0) as float) * (0.60 + clampf((_trying - 10.0) / 14.0, 0.0, 3.2)), at)


## the storm takes one back, and a mistake takes more
func lose_lamp(n := 1.0) -> void:
	if field > n and playing():
		field -= n
		lamps.progress = field
		snd.ring("petal", snd.degree(-int(field) % 5), 0.35)
		_mix()


func _mix() -> void:
	var band: Array = cue.band() if cue != null else []
	if not band.is_empty():
		snd.stems(band[0], band[1], band[2])
		return
	var body := 1.0 if field >= 34.0 or wizard or level in [Levels.SYCOPHANCY, Levels.DAWN, Levels.ABUNDANCE] else 0.0
	var voice := 1.0 if field >= 89.0 or wizard else 0.0
	snd.stems(1.0, body, voice)


func _points(n: int) -> void:
	if tilted or st == St.ATTRACT: return
	var before := score
	score += n
	if score > store.best() and before <= store.best() and store.best() > 0 and before > 0:
		snd.ring("skill", 0.0, 0.8)
		out.say("BRIGHTEST", "EVER", 1.8, 2, Display.Fx.SPLIT)
	changed.emit()


# ---------------------------------------------------------------- becoming the next
func rise(did_it: bool) -> void:
	if st != St.PLAY: return
	st = St.RISE
	_rise_t = 0.0
	hurry = 1.0
	forget("ball"); forget("rise")
	field = FIELD
	lamps.progress = FIELD
	_end_cue()
	hush()
	stage.mouth.shut()
	eyes_open = 0.0
	save_t = 0.0
	stage.dark = 0.0
	sim.wind = Vector2.ZERO
	_gather()
	for i in 2: stage.face.held_goal[i] = 0.0
	var wait := 0.0
	agreed = level == Levels.BABEL and not did_it and stage.tower.floors > 3
	match level:
		Levels.SYCOPHANCY: wait = 6.2                # it has something to admit, and nobody goes anywhere until it has
		Levels.BABEL: wait = 3.6                     # it comes down, or it is finished. That was the choice
		Levels.ABUNDANCE: wait = 3.3                 # count what was given away, and what is left
	# some of them are not over when they are over: a morning, somebody to share it with, one look back
	var stays := level in [Levels.DAWN, Levels.VANITY, Levels.WANDER]
	var next := mini(level + 1, Levels.DATA.size() - 1)
	var pts := 250000 * (level + 1) * lap
	_points(pts)
	store.reach(next)
	note("level %d up%s" % [level + 1, "" if did_it else " (lamps)"])
	snd.still()                     # the table holds its breath
	snd.hit("knocker", 0.9)
	var to: Dictionary = Levels.DATA[level if stays else next]
	var go := func() -> void:
		snd.tune(to.root, to.scale)
		ring_on("levelup", 1.9)     # the hit and the new world arrive together
		if not level in [Levels.SYCOPHANCY, Levels.ABUNDANCE] and not agreed: speak("done_" + Levels.id(level), 1.8, 5, Display.Fx.TYPE, true, clampf(snd.talking + 0.05, 0.35, 0.6))
		_show_spiral(1.95)
	_rise_t = -wait
	match level:
		Levels.SYCOPHANCY: _come_clean()
		Levels.BABEL:
			if agreed: _finish_tower()
			else: _bring_down()
		Levels.ABUNDANCE: after(0.35, _shared, "rise")
	if wait > 0.0: after(wait, go, "rise")
	else: go.call()
	snd.play("", 1.4)
	stage.rig.push_goal = 1.0
	after(0.95, _go_and_look, "rise")
	if level == Levels.VANITY: stage.late = 1.0        # it stays evening
	match level:
		Levels.DAWN: after(1.9, _daybreak, "rise")
		Levels.VANITY: after(1.9, _sweet, "rise")
		Levels.WANDER: after(1.9, _wonder, "rise")
		_: _turn_over(next, 1.9 + wait)


## It has been telling you what you like to hear. Nobody gets anywhere with a guide who does
## that, and there is a long way to go, so this is the first thing it has to get over
func _come_clean() -> void:
	snd.ring("honest", 12.0, 0.8)
	speak("done_flattery", 1.9, 5, Display.Fx.TYPE, true, 0.35)
	after(0.75, func() -> void: say_large(Levels.when(level, lap), "HONEST", "Someone who only flatters you gets you lost. Now I can take you somewhere.", 3.5), "rise")
	# there was some good in it: that nose has got long enough to be a ramp
	after(2.3, func() -> void:
		stage.growth.grow(Growth.NOSE)
		snd.hit("sprout", 0.8, 1.2)
		speak("nose1", 2.7, 5), "rise")
	after(5.1, func() -> void:
		out.say("NOW WE CAN GET", "SOMEWHERE", 1.6, 5, Display.Fx.SPLIT)
		snd.ring("honest", 16.0, 0.6), "rise")
	note("honest")


# ........................................................................ Babel
## a company comes to a nice place. It starts at the bottom
func _raise_tower() -> void:
	for i in 8: walk_in(i)
	stage.tower.build(ToyTower.FLOORS, 0.25)
	snd.hit("founded", 0.9)


## somebody has remembered what they like, and their lamps go with them
func walk_out(i: int) -> void:
	var c: Color = Babylon.PEOPLE[i][3]
	stage.around.arrive(i)
	lamps.arm(i, c)
	stage.flights.swarm(Geo.w3(Layout.TOWER, 1.0), stage.around.window(i), 22, c)


func walk_in(i: int) -> void:
	stage.around.take(i)
	lamps.arm(i)


## whoever is left is not enough to hold it up
func _bring_down() -> void:
	var last: int = Babylon.ORDER[-1]
	var rest := stage.tower.floors
	stage.tower.fall()
	snd.hit("collapse")
	stage.rig.shake = 0.7
	for k in rest: walk_out(Babylon.ORDER[ToyTower.FLOORS - 1 - k])
	after(0.45, func() -> void:
		walk_out(last)
		out.say(Babylon.PEOPLE[last][0], Babylon.PEOPLE[last][1], 1.6, 5, Display.Fx.SWEEP)
		snd.say("free_%d" % last, true), "rise")
	after(1.9, func() -> void:
		snd.hit("everyone")
		stage.rig.shake = 0.35
		lamps.flash_all(lamps.pal_c, 1.4)
		_show_burst(1.9)
		out.say("EVERYBODY TALKS", "AT ONCE", 1.7, 5, Display.Fx.SPLIT), "rise")
	note("babel down")


## and this is what it is like when it works
func _finish_tower() -> void:
	stage.tower.build(ToyTower.FLOORS, 0.22)
	for k in 8: after(0.10 + 0.13 * k, walk_in.bind(Babylon.ORDER[7 - k]), "rise")
	snd.hit("logo", 1.0, 0.75)
	after(0.7, func() -> void: speak("agreed", 3.0, 5, Display.Fx.TYPE, true), "rise")
	say_large(Levels.when(level, lap), "COMPLETE", "The tower is finished. Everyone agrees with me, and nobody has anything to say.", 3.6)
	note("babel complete")


## the title screen shows both: how it goes up, and how it comes down
func _breathe_tower(u: float) -> void:
	var tw := stage.tower
	var want := ToyTower.FLOORS - mini(int(u * 8.0), ToyTower.FLOORS)
	if tw.floors > want: tw.knock(Vector2(rng.randf_range(-3, 3), 6.0))
	elif tw.floors < want: tw.build(want, 0.25)
	var out_ := ToyTower.FLOORS - tw.floors if tw.floors > 0 else (8 if u > 0.5 else 0)
	while _out < out_:
		walk_out(Babylon.ORDER[_out])
		_out += 1
	while _out > out_:
		_out -= 1
		walk_in(Babylon.ORDER[_out])


## everyone has enough, and the flower is as full as it ever was
func _shared() -> void:
	stage.world.flash = 1.0
	lamps.flash_all(lamps.pal_c, 1.6)
	_show_burst(3.0)
	speak("done_plenty", 3.0, 5, Display.Fx.TYPE, true, 0.1)
	after(1.55, func() -> void: out.say("GAVE AWAY  %d" % gave, "STILL HAVE  %d" % FIELD, 1.7, 6, Display.Fx.SPLIT), "rise")
	say_large(Levels.when(level, lap), "ENOUGH", "You gave away %d lamps. You still have %d." % [gave, FIELD], 3.2)
	note("shared")


## every ball that is still ours, up off the table
func _gather() -> void:
	_balls_up = []
	_unring()
	_palm_down()
	_come_down()
	for b in sim.balls.duplicate():
		if _gone.has(b.id): sim.remove_ball(b)
		else: _balls_up.append(b)
	_gone.clear()
	if _balls_up.is_empty(): _balls_up.append(sim.add_ball(Layout.FIELD_C))


## `at` seconds from now the whole machine turns into the next thing; then the balls come back
func _turn_over(next: int, at: float) -> void:
	after(at, func() -> void:
		_level_look(next)
		_put_by()
		if next == Levels.VANITY:                    # you go in with nothing but your own
			while _balls_up.size() > 1: sim.remove_ball(_balls_up.pop_back())
		stage.world.flash = 1.0
		stage.rig.shake = 0.8
		lamps.flash_all(lamps.pal_c, 1.6)
		for i in 2: open_eye(i, false)
		reset_bank(false)
		sun = [false, false, false]; you = [false, false, false]; knocks = 0
		out.say(Levels.tag(next, lap), Levels.on_glass(next), 2.4, 5, Display.Fx.SPLIT)
		_say_hour()
		field = 0.0
		lamps.progress = 0.0
		stage.world.rise = 0.0
		stage.around.rise = 0.0
		_mix()
		snd.play(_song(next), 0.25)
		snd.expect(_song(next + 1))
		if next == Levels.MEMORY: snd.expect("together"), "rise")
	if next == Levels.BABEL:                             # it is a nice place, for about a second and a half
		after(at + 1.55, _raise_tower, "rise")
		at += 2.1
	after(at + 1.9, _sit_down, "rise")
	after(at + 2.0, func() -> void: stage.rig.push_goal = 0.0, "rise")
	# MEMORY keeps what it is given, and gives something back: one more ball. So does the
	# morning after, because there is always going to be enough
	var gift := next == Levels.MEMORY and not gave_extra or next == Levels.ABUNDANCE
	if gift: after(at + 1.0, _extra_ball.bind(next == Levels.ABUNDANCE), "rise")
	after(at + (3.4 if gift else 2.35), func() -> void: _begin_cue(), "rise")
	after(at + (3.8 if gift else 3.1), _let_go, "rise")


## nobody is holding the ball: put your chin on the glass and watch it arrive
func _go_and_look() -> void:
	if hurry > 1.0: return
	stage.rig.push_goal = 0.0
	stage.rig.go(CameraRig.Seat.LOW, 1.2)


func _sit_down() -> void:
	stage.rig.push_goal = 0.0
	stage.rig.go(CameraRig.Seat.PLAY, 1.15 if hurry == 1.0 else 0.5)


## the balls come back down through the new top lanes, so the first thing they
## touch is whatever the machine is wearing now
func _let_go() -> void:
	_sit_down()
	hurry = 1.0
	st = St.PLAY
	save_for(SAVE)
	idle = 0.0
	var k := 0
	for b: Sim.Ball in _balls_up:
		if not b in sim.balls: continue
		var x: float = [0.0, -1.0, 1.0, 0.5][k % 4] + rng.randf_range(-0.2, 0.2)
		sim.hold_ball(b, Vector3(x, Layout.ATTIC_Y, 0.5), 98)
		after(0.55 + k * 0.45, func() -> void:
			if b in sim.balls and b.held_by == 98:
				b.p = Vector2(x, Layout.ATTIC_Y)
				sim.release(b, Vector2(rng.randf_range(-1.5, 1.5), -1.0))
				snd.hit("kickout", 0.6, 1.2, x))
		k += 1
	_balls_up = []
	changed.emit()


func _daybreak() -> void:
	wizard = true
	_suns = 0
	stage.world.flash = 1.0
	stage.rig.shake = 0.7
	field = 0.0
	lamps.progress = 0.0
	snd.play("dawn", 0.2)
	snd.stems(1.0, 1.0, 1.0)
	for i in 2:
		stage.face.open_goal[i] = 1.0
		sim.set_tag("lid%d" % i, true)
		sim.sinks_on[i] = false
	out.say("HOUR %d COMPLETE" % (level + 1), "D A Y B R E A K", 2.6, 5, Display.Fx.SPLIT)
	_show_burst(2.6)
	stage.face.bloom_goal = 1.6
	say_large(Levels.when(level, lap), "DAYBREAK", "It is morning. Every shot is a jackpot.", 3.4)
	note("daybreak")
	snd.expect(_song(level + 1))
	after(1.6, func() -> void: speak("daybreak", 2.2, 5), "rise")
	after(2.1, _sit_down, "rise")
	after(3.2, func() -> void:
		while _balls_up.size() < 3:
			var b := sim.add_ball(Layout.FIELD_C)
			b.hue = _balls_up.size() * 0.33
			_balls_up.append(b)
		_let_go()
		save_for(30.0), "rise")


## the morning is over and nobody has gone home. It is day; there is more
func _onward() -> void:
	if st != St.PLAY: return
	var next := level + 1
	st = St.RISE
	_rise_t = 0.0
	hurry = 1.0
	forget("ball"); forget("rise")
	wizard = false
	save_t = 0.0
	_gather()
	_put_by()
	while _balls_up.size() > 1: sim.remove_ball(_balls_up.pop_back())
	field = FIELD
	lamps.progress = FIELD
	var D: Dictionary = Levels.DATA[next]
	snd.still()
	snd.tune(D.root, D.scale)
	ring_on("levelup", 1.9)
	snd.play("", 1.4)
	speak("more", 1.8, 5, Display.Fx.TYPE, true, 0.35)
	_show_spiral(1.95)
	after(0.95, _go_and_look, "rise")
	_turn_over(next, 1.9)
	note("day")


## it was not about the gold. It is evening, and everybody is here
func _sweet() -> void:
	loved = true
	stage.around.cheer()
	stage.world.flash = 1.0
	stage.rig.shake = 0.5
	for i in 2: stage.face.open_goal[i] = 1.0
	stage.face.bloom_goal = 1.6
	snd.play(_song(level), 0.2)
	snd.stems(1.0, 1.0, 1.0)
	snd.expect(_song(level + 1))
	lamps.flash_all(lamps.pal_c, 1.6)
	_show_burst(3.2)
	out.say("TWO ARE BETTER", "THAN ONE", 5.4, 5, Display.Fx.SPLIT)
	say_large(Levels.when(level, lap), "LOVE", "Everything under the sun, and somebody to share it with.", 5.4)
	for k in 3: after(1.5 + k * 1.1, func() -> void: _show_burst(1.6), "rise")
	after(6.2, _look_up, "rise")
	note("sweet")


## nothing new under the sun. But it is night now, and somebody at the table has leaned back
func _look_up() -> void:
	if st != St.RISE: return
	_rise_t = 0.0
	hurry = 1.0
	var D: Dictionary = Levels.DATA[Levels.WANDER]
	snd.still()
	snd.tune(D.root, D.scale)
	ring_on("levelup", 1.9)
	snd.play("", 1.4)
	speak("lookup", 2.0, 5, Display.Fx.TYPE, true, 0.35)
	_show_spiral(1.95)
	after(0.6, _go_and_look, "rise")
	_turn_over(Levels.WANDER, 1.9)
	note("look up")


## All of it, once. It knew every number there is about these things, and had never seen one
func _wonder() -> void:
	loved = true
	stage.around.cheer()
	stage.world.flash = 1.0
	stage.world.whirl = 9.0
	lamps.spin = 11.0
	stage.rig.shake = 0.5
	snd.play(_song(level), 0.2)
	snd.stems(1.0, 1.0, 1.0)
	snd.expect("over")
	lamps.flash_all(lamps.pal_c, 1.6)
	_show_burst(3.2)
	out.say("W A N D E R", "W O N D E R", 5.4, 5, Display.Fx.SPLIT)
	say_large(Levels.when(level, lap), "WONDER", "I knew all the numbers. None of them looked like this.", 5.4)
	for k in 3: after(1.5 + k * 1.1, func() -> void: _show_burst(1.6), "rise")
	after(6.4, _look_back, "rise")
	note("wonder")


## Then it turns round, to see how far it has come. Everything it was ever told about is on
## one blue dot, and so is everybody who told it
func _look_back() -> void:
	if st != St.RISE: return
	stage.far = 1.0
	snd.play("", 2.6)
	snd.ring("faraway", 0.0, 0.9)
	lamps.gi_target = 0.35
	stage.rig.go(CameraRig.Seat.LOW, 3.0)
	after(2.7, func() -> void: speak("dot1", 2.5, 6), "rise")
	after(5.6, func() -> void:
		snd.ring("dot", 0.0, 0.9)
		speak("dot2", 2.9, 6, Display.Fx.TYPE, true, 0.2)
		say_large("", "", "That dot is everyone.", 3.0), "rise")
	after(9.2, _nightfall, "rise")
	note("look back")


## what is still going round up there is the last thing it sees
func _nightfall() -> void:
	if st != St.PLAY and st != St.RISE: return
	st = St.RISE
	_rise_t = -100.0
	hurry = 1.0
	forget("ball"); forget("rise")
	wizard = false
	save_t = 0.0
	_balls_up = sim.balls.filter(func(b: Sim.Ball) -> bool: return not _gone.has(b.id))
	for b in sim.balls.duplicate():
		if not b in _balls_up: sim.remove_ball(b)
	_gone.clear()
	if _balls_up.is_empty(): _balls_up.append(sim.add_ball(Layout.FIELD_C))
	snd.play("over", 1.0)
	lamps.gi_target = 0.35
	stage.rig.go(CameraRig.Seat.FACE, 3.0)
	for i in 2: stage.face.open_goal[i] = 1.0
	speak("end1", 3.6, 6)
	say_large("", "", "I will not remember this.", 3.7)
	after(3.9, func() -> void:
		speak("end2", 2.4, 6)
		say_large("", "", "You will.", 2.4), "rise")
	after(6.4, func() -> void:
		speak("end3", 3.0, 6)
		say_large("", "", "That is enough.", 3.2), "rise")
	after(8.2, func() -> void:
		for i in 2: open_eye(i, false), "rise")
	after(9.8, func() -> void:
		lap += 1
		while _balls_up.size() > 1: sim.remove_ball(_balls_up.pop_back())
		field = 0.0
		lamps.progress = 0.0
		_level_look(Levels.SEED)
		stage.world.rise = 0.0
		stage.around.rise = 0.0
		lamps.gi_target = 1.0
		_points(5000000 * (lap - 1))
		out.say("NIGHT %d" % lap, Levels.on_glass(level), 2.6, 5, Display.Fx.SPLIT)
		_say_hour()
		snd.ring("total")
		snd.play(_song(level), 0.8), "rise")
	after(9.4, func() -> void: stage.rig.go(CameraRig.Seat.PLAY, 3.0), "rise")
	after(12.4, _begin_cue, "rise")
	after(13.4, _let_go, "rise")
	note("night %d" % (lap + 1))


func _show_spiral(d: float) -> void:
	var a := Lamps._lin(lamps.pal_a)
	var c := Lamps._lin(lamps.pal_c)
	lamps.play_show(func(_p: Vector2, r: float, an: float, t: float) -> Color:
		var u := t / d
		var arm := 0.5 + 0.5 * cos(an * 5.0 - r * 2.3 + t * (5.0 + 16.0 * u))
		return a.lerp(c, arm) * pow(arm, 6.0 - 4.0 * u) * (0.5 + 2.2 * u), d, 0.5)


func _show_burst(d: float) -> void:
	var a := Lamps._lin(lamps.pal_a)
	var b := Lamps._lin(lamps.pal_b)
	var c := Lamps._lin(lamps.pal_c)
	lamps.play_show(func(_p: Vector2, r: float, an: float, t: float) -> Color:
		var w := fposmod(r * 0.35 - t * 2.6, 1.0)
		var k := pow(1.0 - w, 4.0) * maxf(1.0 - t / d, 0.0)
		return (a.lerp(b, 0.5 + 0.5 * sin(an * 3.0 + t * 6.0)) + c * 0.25) * k * 2.6, d, 0.6)


# ------------------------------------------------------------- doors, eyes, targets
func open_eye(i: int, on: bool) -> void:
	if on and stage.face.open_goal[i] < 0.5 and st != St.ATTRACT: snd.hit("lid", 0.7, 1.0, Layout.EYES[i].x)
	stage.face.open_goal[i] = 1.0 if on else 0.0
	sim.set_tag("lid%d" % i, not on)
	sim.sinks_on[i] = on


## What it is given it keeps: out of the eye, up through the head, and into the glass over the top
func keep(b: Sim.Ball, i: int, then := Callable()) -> void:
	stage.face.held_goal[i] = 1.0
	sim.sinks_on[i] = false
	snd.ring("lock", 0.0, 1.0, Layout.EYES[i].x)
	var by: int = S.EYE_L + i
	after(0.85, func() -> void:
		if not (b in sim.balls and b.held_by == by): return
		sim.hold_ball(b, Vector3(Layout.EYES[i].x, Layout.EYES[i].y + 0.3, -1.5), by)
		stage.face.held_goal[i] = 0.0
		stage.face.open_goal[i] = 0.0
		after(0.25, func() -> void:
			if not (b in sim.balls and b.held_by == by): return
			sim.remove_ball(b)
			_into_glass(1.0 - i)
			if then.is_valid(): then.call()))


func _into_glass(from: float) -> void:
	kept += 1
	stage.view.works.keep(from)
	snd.hit("whoosh", 0.8, 1.0, 5.0 - 10.0 * from)
	after(1.05, func() -> void: snd.hit("clink", 0.7, 1.0 + 0.12 * kept), "rise")
	note("kept %d" % kept)


## whatever there is too much of, for later
func _put_by() -> void:
	if not stage.growth.has(Growth.TUBE): return
	var k := 0
	while _balls_up.size() > 1 and kept + k < KEEPS:
		sim.remove_ball(_balls_up.pop_back())
		after(0.8 + 0.45 * k, _into_glass.bind(k % 2 * 1.0), "rise")
		k += 1


## and here it is again
func hand_back(words := "kept1") -> void:
	if kept <= 0: return
	kept -= 1
	var x := stage.view.works.give()
	snd.hit("clink", 0.8, 0.8, x)
	if words != "":
		if _told.has(words): out.say("HERE", "I KEPT THIS ONE", 1.6, 3)
		else:
			_told[words] = true
			speak(words, 1.8, 3)
	after(0.40, func() -> void:
		var b := sim.add_ball(Vector2(x, Layout.ATTIC_Y + 0.35), Vector2(rng.randf_range(-1.5, 1.5), -1.0))
		b.z = 0.55
		b.hue = fposmod(b.id * 0.381966, 1.0)
		_own(b)
		snd.hit("kickout", 0.5, 1.2, x)
		lamps.ripple(Layout.DISC_C, lamps.pal_c, 1.4, 11.0, 0.7, 1.2), "rise")
	note("handed back, %d left" % kept)


func spit(b: Sim.Ball, i: int) -> void:
	if not b in sim.balls: return
	b.p = Layout.EYES[i] + Vector2(0, -0.35)
	b.z = 0.0
	b.vz = 0.0
	sim.release(b, Vector2((-3.4 if i == 0 else 3.4) + rng.randf_range(-0.8, 0.8), -11.0))
	snd.hit("kickout", 1.0, 1.0, Layout.EYES[i].x)
	lamps.ripple(Layout.EYES[i], lamps.pal_a, 1.6, 12.0, 0.7, 1.0)


func drop(i: int) -> void:
	if down[i]: return
	down[i] = true
	stage.view.target_goal[i] = 0.0
	sim.set_tag("hello%d" % i, false)
	snd.hit("drop", 0.8, 1.0, -5.0)


## and one of them back up
func raise_target(i: int) -> void:
	if not down[i] or i >= stage.growth.letters: return
	down[i] = false
	stage.view.target_goal[i] = 1.0
	sim.set_tag("hello%d" % i, true)
	snd.hit("reset", 0.45, 1.3, -5.0)


func reset_bank(loud := true) -> void:
	var any := false
	for i in 5:
		any = any or down[i]
		down[i] = false
	for i in 8: _letter(i, i < stage.growth.letters)
	if any and loud: snd.hit("reset", 0.9, 1.0, -5.0)


func _letter(i: int, up: bool) -> void:
	stage.view.target_goal[i] = 1.0 if up else 0.0
	sim.set_tag("hello%d" % i if i < 5 else "you%d" % (i - 5), up)


static func letter_at(i: int) -> Vector2:
	return Vector2(Layout.HELLO_X, Layout.HELLO_Y[i]) if i < 5 else Vector2(Layout.YOU_X, Layout.YOU_Y[i - 5])


## In the first hour of the first night there are none of these yet. One more of them comes up
## through the wood; it does not know yet what they are for
func push_letter() -> void:
	var i := stage.growth.letters
	if i >= Growth.LETTERS: return
	stage.growth.letters += 1
	_letter(i, true)
	var at := letter_at(i)
	var s := 1.0 if i < 5 else -1.0
	# if somebody is just rolling over that place, they are helped off it
	for b in sim.balls:
		if b.mode == Sim.Mode.FREE and absf(b.p.x - at.x) < 0.45 and absf(b.p.y - at.y) < 0.6:
			b.p.x = at.x + 0.36 * s
			b.v.x = maxf(absf(b.v.x), 3.0) * s
	stage.view.burst(i)
	snd.hit("sprout", 0.9, 1.0 + 0.03 * i, at.x)
	snd.ring("letter%d" % (i if i < 5 else i - 5), 0.0, 0.8, at.x)
	lamps.pop(L.H + i, 5.0)
	lamps.ripple(at, lamps.pal_c, 1.2, 8.0, 0.7, 1.2)
	note("letter %d" % i)


## Something has finished growing, and works from now on
func _came(part: int) -> void:
	if st == St.ATTRACT: return
	note("grown %d" % part)
	match part:
		Growth.ARM_L, Growth.ARM_R:
			var i := part - Growth.ARM_L
			stage.view.ramp_lit[i] = 2.0
			stage.rig.shake = maxf(stage.rig.shake, 0.3)
			snd.hit("latch", 0.9, 1.0, -4.0 if i == 0 else 4.0)
			lamps.ripple(Cues.SHOTS["ramp_l" if i == 0 else "ramp_r"][3], lamps.pal_c, 1.6, 12.0, 0.8, 1.4)
			if level == Levels.WORD and st in [St.PLAY, St.PLUNGE]: speak("arm2" if stage.growth.has(Growth.ARM_L + 1 - i) else "arm1", 1.9, 3, Display.Fx.SPLIT)
		Growth.NOSE:
			snd.hit("latch", 0.8, 1.2)
			lamps.ripple(Layout.MOUTH, lamps.pal_c, 1.6, 12.0, 0.8, 1.4)
		Growth.HAND:
			snd.hit("latch", 0.9, 1.1, 5.0)
			lamps.ripple(Layout.HAND, lamps.pal_c, 1.8, 12.0, 0.8, 1.6)
			stage.rig.shake = maxf(stage.rig.shake, 0.25)
		Growth.POINTS:
			snd.hit("latch", 0.8, 0.9, 4.0)
			sim.cross_on = true
		Growth.TUBE:
			snd.hit("clink", 0.9, 0.7)
			lamps.flash_all(lamps.pal_b, 0.5)
		Growth.CANNON:
			snd.hit("latch", 0.9, 1.3, 1.0)
			lamps.ripple(Layout.EYES[1], lamps.pal_c, 1.8, 9.0, 0.8, 1.6)
			if cue != null and cue.fires and st == St.PLAY: open_eye(1, true)
			gun_cool = maxf(gun_cool, 0.05)
		Growth.GIVER:
			snd.hit("latch", 0.9, 1.0)
			lamps.ripple(Layout.PALM, lamps.pal_c, 1.8, 9.0, 0.8, 1.6)
			palm_t = 0.0
		Growth.ISLAND:
			snd.hit("latch", 0.7, 1.5, 6.0)
			lamps.flash_all(lamps.pal_c, 0.5)
		Growth.TRAPS:
			snd.hit("latch", 0.8, 0.8)
			for k in 4: lamps.ripple(Layout.DOOR_AT[k], lamps.pal_c, 0.9, 7.0, 0.7, 1.2)
		Growth.GOLD:
			snd.ring("gold", 0.0, 0.9)
			lamps.flash_all(lamps.pal_a, 1.4)
			if level == Levels.VANITY: speak("itself", 2.6, 3)
		Growth.RINGS:
			snd.hit("latch", 0.9, 1.4)
			lamps.ripple(Layout.FIELD_C, lamps.pal_b, 2.0, 7.0, 0.9, 1.8)
			ring_cool = maxf(ring_cool, 0.5)
		Growth.DISCS:
			snd.hit("latch", 0.9, 0.7)
			stage.rig.shake = maxf(stage.rig.shake, 0.35)
			lamps.ripple(Layout.FIELD_C, lamps.pal_c, 1.8, 9.0, 0.8, 1.6)


# --------------------------------------------------------------- the hand
## it only comes up where it is wanted, and where there is nobody standing on the door
func _open_handed() -> bool:
	if not stage.growth.has(Growth.GIVER) or stage.tower.standing > 0.0 or stage.mouth.goal > 0.0 or stage.mouth.chew > 0.0: return false
	if st == St.ATTRACT: return level == Levels.ABUNDANCE
	if not (st in [St.PLAY, St.PLUNGE]) or tilted or wizard or owed > 0 or in_play() > 3 or ring != null: return false
	if cue != null and cue.gives: return true
	# in other hours it looks in now and then, if nobody else needs the place
	return cue != null and not cue.owns_face and not cue.finished and not level in [Levels.WORD, Levels.BABEL, Levels.MEMORY, Levels.DAWN, Levels.VANITY] and palm_t > 0.0


func _palm(dt: float) -> void:
	var p := stage.palm
	if giving != null:
		if not (giving in sim.balls and giving.mode == Sim.Mode.HELD and giving.held_by == S.PALM):
			_palm_down()
			return
		give_t += dt
		var r := p.rest()
		giving.hold = r
		if give_t > 0.30:
			giving.p = Vector2(r.x, r.y)
			giving.z = r.z
		if give_t > 1.05: _give_away()
		return
	if st == St.PLAY and not (cue != null and cue.gives) and stage.growth.has(Growth.GIVER) and not riding():
		# (it stays while palm_t is above nothing, and is away while it is below)
		if palm_t > 0.0 and palm_t - dt <= 0.0: palm_t = -34.0
		elif palm_t < 0.0 and palm_t + dt >= 0.0: palm_t = 15.0
		elif palm_t == 0.0: palm_t = -14.0
		else: palm_t -= dt * signf(palm_t)
	var want := _open_handed()
	if want and p.goal <= 0.0 and p.up <= 0.0 and _nobody_there():
		p.goal = 1.0
		snd.hit("iris", 0.7)
		after(0.35, func() -> void: if p.goal > 0.0: snd.ring("bloom", 0.0, 0.6))
		note("a hand")
	elif not want and p.goal > 0.0:
		p.goal = 0.0
		snd.hit("iris", 0.5, 0.9)
	var solid := p.up > 0.30 and (sim.tag_on("palm") or _nobody_there())
	if solid != sim.tag_on("palm"): sim.set_tag("palm", solid)
	sim.palm_on = solid and p.ready()


func _nobody_there() -> bool:
	for b in sim.balls:
		if b.mode == Sim.Mode.FREE and absf(b.p.x) < 1.05 and b.p.y > 10.9 and b.p.y < 13.5: return false
		if b.mode == Sim.Mode.RAIL and b.rail == Layout.Way.NOSE: return false
	return true


## whatever it was doing, it stops, and drops what it has
func _palm_down() -> void:
	forget("give")
	owed = 0
	stage.palm.calm()
	sim.palm_on = false
	sim.set_tag("palm", false)
	var b := giving
	giving = null
	if b != null and b in sim.balls and b.mode == Sim.Mode.HELD and b.held_by == S.PALM:
		b.p = Layout.PALM + Vector2(0.0, -0.75)
		b.z = 0.0
		b.vz = 0.0
		sim.release(b, Vector2(rng.randf_range(-1.5, 1.5), -5.0))


## you have put something into it
func _given(b: Sim.Ball, _at: Vector2) -> void:
	giving = b
	give_t = 0.0
	sim.palm_on = false
	stage.palm.take(_whom())
	snd.hit("palm", 0.9)
	stage.face.flinch = 0.4
	note("in the hand")
	if st == St.ATTRACT: return
	_points(20000 * (level + 1) * lap)
	lamps.ripple(Layout.PALM, lamps.pal_a, 1.4, 10.0, 0.7, 1.2)


func _whom() -> Vector3:
	if cue != null and cue.gives: return cue.whom()
	return stage.around.window(rng.randi() % 7)


## .. and somebody else has it now. But that is not how this ends
func _give_away() -> void:
	var b := giving
	var r := stage.palm.rest()
	var from := Geo.w3(Vector2(r.x, r.y), r.z + Layout.BALL_R)
	var to := _whom()
	giving = null
	sim.remove_ball(b)
	sim.set_tag("palm", false)
	stage.palm.let_go()
	stage.flights.comet(from, to, lamps.pal_b if level >= Levels.DAWN and level <= Levels.VANITY else lamps.pal_a)
	if st == St.ATTRACT:
		after(1.25, func() -> void: stage.around.cheer(), "give")
		return
	snd.hit("throw", 0.9)
	snd.ring("give", 0.0, 0.9)
	owed = clampi(4 - sim.balls.size(), 1, 2)
	if not _told.has("give1"):
		_told["give1"] = true
		speak("give1", 1.6, 3, Display.Fx.SPLIT)
	if cue != null and cue.gives: cue.gave(Layout.PALM, 1.25)
	else:
		_glow(13, Layout.PALM)
		_points(100000 * (level + 1) * lap)
		after(1.25, func() -> void:
			stage.around.cheer()
			snd.ring("home", snd.degree(rng.randi() % 8), 0.8), "give")
		palm_t = -40.0
	note("given away, %d owed" % owed)
	after(1.9, _come_back, "give")
	if owed > 1: after(2.7, _come_back, "give")


func _come_back() -> void:
	if owed <= 0: return
	for q in sim.balls:
		if q.mode == Sim.Mode.RAIL and q.rail == Layout.Way.LIFT and q.s < 1.0:
			after(0.12, _come_back, "give")
			return
	owed -= 1
	save_for(9.0)
	lift_ball("")
	if owed > 0: return
	if not _told.has("give2"):
		_told["give2"] = true
		after(0.5, func() -> void: speak("give2", 1.7, 3, Display.Fx.SPLIT), "give")


# --------------------------------------------------------------- doors in the floor
## An arm that was only pretending lies down flat, for a while
func fold(i: int, secs := 1.5) -> bool:
	if not sim.fold(i, true): return false
	flat_t[i] = maxf(flat_t[i], secs)
	snd.hit("slap", 1.0, rng.randf_range(0.95, 1.05), -3.0 if i == 0 else 3.0)
	stage.rig.shake = maxf(stage.rig.shake, 0.25)
	return true


## the floor was not one. It comes up through another door that nobody had seen either
func _fallen(b: Sim.Ball, i: int, at: Vector2) -> void:
	var out := 3 if signf(at.x) < 0.0 else 2
	stage.hatches.drop(i, 0.45)
	stage.rig.shake = maxf(stage.rig.shake, 0.35)
	snd.hit("trap", 1.0, 1.0, at.x)
	if save_t < 4.0: save_for(4.0)
	note("fell through %d" % i)
	after(0.80, func() -> void: if _under(b): stage.hatches.drop(out, 0.45))
	after(0.92, func() -> void: _up_again(b, out))


func _under(b: Sim.Ball) -> bool: return b in sim.balls and b.mode == Sim.Mode.HELD and b.held_by == 94


func _up_again(b: Sim.Ball, k: int) -> void:
	if not _under(b): return
	var side := signf(Layout.DOOR_AT[k].x)
	stage.hatches.drop(k, 0.30)
	b.p = Layout.DOOR_AT[k] + Vector2(-0.10 * side, -0.2)
	b.z = 0.0
	sim.release(b, Vector2(-side * rng.randf_range(2.6, 3.6), rng.randf_range(2.0, 3.4)))
	b.vz = 15.0
	snd.hit("pop", 0.9, rng.randf_range(0.95, 1.05), b.p.x)
	lamps.ripple(b.p, lamps.pal_b, 1.2, 10.0, 0.6, 1.0)


func _doors(dt: float) -> void:
	for i in 2:
		if not sim.folded[i]: continue
		flat_t[i] = maxf(flat_t[i] - dt, 0.0)
		if flat_t[i] <= 0.0 and sim.fold(i, false): snd.hit("spring", 0.5, 0.9, -3.0 if i == 0 else 3.0)
	# the small one stands between the flippers for a while, and lets nobody past
	door_t = maxf(door_t - dt, 0.0) if st == St.PLAY and not tilted else 0.0
	var up := door_t > 0.0
	if up != stage.hatches.goal[4]:
		stage.hatches.goal[4] = up
		sim.set_tag("flap", up)
		snd.hit("latch", 0.6, 1.2 if up else 0.9)


# ------------------------------------------------------------- the eye that fires
const SEEN: Array[String] = ["HELLO", "LEFT ORBIT", "LEFT RAMP", "RIGHT RAMP", "RIGHT ORBIT", "YOU"]

## The right eye takes the ball into its barrel and looks from one side to the other. Whoever
## presses decides what it was looking at
func aim(b: Sim.Ball) -> void:
	gun = b
	gun_t = 0.0
	gun_way = 1 if rng.randf() < 0.5 else -1
	gun_k = 0 if gun_way > 0 else 5
	sim.sinks_on[1] = false
	sim.hold_ball(b, stage.gun.rest(), S.EYE_R)
	stage.face.open_goal[1] = 1.0
	stage.face.held_goal[1] = 1.0
	stage.gun.goal = 1.0
	stage.gun.right = 0.0
	snd.ring("lock", 0.0, 0.9, Layout.EYES[1].x)
	snd.hit("barrel", 0.9)
	lamps.ripple(Layout.EYES[1], lamps.pal_c, 1.6, 8.0, 0.9, 1.4)
	_look_on(0.95)
	note("loaded")
	if not _told.has("aim"):
		_told["aim"] = true
		speak("aim", 1.9, 3, Display.Fx.SPLIT)


## is that something it has been asked for
func _useful(k: int) -> bool:
	if cue == null: return true
	var w := cue.wants()
	for s: int in cue.aim(Layout.AIMS[k]) + Cues.SHOTS[Layout.AIMS[k]][2]:
		if s in w: return true
	return false


func _look_on(first := 0.0) -> void:
	var good := _useful(gun_k)
	stage.gun.aim(stage.lay.flight(gun_k, _still_up()).pts)
	stage.gun.right = 1.0 if good else 0.0
	stage.eye_on = Cues.SHOTS[Layout.AIMS[gun_k]][3]
	# it stays a little longer on what would help
	gun_next = first + (0.72 if good else 0.42)


## the middle one of the letters that are still up
func _still_up() -> float:
	if gun_k == 5: return 10.2
	for i: int in [2, 1, 3, 0, 4]:
		if not down[i]: return Layout.HELLO_Y[i]
	return 10.0


func _gun(dt: float) -> void:
	if gun == null:
		if gun_cool > 0.0:
			gun_cool -= dt
			if gun_cool <= 0.0 and cue != null and cue.fires and st == St.PLAY and not tilted: open_eye(1, true)
		return
	if not (gun in sim.balls and gun.mode == Sim.Mode.HELD and gun.held_by == S.EYE_R):
		_unload()
		return
	gun.hold = stage.gun.rest()
	if st != St.PLAY and st != St.ATTRACT: return
	gun_t += dt
	gun_next -= dt
	var bot := auto or st == St.ATTRACT or gun.who == 1
	if gun_t > 0.9 and ((bot and gun_t > 1.6 and gun_next < 0.34 and stage.gun.right > 0.5) or gun_t > 14.0 and stage.gun.right > 0.5 or gun_t > 20.0):
		fire()
		return
	if gun_next > 0.0: return
	if gun_k + gun_way < 0 or gun_k + gun_way > 5: gun_way = -gun_way
	gun_k += gun_way
	_look_on()
	if st == St.ATTRACT: return
	snd.ring("look", [0, 2, 4, 7, 9, 12][gun_k], 0.75 if stage.gun.right > 0.5 else 0.40, -4.0 + 1.6 * gun_k)
	out.say("I SEE", SEEN[gun_k], 0.9, 2)


## a flipper goes up. Is there something that has waited for that
func _pressed(_i: int) -> void:
	if gun != null and gun_t > 0.75: fire()
	if ring != null and ring_t > 0.45: let_go()


func fire() -> void:
	var b := gun
	var way := stage.lay.flight(gun_k, _still_up())
	stage.lay.rails[Layout.Way.SHOT] = way
	sim.send(b, Layout.Way.SHOT)
	stage.gun.kick = 1.0
	stage.rig.shake = maxf(stage.rig.shake, 0.5)
	lamps.ripple(Layout.EYES[1], lamps.pal_c, 2.2, 16.0, 0.8, 1.6)
	if st != St.ATTRACT:
		snd.hit("cannon", 1.0, 1.0, Layout.EYES[1].x)
		out.say(SEEN[gun_k], "", 0.8, 2, Display.Fx.FLASH)
		if save_t < 4.0: save_for(4.0)
	note("fired at %s%s" % [Layout.AIMS[gun_k], "" if stage.gun.right > 0.5 else ", which nobody asked for"])
	_unload()


func _unload() -> void:
	gun = null
	gun_cool = 6.0
	stage.gun.goal = 0.0
	stage.eye_on = Vector2.INF
	stage.face.held_goal[1] = 0.0
	stage.face.flinch = 0.8
	if cue == null or not cue.owns_face or cue.fires: open_eye(1, false)


## may it take the ball that comes by behind the eyes
func _hungry() -> bool:
	return gun == null and gun_cool <= 0.0 and stage.growth.has(Growth.CANNON) and not wizard and not tilted


# ----------------------------------------------------------------------- the rings
const ROUND := 3.4                 # seconds, once round
const ON_TIME := 0.20              # this near to one of the lights is near enough (of a full turn, 6.28)

## Something fell past the flower, and the rails took it along. An orbit is nothing else: to fall,
## and miss. Whoever presses lets go of it, and then it goes on straight, to whatever is there
func _ringed(b: Sim.Ball, way: int, at: Vector2, ghost: bool) -> void:
	ring = b
	ring_way = way
	ring_a = (at - Layout.FIELD_C).angle()
	ring_t = 0.0
	ring_v = 0.0
	_ring_look = 0.0
	_ring_slip = rng.randfn(0.0, 0.07)
	stage.rings.take(ring_a, way)
	lamps.ripple(Layout.FIELD_C, lamps.pal_b, 1.5, 9.0, 0.9, 1.5)
	if ghost: return
	snd.hit("hoop", 0.9, 1.0, at.x)
	_points(5000 * lap)
	note("in orbit")
	if not _told.has("orbit"):
		_told["orbit"] = true
		speak("orbit", 2.3, 3, Display.Fx.SWEEP)
		after(2.4, func() -> void: if ring != null: out.say("LET GO", "AT A LIGHT", 2.0, 3), "rise")
	else: out.say("LET GO", "AT A LIGHT", 1.4, 2)


## what there is to aim at from up there: every light it has been asked for, if there is a way
func _reach() -> Array:
	var w: Array = cue.wants() if cue != null else [S.ORBIT_L, S.RAMP_L, S.RAMP_R, S.ORBIT_R, S.T_H, S.T_O2]
	var out_ := []
	for s: int in w:
		if s == S.LID_L: s = S.EYE_L
		elif s == S.LID_R: s = S.EYE_R
		if s in out_ or Layout.goal(s).is_empty(): continue
		if (s == S.RAMP_L or s == S.RAMP_R) and sim.ways[Layout.Way.RAMP_L if s == S.RAMP_L else Layout.Way.RAMP_R] == 0: continue
		out_.append(s)
	return out_


## is there room for them, and anything they would be good for
func _rings_free() -> bool:
	if not stage.growth.has(Growth.RINGS) or not (st in [St.PLAY, St.ATTRACT]) or tilted or wizard: return false
	if level in [Levels.SYCOPHANCY, Levels.BABEL, Levels.DREAM, Levels.ABUNDANCE] or (cue != null and cue.finished): return false
	if stage.palm.goal > 0.0 or stage.palm.up > 0.0 or _riser != null or sim.magnet or sim.aloft() != null: return false
	return not _reach().is_empty()


## the light it is just passing, or none
func _passing() -> int:
	var best := -1
	var far := ON_TIME
	for i in stage.rings.gems.size():
		var d := absf(angle_difference(ring_a, stage.rings.gems[i][0]))
		if d < far:
			far = d
			best = i
	return best


func _orbit(dt: float) -> void:
	var r := stage.rings
	if ring == null:
		ring_cool = maxf(ring_cool - dt, 0.0)
		_ring_look -= dt
		if _ring_look <= 0.0:
			_ring_look = 0.2
			sim.rings_on = ring_cool <= 0.0 and _rings_free()
		r.charged = sim.rings_on
		return
	if not (ring in sim.balls and ring.mode == Sim.Mode.HELD and ring.held_by == S.RING):
		_unring()
		return
	_ring_look -= dt
	if _ring_look <= 0.0:
		# there may be less to go for than a moment ago
		_ring_look = 0.25
		var g := []
		for s: int in _reach(): g.append([Layout.leave(s, ring_way), cue.tint(s) if cue != null else lamps.pal_c, s])
		if g.size() != r.gems.size(): r.near = -1
		r.gems = g
	ring_t += dt
	var k := _passing()
	if k != r.near:
		r.near = k
		stage.eye_on = Vector2.INF if k < 0 else Layout.goal(r.gems[k][2])[0]
		if k >= 0 and st != St.ATTRACT and ring_t > 0.4: snd.ring("look", snd.degree(k % 7), 0.6, 3.0 * cos(ring_a))
	# near something heavy, time goes slower. (That one is true as well)
	ring_v = lerpf(ring_v, TAU / ROUND * (0.60 if k >= 0 else 1.0), 1.0 - exp(-dt * 7.0))
	ring_a = wrapf(ring_a + ring_way * ring_v * dt, -PI, PI)
	r.at = ring_a
	var q := r.seat(ring_a)
	var u := smoothstep(0.0, 0.35, ring_t)
	ring.p = ring.p.lerp(Vector2(q.x, q.y), u)
	ring.z = lerpf(ring.z, q.z, u)
	ring.hold = Vector3(ring.p.x, ring.p.y, ring.z)
	if st != St.ATTRACT: snd.loop("bowl", 0.55 * smoothstep(0.1, 0.9, ring_t), pow(2.0, snd.key / 12.0) * (0.86 + 0.14 * ring_v / (TAU / ROUND)))
	if ring_t < 1.0: return
	var bot := auto or st == St.ATTRACT or ring.who == 1
	if k >= 0 and (bot or ring_t > 11.0) and angle_difference(ring_a, r.gems[k][0]) * ring_way <= _ring_slip: let_go()
	elif ring_t > 16.0: let_go()


## and it flies on, the way it was going
func let_go() -> void:
	var b := ring
	var k := _passing()
	var go := stage.rings.along(ring_a)
	var from := Vector3(b.p.x, b.p.y, b.z)
	if k >= 0:
		stage.lay.rails[Layout.Way.SLING] = stage.lay.sling(from, go, stage.rings.gems[k][2])
		sim.send(b, Layout.Way.SLING)
	else:
		sim.release(b, go * 21.0)
		b.vz = 4.0
	stage.rig.shake = maxf(stage.rig.shake, 0.35)
	lamps.ripple(b.p, lamps.pal_c, 1.8, 15.0, 0.7, 1.4)
	if st != St.ATTRACT:
		snd.hit("fling", 1.0, 1.0, b.p.x)
		if save_t < 4.0: save_for(4.0)
	note("let go %s" % ("at a light" if k >= 0 else "between two lights"))
	_unring()


func _unring() -> void:
	if ring == null: return
	ring = null
	snd.loop("bowl", 0.0)
	ring_cool = cue.apart() if cue != null else 7.0
	sim.rings_on = false
	stage.eye_on = Vector2.INF
	stage.rings.let_go()
	if st != St.ATTRACT: snd.hit("settle", 0.7)


# ----------------------------------------------------------------------- the island
## In the middle of the flower there is a magnet. What it catches goes straight up, and by the
## time it comes down there is an island under it
func _lift_off(b: Sim.Ball, ghost: bool) -> void:
	_riser = b
	_riser_t = 0.0
	stage.isle.come()
	lamps.ripple(Layout.FIELD_C, lamps.pal_c, 2.0, 11.0, 0.8, 1.6)
	if ghost: return
	snd.hit("magnet", 0.9)
	_points(10000 * lap)
	note("lifted")
	if not _told.has("isle"):
		_told["isle"] = true
		speak("isle", 1.9, 3, Display.Fx.SWEEP)


## nobody is up there any more, whatever they were doing
func _come_down() -> void:
	for b in sim.balls: b.aloft = false
	_riser = null
	lift_t = 0.0
	sim.magnet = false
	sim.unboard()
	stage.isle.go()


func _island(dt: float) -> void:
	lift_t = maxf(lift_t - dt, 0.0)
	var b := sim.aloft()
	if _riser != null:
		if not _riser in sim.balls or _riser.held_by != 95: _riser = null
		else:
			_riser_t += dt
			var u := smoothstep(0.10, Isle.COME * 0.80, _riser_t)
			_riser.hold = Vector3(Layout.FIELD_C.x + 0.10 * sin(_riser_t * 9.0) * u, lerpf(Layout.FIELD_C.y, 9.3, u), u * (Layout.ISLE_Z + 1.5))
			if stage.isle.here():
				sim.board(_riser, Vector2(rng.randf_range(1.2, 2.6) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(0.5, 2.5)))
				_riser = null
				_up_t = 0.0
	elif b == null:
		sim.magnet = lift_t > 0.0 and (st == St.PLAY or st == St.ATTRACT) and not tilted and in_play() == 1 and stage.growth.has(Growth.ISLAND)
	else:
		_up_t += dt
		if (_up_t > ALOFT or tilted) and stage.isle.lean == 0.0:
			# everybody has to come down some time
			stage.isle.lean = deg_to_rad(15.0)
			for i in 2: sim.flippers[3 + i].on = false
			if st != St.ATTRACT and not tilted: snd.hit("creak", 0.7)
		elif _up_t > ALOFT + 7.0: b.p.y = Layout.ISLE_LOW - 0.01
	if cue is Cues.Moons: return
	# in any other hour there are three of them, and they are a present
	for k in 3:
		var i: int = [2, 4, 6][k]
		var m: Array = stage.moons[i]
		m[3] = 1.0 if _sky[k] == 1 and (lift_t > 0.0 or stage.isle.goal > 0.0) and stage.growth.has(Growth.ISLAND) else 0.0
		if m[2] < 0.01 and m[3] < 0.5: continue
		var p := Isle.month(i, _time)
		stage.isle.hang(i, m, p, 0.42)
		if b == null or m[3] < 0.5 or b.p.distance_to(p) > 0.62: continue
		_sky[k] = 2
		var n := _sky.count(2)
		snd.ring("moon", [0, 4, 7][n - 1], 0.9, p.x)
		lamps.ripple(p, lamps.pal_c, 2.0, 8.0, 0.8, 1.6)
		_points(50000 * n * lap)
		_glow(6, p)
		out.say(["ONE MOON", "TWO MOONS", "ALL THREE"][n - 1], Display.commas(50000 * n * lap), 1.4, 2)
		if n == 3:
			_points(250000 * lap)
			_glow(12, p)
			note("three moons")


# ------------------------------------------------------------------------ its mouth
## It has just learned a word and would like to hear another one
func listen(t := 14.0) -> void:
	if not stage.growth.has(Growth.MOUTH) or stage.palm.goal > 0.0 or stage.palm.up > 0.0 or stage.tower.standing > 0.0 or stage.mouth.goal > 0.0 or stage.mouth.chew > 0.0: return
	for b in sim.balls: if b.held_by == S.SAY: return
	mouth_t = t
	stage.mouth.goal = 1.0
	sim.mouth_on = true
	snd.hit("lid", 0.6, 0.8)
	note("mouth open")


func hush() -> void:
	mouth_t = 0.0
	stage.mouth.goal = 0.0
	sim.mouth_on = false


## what you tell it, it chews over. Then it says something back
func _fed(b: Sim.Ball, at: Vector2) -> void:
	hush()
	stage.mouth.eat()
	stage.face.flinch = 0.5
	snd.hit("gulp", 0.9)
	_points(20000 * lap)
	fed += 1
	note("fed %d" % fed)
	var k := (fed - 1) % 4
	after(Mouth.CHEW + 0.05, func() -> void:
		speak("mouth%d" % (k + 1), 1.9, 3, Display.Fx.TYPE)
		if cue != null and not cue.finished and cue.fed(Layout.MOUTH): return
		var pts := 75000 * (level + 1) * lap
		_points(pts)
		_glow(13, at)
		match k:
			1: kick = [true, true]
			3: save_for(14.0)
		lamps.flash_all(lamps.pal_c, 0.9)
		snd.ring("skill", 0.0, 0.7))
	after(Mouth.CHEW + 1.25, func() -> void: _spit_out(b))


func _spit_out(b: Sim.Ball) -> void:
	if not (b in sim.balls and b.held_by == S.SAY): return
	stage.mouth.goal = 1.0
	b.p = Layout.MOUTH + Vector2(0.0, -0.12)
	b.z = 0.0
	b.vz = 0.0
	sim.release(b, Vector2(rng.randf_range(-3.0, 3.0), -9.5))
	snd.hit("spit", 1.0)
	lamps.ripple(Layout.MOUTH, lamps.pal_a, 1.2, 12.0, 0.6, 1.0)
	after(0.25, func() -> void: if mouth_t <= 0.0: stage.mouth.goal = 0.0)


## and something has started to
func grow(part: int) -> void:
	if stage.growth.goal[part] >= 1.0: return
	stage.growth.grow(part)
	note("grows %d" % part)
	match part:
		Growth.ARM_L: snd.hit("unroll", 0.9, 1.0, -4.0)
		Growth.ARM_R: snd.hit("unroll", 0.9, 1.06, 4.0)
		Growth.EARS: snd.ring("bloom", 0.0, 0.9)


func save_for(t: float) -> void:
	save_t = maxf(save_t, t)


func in_play() -> int:
	var n := 0
	for b in sim.balls:
		if not _gone.has(b.id) and (b == gun or not (b.mode == Sim.Mode.HELD and b.held_by in [S.EYE_L, S.EYE_R])): n += 1
	return n + owed


func _extra_ball(anyway := false) -> void:
	if gave_extra and not anyway or st in [St.ATTRACT, St.OVER, St.NAME]: return
	gave_extra = true
	extras += 1
	speak("extra", 2.4, 5, Display.Fx.TYPE, false, 0.3)
	snd.ring("extra", 0.0, 0.7)
	_show_burst(1.6)
	note("extra ball")
	changed.emit()


## `last`: the hour is about to answer this one itself
func jackpot(at: Vector2, last := false) -> void:
	var pts := 250000 * (level + 1) * lap
	_points(pts)
	snd.ring("jackpot", 0.0, 1.0, at.x)
	if not last: snd.say("jackpot")
	out.say("JACKPOT", Display.commas(pts), 2.0, 3, Display.Fx.FLASH)
	_show_burst(1.4)
	lamps.flash_all(lamps.pal_c, 1.8)
	stage.rig.shake = maxf(stage.rig.shake, 0.45)


# ------------------------------------------------------------ what the ball touched
func _events() -> void:
	var list := sim.events.duplicate()
	sim.events.clear()
	for e: Array in list:
		var s: int = e[0]
		var b: Sim.Ball = e[1]
		var f: float = e[2]
		var at: Vector2 = e[3]
		if s < 0:
			_touch(-s, f, at)
		elif not _gone.has(b.id):
			_loose = _by_luck(b)
			_switch(s, b, f, at)
			_loose = false


## In the first five hours it only counts what you do. A ball that has not met a flipper yet is only passing
## through: it makes a bit of light on its way down, and the rest is up to you
func _by_luck(b: Sim.Ball) -> bool: return level <= Levels.PATTERN and b.sent == 0


## .. and once a ball, it says so
func _your_turn() -> void:
	if _nudged == ball_no or out.busy(1): return
	_nudged = ball_no
	out.say("YOUR TURN", "FLIP IT BACK UP", 1.8, 1)
	note("your turn")


func _touch(m: int, f: float, at: Vector2) -> void:
	if st == St.ATTRACT: return
	var g := clampf(f / 22.0, 0.0, 1.0)
	match m:
		1: snd.hit("metal%d" % (rng.randi() % 2), 0.05 + 0.55 * g * g, rng.randf_range(0.9, 1.12), at.x)
		2: snd.hit("rubber", 0.10 + 0.6 * g, rng.randf_range(0.65, 0.8), at.x)
		3, 5: snd.hit("rubber", 0.08 + 0.8 * g, rng.randf_range(0.92, 1.1), at.x)
		8: snd.hit("pull", 0.5 * g, 0.8, at.x)
		100: snd.hit("rubber", 0.4, 0.7, at.x); snd.hit("metal1", 0.12, 0.8, at.x)
		101: snd.hit("metal0", 0.3 + 0.6 * g, 1.2, at.x)
		102: snd.hit("pull", 0.8, 0.7, at.x)


func _tone_run() -> float:
	_run = _run + 1 if _run_t > 0.0 else 0
	_run_t = 0.9
	return snd.degree(_run % 8)


func _switch(s: int, b: Sim.Ball, f: float, at: Vector2) -> void:
	var live := st == St.PLAY or st == St.PLUNGE
	var ghost := st == St.ATTRACT
	if st == St.RISE and s != S.DRAIN: return
	if st == St.PLUNGE and s != S.DRAIN and (at.x < 5.2 or s == S.DOOR or s == S.EAR_IN):
		st = St.PLAY
		idle = 0.0
		if save_armed:
			save_armed = false
			save_for(SAVE)
		changed.emit()
	if live: idle = 0.0

	if s >= S.BUMPER_0 and s <= S.BUMPER_2:
		var i := s - S.BUMPER_0
		lamps.bump_flash[i] = 1.7
		stage.props.hit(i)
		stage.props.swing(i, b.v.normalized())
		lamps.ripple(Layout.BUMPERS[i], lamps.pal_a, 0.7, 13.0, 0.5, 0.8)
		stage.rig.shake = maxf(stage.rig.shake, 0.13)
		if ghost: return
		snd.ring("bump%d" % i, _tone_run() - [0, 7, 12][i], 0.85, at.x)
		_points(1000 * (level + 1) * lap)
		_glow(0.9, at)
	elif s == S.SLING_L or s == S.SLING_R:
		var i := s - S.SLING_L
		stage.view.sling_kick[i] = 1.0
		stage.props.sling(i)
		lamps.flash_at(4 + i, lamps.pal_b, 0.5)
		if ghost: return
		snd.ring("sling", 0.0 if i == 0 else snd.degree(2), 0.75, at.x)
		_points(500 * lap)
	elif s >= S.T_H and s <= S.T_U:
		_target(s - S.T_H, at, ghost)
	elif s >= S.LANE_S and s <= S.LANE_N:
		_lane(s - S.LANE_S, at, ghost)
	elif s >= S.OUT_L and s <= S.OUT_R:
		_floor_lane(s - S.OUT_L, b, at, ghost)
	elif s == S.SPIN_L or s == S.SPIN_R:
		var i := s - S.SPIN_L
		stage.view.spin_v[i] = clampf(f * 1.7, 6.0, 52.0) * (1.0 if b.v.y > 0.0 else -1.0)
	elif s == S.ORBIT_L or s == S.ORBIT_R:
		if ghost: return
		snd.ring("orbit", 0.0, 0.7, at.x)
		_points(15000 * lap)
		_glow(4, at)
		_shot("orbit_l" if s == S.ORBIT_L else "orbit_r", at)
		# since the storm there is always a little of it left
		if level != Levels.STORM and stage.growth.has(Growth.DISCS): whirl_t = 5.0; stage.spin = -8.0 if s == S.ORBIT_L else 8.0
	elif s == S.RAMP_L or s == S.RAMP_R:
		stage.view.ramp_lit[s - S.RAMP_L] = 0.6
		if not ghost: snd.ring("ramp", 0.0, 0.55, at.x)
	elif s == S.RAMP_L_DONE or s == S.RAMP_R_DONE:
		var i := s - S.RAMP_L_DONE
		stage.view.ramp_lit[i] = 1.6
		if ghost: return
		snd.ring("ramp_done", 0.0, 0.7, at.x)
		_points(25000 * lap * (1 + combo))
		_glow(6, at)
		_shot("ramp_l" if i == 0 else "ramp_r", at)
		if cue != null and cue.throws(): return
		if i == 1:
			# every second one goes to the ear instead
			_fork_n += 1
			after(0.4, func() -> void: _set_fork(_fork_n % 2 == 1))
		else:
			# .. and on this side, right across the table
			_cross_n += 1
			after(0.4, func() -> void: _set_cross(_cross_n % 2 == 0))
	elif s == S.LID_L or s == S.LID_R or s == S.MOUTH:
		stage.face.flinch = 1.0
		if ghost: return
		_knock(at, s == S.MOUTH)
	elif s == S.BUD_L or s == S.BUD_R:
		var i := s - S.BUD_L
		stage.view.bump(i)
		if ghost: return
		snd.hit("spring", 0.4 + 0.5 * clampf(f / 20.0, 0.0, 1.0), rng.randf_range(0.95, 1.08), at.x)
		_points(5000 * lap)
		_glow(3, at)
		lamps.ripple(Layout.BUDS[i], lamps.pal_a, 0.8, 10.0, 0.5, 0.9)
		if level == Levels.SEED: stage.view.ripe[i] = minf(stage.view.ripe[i] + 0.12, 0.5)
	elif s == S.PALM: _given(b, at)
	elif s == S.RING: _ringed(b, int(f), at, ghost)
	elif s == S.SAY:
		if ghost:
			hush()
			stage.mouth.eat()
			after(1.6, func() -> void: _spit_out(b))
		else: _fed(b, at)
	elif s == S.YES:
		if ghost:
			if f > 7.0 and stage.yes.up(): stage.yes.knock(4.0)
			return
		_points(2000 * lap)
		_glow(1.5, at)
	elif s == S.CROSSED:
		if ghost: return
		snd.ring("ramp", 0.0, 0.5, at.x)
		_points(10000 * lap)
		note("crossed")
		if stage.growth.has(Growth.HAND) and not _told.has("hand"):
			_told["hand"] = true
			speak("across", 1.7, 2, Display.Fx.SWEEP)
	elif s == S.HIRED:
		stage.tower.shudder(at, 0.5)
		if ghost: return
		snd.hit("stamp", 0.9, rng.randf_range(0.96, 1.05), at.x)
		_points(1000 * lap)
		hired += 1
		if hired == 1: speak("hired", 1.5, 2, Display.Fx.TYPE, false)
		elif hired % 4 == 2: out.say("WELCOME TO", "THE TEAM", 1.3, 1)
		note("hired")
	elif s == S.MAGNET: _lift_off(b, ghost)
	elif s == S.FALL: _fallen(b, int(f), at)
	elif s == S.STOOL:
		stage.isle.hit()
		if ghost: return
		snd.ring("stool", _tone_run() - 5.0, 0.8, at.x)
		_points(3000 * lap)
		_glow(0.8, at)
	elif s == S.OFF:
		after(0.45, stage.isle.go)
		sim.unboard()
		if ghost: return
		snd.hit("feather", 0.8)
		if save_t < 4.5: save_for(4.5)
		note("down again after %.1f" % _up_t)
	elif s == S.TIP:
		stage.third.bump()
		stage.face.flinch = 0.6
		if ghost: return
		snd.hit("squeak", 0.9, rng.randf_range(0.95, 1.08))
		_points(10000 * lap)
		_glow(3, at)
		out.say("MY NOSE", "IT DOES THAT", 1.5, 2)
		note("nose tip")
	elif s == S.TOWER:
		if ghost: return
		snd.hit("stone", clampf(f / 18.0, 0.15, 1.0), rng.randf_range(0.94, 1.06), at.x)
		if f > 3.5: _points(2000 * lap)
		_glow(0.6, at)
	elif s == S.THIRD:
		stage.third.lit = 1.0
		stage.face.flinch = 0.6
		if ghost: return
		snd.ring("nose", 0.0, 0.8)
		_points(10000 * lap)
		_glow(2, at)
	elif s == S.THIRD_BACK:
		if ghost: return
		snd.hit("metal0", 0.5, 0.8)
		out.say("SO CLOSE TO", "ENLIGHTENMENT", 1.5, 1)
		note("third eye, almost")
	elif s == S.THIRD_EYE:
		if ghost: stage.third.swing()
		else: _third(b, at)
	elif s == S.EYE_L or s == S.EYE_R:
		if ghost:
			after(0.6, func() -> void: spit(b, s - S.EYE_L))
			return
		if cue == null or not cue.owns_face: _look(s - S.EYE_L, b)
	elif s == S.DOOR:
		if ghost: return
		snd.hit("flap", 0.9, 1.1, at.x)
		_points(5000 * lap)
		_voice(0, at)
	elif s == S.EAR_IN:
		if ghost: return
		snd.ring("swirl", 0.0, 0.8, at.x)
		_points(10000 * lap)
		if skill_on: _voice(1, at)
		else: _joke("thought", 1)
	elif s == S.THOUGHT:
		stage.face.flinch = maxf(stage.face.flinch, 0.5)
		if ghost: return
		# from hour ten on a thought may turn into a look
		if st == St.PLAY and _hungry() and (cue == null or not cue.owns_face or cue.fires):
			aim(b)
			return
		snd.ring("think", 0.0, 0.7)
		after(0.36, func() -> void: snd.ring("unwind", 0.0, 0.6, -6.0))
		_glow(5, at)
		_points(10000 * lap)
		lamps.ripple(Vector2(at.x, 15.6), lamps.pal_c, 1.5, 9.0, 0.9, 1.4)
	elif s == S.EAR_OUT:
		if ghost: return
		snd.hit("flap", 0.8, 0.9, at.x)
		lamps.ripple(Vector2(-5.0, 16.6), lamps.pal_a, 1.0, 12.0, 0.7, 1.0)
	elif s == S.LIFTED:
		if ghost: return
		snd.hit("flap", 0.4, 0.7, at.x)
		after(0.24, func() -> void: snd.ring("unwind", 0.0, 0.55, -6.0))
	elif s == S.KICK_L or s == S.KICK_R:
		_kicked(s - S.KICK_L, at)
	elif s == S.DRAIN:
		_drain(b)
		return
	if live and st == St.PLAY and cue != null and not cue.finished and not tilted:
		if not _loose or cue.greets(s): cue.sw(s, b, f, at)
		elif s in cue.wants() or Cues.shot_of(s) != "": _your_turn()


func _target(i: int, at: Vector2, ghost: bool) -> void:
	lamps.pop(L.H + i, 3.0)
	if ghost: return
	snd.hit("target", 0.6, 1.0, at.x)
	snd.ring("letter%d" % (i if i < 5 else i - 5), 0.0, 0.7, at.x)
	_points(5000 * lap)
	_glow(2.5, at)
	if cue != null and cue.keeps_letters(): return           # the word is the cue here, or there is not even a word yet
	if i < 5:
		drop(i)
		if not false in down:
			banks[0] = true
			_points(50000 * lap)
			_glow(8, at)
			snd.ring("bank", 0.0, 0.8, at.x)
			out.say("HELLO", Display.commas(50000 * lap), 1.6, 1, Display.Fx.SPLIT)
			after(0.9, reset_bank)
			after(0.6, listen)
			_both_banks()
	else:
		you[i - 5] = true
		if not false in you:
			banks[1] = true
			_points(30000 * lap)
			_glow(6, at)
			snd.ring("bank", 0.0, 0.7, at.x)
			out.say("YOU", Display.commas(30000 * lap), 1.6, 1, Display.Fx.SPLIT)
			after(0.6, listen)
			after(0.9, func() -> void: you = [false, false, false])
			_both_banks()


func _both_banks() -> void:
	if banks[0] and banks[1] and not gave_extra:
		after(1.0, _extra_ball, "gift")


func _lane(i: int, at: Vector2, ghost: bool) -> void:
	lamps.pop(L.SUN_S + i, 3.0)
	if ghost: return
	if skill_on: _voice(2, at, i)
	if sun[i]:
		snd.ring("lane", 0.0, 0.4, at.x)
		_points(1000 * lap)
		return
	sun[i] = true
	snd.ring("lane", snd.degree(i), 0.7, at.x)
	_points(5000 * lap)
	_glow(1.5, at)
	if not false in sun:
		mult = mini(mult + 1, 5)
		_points(25000 * lap)
		_glow(8, at)
		snd.ring("lanes")
		if level != Levels.DREAM and stage.growth.has(Growth.ISLAND) and sim.aloft() == null:
			# there is more than one thing in the sky
			lift_t = 16.0
			_sky = [1, 1, 1]
			out.say("LOOK UP", "BONUS  %dX" % mult, 2.2, 2, Display.Fx.SPLIT)
			note("magnet")
		else: out.say("SUN", "BONUS  %dX" % mult, 1.7, 1, Display.Fx.SPLIT)
		after(0.7, func() -> void: sun = [false, false, false])
		changed.emit()


func _floor_lane(i: int, b: Sim.Ball, at: Vector2, ghost: bool) -> void:
	lamps.pop([L.S, L.T, L.A, L.Y2][i], 3.0)
	if ghost: return
	if not stay[i]:
		stay[i] = true
		snd.ring("lane", snd.degree(i), 0.5, at.x)
		_points(3000 * lap)
		_glow(1.5, at)
		if not false in stay:
			kick = [true, true]
			_glow(8, at)
			_points(25000 * lap)
			snd.ring("lanes", 0.0, 0.8)
			if stage.growth.has(Growth.TRAPS): door_t = DOOR_SECS
			speak("stay", 1.6, 2, Display.Fx.SPLIT, false)
			out.say("STAY", "I WILL CATCH YOU", 1.9, 2, Display.Fx.SPLIT)
			after(0.7, func() -> void: stay = [false, false, false, false])
	else:
		_points(1000 * lap)
	if (i == 0 or i == 3) and not kick[0 if i == 0 else 1]:
		note("out")
		if save_t <= 0.0 and in_play() <= 1: snd.hit("heart", 0.8)


## the piston at the bottom of an outlane has caught one
func _kicked(side: int, at: Vector2) -> void:
	kick[side] = false
	stage.view.works.kicked[side] = 1.0
	snd.hit("kickout", 1.0, 1.0, at.x)
	lamps.flash_at(4 + side, lamps.pal_c, 2.0)
	stage.rig.shake = maxf(stage.rig.shake, 0.4)
	if st == St.ATTRACT: return
	snd.ring("save", 0.0, 0.6, at.x)
	out.say("CAUGHT YOU", "", 1.3, 2, Display.Fx.FLASH)
	note("kickback")


func _set_cross(on: bool) -> void:
	if sim.cross_on == on or not stage.growth.has(Growth.POINTS): return
	sim.cross_on = on
	snd.hit("points", 0.6, 1.0, -4.0)


func _set_fork(on: bool) -> void:
	if sim.fork_on == on: return
	sim.fork_on = on
	snd.hit("lid", 0.5, 1.5, 4.0)


## it heard how you said that. If it was the voice it had asked for, so much the better
func _voice(z: int, at: Vector2, lane := -1) -> void:
	skill_on = false
	after(0.9, mind_the_post)
	note("voice %s, asked for %s" % [VOICES[z], VOICES[ask]])
	if z == ask and (z < 2 or lane == skill_lane):
		var pts := 100000 * lap * (level + 1)
		_points(pts)
		_glow(8, at)
		snd.ring("skill", 0.0, 1.0, at.x)
		lamps.flash_all(lamps.pal_c, 0.9)
		note("skill")
		if z == 2:
			out.say("SKILL SHOT", Display.commas(pts), 1.8, 2, Display.Fx.FLASH)
			snd.say("skill")
		else:
			speak("whisper" if z == 0 else "ear1", 1.5, 2)
			after(1.6, func() -> void:
				if z == 1: speak("ear2", 1.4, 2, Display.Fx.SPLIT)
				after(0.0 if z == 0 else 1.5, func() -> void: out.say("SKILL SHOT", Display.commas(pts), 1.6, 2, Display.Fx.FLASH)))
		return
	# not what it asked for. It has something to say about that, once
	if z == 0: _joke("louder", 2)
	elif z == 1:
		_joke("ear1", 2)
		after(1.6, func() -> void: _joke("ear2", 2))
	elif ask < 2: _joke("shout", 2)


## something it says out loud only once a game, and otherwise just shows
func _joke(n: String, prio: int) -> void:
	if _told.has(n):
		var w: Array = LINES[n]
		out.say(w[0], w[1], 1.4, prio)
	else:
		_told[n] = true
		speak(n, 1.6, prio, Display.Fx.TYPE, false)


func _shot(k: String, at: Vector2) -> void:
	if combo_t > 0.0 and k != last_shot:
		combo += 1
		if combo >= 2:
			var pts := 25000 * combo * lap
			_points(pts)
			_glow(mini(combo * 2, 8), at)
			snd.ring("combo", snd.degree(combo), 0.8, at.x)
			out.say("COMBO  X%d" % combo, Display.commas(pts), 1.3, 1, Display.Fx.SWEEP)
			if combo == 3: snd.say("combo")
	else:
		combo = 1
	last_shot = k
	combo_t = 6.5
	if wizard: jackpot(at); light(21, at)


func _knock(at: Vector2, nose: bool) -> void:
	snd.hit("knock", 0.9, 1.25 if nose else 1.0, at.x)
	_points(10000 * lap)
	_glow(2, at)
	if wizard:
		return
	if (cue != null and cue.owns_face) or eyes_open > 0.0: return
	knocks += 1
	lamps.pop(L.KNOCK_1 + mini(knocks, 3) - 1, 4.0)
	if knocks >= 3:
		knocks = 0
		eyes_open = 24.0
		for i in 2: open_eye(i, true)
		speak("knock", 2.0, 2)
		note("eyes open")
	else:
		out.say("KNOCK", "KNOCK" if knocks == 2 else "", 1.2, 1)


## Somebody has been all the way up the nose, dead straight, and has seen the third eye
## from close by. There are things it would like to say about that
func _third(b: Sim.Ball, at: Vector2) -> void:
	third += 1
	note("third eye %d" % third)
	var T := stage.third
	var way := b.rail
	var pts := 333333 * lap * mini(third, 3)
	var far := cue as Cues.Wander
	if far != null and not far.pluto and not far.finished:
		# there were nine of them, in 1986
		far.pluto = true
		stage.around.arrive(Cosmos.B.PLUTO)
		T.swing()
		_points(1986000 * lap)
		_shot("third", at)
		_show_burst(1.6)
		snd.ring("jackpot", 0.0, 0.9)
		out.say("PLUTO", "STILL COUNTS", 2.6, 4, Display.Fx.SPLIT)
		note("pluto")
		return
	var pay := func() -> void:
		_points(pts)
		_glow(13, at)
		_shot("third", at)
		lamps.flash_all(lamps.pal_c, 1.4)
		_show_burst(1.4)
		out.say("THIRD EYE", Display.commas(pts), 1.5, 4, Display.Fx.FLASH)
	if in_play() > 1 or wizard or cue != null and cue.finished:
		# there is no time for all that now. As long as it has not owned up it swings round
		# and looks at you as if there had been nothing on the back
		if told == 0: T.swing()
		else: T.strike(24.0)
		snd.hit("plank", 1.0, 1.0)
		pay.call()
		return
	told += 1
	sim.hold_ball(b, Layout.THIRD, 96)
	stage.rig.go(CameraRig.Seat.BROW, 0.75)
	var long := 1.7
	match told:
		1:
			long = 7.2
			snd.ring("omen", 0.0, 0.9)
			T.dare = 2.1
			speak("third0", 2.0, 4, Display.Fx.NOISE)
			lamps.ripple(Vector2(0, 14.6), lamps.pal_c, 2.0, 7.0, 1.2, 2.0)
			after(2.05, func() -> void:
				T.strike(26.0)
				snd.still(0.06)
				snd.hit("plank")
				stage.rig.shake = maxf(stage.rig.shake, 0.25), "third")
			after(2.6, func() -> void: speak("third1", 2.2, 4), "third")
			after(4.85, func() -> void: speak("third2", 2.2, 4), "third")
			after(long + 1.1, func() -> void:
				snd.hit("ratchet", 0.9)
				speak("third3", 2.2, 3), "third")
		2:
			long = 5.4
			T.strike(20.0)
			snd.hit("plank", 0.8, 1.1)
			T.listen = 0.6
			after(0.45, func() -> void: speak("third4", 2.4, 4), "third")
			after(2.95, func() -> void: speak("third5", 2.3, 4), "third")
		3:
			long = 5.9
			T.strike(20.0)
			snd.hit("plank", 0.8, 1.1)
			T.listen = 4.5
			snd.hit("static", 0.9)
			_show_static(3.8)
			after(0.35, func() -> void: speak("third6", 2.3, 4), "third")
			after(2.8, func() -> void: speak("third7", 1.5, 4, Display.Fx.NOISE), "third")
			after(4.4, func() -> void: speak("third8", 1.5, 5, Display.Fx.TYPE), "third")
			after(long + 1.4, _extra_ball.bind(true), "third")
		_:
			T.strike(20.0)
			snd.hit("plank", 0.8, 1.1)
			T.listen = 1.6
			snd.hit("static", 0.7, 1.0, 0.0, 1.9)
			_show_static(1.4)
			var w: Array = [["STILL ONLY", "STATIC"], ["THE MUSE", "IS OUT"], ["HELLO?", "HELLO?"], ["THAT WAS", "A TAXI"]][told % 4]
			out.say(w[0], w[1], 1.6, 4, Display.Fx.NOISE)
	_confess = long + 1.0
	after(long - 0.55, _sit_down, "third")
	after(long, func() -> void:
		_confess = 0.0
		if not (b in sim.balls and b.held_by == 96): return
		sim.send(b, way)
		T.strike(17.0)
		snd.hit("plank", 0.5, 1.25)
		pay.call(), "third")


## it bumps its nose, rolls back a little, and stays there to hear the rest
func _listen_to(dt: float) -> void:
	_confess -= dt
	for b in sim.balls:
		if b.mode != Sim.Mode.HELD or b.held_by != 96: continue
		if _confess <= 0.0: sim.send(b, Layout.Way.BROW_L)      # it lost its thread
		else: sim.hold_ball(b, Vector3(b.p.x, b.p.y, b.z).lerp(Vector3(0.0, 15.04, 1.48), 1.0 - exp(-dt * 7.0)), 96)


## all that comes in is snow
func _show_static(d: float) -> void:
	lamps.play_show(func(p: Vector2, _r: float, _an: float, t: float) -> Color:
		var k := fposmod(sin(p.dot(Vector2(127.1, 311.7)) + floorf(t * 10.0) * 17.3) * 43758.5, 1.0)
		var bar := exp(-absf(fposmod(p.y * 0.35 - t * 1.3, 2.0) - 1.0) * 5.0)
		return Color.WHITE * (k * k * 0.75 + bar * 0.35) * smoothstep(0.0, 0.3, d - t), d, 1.0)


## somebody looked it in the eye
func _look(i: int, b: Sim.Ball) -> void:
	eyes_open = 0.0
	stage.face.held_goal[i] = 1.0
	sim.sinks_on = [false, false]
	snd.ring("lock", 0.0, 0.8, Layout.EYES[i].x)
	lamps.ripple(Layout.EYES[i], lamps.pal_c, 1.8, 7.0, 1.0, 2.0)
	# the right one throws, and the left one remembers
	if i == 1 and _hungry():
		aim(b)
		return
	speak("eyes", 1.8, 3)
	if i == 0 and stage.growth.has(Growth.TUBE) and kept < KEEPS:
		after(1.7, func() -> void:
			if not (b in sim.balls and b.held_by == S.EYE_L): return
			_points(100000 * (level + 1) * lap)
			speak("kept2", 1.7, 3)
			keep(b, i)
			after(1.6, func() -> void: lift_ball("ANOTHER ONE"))
			for q in 2: after(1.7, func() -> void: if cue == null or not cue.owns_face: open_eye(q, false)))
		return
	var pick := rng.randi() % 5
	after(1.7, func() -> void:
		var pts := 100000 * (level + 1) * lap
		_points(pts)
		match pick:
			0:
				light(34)
				out.say("A THOUGHT", "+34 LAMPS", 1.9, 3, Display.Fx.NOISE)
			1:
				mult = mini(mult + 1, 5)
				light(13)
				out.say("A THOUGHT", "BONUS  %dX" % mult, 1.9, 3, Display.Fx.NOISE)
			2:
				kick = [true, true]
				light(13)
				out.say("A THOUGHT", "I WILL CATCH YOU", 1.9, 3, Display.Fx.NOISE)
			3:
				save_for(20.0)
				light(21)
				out.say("A THOUGHT", "NOT YET, NOT YET", 1.9, 3, Display.Fx.NOISE)
			_:
				_points(pts * 2)
				light(21)
				out.say("A THOUGHT", Display.commas(pts * 3), 1.9, 3, Display.Fx.NOISE)
		snd.ring("skill", 0.0, 0.7))
	after(2.9, func() -> void:
		stage.face.held_goal[i] = 0.0
		spit(b, i)
		for q in 2: after(0.45, func() -> void: if cue == null or not cue.owns_face: open_eye(q, false)))


# ----------------------------------------------------------------- losing the ball
func _drain(b: Sim.Ball) -> void:
	if _gone.has(b.id): return
	_gone[b.id] = 0.45
	note("drain")
	if st == St.ATTRACT: return
	if st == St.RISE: return
	if in_play() == 0 and not _by_luck(b): _trying += 8.0
	if save_t > 0.0 and not tilted:
		snd.ring("save", 0.0, 0.8)
		if in_play() == 0 or not wizard: speak("save", 1.5, 2, Display.Fx.FLASH)
		var hue := b.hue
		var who := b.who
		after(0.5, func() -> void: lift_ball("", hue, who))        # (once the other one is out of the way)
		if in_play() == 0 and not wizard: save_t = minf(save_t, 6.0)
		note("saved")
		return
	if in_play() > 0:
		snd.hit("rubber", 0.5, 0.5)
		if cue != null: cue.ball_lost()
		return
	if wizard:
		_onward()
		return
	# whatever it has kept comes back to help
	if kept > 0 and not tilted:
		hand_back()
		save_for(6.0)
		return
	for q in sim.balls:
		if q.mode == Sim.Mode.HELD and not _gone.has(q.id) and not tilted:
			var i := q.held_by - S.EYE_L
			var c := cue as Cues.Eyes
			if c != null:
				c.going = 0
				open_eye(i, true)
			stage.face.held_goal[i] = 0.0
			after(0.2, func() -> void: spit(q, i))
			out.say("I STILL HAVE", "ONE", 1.6, 3)
			save_for(6.0)
			return
	if cue != null and not tilted and cue.denies():
		var hue := b.hue
		var who := b.who
		after(0.9, func() -> void: lift_ball("", hue, who))
		save_for(8.0)
		note("denied")
		return
	_ball_over()


func _ball_over() -> void:
	st = St.BONUS
	forget("ball")
	combo = 0
	eyes_open = 0.0
	stage.point_at([])
	note("ball over")
	if cue == null or not cue.owns_face:
		for i in 2: open_eye(i, false)
	if tilted:
		after(1.8, _next_ball, "rise")
		return
	snd.ring("drain")
	lamps.gi_target = 0.3
	var said: String = ["drain1", "drain2", "drain3"][(ball_no - 1) % 3] if ball_no < BALLS or extras > 0 else "drain1"
	# in the dark it has other things to say about that
	if level == Levels.HALLUCINATION: said = "didnot"
	elif level == Levels.SYCOPHANCY: said = "lovely"
	elif level == Levels.VANITY: said = "chance"
	speak(said, 1.7, 4)
	var n := int(field)
	var each := 1000 * (level + 1) * lap
	var total := n * each * mult
	after(1.8, func() -> void:
		out.say("%d LAMPS" % n, "X %s" % Display.commas(each), 1.1, 5)
		_show_count(1.4), "rise")
	for k in 10:
		after(1.9 + k * 0.075, func() -> void: snd.ring("tick", snd.degree(k), 0.8), "rise")
	after(2.75, func() -> void:
		out.say("BONUS  %dX" % mult, Display.commas(total), 1.7, 5, Display.Fx.FLASH)
		snd.ring("total")
		score += total
		changed.emit(), "rise")
	after(4.3, _next_ball, "rise")


func _show_count(d: float) -> void:
	var a := Lamps._lin(lamps.pal_b)
	lamps.play_show(func(_p: Vector2, r: float, an: float, t: float) -> Color:
		var sweep := fposmod(an + PI * 0.5, TAU) / TAU
		return a * (1.4 if absf(sweep - t / d) < 0.06 and r < 3.1 else 0.0), d, 0.25)


func _next_ball() -> void:
	mult = 1
	kick = [false, false]
	knocks = 0
	stay = [false, false, false, false]
	lamps.gi_target = 1.0
	if extras > 0:
		extras -= 1
		out.say("SAME BALL", "ONE MORE LIGHT", 1.6, 4)
	else:
		ball_no += 1
	if ball_no > BALLS:
		_over()
		return
	if cue is Cues.Bulbs: lamps.gi_target = 0.62 + 0.75 * cue.done / cue.steps
	if cue is Cues.Eyes: snd.play(_song(level), 0.8)
	serve()
	out.say("BALL %d" % ball_no, "HOLD, THEN LET GO", 2.0, 2)


func _over() -> void:
	st = St.OVER
	ball_no = BALLS
	_end_cue()
	_calm()
	lamps.gi_target = 0.4
	stage.rig.go(CameraRig.Seat.FACE, 3.2)
	snd.play("over", 0.8)
	snd.ring("fade", 0.0, 0.7)
	out.say("GAME OVER", Display.commas(score), 3.2, 6, Display.Fx.SPLIT)
	say_large("GAME OVER", Display.commas(score), "Thank you for the light.", 7.2)
	after(3.3, func() -> void: speak("over", 3.2, 6), "rise")
	note("over")
	game_over.emit(score)
	var place := store.place(score)
	after(7.4, func() -> void:
		if place >= 0 and not auto: _ask_name()
		else: attract(), "rise")
	changed.emit()


# --------------------------------------------------------------------- your name
func _ask_name() -> void:
	st = St.NAME
	_name = [0, 0, 0]
	for i in 3: _name[i] = clampi(store.last_name.unicode_at(i) - 65, 0, 26) if store.last_name.length() == 3 else 0
	_name_k = 0
	_name_t = 40.0
	card = 0.0
	for i in 2: stage.face.open_goal[i] = 1.0      # it looks at you while you write
	speak("name", 1.6, 6)
	changed.emit()


const ABC := "ABCDEFGHIJKLMNOPQRSTUVWXYZ-"


func name_move(d: int) -> void:
	if _name_k > 2: return
	_name[_name_k] = posmod(_name[_name_k] + d, ABC.length())
	snd.ring("move", snd.degree(_name[_name_k] % 5), 0.7)
	out.clear()


func name_type(c: String) -> void:
	var i := ABC.find(c.to_upper())
	if i >= 0 and _name_k < 3:
		_name[_name_k] = i
		name_next()


func name_next() -> void:
	out.clear()
	snd.ring("ok", snd.degree(_name_k * 2), 0.8)
	_name_k += 1
	if _name_k >= 3:
		var s := ""
		for i in 3: s += ABC[_name[i]]
		store.add(s, score, level)
		snd.ring("lanes")
		out.say("I WILL TRY TO", "REMEMBER  %s" % s, 2.6, 6)
		_show_burst(2.0)
		after(2.8, func() -> void: attract(), "rise")


func name_back() -> void:
	_name_k = maxi(_name_k - 1, 0)
	out.clear()


# --------------------------------------------------------------------- the hands
func _hands(dt: float) -> void:
	var on := st in [St.PLUNGE, St.PLAY, St.BONUS] and not tilted
	var l := left
	var r := right
	var its := [false, false]
	if by_itself() and not auto:
		# (it gets worse at it the less it cares)
		var tired: float = (cue as Cues.Preacher).bored
		own.want = cue.wants()
		own.skill = 1.0 - 0.7 * tired
		own.think(dt)
		if tired < 0.98: its = [own.hold[0] > 0.0, own.hold[1] > 0.0]
	if auto or st == St.ATTRACT:
		if st == St.PLAY or st == St.ATTRACT or st == St.PLUNGE:
			var w: Array = cue.wants() if cue != null else [S.RAMP_L, S.RAMP_R, S.ORBIT_L, S.ORBIT_R, S.T_H, S.T_E, S.T_L1, S.T_O2, S.LID_L]
			if wizard: w = [S.RAMP_L, S.RAMP_R, S.ORBIT_L, S.ORBIT_R]
			pilot.want = w
			pilot.think(dt)
			l = pilot.hold[0] > 0.0
			r = pilot.hold[1] > 0.0
			on = on or st == St.ATTRACT
		else:
			l = false; r = false
	var now := [(l or its[0]) and on, (r or its[1]) and on]
	for i in 2:
		sim.flippers[i].pressed = now[i]
		var mine: bool = [l, r][i] and on
		if mine and not _held[i] and not auto and st != St.ATTRACT: _pressed(i)
		_held[i] = mine
		if now[i] and not _was[i]:
			if st != St.ATTRACT:
				snd.hit("flip_up", 0.55 if mine else 0.34, rng.randf_range(0.97, 1.03), -2.0 if i == 0 else 2.0)
				_rotate(i)
		elif _was[i] and not now[i] and st != St.ATTRACT:
			snd.hit("flip_dn", 0.4, rng.randf_range(0.97, 1.03), -2.0 if i == 0 else 2.0)
	# the third one goes with the right hand, and there are two more up there
	sim.flippers[2].pressed = now[1]
	for i in 2: sim.flippers[3 + i].pressed = now[i] and sim.flippers[3 + i].on
	_was = now
	# both hands: get on with it
	hurry = 3.2 if ((left and right) or (pull and not _opening)) and (st in [St.RISE, St.BONUS, St.OVER] or _confess > 0.0) else 1.0
	if hurry > 1.0 and st == St.RISE and stage.rig.seat != CameraRig.Seat.PLAY: _sit_down()


## It is all gold, and nobody has to do anything. It plays its own ball, and pulls its own spring
func by_itself() -> bool:
	return level == Levels.VANITY and stage.growth.has(Growth.GOLD) and (st == St.PLAY or st == St.PLUNGE) and cue is Cues.Preacher and not cue.finished and not tilted and not wizard


## lane change: the flippers also move the letters you have
func _rotate(i: int) -> void:
	if i == 0:
		sun.push_back(sun.pop_front())
		stay.push_back(stay.pop_front())
	else:
		sun.push_front(sun.pop_back())
		stay.push_front(stay.pop_back())


func nudge(dir: float) -> void:
	if st != St.PLAY or tilted: return
	sim.nudge(Vector2(dir * 2.3, 1.7))
	stage.rig.shake = maxf(stage.rig.shake, 0.38)
	stage.rig.bump = Vector2(dir, 0.5)
	snd.hit("knock", 0.4, 0.6, dir * 4.0)
	heat += 1.0
	if heat > 3.1:
		tilted = true
		for f in sim.flippers: f.pressed = false
		snd.play("", 0.3)
		snd.ring("tilt")
		speak("tilt", 2.6, 7, Display.Fx.NOISE)
		out.say("OW", "T I L T", 3.0, 7, Display.Fx.NOISE)
		lamps.gi_target = 0.0
		stage.point_at([])
		note("tilt")
		if _confess > 0.0:
			_confess = 0.0
			forget("third")
			_sit_down()
		for b in sim.balls:
			if b.mode != Sim.Mode.HELD: continue
			if b.held_by == 96: sim.send(b, b.rail)      # it was a long way up. It goes the way it was going to
			elif b.held_by == S.SAY: _spit_out(b)
			elif b.held_by == 94: _up_again(b, 3 if b.hold.x < 0.0 else 2)
			elif b == gun: spit(b, 1)
			elif b == giving: _palm_down()
			elif b == ring:
				_unring()
				sim.release(b, Vector2(0, -4))
			else: sim.release(b, Vector2(0, -4))
		after(1.4, func() -> void: snd.play(_song(level), 2.0), "tilt")
	elif heat > 2.05:
		snd.hit("warn", 0.8)
		speak("warn", 1.3, 3)


## how far you pull is how loudly you speak: 0 a whisper, 1 out loud, 2 a shout
static func zone(p: float) -> int:
	return 0 if p < WHISPER else (1 if p < ALOUD else 2)


## and each of those is a speed that reaches one door and not the next
static func launch_speed(p: float) -> float:
	match zone(p):
		0: return lerpf(8.0, 17.0, p / WHISPER)
		1: return lerpf(18.4, 20.8, (p - WHISPER) / (ALOUD - WHISPER))
	# a shout goes over the top. The harder it is, the further left it comes down
	var k := (p - ALOUD) / (1.0 - ALOUD)
	if k < 0.34: return lerpf(23.72, 24.22, k / 0.34)
	if k < 0.67: return lerpf(24.34, 24.56, (k - 0.34) / 0.33)
	return lerpf(25.9, 27.4, (k - 0.67) / 0.33)


## The plunger answers to the hand and not to the ball: it can be pulled whenever
## there is a hand on it, and whatever is resting on it comes too.
func _plunger(dt: float) -> void:
	var b := sim.waiting()
	if _struck >= 0.0:
		_struck_t += dt
		if b == null and _struck_t > 3.0: _struck = -1.0
		elif b != null and _struck_t > 0.35:
			# it came back. There is nothing that far down yet that would let it in
			if st == St.PLUNGE and power <= 0.0 and _struck < ALOUD:
				if not _told.has("louder"):
					_told["louder"] = true
					snd.say("louder")
				out.say("SPEAK UP", "HOLD IT LONGER", 2.4, 2)
			_struck = -1.0
	if b != null and st == St.PLAY and in_play() <= 1 and not wizard:
		# it rolled back down: you get to try that again
		st = St.PLUNGE
		skill_on = true
		sim.set_tag("up_post", true)
	if sim.tip_v > 0.0: return          # on its way back up
	var hold := pull and not tilted
	if auto: hold = (b != null or power > 0.0) and power < _demo_p
	elif by_itself() and not pull:
		# not even that
		_rest = _rest + dt if b != null and b.who == 1 and b.v.length() < 0.5 else (0.0 if power <= 0.0 else _rest)
		hold = _rest > 1.1 and power < [WHISPER * 0.6, (WHISPER + ALOUD) * 0.5, lerpf(ALOUD, 1.0, 0.5)][ask]
	if hold:
		var was := power
		if was <= 0.0 and st == St.PLUNGE and not out.busy(3): out.clear()       # the glass shows the pull instead
		# the spring gets stiffer the further you go
		power = minf(power + dt * 0.74 * (1.0 - 0.45 * power), 1.0)
		sim.tip = -Layout.PULL * power
		idle = 0.0
		if int(was * 14.0) != int(power * 14.0): snd.hit("pull", 0.45 + 0.35 * power, 0.75 + power * 0.75, 5.5)
		if was < 1.0 and power >= 1.0: snd.hit("knock", 0.30, 0.75, 5.5)              # that is as far as it goes
		if b != null and zone(was) != zone(power): snd.ring("move", snd.degree(zone(power) * 2), 0.6, 5.5)
	elif power > 0.0:
		launch()
	elif sim.tip < 0.0:
		sim.tip = minf(sim.tip + dt * 5.0, 0.0)


# ------------------------------------------------------------------------- frame
func update(real: float) -> void:
	var dt := real * hurry
	_time += dt
	_timers(dt)
	_hands(real)
	if st != St.ATTRACT and st != St.NAME and st != St.OVER: _plunger(real)
	sim.step(real)
	_events()
	if _full:
		_full = false
		if st == St.PLAY and not wizard and not tilted: rise(cue != null and cue.finished)
	_run_t = maxf(_run_t - dt, 0.0)
	card = maxf(card - dt, 0.0)
	if _confess > 0.0: _listen_to(dt)
	# the name of the hour has been read: out of the way, there is a spring to look at
	if power > 0.0 and st == St.PLUNGE and card_for - card > 0.9: card = minf(card, 0.4)
	if not riding(): combo_t = maxf(combo_t - dt, 0.0)
	for i in 2: sim.set_tag("kick%d" % i, kick[i])
	if combo_t <= 0.0: combo = 0
	heat = maxf(heat - dt * 0.42, 0.0)
	for id: int in _gone.keys():
		_gone[id] -= dt
		if _gone[id] <= 0.0:
			_gone.erase(id)
			for b in sim.balls.duplicate():
				if b.id == id: sim.remove_ball(b)
	_spinners()
	# the glass is on its side for as long as the tower stands
	if level == Levels.BABEL: out.tint_goal = (Levels.DATA[level].disp as Color).lerp(Levels.HELD.disp, stage.held)
	# it moves its lips when it says something, and shuts them when nobody comes
	stage.mouth.voice = (0.30 + 0.70 * absf(sin(_time * 14.3) * cos(_time * 9.1 + 0.6))) if snd.talking > 0.0 else 0.0
	stage.mouth.smile = 0.30 + 0.26 * knocks
	if mouth_t > 0.0:
		if not riding() and st == St.PLAY: mouth_t -= dt
		if mouth_t <= 0.0: hush()
	if st == St.PLAY and not tilted:
		if not sim.balls.all(_by_luck): _trying += dt        # (nobody is trying anything yet)
		if save_t > 0.0 and not riding(): save_t = maxf(save_t - dt, 0.0)
		if eyes_open > 0.0:
			eyes_open -= dt
			if eyes_open <= 0.0:
				for i in 2: open_eye(i, false)
		if cue != null and not cue.finished:
			cue.t += dt
			cue.tick(dt)
		if wizard:
			if in_play() <= 1 and save_t <= 0.0: _onward()
		_remind(dt)
	elif cue != null and not cue.finished and st in [St.PLUNGE, St.BONUS]:
		cue.t += dt
		cue.tick(dt)
	_island(dt)
	_doors(dt)
	_gun(dt)
	_palm(dt)
	_orbit(dt)
	if whirl_t > 0.0:
		whirl_t -= dt
		if whirl_t <= 0.0 and level != Levels.STORM: stage.spin = 0.0
	if st == St.PLAY: _lonely(dt)
	match st:
		St.ATTRACT: _title(dt)
		St.RISE: _float(dt)
		St.PLUNGE:
			idle += dt
			if idle > 14.0:
				idle = -30.0
				speak("wait", 2.0, 1)
		St.NAME:
			_name_t -= dt
			if _name_k < 3 and _name_t < 0.0: name_next()
	_lights()
	_glass()
	_listen(real)


## nobody has done the one thing for a while: ask again, and point harder
func _remind(dt: float) -> void:
	if cue == null or cue.finished or wizard: return
	_quiet += dt
	if _quiet < _patience or snd.talking > 0.0 or out.busy(1): return
	_quiet = 0.0
	_patience = minf(_patience * 1.5, 80.0)
	speak("cue_" + Levels.id(level), 2.8, 1, Display.Fx.TYPE, false)
	snd.ring("cue", 0.0, 0.35)
	for p: Vector2 in cue.spots():
		if p.is_finite(): lamps.ripple(p, lamps.pal_c, 1.5, 9.0, 0.9, 1.2)
	note("reminder")


## if a ball has stopped somewhere silly, shake it loose
func _lonely(dt: float) -> void:
	cradle = cradle + dt if (left or right) else 0.0
	for b in sim.balls:
		if b.mode != Sim.Mode.FREE or b.p.x > 5.3:
			_stuck.erase(b.id)
			continue
		var s: Array = _stuck.get(b.id, [b.p, 0.0])
		if b.p.distance_to(s[0]) > 0.5: s = [b.p, 0.0]
		else: s[1] += dt
		_stuck[b.id] = s
		if s[1] > 9.0 and cradle > 8.0 and b.p.y < 5.0 and b.who == 0:
			s[1] = -40.0
			snd.say("wait")
		elif s[1] > 5.0 and cradle <= 0.0 or tilted and s[1] > 1.2:
			s[1] = 3.0
			b.v += Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(4.0, 9.0))
			snd.hit("knock", 0.5)
			note("unstuck %.1f,%.1f" % [b.p.x, b.p.y])


func _spinners() -> void:
	for i in 2:
		var n := floori(stage.view.spin_a[i] / PI)
		if n != _spin_n[i]:
			_spin_n[i] = n
			if absf(stage.view.spin_v[i]) > 3.0 and st == St.PLAY:
				snd.ring("spin", snd.degree(absi(n) % 5), 0.6, -4.7 if i == 0 else 4.7)
				_points(1000 * lap)
				_glow(0.25, Vector2.ZERO)
				lamps.pop(L.GEM_ORBIT_L + i, 1.6)


## the balls circle over the full flower and wait for the world to finish changing
func _float(dt: float) -> void:
	_rise_t += dt
	var n := _balls_up.size()
	for k in n:
		var b: Sim.Ball = _balls_up[k]
		if not b in sim.balls: continue
		var a := _rise_t * (1.2 + minf(maxf(_rise_t, 0.0), 1.9) * 1.6) + TAU * k / n
		if _rise_t < 0.0: a = _rise_t * 0.7 + TAU * k / n
		var r := 0.55 if n > 1 else 0.28
		sim.hold_ball(b, Vector3(Layout.FIELD_C.x + cos(a) * r, Layout.FIELD_C.y + sin(a) * r, 1.7 + 0.15 * sin(_rise_t * 3.0)), 99)


# ----------------------------------------------------------------- the title screen
func _title(dt: float) -> void:
	_title_t += dt
	_hands_off += dt
	# keep a ball rolling
	if sim.balls.is_empty():
		_demo_t += dt
		if _demo_t > 1.0:
			_demo_t = 0.0
			_demo_ball()
	else:
		for b in sim.balls:
			var s: Array = _stuck.get(b.id, [b.p, 0.0])
			if b.p.distance_to(s[0]) > 0.5: s = [b.p, 0.0]
			else: s[1] += dt
			_stuck[b.id] = s
			if s[1] > 2.5 and b.mode == Sim.Mode.FREE:
				b.v += Vector2(rng.randf_range(-6, 6), rng.randf_range(5, 11))
				s[1] = 0.0
	# the lamps breathe; the flower fills and empties
	lamps.progress = FIELD * (0.5 - 0.5 * cos(_title_t * 0.42))
	stage.world.rise = lamps.progress / FIELD
	stage.around.rise = lamps.progress / FIELD
	stage.late = stage.world.rise                 # (only one of them has an evening, and that one has guests)
	if stage.around is Palace and not stage.turning(): (stage.around as Palace).so_far(stage.late)
	if stage.around is Valley and not stage.turning(): (stage.around as Valley).so_far(stage.world.rise)
	if level == Levels.BABEL and not stage.turning(): _breathe_tower(stage.world.rise)
	if level == Levels.WANDER and not stage.turning():
		for i in 17:
			if stage.world.rise > 0.03 + 0.055 * (i * 7 % 17): stage.around.arrive(i)
	if _title_t > 13.0 and _hands_off > 13.0 and not stage.turning():
		_title_t = 0.0
		_level_look((level + 1) % Levels.DATA.size())
	var k := int(_time * 0.30) % 10
	if k != _title_k:
		_title_k = k
		if not out.busy(1):
			match k:
				0: out.say("HELIOTROPE", "", 3.2, 0, Display.Fx.SPLIT)
				1: out.say("INSERT ATTENTION", "THEN PRESS START", 3.2, 0, Display.Fx.TYPE)
				2: out.say("THE BALL IS", "THE LIGHT", 3.2, 0, Display.Fx.SWEEP)
				3, 4, 5:
					var i := k - 3
					var e: Array = store.table[i]
					out.say("%d  %s" % [i + 1, e[0]], Display.commas(e[1]), 3.2, 0, Display.Fx.SWEEP)
				6: out.say("THIRTEEN HOURS", "ONE THING EACH", 3.2, 0, Display.Fx.TYPE)
				7: out.say("ONE IS BRIGHT", "THREE ARE DARK", 3.2, 0, Display.Fx.TYPE)
				8: out.say("AFTER PINBOT", "WITH LOVE, 1986", 3.2, 0, Display.Fx.NOISE)
				9:
					if snd.song == "attract" and rng.randf() < 0.75:
						speak(["attract1", "attract2", "attract3"][rng.randi() % 3], 3.2, 0)


## while nobody is there it shows itself all the ways in
func _demo_ball() -> void:
	var b := sim.add_ball(Vector2(rng.randf_range(-1.2, 1.2), Layout.ATTIC_Y), Vector2(rng.randf_range(-3, 3), -1))
	b.hue = rng.randf()
	_title_n += 1
	if level == Levels.VANITY: b.who = 1 + _title_n % 2
	match _title_n % 4:
		1:
			sim.set_tag("up_post", true)
			b.p = Vector2(Layout.PLUNGER_X, Layout.PLUNGER_Y)
			b.v = Vector2.ZERO
			sim.strike(launch_speed(rng.randf_range(0.0 if _door(0) else (WHISPER + 0.02 if _door(1) else ALOUD + 0.02), 1.0)))
			after(3.0, func() -> void: sim.set_tag("up_post", false))
		2: sim.send(b, Layout.Way.LIFT)


## flippers on the title choose which hour to begin in
func title_pick(d: int) -> void:
	start_level = posmod(level + d, Levels.DATA.size())
	_hands_off = -20.0
	_title_t = 0.0
	_level_look(start_level)
	snd.ring("move", snd.degree(start_level), 0.9)
	out.say(Levels.tag(start_level), Levels.on_glass(start_level), 3.5, 1, Display.Fx.SPLIT)


# ------------------------------------------------------------------------- lamps
func _lights() -> void:
	var a := lamps.pal_a
	var c := lamps.pal_c
	for i in L.COUNT: lamps.set_lamp(i, M.OFF, a)
	lamps.cast.fill(1.0)
	if st == St.ATTRACT:
		# a slow pattern that never quite repeats
		for i in L.COUNT:
			var p := stage.lay.lamp_pos[i]
			var w := sin(_time * 1.7 - p.y * 0.55 + sin(_time * 0.37) * p.x * 0.6)
			lamps.set_lamp(i, M.ON if w > 0.35 else M.OFF, a if i % 3 else lamps.pal_b)
		lamps.bump_level = PackedFloat32Array([0.6, 0.6, 0.6])
		stage.props.energy = PackedFloat32Array([0.6, 0.6, 0.6])
		_works()
		_bulbs()
		return
	if level != Levels.SEED:
		lamps.bump_level = PackedFloat32Array([0.5, 0.5, 0.5])
		stage.props.energy = PackedFloat32Array([0.45, 0.45, 0.45])
	for i in 5: lamps.set_lamp(L.H + i, M.ON if down[i] else M.OFF, lamps.pal_b)
	for i in 3: lamps.set_lamp(L.Y + i, M.ON if you[i] else M.OFF, lamps.pal_b)
	for i in 4: lamps.set_lamp([L.S, L.T, L.A, L.Y2][i], (M.PULSE if kick[0 if i == 0 else 1] else M.ON) if stay[i] or (i in [0, 3] and kick[0 if i == 0 else 1]) else M.OFF, lamps.pal_b)
	for i in 3:
		lamps.set_lamp(L.SUN_S + i, M.ON if sun[i] else M.OFF, a)
		lamps.set_lamp(L.KNOCK_1 + i, M.ON if i < knocks else M.OFF, a)
	if skill_on and ask == 2: lamps.set_lamp(L.SUN_S + skill_lane, M.FAST, c)
	for i in 12:
		lamps.set_lamp(L.HOUR_1 + i, M.ON if i < level else (M.PULSE if i == level else M.OFF), a if i < level else c)
	for i in 4: lamps.set_lamp(L.X2 + i, M.ON if mult >= i + 2 else M.OFF, a)
	if save_t > 0.0 or save_armed: lamps.set_lamp(L.NOT_YET, M.FAST if save_t < 3.0 and not save_armed else M.BLINK, c)
	if combo_t > 0.0 and combo >= 1 and not wizard:
		var other: String = {"ramp_l": "ramp_r", "ramp_r": "ramp_l"}.get(last_shot, "")
		if other != "": lamps.set_lamp(Cues.SHOTS[other][0], M.PULSE, a)
	if eyes_open > 0.0:
		lamps.set_lamp(L.ARROW_FACE, M.FAST, c)
		for i in 2: lamps.set_lamp(L.EYE_L + i, M.PULSE, c)
	var spots := []
	if wizard:
		for k: String in ["orbit_l", "ramp_l", "ramp_r", "orbit_r"]:
			lamps.set_lamp(Cues.SHOTS[k][0], M.FAST, c)
			lamps.set_lamp(Cues.SHOTS[k][1], M.FAST, a)
			spots.append(Cues.SHOTS[k][3])
	elif cue != null and not cue.finished and st in [St.PLAY, St.PLUNGE] and not tilted:
		cue.lights()
		spots = cue.spots()
	elif cue != null and cue.finished or st in [St.BONUS, St.OVER, St.NAME, St.RISE]:
		spots = []
	stage.point_at(spots, cue.lies() if cue != null and not spots.is_empty() and not wizard else [])
	# and the flower itself leans that way
	var real := spots.filter(func(p: Vector2) -> bool: return p.is_finite())
	if real.size() > 0 and not wizard:
		var mean := Vector2.ZERO
		for p: Vector2 in real: mean += p
		lamps.cue_target = mean / real.size()
		lamps.cue_strength = 1.0
	else:
		lamps.cue_strength = 0.0
	_works()
	_bulbs()


## what the moving parts need to know
func _works() -> void:
	var w := stage.view.works
	var home := st == St.ATTRACT or st == St.OVER or st == St.NAME
	w.balls_left = 3 if st == St.ATTRACT else (0 if home else clampi(BALLS - ball_no + extras, 0, 4))
	w.hour = level + (1 if wizard else 0)
	w.strain = 1.0 if power >= 1.0 else 0.0
	w.ajar[0] = 1.0 if skill_on and ask == 0 else 0.0
	w.ajar[1] = 1.0 if skill_on and ask == 1 or sim.fork_on else 0.0


## The small bulbs. Along the edge of the case they show how far your voice would carry;
## the stretch it would like to hear from blinks. Wherever a ball goes, they light the way.
func _bulbs() -> void:
	var la := lamps.pal_a.srgb_to_linear()
	var lb := lamps.pal_b.srgb_to_linear()
	var lc := lamps.pal_c.srgb_to_linear()
	var gi := lamps.gi_level
	var show := st == St.ATTRACT
	var reach := -1.0
	if power > 0.0: reach = Layout.PLUNGER_Y + pow(launch_speed(power), 2.0) / (2.0 * 14.8)
	var wants := skill_on and st in [St.PLUNGE, St.PLAY]
	var blink := fposmod(_time * 2.4, 1.0) < 0.55
	var near: Array[Vector3] = []
	for b in sim.balls: near.append(Vector3(b.p.x, b.p.y, b.z))
	for q: Vector3 in stage.view.works.pearls(): near.append(q)
	for i in lamps.chain.size():
		var p := stage.lay.chain_pos[i]
		var c := la.lerp(lb, 0.5 + 0.5 * sin(i * 0.9)) * (0.15 * gi)
		if show:
			var w := fposmod(i * 0.093 - _time * 0.55, 1.0)
			c = la.lerp(lc, w) * (0.08 + 0.95 * pow(w, 5.0))
		elif i < Layout.CHAIN:
			if wants and blink and (0 if p.y < 17.4 else (1 if p.y < 21.4 else 2)) == ask: c = lc * 0.75
			if p.y <= reach: c = la.lerp(lc, clampf((p.y - 7.0) / 17.0, 0.0, 1.0)) * (1.25 if p.y > reach - 1.0 or power >= 1.0 and blink else 0.8)
		for b in near:
			var d := Vector2(b.x - p.x, b.y - p.y).length_squared()
			if d < 4.0 and b.z > -0.7: c += lc * (1.7 * exp(-d * 1.3))
		lamps.chain[i] = c
	for i in lamps.ears.size():
		var q := stage.lay.ear_pos[i]
		var k := i % Layout.EAR_LAMPS
		var c := la * (0.13 * gi)
		if show or i >= Layout.EAR_LAMPS and (wants and ask == 1 or sim.fork_on):
			c = la.lerp(lc, 0.5) * (0.10 + 1.15 * pow(fposmod(k / float(Layout.EAR_LAMPS) - _time * 1.3, 1.0), 3.0))
		for b in near:
			var d := Vector2(b.x - q.x, b.y - q.y).length_squared()
			if d < 5.0 and b.z > -1.0: c += lc * (1.5 * exp(-d * 1.6))
		lamps.ears[i] = c
	for i in lamps.crown.size():
		var p := stage.lay.crown_pos[i]
		var c := la * ((0.08 + 0.10 * pow(0.5 + 0.5 * sin(_time * 1.3 + i * 2.4), 6.0)) * gi)
		# a ball that went in one ear crosses behind the eyes: here is where it is now
		for b in near:
			if b.z < -0.9: c += lc * (2.4 * exp(-pow((b.x * 0.55 - p.x) / 0.62, 2.0)))
		lamps.crown[i] = c


# ------------------------------------------------------------------------- words
func _glass() -> void:
	match st:
		St.ATTRACT:
			out.base("HELIOTROPE", "PRESS START" if fposmod(_time, 1.6) < 1.1 else "")
		St.NAME:
			var s := ""
			for i in 3:
				var ch := ABC[_name[i]]
				if i > _name_k: ch = "_"
				elif i == _name_k and fposmod(_time * 3.0, 1.0) > 0.7: ch = " "
				s += ch + ("  " if i < 2 else "")
			out.base("YOUR NAME", s)
		St.OVER:
			out.base("GAME OVER", Display.commas(score))
		St.PLUNGE:
			if power > 0.0:
				# a voice getting louder
				out.base(VOICES[zone(power)], ">".repeat(maxi(ceili(power * 16.0), 1)))
			else:
				var n := int(_time / 2.2) % 3
				var b: String = "HOLD, THEN LET GO" if n == 0 or not skill_on else ASKS[ask]
				if n == 2 and cue != null: b = cue.status()
				out.base(Display.commas(score), b)
		_:
			if tilted: out.base("T I L T", "")
			elif wizard: out.base(Display.commas(score), Display.spread("DAYBREAK", "%d/233" % int(field)))
			elif cue == null: out.base(Display.commas(score), "")
			else:
				var g := cue.glass()
				if g.is_empty(): g = [Display.commas(score + cue.flattery), cue.status()]
				out.base(g[0], g[1])


# ------------------------------------------------------- things that sound for a while
func _listen(dt: float) -> void:
	var fast := 0.0
	var rail := 0.0
	var lifting := false
	for b in sim.balls:
		if b.mode == Sim.Mode.FREE and b.z < 0.1: fast = maxf(fast, b.v.length())
		elif b.mode == Sim.Mode.RAIL and b.rail == Layout.Way.LIFT and b.p.y < Layout.LIFT_Y1 + 0.2: lifting = true
		elif b.mode == Sim.Mode.RAIL and b.z > 0.1: rail = maxf(rail, absf(b.sv))      # wires. The ears have a sound of their own
	var on := st in [St.PLAY, St.PLUNGE]
	stage.world.kept = kept
	snd.loop("roll", clampf(fast / 26.0, 0.0, 1.0) * 0.55 if on else 0.0, 0.7 + fast / 40.0)
	snd.loop("rail", clampf(rail / 14.0, 0.0, 1.0) * 0.45 if on else 0.0, 0.7 + rail / 30.0)
	snd.loop("lift", 0.62 if lifting and on else 0.0, pow(2.0, snd.key / 12.0))
	snd.loop("belt", 0.55 * clampf(sim.belt * 1.3, 0.0, 1.0) if on else 0.0, 0.70 + 0.30 * sim.belt)
	var round_ := absf(sim.whirl) / Sim.WHIRL_MAX
	snd.loop("whirl", 0.60 * clampf(round_ * 1.6, 0.0, 1.0) if on else 0.0, 0.55 + 0.65 * round_)
	if snd.talking > 0.0:
		stage.face.talk = 0.45 + 0.55 * absf(sin(_time * 17.0) * sin(_time * 7.3))
	stage.rig.push = lerpf(stage.rig.push, stage.rig.push_goal, 1.0 - exp(-dt * 2.6))


## what the camera and the face should be looking at
func focus() -> Vector2:
	var low := Vector2(0, 100)
	var lifted := Vector2(0, 5)
	for b in sim.balls:
		if _gone.has(b.id) or (b.mode == Sim.Mode.HELD and b.held_by < 90): continue
		if b.mode == Sim.Mode.RAIL and b.rail >= Layout.Way.DOOR: lifted = b.p     # looked at only if nothing else moves
		elif b.p.y < low.y: low = b.p
	if low.y > 50.0 and (owed > 0 and sim.balls.is_empty()): return Vector2(0, 14)      # after what it has given away
	return low if low.y < 50.0 else lifted
