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
| Plunger | hold SPACE, let go | A | press and hold, let go |
| Nudge | ↑ | up | flick upward |
| Pause | ESC | start | the button in the corner |
| Sound on or off | M | | pause, then SOUND |

On the title, ← and → choose which hour to begin in. Both flippers together hurry it along between
hours. If your system is set to reduce motion, the camera stays in its seat.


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

After that there is a morning. After the morning, if you keep playing, there is another night.

**Also on the table**

- **SUN**, the top lanes: raises the bonus multiplier. One of them flashes before you launch: that is the skill shot.
- **STAY**, the bottom lanes: spell it and both outlanes will throw the ball back once. The flippers move the letters.
- **KNOCK** on the closed eyes three times and they open. Put the ball in one and it has a thought.
- Different ramps and orbits in a row make a **combo**.
- **NOT YET** glows between the flippers while a lost ball will be given back.
- HELLO and YOU on the same ball, or reaching MEMORY, is worth **one more ball**.


## How it is made

- **Physics** (`src/sim.gd`, `src/layout.gd`): a small pinball solver written for this table, advanced
  one to three thousandths of a second at a time so that a fast ball can never slip through a flipper.
  The engine's own physics is not used.
- **Light** (`src/lamps.gd`, `shaders/`): every lamp is drawn as a soft pool into one small buffer, and
  everything on the table, ball included, is lit by reading it. That is why 276 lamps cost about as much as one.
- **Seven hours** (`src/levels.gd`, `src/prop_set.gd`, `src/world_props.gd`, `shaders/world/`): palettes,
  props and skies, two of them alive at once while one is becoming the other.
- **Cues** (`src/cues.gd`) and **rules** (`src/game.gd`).
- **Playfield art** (`tools/make_art.py`): drawn by code, one engraving per hour.
- **Sound** (`tools/audio/`): the 1986 machines spoke through a four-operator FM chip, so this has a
  four-operator FM synthesizer written from nothing. The sound effects are tuned at run time to whatever
  key the hour is in, so the ball is always playing along. The voice begins as espeak-ng, is reduced to
  the shape of a throat, and is then sung by the synthesizer: one note at midnight, a choir by morning.
  A speech recogniser listened to every line over the music, and the ones it misheard were given a clearer throat.

### Tests

They need a display, because the game waits for its first picture. A tiny window is enough.

```bash
godot --path . --audio-driver Dummy --resolution 320x180 --script tests/hasty.gd -- --test
```

`soak` looks for stuck balls over an hour of play, `shots` maps what each flipper can reach, `novice`
and `rates` play whole games at different levels of skill to see how long a night lasts, `hasty` presses
everything before it is ready, `film` records an autopilot game as a video.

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
- espeak-ng was used as a tool to speak the lines. It is not included.
- PIN·BOT is the work and trademark of its owners. This is an unofficial, affectionate homage, not
  connected with or endorsed by them.
