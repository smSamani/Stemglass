#!/bin/bash
# Pass a five to thirty second WAV with both music and vocals. This downloads both models.
set -euo pipefail
input="${1:?Pass a short WAV file containing vocals and music}"
[[ -f "$input" ]]
qa=$(mktemp -d)
trap 'rm -r "$qa"' EXIT
cp "$input" "$qa/Mix.wav"
printf "invalid audio" > "$qa/bad.mp3"
cd "$(dirname "$0")/.."
cache="$HOME/Library/Application Support/Stemglass/1"
for mode in fast studio; do
    mkdir "$qa/$mode"
    bash Engine/start.sh "$qa/Mix.wav" "$qa/$mode" "$mode" "$cache"
done
python3 Tests/check.py "$qa/fast/audio" "$qa/studio/audio"
Tools/build.sh --test
QA="$qa" build/test/Stemglass.app/Contents/MacOS/Stemglass
