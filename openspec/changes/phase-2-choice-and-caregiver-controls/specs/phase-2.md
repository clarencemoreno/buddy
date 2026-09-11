# Phase 2 requirements

## Prompt

### Requirement: Large yes/no prompt

The app MUST be able to show “Do you want another video?” with large Yes and No controls.

#### Scenario: Yes selected

- Given the prompt is visible
- When Yes is selected
- Then the prompt closes
- And the next approved video starts automatically

#### Scenario: No selected

- Given the prompt is visible
- When No is selected
- Then playback stops
- And a calm “All done” state is shown

#### Scenario: No response

- Given the prompt is visible
- When the configured timeout expires without a response
- Then the configured calm timeout behavior is applied
- And the default behavior is gentle resume

## Caregiver playlist

### Requirement: Local playlist management

The caregiver MUST be able to add, remove, reorder, and edit approved playlist entries behind the parent gate.

#### Scenario: Playlist persists

- Given a caregiver changes the playlist
- When the app is relaunched
- Then the changed playlist is restored from local storage

#### Scenario: Empty playlist

- Given there are no approved playable entries
- When the child player opens
- Then it shows a calm empty state
- And it does not show search or recommendations

## Accessibility settings

### Requirement: Prompt and swipe settings persist

The caregiver MUST be able to configure swipe sensitivity and prompt timeout locally.

#### Scenario: Settings persist

- Given a caregiver changes a supported setting
- When the app is relaunched
- Then the setting retains its value
