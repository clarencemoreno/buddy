# Categorized Caregiver Video Picker

## Why

Caregivers need to find approved videos quickly and must not accidentally select a remote video while Buddy is offline. The picker should reflect the current playback state so the active video is obvious when the caregiver opens the menu.

## Requirements

- Group videos by explicit category: CoComelon, ABC, Mukbang Kautol, or Other.
- In Offline mode, show only videos with playable local media.
- In Online mode, show only videos available for online playback.
- Preserve the approved playlist order within each category.
- Mark the currently playing video as selected when the picker opens.
- Show a small representative picture or video icon on every row so caregivers can identify the video before selecting it.
- Use a local-safe placeholder icon when an online thumbnail is unavailable or the app is offline.
- Keep the selection synchronized if playback changes while the picker is visible.
- Selecting a video must use the active mode's source and must not enable a remote fallback in Offline mode.

## Acceptance Criteria

- Caregiver can expand and browse category sections.
- Switching mode changes the visible list without exposing invalid selections.
- Opening the picker highlights the currently playing item.
- Selecting an eligible item starts that item and updates the highlighted selection.
- Empty categories are hidden; an empty filtered result shows a clear caregiver message.
- Unit/UI tests cover category grouping, mode filtering, current selection, and empty results.
