# Design

Use the existing test seam and model abstractions in `BuddyPlayerTests/BuddyPlayerTests.swift`. If production logic is not independently testable, extract only the minimum pure selection logic needed; do not refactor AVPlayer or SwiftUI code in this task.

The tests must use temporary/in-memory video metadata and mocked local-media resolution. They must not depend on YouTube, network access, physical devices, or files outside the repository.

Required verification commands:

```sh
python3 -m json.tool BuddyPlayer/playlist.json >/dev/null
xcodebuild -project BuddyPlayer.xcodeproj -scheme BuddyPlayer -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5)' -derivedDataPath /tmp/buddy-ornith-offline-cycle test
```

If the named simulator is unavailable, report that limitation and run the closest available simulator destination; do not claim device verification.
