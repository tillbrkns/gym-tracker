# Gym-Tracker

A personal gym tracker for iPhone: pick upper or lower body, tap an exercise, log your sets. Written in SwiftUI for iOS 17 and later, without third-party libraries.

| Home | Exercise | History | Awards |
|---|---|---|---|
| ![Home](docs/images/01-home.jpg) | ![Exercise](docs/images/04-exercise.jpg) | ![History](docs/images/06-history.jpg) | ![Awards](docs/images/11-awards.jpg) |

All numbers in the screenshots are sample data.

## Features

- Sets, reps and warm-up sets, with last time's value shown for every set
- Up to 3 gyms, each with its own color, optionally detected by location
- Weights on different machines are converted, so your history stays comparable
- History per exercise, weekly review, personal bests, weekly streak and time off
- Apple Health: reads heart rate, resting heart rate, sleep, HRV, cardio fitness and body weight, saves workouts
- Optional connection to a separate habits app: a finished workout is ticked automatically and retried later if you are offline
- Every set is saved on the iPhone right away, with file backup

More details in [docs/features.md](docs/features.md).

## Getting started

You need Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
cp Config/Local.example.xcconfig Config/Local.xcconfig
xcodegen generate
open GymTracker.xcodeproj
```

- **Simulator:** choose an iPhone and press Run. The launch argument `-sample` shows sample data, `-empty` shows an empty app. Nothing is saved in either case.
- **iPhone:** enter your own bundle ID and team in `Config/Local.xcconfig`, run `xcodegen generate` again, choose your iPhone and press Run. With a free Apple account the app expires after 7 days. Install it again without deleting it and your workouts are kept.
- **Tests:** press `Cmd + U` in Xcode.

## Privacy

Workouts, location and heart rate are stored on the iPhone. There is no account, no analytics and no tracking. The app only goes online if you set up the habits connection. It then sends the date of a finished workout and your access key to your own backend, nothing else.

`Config/Local.xcconfig` is ignored by git. Keep personal values and keys there and nowhere else. Built apps contain these values, so do not share a build that has them filled in.

## Project structure

| Folder | Contents |
|---|---|
| `GymTracker/Core` | Data, workout flow and calculations, without any UI |
| `GymTracker/Services` | Storage, Apple Health, location, habits connection |
| `GymTracker/Views` | All screens |
| `GymTracker/Assets.xcassets` | Icon, figure and muscle images |
| `Shared` | Color themes and font |
| `Config` | Bundle ID, team and optional keys |
| `CoreTests` | Tests for the calculations |
| `docs` | Feature description and screenshots |

`GymTrackerView` contains the whole app as a single view, so it can be embedded in another app.

## Credits

Font: Familjen Grotesk, SIL Open Font License, see `Shared/Fonts/OFL.txt`. The body model behind the images was made with MakeHuman (CC0).
