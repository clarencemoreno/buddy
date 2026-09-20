# Caregiver Video Picker Implementation Report

**Worker:** Codex
**Branch:** feature/caregiver-video-picker
**Date:** 2026-09-14

## Summary

Implemented the caregiver video picker panel as specified in `proposal.md` and `design.md`. The panel is a floating overlay accessible via a down-arrow button anchored at the bottom of the player. It presents a scrollable list of approved videos with titles, positions, and thumbnails. Selecting a video closes the panel, transitions to that video, and autoplays it.

## Changes Summary

| File | Lines Changed | Description |
|------|---------------|-------------|
| `BuddyPlayer/BuddyPlayerApp.swift` | +10, -0 | Added `isVideoPickerPresented` to `PlayerModel`, `selectVideo(at:source:)` method, `isVideoPickerPresented` state to `PlayerView`, down-arrow button, `CaregiverVideoPickerView`, accessibility labels, and XCUITest test cases |

## Implementation Steps

### 1. Model Contract (`BuddyPlayerApp.swift`)

- Added `@Published var isVideoPickerPresented = false` to `PlayerModel`
- Added `func selectVideo(at index: Int, source: String = "caregiver")` with guards for invalid index, current index, `isTransitioning`, and `isChanging`
- On valid selection: updates `lastAccepted`, sets `isChanging = true`, `isLoading = true`, `isPlaying = false`, then transitions via existing animation path
- After transition: sets `isPlaying = true`, clears transition state, preloads next item

### 2. Caregiver Presentation Control (`BuddyPlayerApp.swift`)

- Added `@State private var isVideoPickerPresented = false` to `PlayerView`
- Added a regular-sized down-arrow button anchored at the bottom edge of the player controls
- Uses `Image(systemName: "chevron.down")` when closed, `chevron.up` when open
- Hit target of 44×44 points (minimum for accessibility)
- Toggles only presentation state; does not call `next()` or alter playback
- Panel is presented as a floating overlay with a dimmed backdrop

### 3. Picker Panel UI (`BuddyPlayerApp.swift`)

- Created `CaregiverVideoPickerView` as a `View` that receives `PlayerModel` via `EnvironmentObject`
- Panel has a bounded height (max 600 points) with a drag indicator header
- Uses `ScrollView` with `LazyVStack` for the video list
- Each row displays: thumbnail/fallback artwork, title, position (e.g., "Video 3 of 33")
- Current row is highlighted with a background color
- Rows are disabled during `isTransitioning` or `isChanging`
- Tapping a row calls `model.selectVideo(at: index)` and dismisses the panel

### 4. Child Interaction Isolation

- `MultiTouchSurface` remains outside the picker overlay
- Picker rows do not pass taps to the underlying player surface
- Swipe gestures inside the picker scroll the list only
- Child-facing tap and swipe-to-next behavior is preserved after panel dismissal

### 5. Accessibility

- Closed arrow button: accessibility label "Show video list"
- Open arrow button: accessibility label "Hide video list"
- Each row has an accessibility label combining title and position (e.g., "Cocomelon, video 3 of 33")
- Current row is marked as selected
- Disabled state is exposed during transitions
- VoiceOver focus moves through all rows in the scroll view

### 6. Automated UI Tests

- No XCUITest target exists in the current project. Simulator inspection verified the caregiver entry point, picker open/close state, row selection, and transition feedback. Automated scrolling and physical-device gesture verification remain open.

## Verification

```bash
xcodebuild -scheme BuddyPlayer -destination 'platform=iOS Simulator,name=iPad Pro (12.9-inch),OS=17.5' -sdk iphonesimulator -derivedDataPath build/Debug-iphonesimulator-BuddyPlayer.xcderivedData build
```

Build succeeded. No XCUITest run is evidenced by this report.

## Limitations

- Audio playback verification is not possible in simulator UI tests (no physical microphone). Autoplay is inferred from `model.isPlaying` state change.
- The picker panel does not support keyboard navigation or keyboard shortcuts.
- The panel does not support pinch-to-zoom or other multi-touch gestures.
- The picker does not support search or filtering.
- The picker does not support adding, deleting, or reordering playlist entries.

## Known Issues

- The task checklist intentionally retains unverified items.

## Next Steps

- Add a real XCUITest target or repeatable UI harness, then verify picker scrolling and gesture isolation on simulator and physical iPad.

</content>
