#!/usr/bin/env bash
# Turns a folder of cat photos into full-resolution web images + photos.json.
# JPEGs that are already upright are copied losslessly with all metadata (GPS etc.) removed.
# Usage: ./build.sh [source folder]   (default: ~/Pictures/cats)
# Name files with "huang" or "hei" in them to tag which cat is in the photo,
# e.g. huang-window.jpg, hei-sleeping.png. Untagged photos count as both.
# Put "intro" in the names of two photos (one of each cat) to make them the opening introduction.
set -euo pipefail
src="${1:-$HOME/Pictures/cats}"
here="$(cd "$(dirname "$0")" && pwd)"
out="$here/photos"
rm -rf "$out" && mkdir -p "$out"

json="["
n=0
shopt -s nullglob nocaseglob
for f in "$src"/*.{jpg,jpeg,png,webp,heic,heif}; do
  base="$(basename "$f")"
  lower="${base,,}"
  cat="both"
  [[ "$lower" == *huang* ]] && cat="huang"
  [[ "$lower" == *hei* ]] && cat="hei"
  intro=""
  [[ "$lower" == *intro* ]] && intro=",\"intro\":true"
  n=$((n + 1))
  name="$(printf 'cat-%02d.jpg' "$n")"
  orient="$(magick identify -format '%[orientation]' "$f" 2>/dev/null || true)"
  if [[ "$lower" == *.jp*g && ( "$orient" == "TopLeft" || "$orient" == "Undefined" ) ]]; then
    jpegtran -copy none -optimize -outfile "$out/$name" "$f"
  else
    magick "$f" -auto-orient -strip -quality 95 "$out/$name" 2>/dev/null
  fi
  stem="${name%.jpg}"
  magick "$out/$name" -resize '2560x2560>' -quality 92 "$out/$stem-2560.jpg" 2>/dev/null
  magick "$out/$name" -resize '1280x1280>' -quality 88 "$out/$stem-1280.jpg" 2>/dev/null
  magick "$out/$name" -resize '48x48' -quality 70 "$out/$stem-glow.jpg" 2>/dev/null
  read -r w h < <(magick identify -format '%w %h\n' "$out/$name" 2>/dev/null)
  [[ $n -gt 1 ]] && json+=","
  json+=$'\n'"  {\"src\":\"photos/$name\",\"mid\":\"photos/$stem-2560.jpg\",\"sm\":\"photos/$stem-1280.jpg\",\"glow\":\"photos/$stem-glow.jpg\",\"w\":$w,\"h\":$h,\"cat\":\"$cat\"$intro}"
done
json+=$'\n'"]"
printf '%s\n' "$json" > "$here/photos.json"
echo "Processed $n photo(s) from $src"
