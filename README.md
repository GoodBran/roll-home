# Lawbreaker

A prank puzzle game for iPhone. Every level looks like a game you already know, opens with a
"law" card (*Thou shalt tap to start*), and can only be won by breaking that law with something
physical on the phone.

Native Swift + SpriteKit, iOS 17+, portrait iPhone.

## Levels so far

| # | Law | What actually works | Input |
|---|-----|---------------------|-------|
| 1 | Thou shalt tap to start. | Hold a thumb still and tilt the phone so the button slides under it | Motion |
| 2 | Thou shalt tap to flap. | Blow into the mic to give the pigeon lift | Microphone |
| 3 | Thou shalt tap an item to pick it up. | Take a real screenshot to copy the key | Screenshot event |

Each level ends with a **Sentence** in years (fewer is better): time taken, times busted, and
+2 years each time you ask the Lawyer for a hint early. The Lawyer also gives a free hint every
20 seconds you're stuck.

## Install on your iPhone (free Apple ID, no paid developer account)

One-time setup:

1. **Xcode → Settings → Components**: download the **iOS 26.2** platform. Xcode refuses to run
   on any device or simulator until it is installed.
2. **Xcode → Settings → Accounts**: add your Apple ID. This creates a free "Personal Team".
3. Connect the iPhone with a cable and tap **Trust** on the phone.
4. On the iPhone: **Settings → Privacy & Security → Developer Mode** → on, then restart.

Each time you want to build:

1. Open `Lawbreaker.xcodeproj`.
2. Select the **Lawbreaker** target → **Signing & Capabilities** → **Team**: your Personal Team.
   If Xcode says the bundle ID is taken, change `com.goodbran.lawbreaker` to something unique.
3. Pick your iPhone as the run destination and press **Run** (⌘R).
4. The first launch is blocked: on the iPhone, open **Settings → General → VPN & Device
   Management**, tap your developer profile and **Trust** it. Then open the app again.

Free-account limits: the app stops opening after **7 days** (connect and press Run again), and
you can have at most 3 of your own apps installed at once. Sharing with other people
(TestFlight, App Store) needs the paid Apple Developer Program.

## Simulator

The simulator has no tilt sensor and can't fire a real screenshot event, so simulator builds
show a debug strip at the bottom: tilt sliders, **Hold to blow**, **Screenshot** and **Skip**.
It is compiled out of device builds.

## Project layout

```
project.yml            XcodeGen spec (source of truth for the Xcode project)
Lawbreaker/
  App/                 SwiftUI entry point and the SKView host
  Input/InputHub.swift Tilt, mic level, screenshot events, haptics
  Game/                LevelScene base (law card, Lawyer hints, busted/solved),
                       GameDirector (level order), Sentence and end screens, Theme
  Levels/              One file per level
```

To add a level: subclass `LevelScene`, override `lawText`, `hints` and the `build…`/`level…`
hooks, and add it to `levels` in `GameDirector.swift`.

After adding or moving files, regenerate the project:

```bash
xcodegen generate
```
