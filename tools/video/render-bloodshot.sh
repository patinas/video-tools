#!/usr/bin/env bash
# Dispatch the Bloodshot render workflow in patinas/video-tools and wait for the mp4.
# usage: render-bloodshot.sh <film> [--from fN] [--to fN] [--preset NAME] [--download DIR]
set -euo pipefail

REPO="${VIDEO_TOOLS_REPO:-patinas/video-tools}"
WORKFLOW="bloodshot-render.yml"
film="${1:?usage: render-bloodshot.sh <film> [--from fN] [--to fN] [--preset NAME] [--download DIR]}"
shift || true
from=""; to=""; preset=""; download=""
while [ $# -gt 0 ]; do
  case "$1" in
    --from) from="${2:?}"; shift 2 ;;
    --to) to="${2:?}"; shift 2 ;;
    --preset) preset="${2:?}"; shift 2 ;;
    --download) download="${2:?}"; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

args=(-f "film=$film")
[ -n "$from" ] && args+=(-f "from_frame=$from")
[ -n "$to" ] && args+=(-f "to_frame=$to")
[ -n "$preset" ] && args+=(-f "preset=$preset")

echo "dispatching $WORKFLOW on $REPO for film $film ..." >&2
gh workflow run "$WORKFLOW" -R "$REPO" "${args[@]}"

run_id=""
for _ in $(seq 1 30); do
  sleep 4
  run_id="$(gh run list -R "$REPO" --workflow "$WORKFLOW" --limit 1 --json databaseId --jq '.[0].databaseId' 2>/dev/null || true)"
  [ -n "$run_id" ] && [ "$run_id" != "null" ] && break
done
[ -n "$run_id" ] || { echo "could not find the dispatched run" >&2; exit 1; }
echo "run $run_id: https://github.com/$REPO/actions/runs/$run_id" >&2
gh run watch "$run_id" -R "$REPO" --exit-status >/dev/null

tag="render-${run_id}"
url="https://github.com/$REPO/releases/download/$tag/${film}.mp4"
echo "$url"
if [ -n "$download" ]; then
  mkdir -p "$download"
  curl -fsSL -o "$download/${film}.mp4" "$url"
  echo "saved $download/${film}.mp4" >&2
fi
