# Design

## Command routing

Speech recognition produces a normalized command enum rather than directly mutating playback:

- `nextVideo`
- `fastForward`
- `category(.cocomelon)`
- `category(.food)`
- `category(.abc)`

The playback model remains the single owner of selection and transport state. This prevents a category command and a next-video command from starting two players.

## Fast forward

The caregiver setting is persisted through `UserDefaults`, with a default of 30 seconds. The action seeks to `min(currentTime + interval, duration)` when duration is finite. If the player has no current item or no usable duration, the command is logged and ignored safely.

## Category selection

Category metadata should be explicit and stable in the playlist model. In online mode, select from approved category entries. In offline mode, filter the category to locally resolved files before selecting. If no matching item exists, leave the current player unchanged and show the existing calm availability feedback.
