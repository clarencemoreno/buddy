# Design

## Interaction

The caregiver flow exposes a down-arrow button anchored near the bottom edge of the player. Tapping it presents a floating panel with a drag indicator and a scrollable `LazyVStack` of approved videos. The arrow changes to an up arrow while the panel is open.

The panel is dismissible by tapping the arrow again or selecting a video. Child-facing tap and broad swipe input remain attached only to the player surface and must not be triggered by panel interaction.

## State and playback

The existing `PlayerModel` remains the source of truth for the selected playlist index. Add a selection method that accepts a playlist index and routes through the same transition/autoplay path as next-video. `PlaybackCoordinator.shared` continues to enforce one active `WKWebView` session.

The panel should preload the item after the selected item using the existing `VideoPreloader`, while the selected item is loaded by the visible player. During the transition, show the existing progress feedback and disable repeated selection until the transition completes.

## Accessibility

- Label the closed control “Show video list” and the open control “Hide video list”.
- Give each row an actionable label containing the video title and position.
- Expose the selected row as selected.
- Ensure the panel and its rows are reachable through VoiceOver without exposing the child gesture surface as an accidental action.
