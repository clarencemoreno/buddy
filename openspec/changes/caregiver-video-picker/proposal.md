# Caregiver video picker panel

## Status

Implemented — core behavior is present; automated XCUITest and physical scrolling remain unverified.

## Summary

Add a caregiver-only video selection panel to Buddy Player. A small down-arrow affordance opens a floating panel containing the approved playlist. The caregiver can scroll through the list and select any video to play immediately.

## User story

As a caregiver, I want to open a compact video list, browse the approved videos, and select one directly without changing the child’s simple tap-to-next experience.

## Scope

- Add a regular-sized down-arrow button for opening and closing the floating panel.
- Present the panel above the player as a floating, scrollable surface.
- Show each approved video with its title and a recognizable thumbnail or fallback artwork.
- Selecting a video closes the panel, changes the current item, and autoplays it.
- Keep the existing singleton playback coordination so only one video can play.
- Preserve the current playlist order and JSON-backed playlist source.
- Make the panel available only from the caregiver experience/settings flow.

## Out of scope

- Adding, deleting, editing, or reordering playlist entries.
- Searching or filtering the playlist.
- Changing child interaction gestures.
- New caregiver authentication or caregiver-code requirements.
- Downloading or converting videos to local files.

## Acceptance criteria

- The caregiver can identify the down arrow as the control for opening the video panel.
- The arrow toggles the panel open and closed without starting or advancing playback.
- The video list scrolls independently of the player.
- Selecting any listed item makes it the current video and autoplays it.
- Selecting the currently playing item does not create a duplicate player or duplicate audio.
- The panel closes after a selection and can be reopened.
- The child player remains free of a video-list UI and retains tap/swipe-to-next behavior.
- The panel remains usable with the current playlist and with a one-item playlist.
