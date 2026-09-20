# Buddy Player scripts

## Copy offline videos to an installed iPad

Install Buddy Player on the development device first, then run:

```zsh
mkdir -p .logs
chmod +x scripts/push_offline_videos_to_device.zsh
scripts/push_offline_videos_to_device.zsh \
  ./offline_videos \
  11C308F0-2E07-5448-8C5C-9D1C105FB0E7
```

The script uses `xcrun devicectl` to copy `.mp4` files into the app data container at `Documents/offline_videos`. It does not use AppleScript or UI automation, and it does not delete existing files.

The app must resolve this directory and register imported filenames in its local offline library before the videos appear in the caregiver picker.
