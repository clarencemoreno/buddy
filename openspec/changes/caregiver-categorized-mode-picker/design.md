# Design

## Data

Add an explicit category value to playlist metadata with a backward-compatible `Other` default for existing entries. Do not infer categories from titles at runtime once metadata is available.

## Picker

The caregiver picker derives its displayed items from `PlayerModel.activePlaylist`, then groups them by category while retaining source order. The view receives the current item ID from `PlayerModel.current` and uses it as the row selection/highlight.

Each row displays a compact visual identifier. Online items may use a YouTube thumbnail when available; local items use their local-media preview when practical, otherwise the item's color and symbol provide a deterministic placeholder. Offline mode must never require a network thumbnail request.

Mode is controlled by `PlayerModel.offlineMode`:

- Online: include only entries that have an online playback source.
- Offline: include only entries for which `MediaResolver.hasLocalMedia(for:)` is true.

The selection action must call the model's guarded selection method. The view must not directly mutate the index or bypass offline eligibility checks.

## Empty and synchronization behavior

- Hide categories with no eligible rows.
- Show a caregiver-facing empty state when no rows remain after filtering.
- Recompute groups and selected ID whenever mode, playlist, or current index changes.
- Keep thumbnail loading bounded and non-blocking; a failed or missing thumbnail must fall back to a local icon without disabling row selection.

## Verification

- Unit tests use in-memory playlist metadata and mocked local-media resolution.
- UI tests open the caregiver picker in both modes, verify category headers and selected row, and select an eligible item.
- No network or physical device is required for deterministic tests; physical iPad verification remains a release check.
