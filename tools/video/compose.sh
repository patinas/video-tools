#!/usr/bin/env bash
# ffmpeg compositing helpers for the Bloodshot + AI generator pipeline.
#
#   compose.sh overlay   <base.mp4> <overlay.mp4> <out.mp4> <start_s> <end_s> [x] [y]
#   compose.sh chromakey <base.mp4> <overlay.mp4> <out.mp4> <start_s> <end_s> <color> [similarity] [blend] [x] [y]
#   compose.sh concat    <out.mp4> <clip1.mp4> <clip2.mp4> [...]
#   compose.sh audio     <video.mp4> <audio.wav> <out.mp4>          (replace audio)
#   compose.sh mixaudio  <video.mp4> <audio.mp3> <out.mp4> [volume]  (music bed under the video's own sound)
#
# FFMPEG=/path/to/ffmpeg overrides the ffmpeg binary.
set -euo pipefail
FFMPEG="${FFMPEG:-ffmpeg}"
cmd="${1:-}"; shift || true

case "$cmd" in
  overlay)
    base="${1:?}"; ov="${2:?}"; out="${3:?}"; start="${4:?}"; end="${5:?}"; x="${6:-0}"; y="${7:-0}"
    "$FFMPEG" -y -i "$base" -i "$ov" \
      -filter_complex "[0:v][1:v]overlay=${x}:${y}:enable='between(t,${start},${end})'[v]" \
      -map "[v]" -map 0:a? -c:v libx264 -crf 18 -preset medium -c:a copy -movflags +faststart "$out"
    ;;
  chromakey)
    base="${1:?}"; ov="${2:?}"; out="${3:?}"; start="${4:?}"; end="${5:?}"; color="${6:?}"; sim="${7:-0.12}"; blend="${8:-0.04}"; x="${9:-0}"; y="${10:-0}"
    "$FFMPEG" -y -i "$base" -i "$ov" \
      -filter_complex "[1:v]chromakey=${color}:${sim}:${blend}[k];[0:v][k]overlay=${x}:${y}:enable='between(t,${start},${end})'[v]" \
      -map "[v]" -map 0:a? -c:v libx264 -crf 18 -preset medium -c:a copy -movflags +faststart "$out"
    ;;
  concat)
    out="${1:?}"; shift
    [ $# -ge 2 ] || { echo "concat needs at least two clips" >&2; exit 2; }
    inputs=(); filter=""; n=0
    for c in "$@"; do inputs+=(-i "$c"); filter+="[${n}:v:0][${n}:a:0]"; n=$((n + 1)); done
    filter+="concat=n=${n}:v=1:a=1[v][a]"
    "$FFMPEG" -y "${inputs[@]}" -filter_complex "$filter" -map "[v]" -map "[a]" \
      -c:v libx264 -crf 18 -preset medium -c:a aac -b:a 192k -movflags +faststart "$out"
    ;;
  audio)
    video="${1:?}"; aud="${2:?}"; out="${3:?}"
    "$FFMPEG" -y -i "$video" -i "$aud" -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart "$out"
    ;;
  mixaudio)
    video="${1:?}"; aud="${2:?}"; out="${3:?}"; vol="${4:-0.25}"
    "$FFMPEG" -y -i "$video" -i "$aud" \
      -filter_complex "[1:a]volume=${vol}[m];[0:a][m]amix=inputs=2:duration=first:dropout_transition=2[a]" \
      -map 0:v:0 -map "[a]" -c:v copy -c:a aac -b:a 192k -movflags +faststart "$out"
    ;;
  *)
    sed -n '2,10p' "$0" >&2
    exit 2
    ;;
esac
