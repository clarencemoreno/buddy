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
