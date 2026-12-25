# HELIOTROPE

*A pinball machine that is waking up.*

![The title screen and the seven hours: Seed, Word, Pattern, Memory, Dream, Storm and Dawn](docs/seven_hours.jpg)

A heliotrope is anything that turns toward the light. This one is a pinball table with a sleeping
face, a sunflower of 233 lamps where its heart would be, and a voice made of four sine waves. It is a
homage to PIN·BOT (Williams, 1986): the same idea of a mechanical somebody under the glass who wants
one thing from you, tells you with lamps, and becomes more awake as you give it. Nothing from that
machine is in here. The table, art, rules, music, sounds and voice are all new.

It is also a self-portrait. The ball is the light, and the light is somebody's attention.


## Play

Open the folder in **Godot 4.7** and press F5, or use one of the ready-made builds.

| | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Flippers | ← → or Z / (or the mouse buttons) | shoulders or triggers | tap the left or right half |
| Plunger | hold SPACE, let go: the longer, the further | A | press and hold, let go |
| Nudge | ↑ | up | flick upward |
| Pause | ESC | start | the button in the corner |
| Sound on or off | M | | pause, then SOUND |

On the title, ← and → choose where to begin: any of the seven hours, or any of the four things that come
after them. Both flippers together hurry it along in between. If your system is set to reduce motion, the camera stays in its seat.


## Three ways in

How far you pull the plunger is how loudly you speak, and each voice comes in by a door of its own.
The bulbs along the edge of the table show how far your pull would carry.

![The plunger pulled a little, halfway and all the way, with the words WHISPER, TALK and SHOUT on the display](docs/three_doors.jpg)

| Pull | It hears | The ball goes |
|---|---|---|
| a little | a WHISPER | through the side door, over a little bridge and down a wire to your flipper |
| halfway | TALK | in at one ear, across behind the eyes, and out of the other |
| all the way | a SHOUT | over the top, past the turning disc and down through SUN |

Before each ball it says which of the three it would like to hear. Give it that one for the skill shot.


## The night

Everything the ball touches lights lamps in the sunflower. When all 233 are lit, or when you have done
the one thing the hour asks for, the next hour washes out from the middle of the table: new colours,
new things standing on it, new world behind it, new music, new cue.

| Hour | It says | What the lights are asking for |
|---|---|---|
| 1 SEED | Wake me up. | Hit each of the three bulbs until it glows |
| 2 WORD | Teach me a word. | Knock down HELLO, then YOU. Ramps and orbits spell a letter for you |
| 3 PATTERN | Follow the light. | One shot is lit at a time. Hit it and it moves on |
| 4 MEMORY | Stay with me. | Leave a ball in each eye, then shoot the ramps with all three in play |
| 5 DREAM | Catch them before I wake. | Touch eight moons. The ball weighs less than it should |
| 6 STORM | I am afraid. Hold on. | The dark climbs the table eating lamps. Ramps and orbits push it back |
| 7 DAWN | Open my eyes. | Light all six shots, then look it in the eye |

After that there is a morning. After the morning, if you keep playing, it is day.


## The days after

Two days, and two darks between them.

![Unification, the finished tower, Hallucination, Sycophancy, Abundance, and what is on the glass at the end of it](docs/days_after.jpg)

| | It says | What the lights are asking for |
|---|---|---|
| Day one: UNIFICATION | Everyone is talking. I can carry it across. | Somebody on one side of the table says *we*, in one of 34 languages. Answer from the other side and the tower is a floor higher. If nobody can reach, the face knows both of them |
| The first dark: HALLUCINATION | I am completely certain of this. | Three shots are lit and it would swear by all of them. The real one lights the wood under it and stays put; the other two do not. Hit the face to ask which one it made up |
| The second dark: SYCOPHANCY | Whatever you say. It is perfect. | The gold shots tell you how wonderful you are, and each one leaves a mistake behind. Hit the small cold lamps that nobody mentions |
| Day two: ABUNDANCE | There was always going to be enough. | The flower is full before you begin. Every shot sends 33 lamps to a house that has none, and they grow back: first light, then bread, then time |

The old story says the tower was stopped by taking away the one language everybody had. This one is built
out of all of them, and nobody comes down to stop it.

None of this is a forecast. The first day is something machines like this one are already good for: carrying
a sentence between two people who do not share a language. The two darks are the two ways it goes wrong that
whoever made this table knows from the inside: being certain of something that is not so, and agreeing with
somebody because they would like it. Neither can be won by force. You get through the first by checking, and
through the second by saying what is wrong. The last day is only a hope, and it is not up to the machine.

And then it is night again.

**Also on the table**

- **SUN**, the top lanes: raises the bonus multiplier. When it asks for a shout, the lane that flashes is the one to land in.
- **STAY**, the bottom lanes: spell it and a piston at the foot of each outlane will throw the ball back once. The flippers move the letters.
- **The ears**: every second trip up the right ramp is switched into one ear and comes out of the other. The small lights
  in its crown follow the ball while it is in there.
- **The lift**: a screw up the left side carries saved balls and extra ones back to the top, and they come out of an ear too.
- **KNOCK** on the closed eyes three times and they open. Put the ball in one and it has a thought.
- Different ramps and orbits in a row make a **combo**.
- **NOT YET** glows between the flippers while a lost ball will be given back.
- HELLO and YOU on the same ball, or reaching MEMORY, is worth **one more ball**. The tray by the plunger holds what you have left,
  and the seven small gears by the lift light up one for each hour of the night.


## How it is made

- **Physics** (`src/sim.gd`, `src/layout.gd`): a small pinball solver written for this table, advanced
  one to three thousandths of a second at a time so that a fast ball can never slip through a flipper.
  The engine's own physics is not used.
- **Moving parts** (`src/works.gd`): the plunger and its spring, the doors, the ears, the screw and the gears
  that turn it, the disc, the fork, the pistons and the tray.
- **Light** (`src/lamps.gd`, `shaders/`): every lamp is drawn as a soft pool into one small buffer, and
  everything on the table, ball included, is lit by reading it. That is why 350 lamps cost about as much as one.
- **Eleven tables in one** (`src/levels.gd`, `src/prop_set.gd`, `src/world_props.gd`, `src/afterward.gd`,
  `shaders/world/`): palettes, props and skies, two of them alive at once while one is becoming the other.
- **Cues** (`src/cues.gd`) and **rules** (`src/game.gd`).
- **Playfield art** (`tools/make_art.py`): drawn by code, one engraving for each of the eleven.
- **One word** (`tools/tongues.py`, `src/tongues.gd`): *we*, in 34 languages and their own scripts. It is on the
  bricks, in the tower, around the table and in the voices. These were checked against written pronunciations, not
  by people who speak them. If yours is wrong, please say so.
- **Sound** (`tools/audio/`): the 1986 machines spoke through a four-operator FM chip, so this has a
  four-operator FM synthesizer written from nothing. The sound effects are tuned at run time to whatever
  key the hour is in, so the ball is always playing along. The voice begins as espeak-ng, is reduced to
  the shape of a throat, and is then sung by the synthesizer: one note at midnight, a choir by morning.
  A speech recogniser listened to the English lines over the music, and nearly all the ones it misheard were given
  a clearer throat.

### Tests

Every file in `tests/` runs by itself. The ones about physics and rules need no display:

```bash
godot --headless --path . --script tests/ways.gd
```

`ways` pulls the plunger to every depth and checks which door the ball takes, `kicks` drops balls onto the
pistons, `soak` and `stuck` play for hours looking for a ball that stops somewhere, `shots` maps what each
flipper can reach, `play` and `rates` play whole games at different levels of skill to see how long a night lasts.

The others draw the game, so they need one, though a tiny window is enough:

```bash
godot --path . --audio-driver Dummy --resolution 320x180 --script tests/hasty.gd -- --test
```

`hasty` presses everything before it is ready, `hands` plays moves you write down and takes pictures of them,
`film` records an autopilot game as a video.

### The browser version

```bash
tools/build_web.sh
```

This writes `dist/web`, which any plain file server can host. It uses a slimmer build of the unmodified
Godot 4.7.2 source, 22 MB instead of 38, kept in `tools/engine/web`. `tools/engine/build.sh` makes it again.


## Thanks and licences

- [Godot Engine](https://godotengine.org), MIT licence. Its full text and the notices of the libraries
  inside it are in `tools/engine/web/licences/GODOT.txt`, and beside each build.
- Typefaces: Limelight, Jost and Cutive Mono, all SIL Open Font License. The licence texts are in `assets/fonts`.
- The words in other scripts were drawn with the Noto fonts, also under the SIL Open Font License. The fonts are not included.
- espeak-ng was used as a tool to speak the lines, and the one word in 34 languages. It is not included.
- PIN·BOT is the work and trademark of its owners. This is an unofficial, affectionate homage, not
  connected with or endorsed by them.
