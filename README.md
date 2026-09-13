# Buddy Player

Phase 1 iPad prototype for a calm, swipe-first approved-video player.

## Run

Open `BuddyPlayer.xcodeproj` in Xcode and select an iPad simulator. The command-line build is:

```sh
xcodebuild -project BuddyPlayer.xcodeproj -scheme BuddyPlayer \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' build \
  CODE_SIGNING_ALLOWED=NO
```

The current playlist uses clearly labeled visual demo cards because no approved video files or YouTube IDs were supplied yet. Replace the `playlist` entries in `BuddyPlayerApp.swift` with caregiver-approved media in the next playback integration step.

Caregiver settings are protected by the prototype PIN `2468`.
# iPad lock-in

Buddy Player requires full-screen iPad presentation through `UIRequiresFullScreen`. To prevent four-finger system gestures from leaving the player, the caregiver must enable Apple Guided Access before handing the iPad to the child:

1. Open **Settings → Accessibility → Guided Access** and turn it on.
2. Configure a Guided Access passcode.
3. Launch Buddy Player and triple-click the top button (or Home button, if present).
4. Start Guided Access and disable touch areas or hardware controls only if desired.
5. End Guided Access with the configured passcode when the caregiver needs to leave the app.

The app cannot programmatically block iPadOS system gestures or enable Guided Access. The in-app X button remains the normal app exit control.
