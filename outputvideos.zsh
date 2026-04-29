#!/usr/bin/env zsh

set -euo pipefail
setopt extended_glob null_glob

if (( $# != 1 )); then
  echo "Usage: $0 /path/to/video-directory" >&2
  exit 1
fi

input_dir="${1:A}"
output_dir="$input_dir/processed-videos"

if [[ ! -d "$input_dir" ]]; then
  echo "Error: '$1' is not a directory." >&2
  exit 1
fi

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "Error: ffmpeg is not installed. Try: brew install ffmpeg" >&2
  exit 1
fi

mkdir -p "$output_dir"

video_files=("$input_dir"/**/*.(#i)(mp4|mov|m4v|avi|mkv|webm)(.N))

if (( ${#video_files} == 0 )); then
  echo "No videos found in: $input_dir"
  exit 0
fi

for video in "${video_files[@]}"; do
  if [[ "$video" == "$output_dir"/* ]]; then
    continue
  fi

  relative_path="${video#${input_dir}/}"
  relative_dir="${relative_path:h}"
  filename="${relative_path:t}"
  basename="${filename:r}"

  if [[ "$relative_dir" == "." ]]; then
    video_output_dir="$output_dir"
  else
    video_output_dir="$output_dir/$relative_dir"
  fi

  mkdir -p "$video_output_dir"

  compressed_video="$video_output_dir/$basename-1280.mp4"
  poster_image="$video_output_dir/$basename-poster.webp"

  echo "Processing: $relative_path"

  ffmpeg -hide_banner -y \
    -i "$video" \
    -an \
    -vf "scale=1280:-2,fps=30" \
    -c:v libx264 \
    -crf 22 \
    -preset medium \
    -pix_fmt yuv420p \
    -movflags +faststart \
    "$compressed_video"

  ffmpeg -hide_banner -y \
    -i "$video" \
    -frames:v 1 \
    -vf "scale=1280:-2" \
    -c:v libwebp \
    -quality 85 \
    "$poster_image"

  echo "Created:"
  echo "  $compressed_video"
  echo "  $poster_image"
done
