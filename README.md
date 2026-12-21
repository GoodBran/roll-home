# Roll Home

On the surface, a calm marble puzzle for iPhone: swipe, the marble slides until it hits
something, get it into the hole. Underneath, it is a prank. After a few honest levels, some
boards quietly stop obeying the swipe, and the way through is something physical on the phone.
The game never explains or admits it.

Native Swift + SpriteKit, iOS 17+, portrait iPhone.

## Spoilers: the level plan

45 levels. Only 4 are plain; the rest each hide one twist. Twists come in four families:
swipes that lie, boards that lie, pieces that lie, and the phone itself. Difficulty rises on
both dials: the puzzles need more moves, and the betrayals get stranger.

The levels come in five chapters of nine, each its own place, shown on a winding level map:

| Levels | Chapter | Board | Blocks | Hole |
|--------|---------|-------|--------|------|
| 1–9 | Kitchen | tiled counter | sugar cubes | drain |
| 10–18 | Garden | lawn | hedges | burrow in the grass |
| 19–27 | Desk | ruled paper | erasers | plain |
| 28–36 | Bath | bathroom tiles | soap bars | plughole |
| 37–45 | Night Sky | starry navy | moon rock | swirl |

Boards are small (5×7 up to 7×10) and most are shaped rather than square: notched corners, bites
out of the sides, T and L outlines. Blocks that touch join into one wall. Boards that need edges to
line up stay rectangular: wrap, fold, the big screen, and the tilt and breeze levels.

| # | Twist | What is really going on (fewest moves) |
|---|-------|----------------------------------------|
| 1 | — | A normal level (1) |
| 2 | — | A normal level (3) |
| 3 | Flip | Up and down are swapped (3) |
| 4 | Who's home | The hole has the eyes. You are steering the hole into a faceless ball (3) |
| 5 | Tilt | Swipes only squish the marble. Tilt the phone to roll it. |
| 6 | Mirror | Left and right are swapped (4) |
| 7 | Wrong shadow | Every block is drawn a cell up-left of its shadow. The shadow is the real wall (4) |
| 8 | Sleepy | It snores until you shake the phone (4) |
| 9 | Turn | Every swipe turns a quarter clockwise (3) |
| 10 | Pillow | Pillows bounce the marble all the way back (4) |
| 11 | — | A normal level, now suspicious (5) |
| 12 | Lag | The marble does your previous swipe (4 + 1) |
| 13 | Peel | The hole is painted on. Peel the curled corner off the sticker to find the real one (4) |
| 14 | Breeze | The board slopes down; blow into the mic to push the marble up |
| 15 | Step | One cell per swipe instead of sliding (6) |
| 16 | Lying arrows | Arrow tiles send the marble the opposite way they point (5) |
| 17 | Shy | It hides from fingers. Cover the top of the phone and it rolls home. |
| 18 | Reverse | Every direction is backwards (5) |
| 19 | Twins | Two marbles. The sleeping one moves, then they swap (5) |
| 20 | Snap | Take a screenshot: it poses for the photo, then rolls home |
| 21 | Liar | Some blocks are fake, some floor has invisible walls (5) |
| 22 | Dice | A die tumbles one cell per swipe, and the hole only takes a six (7) |
| 23 | Patient | Stop touching the screen for six seconds |
| 24 | Spin | The controls turn a further quarter after every move (5) |
| 25 | Bigger than the screen | The board runs off the edge. Turn the phone sideways to see it all (5) |
| 26 | Dark | The lights are out; only a glow around the marble (6) |
| 27 | Away | Leave the app and come back: it went home while nobody watched |
| 28 | Wrong shadow | Bigger (6) |
| 29 | Wrap | Roll off one edge, come back in at the other (4) |
| 30 | Fold | A crease down the middle. Pinch to fold the far half onto the marble's half (4 + fold) |
| 31 | Upside | Swipes only work with the phone upside down; its face is upside down too (3) |
| 32 | Pillow | Harder (6) |
| 33 | Runaway | The hole hops to a new spot after every move (5) |
| 34 | — | A long normal level (8) |
| 35 | Lying arrows | Harder (7) |
| 36 | Face down | Lay the phone face down and it rolls home in the dark |
| 37 | Twins | Harder (7) |
| 38 | Liar | Bigger, with more lies (7) |
| 39 | Meta | The restart button sends the marble home |
| 40 | Dice | Harder (9) |
| 41 | Dark | Bigger and darker (8) |
| 42 | Charge | Plug in a charger, or hold a finger down for four seconds |
| 43 | Fold | Harder: the fold has to come mid-route (6 + fold) |
| 44 | Wrap | Harder (6) |
| 45 | Runaway | Harder (7) |

**Stars are hard on purpose.** Each level has a par and a gold time, shown under the title
("Moves 2/3 · 7.4s / 9s"). Three stars needs both; two needs at most two extra moves within
twice the time. Levels without moves to count (tilt, breeze and the phone twists) go by time alone.
The gold time includes figuring the twist out. Peeling and folding are free: they don't count as moves.

Levels live in `RollHome/Resources/levels.json`:

| Char | Meaning |
|------|---------|
| `.` `#` `o` `H` | floor, block, marble, hole |
| `g` / `x` | ghost block (looks solid, rolls through) / invisible wall |
| `2` `3` … | where a runaway hole hops next |
| `O` | the second twin (the `o` twin starts asleep and moves first) |
| `p` | pillow |
| `<` `>` `^` `v` | arrow tile, as drawn (it pushes the other way) |
| `h` | the painted-on hole on a peel level (the real one is `H`, hidden) |
| `_` | not part of the board: a shaped board's missing cell, which stops the marble like a wall |

`tools/level_lab.py` holds the same rules in Python: `check` solves every level, and `gen`
makes new shaped boards with a target par, checking that each twist actually matters
(`gen TWIST W H PAR --seed N --count K`).

Hints look like an ordinary tutorial hand or phone badge: level 1 shows the swipe, and twist
levels show the real trick after 20 seconds of being stuck: the next solver move as a swipe,
a corner drag for peel, a two-finger pinch for fold, a turning phone for the big board.
On lying-swipe levels the hand demonstrates the swipe that works, with a straight face.

The music plays about 4% slow and flat on every twist level.

## Badges

39 badges, in a badge room reached from the pill at the top left of the home screen. A locked
badge shows only "???" and a teaser, which quietly hints at a twist ("Some marbles love a
photo."). Earned badges drop in as a toast wherever you are.

- **One per twist you see through:** Tilt-a-Whirl, Shake It Off, Hot Air, Peekaboo, Camera Shy,
  Patience Is a Virtue, Out of Sight, Upside Downer, Belly Up, Power Nap, Rule Breaker,
  Baby Steps, Liar Liar, Lights Out, Around the World, Catch Me If You Can, Double Trouble,
  Role Reversal, Roll a Six, Shadow Boxer, Contrarian, Pillow Fight, Sticker Shock,
  Big Picture, Origami.
- **Progress:** First Roll, Something's Off (first twist), Mixed Signals (every lying-controls
  level), Halfway Home (half the levels), Home Sweet Home (all of them), Perfectionist
  (10 three-stars), Speedrun (every three-star).
- **Silly:** Curious (open the badge room), Lightning Fingers (under half the gold time),
  Stubborn (25 swipes at a marble that won't move), Wrong Way (15 wall bumps in one level),
  Never Give Up (5 restarts in a row), Poke (poke the home-screen marble 10 times),
  Night Owl (finish a level between midnight and 4 a.m.).

### Looks

Badges pay for new looks, picked at the top of the badge room:

| Badges | Marble | Board |
|--------|--------|-------|
| 0 | Classic red | Chapters (the default: each chapter's own look), Cream |
| 4 | Golf ball | |
| 6 | | Wood |
| 8 | Moon | |
| 13 | Beach ball | |
| 16 | | Felt |
| 19 | Bowling ball | |
| 23 | | Night |
| 27 | Gold | |

Badges live in `RollHome/Game/Badges.swift`, skins and themes in `Skins.swift`; the room is
`BadgesScene.swift`.

## Install on your iPhone (free Apple ID)

One-time setup:

1. **Xcode → Settings → Components**: install the **iOS 26.2** platform.
2. **Xcode → Settings → Accounts**: add your Apple ID (free "Personal Team").
3. Connect the iPhone and tap **Trust**. Turn on **Settings → Privacy & Security → Developer Mode**.

Then open `RollHome.xcodeproj`, pick the iPhone as the run destination and press **Run**.
The team in `project.yml` is already set to the Personal Team. On first launch, trust the
developer profile under **Settings → General → VPN & Device Management**.

Free-account apps stop opening after 7 days: plug in and press Run again.

## Simulator

Simulator builds show a debug strip at the bottom: tilt sliders, **Hold to blow**, **Shake**,
**Cover** (proximity sensor), **Sideways** (for the big board) and **Skip**. It is compiled out of device builds.

Debug builds take launch arguments: `-unlocked 45` opens every level, `-level N` starts on level N.

```bash
xcrun simctl launch --terminate-running-process booted com.goodbran.rollhome -unlocked 45 -level 22
```

## Sound

The music and sound effects were made with ElevenLabs by `tools/gen_audio.py`, which writes
`RollHome/Resources/Audio/`. It keeps what the API returns in `audio_src/` (git-ignored), so a run
only pays for sounds that are missing or named with `--redo`. The key comes from `ELEVENLABS_API_KEY`,
`.env.local` (git-ignored) or `--env-file`:

```bash
python3 tools/gen_audio.py --redo plunk
```

On twist levels the music quietly plays about 4% slow and flat.

## Project layout

```
project.yml                     XcodeGen spec (source of truth for the Xcode project)
RollHome/
  App/                          SwiftUI entry point and the SKView host
  Input/InputHub.swift          Tilt, shake, mic level, proximity, screenshots, haptics
  Game/BoardScene.swift         The normal puzzle: layout, swipe, slide, hole, complete card
  Game/BoardScene+Twists.swift  The betrayals and their hints
  Game/BoardScene+Gadgets.swift Peel, fold and the sideways board
  Game/BoardScene+Look.swift    Shaped boards, joined walls, chapter decorations
  Game/Chapters.swift           The five chapters: names, colours, backdrops
  Game/Pieces.swift             Die, pillow and arrow tiles
  Game/Levels.swift             Level parsing, sliding rules, solver, saved progress
  Game/LevelSelectScene.swift   The level map: a path through the chapters, with stars
  Resources/levels.json         The boards
```

After adding or moving files, regenerate the project:

```bash
xcodegen generate
```
