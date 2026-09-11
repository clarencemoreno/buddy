# Design

## Data

`playlist.json` remains the seed playlist shipped with the app. On first launch it is copied into the app’s Application Support directory. Subsequent caregiver edits use the local copy. No cloud account is required.

Each item retains its YouTube ID and may later add a local media filename. Invalid or empty playlists fail closed to a calm empty state.

## Child flow

When the configured prompt is shown:

- The player pauses.
- Two large stacked buttons occupy most of the screen: Yes and No.
- Yes dismisses the prompt, advances to the next approved item, and starts playback.
- No dismisses the prompt, stops playback, and shows “All done.”
- Timeout uses the caregiver-selected behavior; default is gentle resume.

The existing full-surface tap-to-next interaction remains available outside prompts. Stop/Play remains a large bottom control.

## Caregiver flow

The caregiver gate remains the only route to settings. Settings will contain:

- Playlist list with add, delete, reorder, and edit actions.
- Swipe distance, duration, cooldown, and direction mode.
- Prompt timeout and timeout behavior.
- Child Stop/Play and visual/audio feedback preferences.

All changes are local and immediately reflected in the child player.

## Safety and accessibility

- Targets are large and fixed in position.
- No prompt relies on text alone; symbols and optional system speech are supported.
- No flashing or time pressure.
- Child audio/video is not recorded or uploaded.
- Parent gate and settings are not exposed as small child-facing controls.
