#!/bin/zsh
set -euo pipefail

# Copies development-local videos into Buddy Player's sandbox. The app must be
# installed first, and its resolver must read Documents/offline_videos.
project_root=${0:A:h:h}
mkdir -p "$project_root/.logs"
source_dir=${1:-"$project_root/offline_videos"}
device_id=${2:-}
bundle_id="com.buddy.player"
destination="Documents/offline_videos"

if [[ -z "$device_id" ]]; then
  echo "Usage: $0 <video-directory> <device-identifier>"
  echo "Example: $0 ./offline_videos 11C308F0-2E07-5448-8C5C-9D1C105FB0E7"
  exit 64
fi

if [[ ! -d "$source_dir" ]]; then
  echo "Source directory not found: $source_dir" >&2
  exit 66
fi

typeset -i count=0
for file in "$source_dir"/*.mp4(N); do
  count+=1
done
if (( count == 0 )); then
  echo "No .mp4 files found in: $source_dir" >&2
  exit 66
fi

echo "Copying $count offline video(s) to $bundle_id on device $device_id"
copy_args=(
  xcrun devicectl device copy to
  --device "$device_id"
  --domain-type appDataContainer
  --domain-identifier "$bundle_id"
)
for file in "$source_dir"/*.mp4(N); do
  copy_args+=(--source "$file")
done
copy_args+=(
  --destination "$destination"
  --timeout 1800
  --log-output "$project_root/.logs/offline-video-copy.log"
)
"$copy_args[@]"

echo "Copy complete. Restart Buddy Player, enable Offline mode, and open the caregiver video list."
