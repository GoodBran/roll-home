#!/bin/bash
# Rebuild the iOS artwork from the Wrong Way SVGs with librsvg and ImageMagick.
set -euo pipefail
cd "$(dirname "$0")/.."
assets=RollHome/Resources/Assets.xcassets
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

rsvg-convert Design/LogoOptions/Icons/02-wrong-way.svg -o "$work/icon.png"
magick "$work/icon.png" -alpha off -depth 8 -strip "PNG24:$assets/AppIcon.appiconset/AppIcon.png"

# Each letter has its full outline even where it overlaps its neighbour.
# HomeScene reassembles the square frames at half-frame intervals.
side=290
index=0
for letter in r marble first-l last-l h o m e; do
    echo ".letter:not(.$letter) { display: none; }" > "$work/letter.css"
    rsvg-convert --stylesheet="$work/letter.css" --page-width="$side" --page-height="$side" \
        --left="$((-index * side / 2))" Design/LogoOptions/Titles/02-wrong-way.svg \
        -o "$work/frame-$index.png"
    index=$((index + 1))
done
magick "$work"/frame-*.png +append -depth 8 -strip "PNG32:$assets/TitleLetters.imageset/TitleLetters.png"
