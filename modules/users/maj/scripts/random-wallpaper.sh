#!/usr/bin/env bash

set -euo pipefail

# ───────────── Configuration ─────────────

WALLPAPER_DIR="$HOME/Pictures/Wallpapers"

# Format: "transition:duration_ms"
transitions=(
    "fade:800"
    "photo-cutout:1800"
    "slat-turn:1200"
    "crop-relay:1500"
    "sunlit-arcade:2000"
    "paper-heart:2500"
)

# ───────────── Random selection ──────────

mapfile -d '' -t wallpapers < <(
    find "$WALLPAPER_DIR" -type f \
        \( -iname '*.jpg' \
        -o -iname '*.jpeg' \
        -o -iname '*.png' \
        -o -iname '*.webp' \
        -o -iname '*.mp4' \
        -o -iname '*.webm' \) -print0
)

if (( ${#wallpapers[@]} == 0 )); then
    echo "No wallpapers found."
    exit 1
fi

wallpaper="${wallpapers[RANDOM % ${#wallpapers[@]}]}"
selected="${transitions[RANDOM % ${#transitions[@]}]}"

IFS=: read -r transition duration <<< "$selected"

# ───────────── Apply wallpaper ───────────

skwd-helm apply "$wallpaper" \
    --transition "$transition" \
    --duration-ms "$duration"

printf 'Wallpaper: %s\n' "$wallpaper"
printf 'Transition: %s (%s ms)\n' "$transition" "$duration"
