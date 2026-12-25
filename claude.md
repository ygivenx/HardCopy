# ClikCopy iOS App

An iOS app for scanning and copying text from physical books, newspapers, and printed materials using OCR (Optical Character Recognition).

## Project Overview

**ClikCopy** is built around three quick steps:
1. **Point:** scan the whole page shown in the camera preview
2. **Pick:** tap the sentences to keep (none picked means the whole page)
3. **Done:** one button saves and copies, then returns to the camera

The book is set once and kept until it's changed. Tags are added later, in the library.

## Architecture

### Tech Stack
- **Language**: Swift
- **Framework**: SwiftUI
- **OCR**: Vision Framework (VNRecognizeTextRequest)
- **Storage**: Local JSON files (UserDefaults for source history)
- **Camera**: AVFoundation (AVCaptureSession)

### Key Files

```
HardCopy/
├── HardCopyApp.swift       # App entry point
├── ContentView.swift       # Camera screen, scan and save logic
├── CameraView.swift        # AVFoundation preview, light and frame capture
├── CameraIssueView.swift   # Shown when the camera can't be used
├── TextRecognizer.swift    # Vision OCR wrapper, returns lines and their positions
├── ScannedPage.swift       # Joins printed lines and splits them into sentences
├── PickView.swift          # Tap sentences, then save
├── BookShelf.swift         # Current book and recent books (UserDefaults)
├── BookPicker.swift        # Sheet to change the book
├── Snippet.swift           # Saved passage, and grouping for the library
├── SnippetsManager.swift   # JSON persistence in Documents
├── LibraryView.swift       # Library, search, and the passage editor
├── Toast.swift             # Short messages with an optional Undo
├── Theme.swift             # Adaptive colors and the main button style
└── TestMode.swift          # Launch arguments for UI tests (no camera in the simulator)
```

## Building & Running

### Requirements
- macOS with Xcode 16.2+
- iOS 18.2+ target device or simulator
- Camera permissions (auto-requested on first launch)

### Commands

```bash
# Open in Xcode
open ClikCopy.xcodeproj

# Build from command line
xcodebuild -project ClikCopy.xcodeproj \
  -scheme ClikCopy \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro' \
  build

# Run tests
xcodebuild test -project ClikCopy.xcodeproj \
  -scheme ClikCopy \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro'

# Clean build
xcodebuild clean -project ClikCopy.xcodeproj -scheme ClikCopy
```

## Notes

- Only the part of the frame that the preview shows is scanned (`visibleRect` in `CameraView.swift`).
- The tags on offer are in `Snippet.availableTags`. Older tags on a passage still show.
- "book-snippet" was added automatically by earlier versions and is hidden.
- UI tests scan a bundled sample page. The real camera needs checking on a phone.

## Future Enhancement Ideas

- [ ] Export snippets (Markdown, CSV, JSON)
- [ ] iCloud sync across devices
- [ ] Statistics dashboard (most-used sources, tag analytics)
- [ ] Custom user-defined tags
- [ ] Save original scanned images alongside text
- [ ] Batch operations (select multiple snippets)
- [ ] Home screen widget for quick scanning
- [ ] Custom themes/color schemes
- [ ] Multi-language OCR support
- [ ] Text-to-speech for snippets
- [ ] Flashcard mode for study snippets

## Troubleshooting

### Camera Not Working
- Check Info.plist has `NSCameraUsageDescription`
- Verify camera permissions in Settings
- Test on physical device (simulators may have issues)

### OCR Not Recognizing Text
- Ensure good lighting
- Hold the phone steady and move closer if the print is small

### Build Failures
- Clean build folder (Cmd+Shift+K in Xcode)
- Delete DerivedData: `rm -rf ~/Library/Developer/Xcode/DerivedData`
- Verify deployment target matches device/simulator iOS version

## Contact & Contributing

This is a personal project by Rohan Singh (@ygivenx).

Repository: https://github.com/ygivenx/ClikCopy

## License

See LICENSE file in repository root.
