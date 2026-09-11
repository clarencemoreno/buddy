# Granular implementation tasks

## Worker communication contract

- [ ] Treat this directory as the source of truth for the work; do not invent requirements outside `proposal.md`, `design.md`, and this file.
- [ ] Before coding, add a short `implementation-report.md` in this directory with the worker name, branch name, planned task order, and any blocked assumptions.
- [ ] Mark each task checkbox complete only after implementing and verifying that task; leave failed or unverified tasks unchecked.
- [ ] In `implementation-report.md`, record every changed source file, each command run, its exit status, and any known limitations.
- [ ] If a requirement cannot be implemented, document the blocker in `implementation-report.md` and stop rather than silently changing scope.
- [ ] Commit the code, updated task checklist, and `implementation-report.md` together on the feature branch.

## 1. Model contract

- [ ] In `BuddyPlayer/BuddyPlayerApp.swift`, add `@Published var isVideoPickerPresented = false` to `PlayerModel` only if picker state must be shared across views; otherwise keep presentation state local to `PlayerView`.
- [ ] Add `func selectVideo(at index: Int, source: String = "caregiver")` to `PlayerModel`.
- [ ] Guard invalid indexes, the current index, `isTransitioning`, and `isChanging`.
- [ ] Make valid selection update `lastAccepted`, set `isChanging = true`, set `isLoading = true`, and set `isPlaying = false` before changing the index.
- [ ] Reuse the existing transition timing and animation used by `next(source:)`; do not create a second playback path.
- [ ] After the selected index is active, set `isPlaying = true`, clear transition state, and call `VideoPreloader.shared.preload` for the item after the selected item.
- [ ] Keep the existing cooldown behavior for tap/swipe/voice next actions unchanged.

## 2. Caregiver presentation control

- [ ] In `PlayerView`, add local `@State private var isVideoPickerPresented = false`.
- [ ] Add a regular-sized button anchored at the bottom edge of the caregiver-visible player controls.
- [ ] Use `Image(systemName: "chevron.down")` when closed and `Image(systemName: "chevron.up")` when open.
- [ ] Add a visible hit target of at least 44×44 points without making the icon visually large.
- [ ] Toggle only picker presentation; the button must not call `next`, alter `isPlaying`, or create a player.
- [ ] Present the picker as a floating overlay/sheet rather than navigating away from the player.
- [ ] Add a dimmed backdrop behind the panel that dismisses the panel only when the caregiver taps outside the panel.

## 3. Picker panel UI

- [ ] Create `CaregiverVideoPickerView` in `BuddyPlayer/BuddyPlayerApp.swift` or a new source file included in the Xcode target.
- [ ] Pass the existing `PlayerModel` as an `EnvironmentObject`; do not load a second playlist source.
- [ ] Give the panel a bounded height so it does not cover the entire screen.
- [ ] Add a drag indicator/header and a `ScrollView` containing a `LazyVStack`.
- [ ] Render exactly one row for every item in `model.playlist`, preserving JSON order and playlist count.
- [ ] Display the item title, one-based position, and thumbnail/fallback artwork already supported by the app.
- [ ] Highlight the row whose index equals `model.index`.
- [ ] Disable row selection while `model.isTransitioning` or `model.isChanging`.
- [ ] On row tap, call `model.selectVideo(at: index)` and close the panel after the selection is accepted.
- [ ] Ensure selecting the current row closes the panel without reloading or duplicating playback.

## 4. Child interaction isolation

- [ ] Keep `MultiTouchSurface` outside the picker overlay only; picker rows must not pass taps to it.
- [ ] Verify a tap on the arrow opens/closes the panel and does not advance the video.
- [ ] Verify a tap on a picker row selects only that row and does not also trigger tap-to-next.
- [ ] Verify a swipe inside the picker scrolls the list and does not advance the video.
- [ ] Verify the child-facing player still supports tap and broad swipe-to-next after the picker is dismissed.

## 5. Accessibility

- [ ] Label the closed arrow button `Show video list`.
- [ ] Label the open arrow button `Hide video list`.
- [ ] Give each row an accessibility label containing title and position, for example `Cocomelon, video 3 of 33`.
- [ ] Mark the current row as selected and expose disabled state during transitions.
- [ ] Ensure VoiceOver focus can move through all rows in the scroll view.

## 6. Automated UI tests

- [ ] Add or update an XCUITest target and launch the app with a deterministic bundled playlist.
- [ ] Test startup: first video is visible/loading, then the loading indicator disappears after the player finishes loading.
- [ ] Test arrow closed state: `Show video list` exists and the panel is absent.
- [ ] Test arrow open state: tapping it exposes `Hide video list` and all playlist rows.
- [ ] Test scrolling: scroll the picker and verify a later row becomes visible.
- [ ] Test selection: tap a later row, verify the panel dismisses, transition feedback appears, and the selected item becomes current.
- [ ] Test autoplay contract using observable app state/accessibility feedback; document that simulator UI tests cannot prove audio output.
- [ ] Test duplicate-player protection by selecting videos repeatedly during transition and verifying only one selection is accepted.
- [ ] Test child isolation by tapping/swiping within the panel and verifying the index does not advance unexpectedly.

## 7. Verification and handoff

- [ ] Run `xcodebuild` for the simulator with signing disabled and require `** BUILD SUCCEEDED **`.
- [ ] Uninstall/reinstall the built app on a clean iPad Simulator before UI testing.
- [ ] Run the full UI test sequence: launch, open picker, scroll, select, wait for autoplay, dismiss/reopen.
- [ ] Capture screenshots or accessibility-state output for startup loading, open picker, transition, and selected playback.
- [ ] Record any physical-device limitations separately; do not claim microphone/audio verification from simulator evidence.
