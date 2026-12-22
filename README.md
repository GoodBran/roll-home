<img src="site/public/img/title.webp" alt="Roll Home" width="420">

A marble puzzle for iPhone. Swipe, and the marble rolls until something stops it. Get it into the
hole. It works like that for a few levels, then the game starts lying to you.

63 levels, 39 badges, no ads and no accounts. Try three boards at
[rollhome.goodbran.com](https://rollhome.goodbran.com).

<p>
<img src="Design/AppStore/Screenshots/1-play.png" alt="A Kitchen level" width="24%">
<img src="Design/AppStore/Screenshots/4-stage.png" alt="A Backstage level" width="24%">
<img src="Design/AppStore/Screenshots/5-levels.png" alt="The level map" width="24%">
<img src="Design/AppStore/Screenshots/6-badges.png" alt="The badge room" width="24%">
</p>

## Run it

Swift and SpriteKit, iOS 17 or later. Open `RollHome.xcodeproj`, set your own team and bundle ID
under Signing, and press Run. `project.yml` is the source for the Xcode project: run
`xcodegen generate` after adding or moving files.

Debug builds take launch arguments such as `-unlocked 63`, `-level 22` and `-screen badges`.
In the simulator, the **Sensors** panel stands in for the phone's hardware.

## Check the levels

```bash
python3 tools/level_lab.py check
swiftc RollHome/Game/Levels.swift tools/check_game.swift -o /tmp/check-game && /tmp/check-game
swiftc RollHome/Game/Levels.swift RollHome/Game/Hints.swift tools/check_hints.swift -o /tmp/check-hints && /tmp/check-hints
swiftc RollHome/Game/Levels.swift RollHome/Game/RollMotion.swift tools/check_motion.swift -o /tmp/check-motion && /tmp/check-motion
```

The level format is described at the top of `tools/level_lab.py`. It contains spoilers.

## What's where

| Folder | Contents |
|--------|----------|
| `RollHome/` | The game. Levels are in `Resources/levels.json` |
| `tools/` | Level solver and generator, checks, audio and screenshot scripts |
| `site/` | The website, on Cloudflare: `npm install`, `npm run build`, `npm run deploy` |
| `Design/` | Logo options and App Store artwork |

Music and sound effects were made with ElevenLabs (`tools/gen_audio.py`, which needs your own key).
