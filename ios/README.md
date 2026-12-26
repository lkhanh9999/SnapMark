# SnapMark iOS (SwiftUI · iOS 16.0+)

SnapMark is a native Swift iOS annotation & screenshot markup app inspired by Skitch, engineered for **iPhone 11 Pro Max and newer** running **iOS 16.0+**, and built automatically on **GitHub Actions (`macos-15`)**.

## Core & Advanced Features

- **Classic Skitch Tools**: Crisp tapered Arrows, Boxes, Rounded Cards, Ovals, Lines, Freehand Pen, Translucent Highlighter, Callout Text, and Crop.
- **One-Handed Thumb-Zone Dock**: All primary tools, color presets, stroke slider, and selection actions live in the bottom reach zone for comfortable 6.5"–6.9" Pro Max handling.
- **Finger-Offset Precision Loupe**: While dragging arrows, shapes, or crop boxes, a 2.4x zoomed loupe floats 94pt above your thumb with a crosshair reticle so your finger never hides the target.
- **Smart Angle Snap**: Automatically snaps arrows and lines within ±6.5° to clean 0°, 45°, and 90° angles.
- **On-Device Apple Vision Privacy Guard**: Scans screenshots locally via `VNDetectFaceRectanglesRequest` + `VNRecognizeTextRequest` to detect faces, phone numbers, emails, URLs, and card/ID numbers for one-tap pixelation.
- **Spotlight Focus Mode**: Dims the entire screenshot except highlighted focus windows to direct reader attention.
- **Magnifier Callout Lens**: Places a live 2.2x circular zoom lens directly over dense UI details.
- **Numbered Step Badges**: Auto-incrementing `1`, `2`, `3` tutorial markers.
- **Non-Destructive Local History**: Saves annotation vectors separately from the original image so edits can be adjusted or recolored anytime.

## GitHub Actions Build (`macos-15`)

1. Sync this repository to GitHub via AI Studio's GitHub Sync button.
2. GitHub Actions automatically runs `.github/workflows/ios-build.yml` on `macos-15`.
3. It installs `xcodegen`, generates `ios/SnapMark.xcodeproj` from `ios/project.yml`, runs `SnapMarkTests`, and builds `SnapMark-iOS16-Unsigned.ipa` as a downloadable workflow artifact.
