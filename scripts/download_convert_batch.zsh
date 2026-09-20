#!/bin/zsh
set -u
mkdir -p offline_downloads/batch-02 offline_videos_ios_640/downloaded
ids=(LPFFV8D9ZdE HtBQTn2tlFc VQTVrxj4l6o 4NKvonsDQVw 72pm_Y6iUrM h5SVBuetBSA nLE70icViPw WMtSPnsgr1U KW8SPq5lYbA Sk2XlM_uP7A)
for id in $ids; do
  source="offline_downloads/batch-02/${id}.mp4"
  output="offline_videos_ios_640/downloaded/${id}.mp4"
  echo "DOWNLOAD $id"
  yt-dlp --no-playlist --no-progress -f 'bv*[height<=720]+ba/b[height<=720]' --merge-output-format mp4 -o "$source" "https://www.youtube.com/watch?v=$id" || { echo "SKIP_DOWNLOAD $id"; continue; }
  echo "CONVERT $id"
  ffmpeg -hide_banner -loglevel error -y -i "$source" -map '0:v:0' -map '0:a:0?' -vf 'scale=640:360:force_original_aspect_ratio=decrease,pad=640:360:(ow-iw)/2:(oh-ih)/2' -c:v libx264 -profile:v main -level 3.1 -pix_fmt yuv420p -preset veryfast -crf 28 -c:a aac -b:a 96k -movflags +faststart "$output" || { echo "SKIP_CONVERT $id"; continue; }
  video=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,width,height -of csv=p=0 "$output")
  audio=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 "$output")
  if [[ "$video" == "h264,640,360" && "$audio" == "aac" ]]; then echo "VALID $id"; else echo "INVALID $id video=$video audio=$audio"; fi
done
echo BATCH_DONE
