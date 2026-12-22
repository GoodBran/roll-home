# Roll Home

On the surface, a calm marble puzzle for iPhone: swipe, the marble slides until it hits
something, get it into the hole. Underneath, it is a prank. After a few honest levels, some
boards quietly stop obeying the swipe, and the way through is something physical on the phone.
The game never explains or admits it.

Native Swift + SpriteKit, iOS 17+, portrait iPhone.

## Spoilers: the level plan

63 levels in seven chapters of nine, ordered from easy to hard. The first three teach ordinary
sliding. After that, each level up to 38 introduces one lie on its own. Levels 39–45 combine a
board lie with a finger rule the player has already met. The last two chapters are one-off tricks.

Only successful moves advance alternating controls. A blocked attempt keeps the same rule.
Seven phone tricks unlock manual play, and the clock keeps running until the marble drops.

Swipe or tap a chapter icon to switch pages. Each page is a trail of nine tiles: gold tiles have
three stars, and the marble waits on the next level. A full collection is 189 stars.

| Levels | Chapter | Mood | Board | Blocks | Hole |
|--------|---------|------|-------|--------|------|
| 1–9 | Kitchen | Gentle | tiled counter | sugar cubes | drain |
| 10–18 | Garden | Easygoing | lawn | hedges | burrow in the grass |
| 19–27 | Desk | Curious | ruled paper | erasers | plain |
| 28–36 | Bath | Slippery | bathroom tiles | soap bars | plughole |
| 37–45 | Night Sky | Hard | starry navy | moon rock | swirl |
| 46–54 | Trust Issues | Devious | violet | lavender stone | golden rim |
| 55–63 | Backstage | Merciless | wooden stage | red velvet | golden rim |

Most boards are shaped and fit inside a 7×10 grid with notched corners, bites
out of the sides, T and L outlines. Blocks that touch join into one wall. Boards that need edges to
line up stay rectangular: wrap, fold, the big screen, and the tilt and breeze levels.

| # | Twist | What is really going on (fewest moves) |
|---|-------|----------------------------------------|
| 1 | Plain | A normal level (1) |
| 2 | Plain | A normal level (2) |
| 3 | Plain | A normal level (3) |
| 4 | Flip | Up and down are swapped (3) |
| 5 | Mirror | Left and right are swapped (3) |
| 6 | Step | The marble moves one square per swipe (6) |
| 7 | Tilt | Cross three ledges. Sideways tilt works backwards |
| 8 | Reverse | Every direction is backwards (4) |
| 9 | Sleepy | Shake the marble awake (4) |
| 10 | Pillow | Pillows bounce the marble back the way it came (5) |
| 11 | Lying arrows | Arrow tiles send the marble the opposite way they point (6) |
| 12 | Wrap | Roll off one edge, come back in at the other (5) |
| 13 | Slingshot | Pull away from the intended direction and release once the band changes colour (6) |
| 14 | Turn | Every swipe turns a quarter clockwise (6) |
| 15 | Bigger than the screen | The board runs off the edge. Turn the phone sideways to see it all (6) |
| 16 | Twins | Two marbles. The sleeping one moves, then they swap (6) |
| 17 | Peel | The hole is painted on. Peel the curled corner off the sticker to find the real one (7 + peel) |
| 18 | Breeze | Line up under the shaft, lift past the cup, then stop blowing and drop in |
| 19 | Runaway | The hole hops to a new spot after every move (7) |
| 20 | Lag | Each swipe plays the previous swipe (7 + 1) |
| 21 | Who's home | Start each swipe on the faceless ball to steer the hole (8) |
| 22 | Dice | A die tumbles one cell per swipe, and the hole only takes a six (11) |
| 23 | Liar | Some blocks are fake, some floor has invisible walls (8) |
| 24 | Spin | The controls turn a further quarter after every move (8) |
| 25 | Shy | Cover the phone’s proximity sensor to unlock swipes (8) |
| 26 | Snap | Take a screenshot to unlock swipes (8) |
| 27 | Fold | Pinch mid-route to fold the far half onto the marble’s half (7 + fold) |
| 28 | Alternate | Every second successful roll goes backwards (9) |
| 29 | Wrong shadow | Every block is drawn a cell up-left of its shadow. The shadow is the real wall (9) |
| 30 | Upside | Swipes only work with the phone upside down (9) |
| 31 | Boomerang | Drag out and back in one stroke. The outward stroke aims (9) |
| 32 | Handoff | Start at the hole, then alternate the start of each swipe between marble and hole (9) |
| 33 | Patient | Touch and release, then wait six seconds (9) |
| 34 | Away | Leave the app and return (9) |
| 35 | Charge | Change the charger connection or hold for four seconds (10) |
| 36 | Meta | Restart unlocks the board (10) |
| 37 | Face down | Turn the phone face down, then turn it back over (10) |
| 38 | Dark | Only the marble's glow and the hole are visible (9) |
| 39 | Pillow + hold | Hold the marble with one finger and swipe with a second (10) |
| 40 | Lying arrows + turn | Counterclockwise steering meets backwards arrows (10) |
| 41 | Twins + alternate | The two sleeping marbles take turns. One obeys and one reverses swipes (10) |
| 42 | Wrap + cross | Up swaps with right and down swaps with left (10) |
| 43 | Dice + tap | Tap the opposite side of the tray to tumble the die, finishing on a six (9) |
| 44 | Liar + slingshot | Use slingshot pulls to find the hidden walls (10) |
| 45 | Runaway + chase | Start every swipe on the moving hole and swipe backwards (10) |
| 46 | The Missing Level | After 45, move the loose tile on the chapter page. Alternate your swipe origin between the hole and the marble (11) |
| 47 | The Eraser | Rub the scribbled tile away (12) |
| 48 | Gravity Thief | Tilt the maze around the stationary marble. Return to neutral between tilts (9) |
| 49 | Stage Fright | Keep the marble covered while guiding it down the corridors |
| 50 | The Tutorial Betrays You | Distrust the demonstration (12) |
| 51 | Earthquake | Shake the tray to move a misplaced wall (12) |
| 52 | Jealous Marble | Lead the copy onto the lightning pit before reaching home (11) |
| 53 | The Escape | Leave the tray and use the stranded blocks outside it (11) |
| 54 | The Locksmith | Rotate two fingers over the hole clockwise, back, then clockwise again. Listen for clicks (11) |
| 55 | The Loading Screen | Catch the moving dot to play (12) |
| 56 | False Victory | Clear the board, then drag the marble into Continue (12) |
| 57 | Wrong Level | Drag the number in the header across the gap (12) |
| 58 | Déjà Vu | Retrace the winning run from 57, including its detours, with directions reversed |
| 59 | Sticker Theft | Peel the hole off and place it under the marble |
| 60 | The Impossible Maze | Pinch the marble to squeeze through (12) |
| 61 | The Eclipse | Merge the moons, then roll into the temporary hole within eight seconds (11) |
| 62 | Time Traveller | Roll three times, then trace a counterclockwise circle around the centre. Only the marble rewinds (14) |
| 63 | The Final Betrayal | Play the title board, then roll the marble into the O in HOME (3) |

**Stars are hard on purpose.** Each level has a par and a gold time. Under the title sit the
moves against par ("Moves 2/3") and the stars still on offer, with a bar that drains until the
clock takes the next one. The clock starts when the level banner clears or you touch the board,
whichever comes first. It stops on the winning move or gesture, before the finish animation.
Three stars require both targets. Two allow two extra moves within twice the time. Levels without
moves to count use time alone and allow 2.5 times the gold time for two stars.
Peeling and folding are free. The first swipe on Lag counts toward its extra move.

The finish card shows the run against each three-star target. Retry goes straight back to the
same puzzle. Each level keeps its highest star count and fastest three-star time on the device.
Progress is saved under each puzzle's `id`, so levels can move without losing anything. The first
launch after the 65-level campaign carries stars and open levels over to the new positions. Best
times carry over only for boards that did not change. The old entries stay in place.
After the last level, Play picks the first missing star. Backing out of a replay opens that chapter.

Each entry in RollHome/Resources/levels.json has an id, a board twist, rows and optional control and trick rules. The Python solver reports directions of travel. The Swift hint solver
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
| ! | special wall or gap on a trick board |
| X | pit for the copycat marble |
| O on a trick board | copycat or second moon |
| `_` | not part of the board: a shaped board's missing cell, which stops the marble like a wall |

`tools/level_lab.py` holds the same rules in Python. `check` solves every level, prints a difficulty
rating beside each one and fails if a level rates below the one before it. The finale is exempt.
The rating adds up the real choices on the shortest route, the size of the search, the share of dead
ends and a hand-set score for how surprising the rule is. It has not been tuned on real players. `gen`
makes new shaped boards with a target par, checking that each twist actually matters
(`gen TWIST W H PAR --seed N --count K`).

On the first level, a hand demonstrates one swipe if the player hasn't touched the board
or cleared the level yet. The next two plain levels leave the route to the player.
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

39 enamel pins, in a badge room reached from the pill at the top left of the home screen. Each
family has its own shape. Locked milestones show their progress. Other locked badges show only a
question mark and, when tapped, an indirect teaser such as "One for the scrapbook."
Earned badges drop in as a toast wherever you are.

- **Milestones** (ribbon seals): First Roll, Something's Off (first twist), Mixed Signals (every
  lying-controls level), Halfway Home (half the levels), Home Sweet Home (all of them),
  Perfectionist (10 three-stars), Speedrun (every three-star).
- **Strange boards** (hexagons): Baby Steps, Liar Liar, Lights Out, Around the World, Catch Me If You
  Can, Double Trouble, Role Reversal, Roll a Six, Shadow Boxer, Contrarian, Pillow Fight,
  Sticker Shock, Origami.
- **Phone tricks** (rounded squares): Tilt-a-Whirl, Shake It Off, Hot Air, Peekaboo, Camera Shy,
  Patience Is a Virtue, Out of Sight, Upside Downer, Belly Up, Power Nap, Rule Breaker,
  The Big Picture.
- **Mischief** (star flowers): Curious (open the badge room), Lightning Fingers (under half the gold
  time), Stubborn (25 swipes at a marble that won't move), Wrong Way (15 wall bumps in one level),
  Never Give Up (5 restarts in a row), Poke (poke the home-screen marble 10 times),
  Night Owl (finish a level between midnight and 4 a.m.).

### Looks

Badges pay for new looks, picked on the Looks tab of the badge room:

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

Badges live in `RollHome/Game/Badges.swift`, their artwork in `BadgeArt.swift`, skins and themes in `Skins.swift`; the room is
`BadgesScene.swift`.

## Install on your iPhone

One-time setup:

1. **Xcode → Settings → Components**: install the **iOS 26.2** platform.
2. **Xcode → Settings → Accounts**: add the Apple ID that belongs to the paid
   developer team.
3. Connect the iPhone and tap **Trust**. Turn on **Settings → Privacy & Security → Developer Mode**.

Then open `RollHome.xcodeproj`, pick the iPhone as the run destination and press **Run**.
The team in `project.yml` is already set to the paid team, whose builds open for a year. If iOS asks,
trust the developer profile under **Settings → General → VPN & Device Management**.

The app ID is `com.goodbran.roll-home`. The free Personal Team holds the older `com.goodbran.rollhome`,
so a copy installed from that team is a separate app with its own saves.

## Simulator

Tap **Sensors** at the bottom of the simulator for tilt sliders, **Hold to blow**, **Shake**,
**Cover**, **Sideways**, **Screenshot**, **Face down**, **Charger**, **Upside** and **Skip**.
Launch with `-hideSensors YES` for a clean preview. Device and release builds omit the panel.
If microphone access is unavailable, holding a finger on the board supplies the breeze.

Debug builds take launch arguments: `-unlocked 63` opens every level, `-level N` starts on level N,
`-screen levels` or `-screen badges` opens that screen, and `-chapter N` picks the page.
`-stars.<id> 3` and `-badge.<name> 1` fake progress for one launch without saving it.

```bash
xcrun simctl launch --terminate-running-process booted com.goodbran.roll-home -unlocked 63 -level 22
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

## Website

`site/` holds [rollhome.goodbran.com](https://rollhome.goodbran.com): static pages, three playable boards
and a small Cloudflare Worker that serves the trailer in parts, which Safari needs.

```bash
cd site
npm install
npm run build
npm run deploy
```

`npm run art` redraws the boards and marbles from `RollHome/Resources/levels.json`. To look at a build
locally, serve `site/.cloudflare/output/v1/workers/default/assets` with any static server.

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
  Game/BoardScene+Trust.swift   Trick objects, rules and second-stage finishes
  Game/BoardScene+TrustGestures.swift   Drags, rotation, pinches and demonstrations
  Game/BoardScene+Gadgets.swift Peel, fold and the sideways board
  Game/BoardScene+Look.swift    Shaped boards, joined walls, chapter decorations
  Game/Chapters.swift           Seven chapters: names, moods, colours and backdrops
  Game/Pieces.swift             Die, pillow and arrow tiles
  Game/MarbleNode.swift         The marble: face, moods, and markings that roll as it moves
  Game/RollMotion.swift         Slide timing, edge crossings and pillow compression
  Game/StarClock.swift          Moves and the draining star gauge under the title
  Game/Levels.swift             Level parsing, sliding rules, solver, saved progress
  Game/LevelSelectScene.swift   Chapter pages, the level trail and the hidden entrance
  Game/Badges.swift             Badge names, teasers and what earns them
  Game/BadgeArt.swift           The enamel pins
  Game/BadgesScene.swift        The badge room: Badges and Looks
  Resources/levels.json         The boards
```

After adding or moving files, regenerate the project:

```bash
xcodegen generate
```
