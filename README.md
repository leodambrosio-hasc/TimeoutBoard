# <img src=".github/icon.png" width="36" align="absmiddle"> Timeout Board

**Draw a play in 5 seconds, not 5 menus.** Timeout Board is a native basketball tactics whiteboard, animated playbook, and practice planner built for fast timeouts and structured training sessions on iPhone and iPad.

### On iPhone

<p align="center">
  <img src=".github/screenshots/iphone-01-live-tactics.png" width="19%" alt="Live Tactics board with court diagram and floating tool palette">
  <img src=".github/screenshots/iphone-02-custom-lineups.png" width="19%" alt="Custom 0v0 to 5v5 bench lineups">
  <img src=".github/screenshots/iphone-03-playbook-library.png" width="19%" alt="Visual playbook library with starter sets">
  <img src=".github/screenshots/iphone-04-multistep-animation.png" width="19%" alt="Multi-step animated play editor">
  <img src=".github/screenshots/iphone-05-practice-planner.png" width="19%" alt="Timed practice planner with linked diagrams">
</p>

### On iPad

<p align="center">
  <img src=".github/screenshots/ipad-01-live-tactics.png" width="49%" alt="iPad live tactics whiteboard">
  <img src=".github/screenshots/ipad-03-playbook-library.png" width="49%" alt="iPad playbook library">
</p>

- **Platforms:** iPhone & iPad (iOS / iPadOS 17.0+)
- **Language:** Swift 5 with SwiftUI, SwiftData, Canvas, and Observation. Zero third-party dependencies.
- **Privacy:** 100% offline with local on-device storage — no accounts, no ads, no tracking.
- **Support & Privacy Policy:** [Support](https://leodambrosio-hasc.github.io/timeout-board/) · [Privacy Policy](https://leodambrosio-hasc.github.io/timeout-board/privacy.html)

---

## What it does

- **Instant Timeout Board.** Opens straight onto an international half-court or full-court canvas with three crisp surfaces (*Hardwood*, *Tactical Dark*, and *Blueprint*), quick alignment presets (*5-Out*, *Horns*, *1-4 High*, *Box BLOB*, *2-3 Zone*, or empty court), and a floating thumb-friendly tool palette (*Move*, *Cut*, *Pass*, *Dribble*, *Screen*, and *Freehand Pen*) with 6 colors and 40-step undo/redo.
- **Live Play & Defensive Reads.** Draw routes and tap Play to animate offensive movement while defenders react in real time. Switch between *Help*, *Switch*, and *Drop* coverages and adjust playback speed (`0.5x`, `1x`, `1.5x`).
- **Flexible 0v0–5v5 Bench.** Toggle individual offensive (`1–5`) or defensive (`X1–X5`) tokens and the basketball at any time for spacing and shell drills (`1v0`, `1v1`, `2v2`, `3v0`, `3v3`, `4v4`, `5v0`, `5v5`).
- **Visual Playbook & Multi-Step Animation.** Includes starter sets (*Horns Flare*, *Spain Pick & Roll*, *Box Lob*, *5-Out Motion*, *Shell Drill 4v4*), multi-frame keyframe transitions, category filters, search, and favorites.
- **Practice Planner.** Build timed training sessions with total duration tracking, reorder drill blocks, add coaching points, and link diagrams directly from your Playbook.
- **Built for the Sideline.** Responsive landscape split-screen layout on both iPhone and iPad, plus high-resolution diagram sharing directly from the board.

## Technologies

`SwiftUI` · `SwiftData` · `Canvas` · `Observation` · `CoreGraphics` · `UniformTypeIdentifiers`

## Project structure

```text
TimeoutBoard/
├── TimeoutBoardApp.swift              # App entry point & SwiftData container
├── Models/
│   ├── BoardState.swift               # Canvas tokens, strokes, and undo/redo state
│   ├── CourtTypes.swift               # Court geometry, surfaces, and tool enums
│   ├── PlayModel.swift                # SwiftData model for multi-step plays
│   ├── PracticePlanModel.swift        # SwiftData model for practice sessions & drills
│   └── StarterData.swift              # Built-in starter plays and formations
├── ViewModels/
│   └── BoardViewModel.swift           # Board interaction, playback & animation logic
├── Views/
│   ├── RootTabView.swift              # Main navigation (Timeout, Playbook, Practice)
│   ├── Timeout/TimeoutBoardView.swift # Instant whiteboard screen
│   ├── Court/                         # Court rendering, strokes, gestures & tool palette
│   ├── Playbook/                      # Playbook library & multi-step play editor
│   └── Practice/                      # Practice list & session detail planner
└── Resources/
    ├── Assets.xcassets/               # AppIcon & AccentColor
    └── Info.plist
```

## Build and run

Requirements: Xcode 16+ (iOS 17.0+ SDK) on macOS.

1. Open `TimeoutBoard.xcodeproj`.
2. Select the **TimeoutBoard** target → **Signing & Capabilities** and pick your own Apple Developer team.
3. Choose an iPhone or iPad simulator (or device) and press **Run**.

## License

MIT License — see [LICENSE](LICENSE).
