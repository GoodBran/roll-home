# Roll Home

On the surface, a calm marble puzzle for iPhone: swipe, the marble slides until it hits
something, get it into the hole. Underneath, it is a prank. After a few honest levels, some
boards quietly stop obeying the swipe, and the way through is something physical on the phone.
The game never explains or admits it.

Native Swift + SpriteKit, iOS 17+, portrait iPhone.

## Spoilers: the level plan

The first two of 65 levels teach ordinary sliding. Each later board hides a twist.
Some combine a board trick with a separate finger rule. Only successful moves
advance alternating controls. A blocked attempt keeps the same rule.
Seven phone tricks unlock manual play, and the clock keeps running until the marble drops.

The first five chapters have nine levels each. Trust Issues adds twenty.
Swipe horizontally or tap a chapter icon to switch pages. Each page shows the chapter's
clears and stars, with the next puzzle in coral. A full collection is 195 stars.

| Levels | Chapter | Board | Blocks | Hole |
|--------|---------|-------|--------|------|
| 1–9 | Kitchen | tiled counter | sugar cubes | drain |
| 10–18 | Garden | lawn | hedges | burrow in the grass |
| 19–27 | Desk | ruled paper | erasers | plain |
| 28–36 | Bath | bathroom tiles | soap bars | plughole |
| 37–45 | Night Sky | starry navy | moon rock | swirl |
| 46–65 | Trust Issues | violet | lavender stone | golden rim |

Most boards are shaped and fit inside a 7×10 grid with notched corners, bites
out of the sides, T and L outlines. Blocks that touch join into one wall. Boards that need edges to
line up stay rectangular: wrap, fold, the big screen, and the tilt and breeze levels.

| # | Twist | What is really going on (fewest moves) |
|---|-------|----------------------------------------|
| 1 | — | A normal level (1) |
| 2 | — | A normal level (3) |
| 3 | Flip | Up and down are swapped (5) |
| 4 | Who's home | Start each swipe on the faceless ball to steer the hole (5) |
| 5 | Tilt | Cross four ledges. Sideways tilt works backwards |
| 6 | Mirror | Left and right are swapped (6) |
| 7 | Wrong shadow | Every block is drawn a cell up-left of its shadow. The shadow is the real wall (6) |
| 8 | Sleepy | Shake the marble awake. Every second successful roll goes backwards (6) |
| 9 | Turn | Every swipe turns a quarter clockwise (6) |
| 10 | Boomerang | Drag out and back in one stroke. Aim with the outward stroke and plan for pillow bounces (7) |
| 11 | Slingshot | Pull away from the intended direction and release once the band changes colour (7) |
| 12 | Lag | Load one swipe, then play the previous swipe (7 + 1) |
| 13 | Peel | The hole is painted on. Peel the curled corner off the sticker to find the real one (7 + peel) |
| 14 | Breeze | Line up under the shaft, lift past the cup, then stop blowing and drop in |
| 15 | Step | Tap a side of the tray to step one square away from it (10) |
| 16 | Lying arrows | Arrow tiles send the marble the opposite way they point (8) |
| 17 | Shy | Cover the phone’s proximity sensor to unlock swipes (7) |
| 18 | Reverse | Every direction is backwards (8) |
| 19 | Twins | Two marbles. The sleeping one moves, then they swap (8) |
| 20 | Snap | Take a screenshot to unlock steering a quarter turn counterclockwise (8) |
| 21 | Liar | Some blocks are fake, some floor has invisible walls (8) |
| 22 | Dice | A die tumbles one cell per swipe, and the hole only takes a six (11) |
| 23 | Patient | Touch and release, wait six seconds, then hold the marble with one finger while swiping with another (8) |
| 24 | Spin | The controls turn a further quarter after every move (8) |
| 25 | Bigger than the screen | The board runs off the edge. Turn the phone sideways to see it all (8) |
| 26 | Dark | Swipe from the glowing hole to navigate in darkness (9) |
| 27 | Away | Leave the app and return. Every other roll goes backwards (8) |
| 28 | Wrong shadow | Shadows stop the marble and diagonal reflection swaps up with right and down with left (9) |
| 29 | Wrap | Roll off one edge, come back in at the other (8) |
| 30 | Fold | Pinch mid-route to fold the far half onto the marble’s half (7 + fold) |
| 31 | Upside | Swipes only work with the phone upside down (7) |
| 32 | Pillow | Hold the marble with one finger and swipe with a second to navigate the pillows (9) |
| 33 | Runaway | The hole hops to a new spot after every move (9) |
| 34 | Handoff | Start at the hole, then alternate the start of each swipe between marble and hole (11) |
| 35 | Lying arrows | Counterclockwise steering meets backwards arrows (10) |
| 36 | Face down | Turn the phone face down, then turn it back over and draw out-and-back strokes (9) |
| 37 | Twins | The two sleeping marbles take turns. One obeys and one reverses swipes (10) |
| 38 | Liar | Use slingshot pulls to find the hidden walls (10) |
| 39 | Meta | Restart unlocks the board. Up swaps with right and down swaps with left (9) |
| 40 | Dice | Tap the opposite side of the tray to tumble the die, finishing on a six (13) |
| 41 | Dark | Hold the marble while a second finger steers in the dark (11) |
| 42 | Charge | Change the charger connection or hold for four seconds, then steer a quarter turn counterclockwise (9) |
| 43 | Fold | Make out-and-back strokes on both sides of a precisely timed fold (9 + fold) |
| 44 | Wrap | Cross the edges with diagonally reflected controls (10) |
| 45 | Runaway | Start every swipe on the moving hole and swipe backwards (11) |
| 46 | The Missing Level | After 45, move the loose tile on the chapter page. Alternate your swipe origin between the hole and the marble (9) |
| 47 | Stage Fright | Keep the marble covered while guiding it down the corridors |
| 48 | The Escape | Leave the tray and use the stranded blocks outside it (11) |
| 49 | False Victory | Clear the board, then drag the marble into Continue (10) |
| 50 | Earthquake | Shake the tray to move a misplaced wall (8) |
| 51 | Wrong Level | Drag the number in the header across the gap (9) |
| 52 | Déjà Vu | Retrace the winning run from 51, including its detours, with directions reversed |
| 53 | Gravity Thief | Tilt the maze around the stationary marble. Return to neutral between tilts (7) |
| 54 | Jealous Marble | Lead the copy onto the lightning pit before reaching home (10) |
| 55 | The Eraser | Rub the scribbled tile away (8) |
| 56 | Time Traveller | Roll three times, then trace a counterclockwise circle around the centre. Only the marble rewinds (11) |
| 57 | The Locksmith | Rotate two fingers over the hole clockwise, back, then clockwise again. Listen for clicks (9) |
| 58 | Playing Dead | Double-tap immediately before crossing the low wall (10) |
| 59 | Fake Restart | Restart three times. Each tap permanently removes one block (10) |
| 60 | The Eclipse | Merge the moons, then roll into the temporary hole within eight seconds (10) |
| 61 | Sticker Theft | Peel the hole off and place it under the marble |
| 62 | The Loading Screen | Catch the moving dot to play (9) |
| 63 | The Tutorial Betrays You | Distrust the demonstration (9) |
| 64 | The Impossible Maze | Pinch the marble to squeeze through (9) |
| 65 | The Final Betrayal | Play the title board, then roll the marble into the O in HOME (3) |

**Stars are hard on purpose.** Each level has a par and a gold time. Under the title sit the
moves against par ("Moves 2/3") and the stars still on offer, with a bar that drains until the
clock takes the next one. The clock starts when the level banner clears or you touch the board,
whichever comes first. It stops on the winning move or gesture, before the finish animation.
Three stars require both targets. Two allow two extra moves within twice the time. Levels without
moves to count use time alone and allow 2.5 times the gold time for two stars.
Peeling and folding are free. The first swipe on Lag counts toward its extra move.

The finish card shows the run against each three-star target. Retry goes straight back to the
same puzzle. Each level keeps its highest star count and fastest three-star time on the device.
Build 6 keeps earned stars and unlocks. Times for revised boards use a separate record,
so previous runs on easier layouts cannot block a new personal best.
After the last level, Play picks the first missing star. Backing out of a replay opens that chapter.

Each entry in RollHome/Resources/levels.json has a board twist, rows and optional control and trick rules. The Python solver reports directions of travel. The Swift hint solver
converts those directions into the physical gestures needed on the current turn.

| Char | Meaning |
|------|---------|
| `.` `#` `o` `H` | floor, block, marble, hole |
| `g` / `x` | ghost block (looks solid, rolls through) / invisible wall |
| `2` `3` … | where a runaway hole hops next |
| `O` | the second twin (the `o` twin starts asleep and moves first) |
| `p` | pillow |
| `<` `>` `^` `v` | arrow tile, as drawn (it pushes the other way) |
| `h` | the painted-on hole on a peel level (the real one is `H`, hidden) |
| ! | special wall or gap on a Trust Issues board |
| X | pit for the copycat marble |
| O in Trust Issues | copycat or second moon |
| `_` | not part of the board: a shaped board's missing cell, which stops the marble like a wall |

`tools/level_lab.py` holds the same rules in Python. `check` solves every level, and `gen`
makes new shaped boards with a target par, checking that each twist actually matters
(`gen TWIST W H PAR --seed N --count K`).

On the first level, a hand demonstrates one swipe if the player hasn't touched the board
or cleared the level yet. The second plain level leaves the route to the player.
When a position really has no way home, the restart button gets a single quiet ring
after four seconds at rest.

On twist levels, **Hint** appears below the board once 20 seconds and the two-star time
have both passed. The first tap gives a small clue. Eight seconds later the player can
ask for **Another hint**. Twelve seconds after that request, **Show me** offers a single
demonstration for this attempt. It uses the current position, including queued moves and
the board's rotation. Waiting alone never reveals a clue or plays out a route.
Hints account for the active gesture, the current unlock stage and any returning board mechanic.

To check the actual Swift rules, the hint routes, scoring boundaries and known dead ends,
run these commands from the project root.

```bash
swiftc RollHome/Game/Levels.swift tools/check_game.swift -o /tmp/check-game
/tmp/check-game
swiftc RollHome/Game/Levels.swift RollHome/Game/Hints.swift tools/check_hints.swift -o /tmp/check-hints
/tmp/check-hints
swiftc RollHome/Game/Levels.swift RollHome/Game/RollMotion.swift tools/check_motion.swift -o /tmp/check-motion
/tmp/check-motion
python3 tools/level_lab.py check
```

The music plays about 4% slow and flat on every twist level.

## Badges

39 badges, in a badge room reached from the pill at the top left of the home screen. A locked
badge shows only "???" and an indirect teaser such as "One for the scrapbook."
Earned badges drop in as a toast wherever you are.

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

Tap **Sensors** at the bottom of the simulator for tilt sliders, **Hold to blow**, **Shake**,
**Cover**, **Sideways**, **Screenshot**, **Face down**, **Charger**, **Upside** and **Skip**.
Launch with `-hideSensors YES` for a clean preview. Device builds omit the panel.
If microphone access is unavailable, holding a finger on the board supplies the breeze.

Debug builds take launch arguments: `-unlocked 65` opens every level, `-level N` starts on level N.

```bash
xcrun simctl launch --terminate-running-process booted com.goodbran.rollhome -unlocked 65 -level 22
```

## Sound

The three buttons at the top right of Home independently toggle haptics, music and effects.
The game follows the iPhone's Reduce Motion setting for menu animations, scene transitions
and celebrations.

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
  Game/BoardScene.swift         The normal puzzle, swipes, slides and the hole
  Game/BoardScene+Twists.swift  The betrayals and free-rolling physics
  Game/Hints.swift              Clue pairs and the timing of optional help
  Game/BoardScene+Hints.swift   Hint controls, gestures and dead-end detection
  Game/CompleteOverlay.swift    Star targets, personal bests and replay
  Game/BoardScene+Trust.swift   Chapter six objects, rules and second-stage finishes
  Game/BoardScene+TrustGestures.swift   Drags, rotation, pinches and demonstrations
  Game/BoardScene+Gadgets.swift Peel, fold and the sideways board
  Game/BoardScene+Look.swift    Shaped boards, joined walls, chapter decorations
  Game/Chapters.swift           Six chapter ranges, names, colours and backdrops
  Game/Pieces.swift             Die, pillow and arrow tiles
  Game/MarbleNode.swift         The marble: face, moods, and markings that roll as it moves
  Game/RollMotion.swift         Slide timing, edge crossings and pillow compression
  Game/StarClock.swift          Moves and the draining star gauge under the title
  Game/Levels.swift             Level parsing, sliding rules, solver, saved progress
  Game/LevelSelectScene.swift   Chapter pages, progress, level tiles and hidden entrance
  Resources/levels.json         The boards
```

After adding or moving files, regenerate the project:

```bash
xcodegen generate
```
